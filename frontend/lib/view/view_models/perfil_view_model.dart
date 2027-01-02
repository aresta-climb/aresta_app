// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../data/modelos/cadena.dart';
import '../../data/modelos/estatisticas_caderneta.dart';
import '../../data/modelos/filtro_caderneta.dart';
import '../../data/modelos/interacao_via.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../../data/modelos/tipo_ascensao.dart';
import '../../data/modelos/tipo_escalada.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../services/caderneta/catalogo_vias_caderneta.dart';
import '../../services/caderneta/exportador_csv_caderneta.dart';
import '../../services/caderneta/repositorio_caderneta.dart';
import '../../services/compartilhamento/servico_compartilhamento.dart';
import '../../services/comunidade/repositorio_interacoes_via.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/repositorio_dataset.dart';
import 'controlador_filtro_exportacao_caderneta.dart';
import 'registro_cadena_view_model.dart';

/// ViewModel da tela de Caderneta Esportiva do Escalador ([CadernetaPage]).
///
/// Gerencia a interação reativa com o [RepositorioCaderneta] e o [RepositorioInteracoesVia],
/// provendo os dados de identidade esportiva pública ([PerfilEscalador]), histórico de cadenas,
/// alertas criados/confirmados pelo usuário, métricas analíticas e textos prontos para a Dumb UI.
class PerfilViewModel extends ChangeNotifier {
  /// Repositório da caderneta esportiva utilizado para persistência e consultas.
  final RepositorioCaderneta repositorio;

  /// Repositório comunitário utilizado para listar e resolver alertas acompanhados na Caderneta.
  final RepositorioInteracoesVia repositorioInteracoes;

  /// Duração da janela de desfazer antes de persistir a resolução de um alerta.
  final Duration duracaoJanelaDesfazer;

  /// Função opcional para obter o grau textual oficial da via a partir de seu `escaladaUid`.
  final String? Function(String escaladaUid)? obterGrauDaVia;

  /// Função opcional para obter o nome legível da via a partir de seu `escaladaUid`.
  final String? Function(String escaladaUid)? obterNomeDaVia;

  /// Função opcional para obter sincronamente o `pico_id` (`id_slug`) da via a partir de seu `escaladaUid`.
  final String? Function(String escaladaUid)? obterPicoIdDaVia;

  /// Função opcional assíncrona para resolver sob demanda o `pico_id` (`id_slug`) via `catalogo.db`.
  final Future<String?> Function(String escaladaUid)? resolverPicoIdDaVia;

  /// Função opcional que retorna todos os metadados locais hidratados de `escaladaUid`.
  final MetadadosViaCaderneta? Function(String escaladaUid)?
  obterMetadadosDaVia;

  final ValueChanged<Cadena>? _aoEditarCadena;
  final ValueChanged<Cadena>? _aoExcluirCadena;
  final ValueChanged<Cadena>? _aoTocarVia;
  final Listenable? _escutaMetadados;
  final CatalogoViasCaderneta? _catalogoViasProprio;
  late final ControladorFiltroExportacaoCaderneta _controladorFiltro;
  final Map<String, ({String escaladaUid, String? picoId, Timer timer})>
  _resolucoesAlertasPendentes = {};

  bool _modoVias = true;
  bool _descartado = false;

  /// Construtor que aceita os repositórios injetados ou utiliza as instâncias padrão locais.
  PerfilViewModel({
    RepositorioCaderneta? repositorio,
    RepositorioInteracoesVia? repositorioInteracoes,
    this.duracaoJanelaDesfazer = const Duration(seconds: 4),
    this.obterGrauDaVia,
    this.obterNomeDaVia,
    this.obterPicoIdDaVia,
    this.resolverPicoIdDaVia,
    this.obterMetadadosDaVia,
    ValueChanged<Cadena>? aoEditarCadena,
    ValueChanged<Cadena>? aoExcluirCadena,
    ValueChanged<Cadena>? aoTocarVia,
    Listenable? escutaMetadados,
    CatalogoViasCaderneta? catalogoViasProprio,
    ServicoCompartilhamento? servicoCompartilhamento,
    DateTime Function()? relogio,
    int limiarIsolateCsv = ExportadorCsvCaderneta.limiarLinhasIsolatePadrao,
  }) : repositorio = repositorio ?? RepositorioCadernetaLocal.instancia,
       repositorioInteracoes =
           repositorioInteracoes ?? RepositorioInteracoesViaMemoria.instancia,
       _aoEditarCadena = aoEditarCadena,
       _aoExcluirCadena = aoExcluirCadena,
       _aoTocarVia = aoTocarVia,
       _escutaMetadados = escutaMetadados,
       _catalogoViasProprio = catalogoViasProprio {
    _controladorFiltro = ControladorFiltroExportacaoCaderneta(
      obterCadenasBrutas: () => this.repositorio.cadenasNotifier.value,
      obterMetadadosVia: _resolverMetadadosVia,
      obterGrauDaVia: obterGrauDaVia,
      aoNotificar: _notificarSeAtivo,
      obterServicoCompartilhamento: servicoCompartilhamento != null
          ? () => servicoCompartilhamento
          : null,
      relogio: relogio,
      limiarIsolateCsv: limiarIsolateCsv,
    );
    this.repositorio.cadenasNotifier.addListener(_aoAtualizarRepositorio);
    this.repositorio.perfilNotifier.addListener(_aoAtualizarRepositorio);
    this.repositorioInteracoes.alteracoesListenable.addListener(
      _aoAtualizarRepositorio,
    );
    _escutaMetadados?.addListener(_aoAtualizarRepositorio);
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(
      _aoAtualizarRepositorio,
    );
    AppLogger.instance.supervisionar(
      this.repositorioInteracoes.sincronizarMeusAlertasContribuidos(),
      'Sincronização de alertas na Caderneta falhou',
      classificarRede: true,
    );
  }

