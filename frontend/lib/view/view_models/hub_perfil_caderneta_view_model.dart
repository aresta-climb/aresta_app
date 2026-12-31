// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../data/modelos/cadena.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../../data/modelos/tipo_ascensao.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../services/autenticacao/servico_autenticacao.dart';
import '../../services/caderneta/catalogo_vias_caderneta.dart';
import '../../services/caderneta/repositorio_caderneta.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/midia/seletor_foto_perfil.dart';
import '../../services/repositorio_dataset.dart';
import 'card_croqui_view_model.dart';
import 'edicao_perfil_view_model.dart';

/// Modelo de apresentação para a tela de Hub do Perfil do Escalador e Caderneta.
///
/// Centraliza o estado reativo de identidade esportiva, o cálculo de métricas rápidas
/// (cadenas, tentativas, picos e vias) e os comandos de negócio do perfil
/// (edição de nome, clube e foto no Cloudflare R2, cópia do ID público e encerramento de sessão).
class HubPerfilCadernetaViewModel extends ChangeNotifier {
  /// Repositório de persistência e consulta da caderneta.
  final RepositorioCaderneta repositorio;

  /// Serviço de autenticação e sincronização remota com o Supabase e Cloudflare R2.
  final ServicoAutenticacao _servicoAutenticacao;

  /// Seletor nativo de foto de perfil.
  final SeletorFotoPerfil _seletorFotoPerfil;

  /// Rótulo esportivo customizado do escalador, quando explicitamente fornecido.
  final String? _funcaoAtletaFixa;

  /// Clube/associação cadastrado do escalador, ou rótulo esportivo localizado padrão quando não associado.
  String get funcaoAtleta =>
      _funcaoAtletaFixa ??
      perfil.clubeAssociacao ??
      t.perfil.escaladorPadrao;

  /// Função customizada opcional para apuração do total de picos.
  final int Function()? _obterTotalPicos;

  /// Função customizada opcional para apuração do total de vias.
  final int Function()? _obterTotalVias;

  /// Fonte reativa opcional de metadados externos (ex.: catálogo SQLite hidratado).
  final Listenable? _escutaMetadados;

  /// Catálogo de vias instanciado e gerenciado internamente quando criado via [comCatalogo].
  final CatalogoViasCaderneta? _catalogoViasProprio;

  /// Repositório opcional de dataset para apuração reativa da quantidade de croquis salvos offline.
  final DatasetRepository? _datasetRepo;

  String? _mensagemErroExclusao;
  bool _descartado = false;

  /// Mensagem descritiva amigável caso a última tentativa de [agendarExclusaoConta] tenha falhado.
  String? get mensagemErroExclusao => _mensagemErroExclusao;

  /// Construtor com injeção de dependências e configuração de ouvintes reativos.
  HubPerfilCadernetaViewModel({
    required this.repositorio,
    ServicoAutenticacao? servicoAutenticacao,
    SeletorFotoPerfil? seletorFotoPerfil,
    String? funcaoAtleta,
    int Function()? obterTotalPicos,
    int Function()? obterTotalVias,
    Listenable? escutaMetadados,
    CatalogoViasCaderneta? catalogoViasProprio,
    DatasetRepository? datasetRepo,
  }) : _servicoAutenticacao =
           servicoAutenticacao ??
           ServicoAutenticacaoLocal(repositorio: repositorio),
       _seletorFotoPerfil =
           seletorFotoPerfil ?? SeletorFotoPerfilNativo.instancia,
       _funcaoAtletaFixa = funcaoAtleta,
       _obterTotalPicos = obterTotalPicos,
       _obterTotalVias = obterTotalVias,
       _escutaMetadados = escutaMetadados,
       _catalogoViasProprio = catalogoViasProprio,
       _datasetRepo = datasetRepo {
    repositorio.cadenasNotifier.addListener(_notificarMudanca);
    repositorio.perfilNotifier.addListener(_notificarMudanca);
    _escutaMetadados?.addListener(_notificarMudanca);
    _datasetRepo?.activeDataset.addListener(_notificarMudanca);
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(
      _notificarMudanca,
    );
  }

  /// Cria o ViewModel conectado automaticamente ao catálogo local ([CatalogoViasCaderneta]),
  /// assumindo a responsabilidade de descartar o catálogo em [dispose].
  factory HubPerfilCadernetaViewModel.comCatalogo({
    RepositorioCaderneta? repositorio,
    ServicoAutenticacao? servicoAutenticacao,
    SeletorFotoPerfil? seletorFotoPerfil,
    DatasetRepository? datasetRepo,
    String? funcaoAtleta,
  }) {
    final repo = repositorio ?? RepositorioCadernetaLocal.instancia;
    final repoDataset = datasetRepo ?? DatasetRepository.instance;
    final catalogoVias = CatalogoViasCaderneta(
      repositorioCaderneta: repo,
      datasetRepo: repoDataset,
    );
    return HubPerfilCadernetaViewModel(
      repositorio: repo,
      servicoAutenticacao:
          servicoAutenticacao ??
          (repositorio == null ? ServicoAutenticacaoLocal.instancia : null),
      seletorFotoPerfil: seletorFotoPerfil,
      funcaoAtleta: funcaoAtleta,
      obterTotalPicos: catalogoVias.obterTotalPicosDistintos,
      escutaMetadados: catalogoVias,
      catalogoViasProprio: catalogoVias,
      datasetRepo: repoDataset,
    );
  }

  void _notificarMudanca() {
    if (!_descartado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _descartado = true;
    repositorio.cadenasNotifier.removeListener(_notificarMudanca);
    repositorio.perfilNotifier.removeListener(_notificarMudanca);
    _escutaMetadados?.removeListener(_notificarMudanca);
    _datasetRepo?.activeDataset.removeListener(_notificarMudanca);
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _notificarMudanca,
    );
    _catalogoViasProprio?.dispose();
    super.dispose();
  }

  /// Retorna os metadados do perfil do escalador.
  PerfilEscalador get perfil => repositorio.obterPerfil();

  /// Indica se o perfil atual está vinculado a uma conta autenticada.
  bool get estaAutenticado => perfil.estaAutenticado;

  /// Nome público esportivo do atleta (exibindo rótulo genérico localizado apenas em modo offline antes da definição do nome).
  String get nomeAtleta => perfil.autorNomePublico.isEmpty
      ? t.perfil.escaladorPadrao
      : perfil.autorNomePublico;

  /// Clube ou associação opcional cadastrada no perfil.
  String? get clubeAssociacao => perfil.clubeAssociacao;

  /// URL ou Data URI da foto de perfil do escalador.
  String? get fotoUrl => perfil.fotoUrl;

  /// Identificador público único do autor (NanoID 14 caracteres).
  String get autorIdPublico => perfil.autorIdPublico;

  /// Lista imutável de ascensões esportivas registradas.
  List<Cadena> get cadenas => repositorio.cadenasNotifier.value;

  /// Total de ascensões bem-sucedidas (cadenas confirmadas).
  int get totalCadenas => cadenas.where((c) => c.isCadena).length;

  /// Total de tentativas / pegas registradas sem cadeia.
  int get totalTentativas =>
      cadenas.where((c) => c.tipoAscensao == TipoAscensao.tentativa).length;

  /// Total de picos distintos com registros no catálogo.
  int get totalPicos {
    if (_obterTotalPicos != null) {
      return _obterTotalPicos();
    }
    return totalVias > 0 ? 1 : 0;
  }

  /// Total de vias distintas com registros na caderneta.
  int get totalVias {
    if (_obterTotalVias != null) {
      return _obterTotalVias();
    }
    return cadenas.map((c) => c.escaladaUid).toSet().length;
  }

  /// Quantidade atual de croquis salvos localmente para uso offline.
  int get totalCroquisSalvos =>
      contarCroquisSalvosOffline(_datasetRepo?.activeDataset.value);

  /// Rótulo do atalho de croquis offline no menu, com a contagem entre parênteses
  /// apenas quando houver ao menos um croqui salvo (ex.: `Meus croquis offline (3)`).
  String get rotuloMenuCroquisOffline {
    final rotulo = t.perfil.meusCroquisOffline;
    final total = totalCroquisSalvos;
    return total > 0 ? '$rotulo ($total)' : rotulo;
  }