  /// Cria o ViewModel conectado automaticamente ao catálogo local ([CatalogoViasCaderneta]),
  /// assumindo a responsabilidade de descartar o catálogo em [dispose].
  factory PerfilViewModel.comCatalogo({
    RepositorioCaderneta? repositorio,
    RepositorioInteracoesVia? repositorioInteracoes,
    DatasetRepository? datasetRepo,
    ValueChanged<Cadena>? aoEditarCadena,
    ValueChanged<Cadena>? aoExcluirCadena,
    ValueChanged<Cadena>? aoTocarVia,
    ServicoCompartilhamento? servicoCompartilhamento,
    DateTime Function()? relogio,
    int limiarIsolateCsv = ExportadorCsvCaderneta.limiarLinhasIsolatePadrao,
  }) {
    final repo = repositorio ?? RepositorioCadernetaLocal.instancia;
    final repoInteracoes =
        repositorioInteracoes ?? RepositorioInteracoesViaMemoria.instancia;
    final catalogoVias = CatalogoViasCaderneta(
      repositorioCaderneta: repo,
      repositorioInteracoes: repoInteracoes,
      datasetRepo: datasetRepo ?? DatasetRepository.instance,
    );
    return PerfilViewModel(
      repositorio: repo,
      repositorioInteracoes: repoInteracoes,
      obterNomeDaVia: catalogoVias.obterNomeDaVia,
      obterGrauDaVia: catalogoVias.obterGrauDaVia,
      obterPicoIdDaVia: catalogoVias.obterPicoIdDaVia,
      resolverPicoIdDaVia: catalogoVias.resolverPicoIdDaVia,
      obterMetadadosDaVia: catalogoVias.obterMetadadosDaVia,
      aoEditarCadena: aoEditarCadena,
      aoExcluirCadena: aoExcluirCadena,
      aoTocarVia: aoTocarVia,
      escutaMetadados: catalogoVias,
      catalogoViasProprio: catalogoVias,
      servicoCompartilhamento: servicoCompartilhamento,
      relogio: relogio,
      limiarIsolateCsv: limiarIsolateCsv,
    );
  }

  MetadadosViaCaderneta? _resolverMetadadosVia(String uid) {
    if (obterMetadadosDaVia != null) {
      return obterMetadadosDaVia!(uid);
    }
    final nome = obterNomeDaVia?.call(uid);
    final grau = obterGrauDaVia?.call(uid);
    if (nome == null && grau == null) return null;
    return MetadadosViaCaderneta(nomeVia: nome, grauOficial: grau);
  }

  void _notificarSeAtivo() {
    if (!_descartado) {
      notifyListeners();
    }
  }

  void _aoAtualizarRepositorio() {
    _controladorFiltro.invalidarCacheFonte();
    _notificarSeAtivo();
  }