  /// Persiste atomicamente nome, foto (`512x512` WebP no R2 ou retorno ao avatar padrão) e clube/associação.
  Future<void> salvarEdicaoPerfil(ResultadoEdicaoPerfil resultado) async {
    final nomeTratado = resultado.nome.trim();
    if (nomeTratado.isEmpty) return;
    await _servicoAutenticacao.atualizarPerfilRemoto(
      novoNome: nomeTratado,
      novaFotoUrl: resultado.removerFoto ? null : resultado.fotoUrl,
      removerFoto: resultado.removerFoto,
      novoClubeAssociacao: resultado.clubeAssociacao,
      atualizarClubeAssociacao: true,
    );
  }

  /// Atualiza o nome público esportivo do atleta de forma persistente e sincroniza com o Supabase.
  Future<void> atualizarNome(String novoNome) async {
    final nomeTratado = novoNome.trim();
    if (nomeTratado.isEmpty || nomeTratado == perfil.autorNomePublico) {
      return;
    }
    await _servicoAutenticacao.atualizarPerfilRemoto(novoNome: nomeTratado);
  }

  /// Atualiza a foto de perfil do atleta de forma persistente e sincroniza com o Cloudflare R2 e Supabase.
  Future<void> atualizarFotoPerfil(String novaFotoUrl) async {
    final fotoTratada = novaFotoUrl.trim();
    if (fotoTratada.isEmpty || fotoTratada == fotoUrl) {
      return;
    }
    await _servicoAutenticacao.atualizarPerfilRemoto(novaFotoUrl: fotoTratada);
  }

  /// Remove a foto personalizada do perfil e restaura o avatar padrão do Aresta.
  Future<void> removerFotoPerfil() async {
    if (fotoUrl == null || fotoUrl!.trim().isEmpty) {
      return;
    }
    await _servicoAutenticacao.atualizarPerfilRemoto(removerFoto: true);
  }

  /// Seleciona uma foto na galeria como Data URI WebP para pré-visualização no diálogo antes de salvar.
  Future<String?> selecionarFotoParaPrevia() =>
      _seletorFotoPerfil.selecionarFotoComoDataUri();

  /// Abre a galeria do dispositivo para selecionar uma nova foto e atualiza o perfil imediatamente.
  Future<bool> selecionarEAtualizarFoto() async {
    final dataUri = await _seletorFotoPerfil.selecionarFotoComoDataUri();
    if (dataUri == null || dataUri.isEmpty) {
      return false;
    }
    await atualizarFotoPerfil(dataUri);
    return true;
  }

  /// Seleciona uma nova foto na galeria, persiste no perfil e retorna a [fotoUrl] resultante (ou `null` se cancelado).
  Future<String?> selecionarEObterNovaFoto() async {
    final alterou = await selecionarEAtualizarFoto();
    return alterou ? fotoUrl : null;
  }

  /// Copia o [autorIdPublico] do atleta para a área de transferência do dispositivo.
  Future<void> copiarIdPublico() async {
    await Clipboard.setData(ClipboardData(text: autorIdPublico));
  }

  /// Encerra a sessão autenticada do escalador, preservando o ID público e as cadenas locais.
  Future<void> encerrarSessao() async {
    await _servicoAutenticacao.encerrarSessao();
  }

  /// Agenda a exclusão definitiva da conta com carência de 7 dias, revogando todas as sessões
  /// e limpando os dados locais da conta. Retorna o timestamp UTC confirmado ou `null` em erro.
  Future<DateTime?> agendarExclusaoConta() async {
    _mensagemErroExclusao = null;
    try {
      return await _servicoAutenticacao.agendarExclusaoConta();
    } on ExcecaoAutenticacao catch (e) {
      _mensagemErroExclusao = e.mensagem;
      _notificarMudanca();
      return null;
    } catch (e, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        AppLogger.instance.logAviso(
          'Agendamento de exclusão de conta adiado por ausência de conexão: $e',
          origem: 'exclusao_conta',
          acao: 'agendamento_adiado_offline',
        );
        _mensagemErroExclusao = t.perfil.semConexaoExcluir;
      } else {
        AppLogger.instance.logError(
          'Falha inesperada ao agendar exclusão de conta do escalador',
          error: e,
          stackTrace: stackTrace,
        );
        _mensagemErroExclusao = t.perfil.erroExcluirConta;
      }
      _notificarMudanca();
      return null;
    }
  }
}