  @override
  void dispose() {
    _descartado = true;
    final pendentes = _resolucoesAlertasPendentes.entries.toList(
      growable: false,
    );
    _resolucoesAlertasPendentes.clear();
    for (final p in pendentes) {
      p.value.timer.cancel();
      AppLogger.instance.supervisionar(
        _efetivarResolucaoAlerta(
          alertaUid: p.key,
          escaladaUid: p.value.escaladaUid,
          picoIdInicial: p.value.picoId,
        ),
        'Falha ao confirmar resolução pendente do alerta ${p.key} no dispose',
        classificarRede: true,
      );
    }
    repositorio.cadenasNotifier.removeListener(_aoAtualizarRepositorio);
    repositorio.perfilNotifier.removeListener(_aoAtualizarRepositorio);
    repositorioInteracoes.alteracoesListenable.removeListener(
      _aoAtualizarRepositorio,
    );
    _escutaMetadados?.removeListener(_aoAtualizarRepositorio);
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _aoAtualizarRepositorio,
    );
    _catalogoViasProprio?.dispose();
    super.dispose();
  }

  /// Retorna os metadados do perfil do escalador atual.
  PerfilEscalador get perfil => repositorio.obterPerfil();

  /// Estado atual dos critérios de busca e filtragem da caderneta.
  FiltroCaderneta get filtro => _controladorFiltro.filtro;

  /// Indica se há busca textual ou ao menos um filtro ativo na caderneta.
  bool get possuiFiltroAtivo => filtro.possuiFiltroAtivo;

  /// Quantidade total de registros na caderneta antes de aplicar filtros.
  int get totalCadenasBruto => repositorio.cadenasNotifier.value.length;

  /// Retorna a lista de ascensões visíveis após aplicar busca e filtros ativos.
  List<Cadena> get historicoCadenas => _controladorFiltro.cadenasFiltradas;

  /// Opções dinâmicas de pico derivadas do histórico real do escalador.
  List<OpcaoPicoFiltroCaderneta> get picosDisponiveisFiltro =>
      _controladorFiltro.picosDisponiveis;

  /// Opções dinâmicas de ano derivadas do histórico real do escalador.
  List<int> get anosDisponiveisFiltro => _controladorFiltro.anosDisponiveis;

  /// Texto informativo exibido no banner quando há filtro ativo (`Mostrando X de Y`).
  String get textoBannerFiltroAtivo => t.caderneta.mostrandoFiltrados(
    filtrados: '${historicoCadenas.length}',
    total: '$totalCadenasBruto',
  );

  /// Indica se há uma exportação de planilha CSV em andamento.
  bool get exportandoCsv => _controladorFiltro.exportandoCsv;

  /// Atualiza o termo de busca textual livre (sem diacríticos).
  void definirTermoBusca(String termo) =>
      _controladorFiltro.definirTermoBusca(termo);

  /// Seleciona ou desmarca o filtro por pico (`croquiUid`).
  void alternarPicoFiltro(String? croquiUid) =>
      _controladorFiltro.alternarPicoFiltro(croquiUid);

  /// Alterna um estilo esportivo no filtro multisseleção.
  void alternarEstiloFiltro(TipoAscensao estilo) =>
      _controladorFiltro.alternarEstiloFiltro(estilo);

  /// Alterna uma modalidade de escalada no filtro multisseleção.
  void alternarModalidadeFiltro(TipoEscalada modalidade) =>
      _controladorFiltro.alternarModalidadeFiltro(modalidade);

  /// Seleciona ou desmarca o filtro por ano.
  void alternarAnoFiltro(int? ano) => _controladorFiltro.alternarAnoFiltro(ano);

  /// Limpa a busca textual e todos os filtros ativos.
  void limparFiltros() => _controladorFiltro.limparFiltros();

  /// Exporta a caderneta em CSV conforme [escopo] e aciona o compartilhamento nativo.
  Future<StatusExportacaoCsvCaderneta> exportarCsvCaderneta({
    EscopoExportacaoCsvCaderneta escopo =
        EscopoExportacaoCsvCaderneta.todaCaderneta,
  }) => _controladorFiltro.exportarCsv(escopo: escopo);

  /// Retorna o título formatado da seção de histórico com a contagem atual de registros.
  String get tituloSecaoHistorico => t.caderneta.historicoContagem(n: '${historicoCadenas.length}');

  /// Retorna os alertas criados (`CRIADO POR VOCÊ`) e confirmados (`CONFIRMADO (+1)`) pelo perfil atual.
  List<AlertaContribuidoCaderneta> get meusAlertas => repositorioInteracoes
      .obterMeusAlertasContribuidos()
      .map(
        (item) => _resolucoesAlertasPendentes.containsKey(item.alerta.uid)
            ? AlertaContribuidoCaderneta(
                alerta: item.alerta,
                papel: item.papel,
                ativo: false,
                ultimaInteracaoEm: item.ultimaInteracaoEm,
              )
            : item,
      )
      .toList(growable: false);

  /// Título formatado da seção de alertas na Caderneta.
  String get tituloSecaoMeusAlertas => t.caderneta.meusAlertasContagem(n: '${meusAlertas.length}');

  String? _obterPicoIdAlertaSincrono(AlertaSegurancaVia alerta) {
    final direto = alerta.picoId?.trim();
    if (direto != null && direto.isNotEmpty) return direto;
    final catalogado = obterPicoIdDaVia?.call(alerta.escaladaUid)?.trim();
    return (catalogado != null && catalogado.isNotEmpty) ? catalogado : null;
  }

  Future<String?> _resolverPicoIdAlerta({
    required String escaladaUid,
    String? picoIdInicial,
  }) async {
    final inicial = picoIdInicial?.trim();
    if (inicial != null && inicial.isNotEmpty) return inicial;
    final sincrono = obterPicoIdDaVia?.call(escaladaUid)?.trim();
    if (sincrono != null && sincrono.isNotEmpty) return sincrono;
    final resolvido = (await resolverPicoIdDaVia?.call(escaladaUid))?.trim();
    return (resolvido != null && resolvido.isNotEmpty) ? resolvido : null;
  }

  Future<void> _efetivarResolucaoAlerta({
    required String alertaUid,
    required String escaladaUid,
    String? picoIdInicial,
  }) async {
    try {
      final picoId = await _resolverPicoIdAlerta(
        escaladaUid: escaladaUid,
        picoIdInicial: picoIdInicial,
      );
      if (picoId == null) {
        throw StateError(
          'picoId não resolvido para encerrar alerta $alertaUid da via $escaladaUid.',
        );
      }
      await repositorioInteracoes.confirmarAlerta(
        picoId: picoId,
        escaladaUid: escaladaUid,
        alertaUid: alertaUid,
        aindaEstaLa: false,
      );
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha ao encerrar alerta $alertaUid pela Caderneta',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Marca otimisticamente [alerta] como resolvido na Caderneta e agenda o envio após [duracaoJanelaDesfazer].
  void iniciarResolucaoMeuAlertaComDesfazer(AlertaSegurancaVia alerta) {
    _resolucoesAlertasPendentes.remove(alerta.uid)?.timer.cancel();
    final picoIdInicial = _obterPicoIdAlertaSincrono(alerta);
    _resolucoesAlertasPendentes[alerta.uid] = (
      escaladaUid: alerta.escaladaUid,
      picoId: picoIdInicial,
      timer: Timer(duracaoJanelaDesfazer, () {
        _resolucoesAlertasPendentes.remove(alerta.uid);
        AppLogger.instance.supervisionar(
          _efetivarResolucaoAlerta(
            alertaUid: alerta.uid,
            escaladaUid: alerta.escaladaUid,
            picoIdInicial: picoIdInicial,
          ),
          'Falha ao confirmar resolução do alerta ${alerta.uid} na Caderneta',
          classificarRede: true,
        );
      }),
    );
    _aoAtualizarRepositorio();
  }

  /// Cancela a resolução pendente de [alertaUid], restaurando o estado ativo na Caderneta.
  void desfazerResolucaoMeuAlerta(String alertaUid) {
    final pendente = _resolucoesAlertasPendentes.remove(alertaUid);
    if (pendente != null) {
      pendente.timer.cancel();
      _aoAtualizarRepositorio();
    }
  }

  /// Edita a categoria e/ou o detalhe de um alerta ativo criado pelo próprio escalador na Caderneta.
  Future<bool> editarMeuAlerta(
    AlertaSegurancaVia alerta,
    CategoriaAlertaSeguranca novaCategoria, {
    String? detalhe,
  }) async {
    try {
      final picoId = await _resolverPicoIdAlerta(
        escaladaUid: alerta.escaladaUid,
        picoIdInicial: alerta.picoId,
      );
      if (picoId == null) {
        throw StateError(
          'picoId não resolvido para editar alerta ${alerta.uid} da via ${alerta.escaladaUid}.',
        );
      }
      await repositorioInteracoes.editarAlerta(
        picoId: picoId,
        escaladaUid: alerta.escaladaUid,
        alertaUid: alerta.uid,
        novaCategoria: novaCategoria,
        detalhe: detalhe,
      );
      return true;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha ao editar alerta ${alerta.uid} pela Caderneta',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Exclui permanentemente um alerta criado pelo próprio escalador na Caderneta.
  Future<bool> excluirMeuAlerta(AlertaSegurancaVia alerta) async {
    _resolucoesAlertasPendentes.remove(alerta.uid)?.timer.cancel();
    try {
      final picoId = await _resolverPicoIdAlerta(
        escaladaUid: alerta.escaladaUid,
        picoIdInicial: alerta.picoId,
      );
      if (picoId == null) {
        throw StateError(
          'picoId não resolvido para excluir alerta ${alerta.uid} da via ${alerta.escaladaUid}.',
        );
      }
      await repositorioInteracoes.excluirAlerta(
        picoId: picoId,
        escaladaUid: alerta.escaladaUid,
        alertaUid: alerta.uid,
      );
      return true;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha ao excluir alerta ${alerta.uid} pela Caderneta',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Retorna as estatísticas agregadas sincronizadas com o filtro ativo.
  EstatisticasCaderneta get estatisticas => _controladorFiltro.estatisticas;

  /// Indica se a visualização da pirâmide está ativa para vias (true) ou boulders (false).
  bool get modoVias => _modoVias;

  /// Retorna os dados da pirâmide de graduação conforme a modalidade selecionada.
  Map<String, int> get piramideAtiva =>
      _modoVias ? estatisticas.piramideVias : estatisticas.piramideBoulders;

  /// Indica se um callback customizado de edição foi injetado neste ViewModel.
  bool get possuiCallbackEditar => _aoEditarCadena != null;

  /// Indica se um callback customizado de exclusão foi injetado neste ViewModel.
  bool get possuiCallbackExcluir => _aoExcluirCadena != null;

  /// Indica se um callback customizado de navegação para a via foi injetado neste ViewModel.
  bool get possuiCallbackTocarVia => _aoTocarVia != null;

  /// Alterna a modalidade exibida na pirâmide entre Vias (`true`) e Boulders (`false`).
  void alternarModoModalidade(bool apenasVias) {
    if (_modoVias != apenasVias) {
      _modoVias = apenasVias;
      notifyListeners();
    }
  }

  /// Atualiza o apelido público esportivo do atleta no repositório.
  Future<void> atualizarNome(String novoNome) async {
    final perfilAtualizado = perfil.copyWith(autorNomePublico: novoNome);
    await repositorio.salvarPerfil(perfilAtualizado);
  }

  /// Remove permanentemente uma ascensão da caderneta.
  Future<void> excluirCadena(String id) async {
    await repositorio.excluirCadena(id);
  }

  /// Aciona a intenção de editar a [cadena] através do callback injetado.
  void editarCadena(Cadena cadena) {
    _aoEditarCadena?.call(cadena);
  }

  /// Aciona a intenção de solicitar exclusão da [cadena] através do callback injetado.
  void solicitarExclusaoCadena(Cadena cadena) {
    _aoExcluirCadena?.call(cadena);
  }

  /// Aciona a intenção de abrir a página da via associada à [cadena] através do callback injetado.
  void tocarVia(Cadena cadena) {
    _aoTocarVia?.call(cadena);
  }

  /// Constrói um [RegistroCadenaViewModel] pré-configurado para editar a [cadena] informada.
  RegistroCadenaViewModel criarViewModelEdicao(Cadena cadena) {
    return RegistroCadenaViewModel.paraEdicao(
      cadena: cadena,
      nomeEscalada: obterNomeEscalada(cadena.escaladaUid),
      repositorio: repositorio,
    );
  }

  /// Obtém o nome amigável da escalada pelo seu [uid], provendo fallback quando não localizado.
  String obterNomeEscalada(String uid) {
    return obterNomeDaVia?.call(uid) ?? '${t.modalidades.via} ($uid)';
  }

  /// Obtém a graduação formatada da escalada pelo seu [uid].
  String? obterGrauEscalada(String uid) {
    return obterGrauDaVia?.call(uid);
  }

  /// Formata a data de uma ascensão em padrão textual legível brasileiro (DD/MM/AAAA).
  String formatarDataAscensao(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$dia/$mes/${data.year}';
  }

  /// Formata a linha de metadados secundários de uma [cadena] (data, modalidade e tentativas)
  /// com concordância nominal pronta para exibição na Dumb UI.
  String formatarSubtituloAscensao(Cadena cadena) {
    final data = formatarDataAscensao(cadena.dataAscensao);
    final rotuloTentativas = cadena.tentativas == 1
        ? t.modalidades.estiloTentativaSingular
        : t.modalidades.estiloTentativaPlural;
    return '$data • ${cadena.tipoEscalada.rotulo} • ${cadena.tentativas} $rotuloTentativas';
  }

  /// Formata as notas privadas da [cadena] entre aspas tipográficas ou retorna `null` quando vazia.
  String? formatarCitacaoNotas(Cadena cadena) {
    final texto = cadena.notasPrivadas.trim();
    if (texto.isEmpty) return null;
    return '“$texto”';
  }
}
