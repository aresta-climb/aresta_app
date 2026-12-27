// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../data/modelos/dados_cartao_compartilhamento.dart';
import '../../data/modelos/modelos_clima_pico.dart';
import '../../data/modelos/traducao_croqui.dart';
import '../../services/clima/servico_clima_altimetria.dart';
import '../../services/compartilhamento/construtor_cartao_compartilhamento.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/telemetria.dart';
import '../../services/http/servico_download_segundo_plano.dart';
import '../../services/http/sync_service.dart';
import '../../services/preferencias/controlador_exploracao_clima_beta.dart';
import '../../services/repositorio_dataset.dart';
import '../../utils/paginas_croqui.dart' as paginas_croqui;
import '../function_library/pico_functions.dart';
import '../function_library/via_functions.dart';
import 'historico_chuva_pico_view_model.dart';

/// Destino resolvido pelo [PicoViewModel] ao tocar em um card de seção textual do Hub do Pico.
sealed class DestinoSecaoTextoPico {
  const DestinoSecaoTextoPico();
}

/// Indica que a seção possui uma única página e deve abrir diretamente o modal textual.
final class AbrirPaginaTextoDiretaPico extends DestinoSecaoTextoPico {
  /// Título da página única.
  final String titulo;

  /// Conteúdo Markdown da página única.
  final String conteudo;

  /// UID da entidade dona do conteúdo traduzível, quando aplicável.
  final String? entidadeUid;

  /// Chave canônica do campo de título no pacote de tradução, quando aplicável.
  final String? campoTitulo;

  /// Chave canônica do campo de conteúdo no pacote de tradução, quando aplicável.
  final String? campoConteudo;

  const AbrirPaginaTextoDiretaPico({
    required this.titulo,
    required this.conteudo,
    this.entidadeUid,
    this.campoTitulo,
    this.campoConteudo,
  });
}

/// Indica que a seção possui múltiplos itens e deve abrir sua subpágina dedicada na árvore.
final class AbrirSubpaginaSecaoPico extends DestinoSecaoTextoPico {
  const AbrirSubpaginaSecaoPico();
}

/// Resultado tipado resolvido pelo [PicoViewModel] após seleção na busca interna do pico.
sealed class ResultadoBuscaInternaPico {
  const ResultadoBuscaInternaPico();
}

/// Seleção de uma [Escalada] na busca interna, acompanhada do [Setor] pai resolvido.
final class ResultadoBuscaEscaladaPico extends ResultadoBuscaInternaPico {
  /// Escalada escolhida pelo usuário.
  final Escalada escalada;

  /// Setor ao qual a escalada pertence, quando encontrado.
  final Setor? setor;

  const ResultadoBuscaEscaladaPico({
    required this.escalada,
    required this.setor,
  });
}

/// Seleção direta de um [Setor] na busca interna do pico.
final class ResultadoBuscaSetorPico extends ResultadoBuscaInternaPico {
  /// Setor escolhido pelo usuário.
  final Setor setor;

  const ResultadoBuscaSetorPico(this.setor);
}

/// Modelo de apresentação e gerenciador de estado para a tela [PicoDetailsPage] (MVVM).
///
/// Encapsula a formatação estatística do pico (setores, modalidades, contagem de vias),
/// o ciclo de vida do polling de atualizações online (ETag), a interceptação de saída
/// para picos não salvos offline e operações de download/exclusão.
class PicoViewModel extends ChangeNotifier {
  Pico _pico;
  Croqui _croqui;

  /// Dados do pico obtidos a partir do croqui.
  Pico get pico => _pico;

  /// Objeto completo do croqui.
  Croqui get croqui => _croqui;

  /// Identificador único do pico/crag.
  final String cragId;

  /// Repositório de dados com dataset ativo e gerenciamento de armazenamento.
  final DatasetRepository datasetRepo;

  final ServicoCroquiOnline _servicoCroquiOnline;
  final ServicoClimaAltimetria _servicoClima;
  final ControladorExploracaoClimaBeta _preferenciaBeta;
  final Duration intervaloPollingOnline;
  late final ValueNotifier<EstadoTraducaoCroqui> _notificadorTraducao;
  bool _isInitiallyDownloaded;
  bool _disposed = false;

  PicoViewModel({
    required Pico pico,
    required Croqui croqui,
    required this.cragId,
    required this.datasetRepo,
    ServicoCroquiOnline? servicoCroquiOnline,
    ServicoClimaAltimetria? servicoClima,
    ControladorExploracaoClimaBeta? preferenciaBeta,
    this.intervaloPollingOnline = const Duration(seconds: 30),
  })  : _pico = pico,
        _croqui = croqui,
        _servicoCroquiOnline = servicoCroquiOnline ??
            ServicoCroquiOnline(
              sessaoOnline: datasetRepo.gerenciadorSessaoOnline,
              verificarPicoBaixado: (id) => datasetRepo.isPicoDownloaded(id),
            ),
        _servicoClima = servicoClima ?? ServicoClimaAltimetria.instancia,
        _preferenciaBeta =
            preferenciaBeta ?? ControladorExploracaoClimaBeta.instancia,
        _isInitiallyDownloaded = datasetRepo.isPicoDownloaded(cragId) {
    _notificadorTraducao = datasetRepo.gerenciadorTraducao.obterNotificador(
      cragId,
      croqui: _croqui,
    );
    _notificadorTraducao.addListener(notifyListeners);
    unawaited(datasetRepo.gerenciadorTraducao.garantirCarregado(cragId, _croqui));
    datasetRepo.activeDataset.addListener(_verificarStatusDownload);
    _servicoClima.addListener(notifyListeners);
    _preferenciaBeta.notificadorAtivo.addListener(_aoAlterarPreferenciaBeta);
    ControladorIdiomaApp.instancia.notificadorIdioma
        .addListener(notifyListeners);
    iniciarPollingOnlineSeNecessario();
    if (_preferenciaBeta.ativo) {
      AppLogger.instance.supervisionar(
        _inicializarClimaPico(),
        '[PicoViewModel] Falha ao inicializar clima do pico',
        classificarRede: true,
      );
    }
  }

  Future<void> _inicializarClimaPico() async {
    await _servicoClima.inicializar();
    if (_disposed || cragId.isEmpty || !_preferenciaBeta.ativo) return;
    await _servicoClima.sincronizarSeNecessario(idsPicosCatalogo: [cragId]);
  }

  void _aoAlterarPreferenciaBeta() {
    if (_disposed) return;
    if (_preferenciaBeta.ativo) {
      AppLogger.instance.supervisionar(
        _inicializarClimaPico(),
        '[PicoViewModel] Falha ao hidratar clima do pico ao ativar modo experimental',
        classificarRede: true,
      );
    }
    notifyListeners();
  }

  void _verificarStatusDownload() {
    final baixado = datasetRepo.isPicoDownloaded(cragId);
    if (baixado) {
      _servicoCroquiOnline.cancelarPolling(cragId);
      if (!_isInitiallyDownloaded) {
        _isInitiallyDownloaded = true;
      }
    }
    notifyListeners();
  }

  /// Atualiza reativamente [pico] e [croqui] em memória sem descartar esta instância
  /// nem interromper o polling de ETag ou listeners ativos.
  void sincronizarDadosCroqui({
    required Pico novoPico,
    required Croqui novoCroqui,
  }) {
    if (_pico == novoPico && _croqui == novoCroqui) return;
    _pico = novoPico;
    _croqui = novoCroqui;
    unawaited(datasetRepo.gerenciadorTraducao.garantirCarregado(cragId, _croqui));
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _notificadorTraducao.removeListener(notifyListeners);
    ControladorIdiomaApp.instancia.notificadorIdioma
        .removeListener(notifyListeners);
    datasetRepo.activeDataset.removeListener(_verificarStatusDownload);
    _preferenciaBeta.notificadorAtivo.removeListener(_aoAlterarPreferenciaBeta);
    _servicoClima.removeListener(notifyListeners);
    _servicoCroquiOnline.cancelarPolling(cragId);
    super.dispose();
  }

  /// Notifica os ouvintes somente se esta instância ainda não tiver sido descartada.
  ///
  /// Protege operações assíncronas ([baixarPico] e [excluirPico]) caso o `PageListenableBuilder`
  /// reconstrua a página com uma nova instância de [PicoViewModel] após a atualização reativa do
  /// [DatasetRepository.activeDataset] ou caso o usuário saia da tela durante o download em segundo plano.
  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  /// Estado vigente de umidade superficial da rocha calculado para este croqui.
  EstadoUmidadePico get umidadePico => _servicoClima.obterUmidadePico(cragId);

  /// Apresentação formatada dos últimos 14 dias de chuva medida para o cartão do pico.
  HistoricoChuvaPicoViewModel get historicoChuvaPico =>
      HistoricoChuvaPicoViewModel.deResumo(
        _servicoClima.obterResumoHistoricoChuva(cragId),
      );

  /// Indica se a tarja de condição hídrica deve ser exibida na `PicoDetailsPage`.
  bool get exibirStatusUmidade =>
      _preferenciaBeta.ativo &&
      (umidadePico.nivel.estaUmido ||
          _servicoClima.temSnapshotClima ||
          _servicoClima.temHistoricoChuva);

  /// Indica se o pico está atualmente salvo no armazenamento offline.
  bool get isDownloaded => datasetRepo.isPicoDownloaded(cragId);

  /// Indica se o pico já estava baixado no momento em que a tela foi aberta.
  bool get isInitiallyDownloaded => _isInitiallyDownloaded;

  /// Indica se a seção "Regras e recomendações" possui páginas cadastradas.
  bool get temRegras => paginas_croqui.temConteudoRegras(croqui);

  /// Lista de páginas de regras declaradas em `Croqui.paginas.regras`.
  List<PaginaTexto> get regras => paginas_croqui.obterPaginasRegras(croqui);

  /// Indica se a subpágina "Explorar Local" possui conteúdo para ser exibido.
  bool get temExplorarLocal =>
      paginas_croqui.temConteudoExplorarLocal(croqui, pico);

  /// Indica se o pico possui dados estruturados completos de associação local.
  bool get temAssociacaoLocal => paginas_croqui.temAssociacaoLocal(pico);

  /// Indica se a seção "Comunidade" possui conteúdo para ser exibido.
  bool get temComunidade => paginas_croqui.temConteudoComunidade(croqui, pico);

  /// Lista de páginas de comunidade declaradas em `Croqui.paginas.comunidade`.
  List<PaginaTexto> get comunidade =>
      paginas_croqui.obterPaginasComunidade(croqui);

  /// Resolve a URL do Google Maps associada ao pico, priorizando link direto e usando coordenadas como fallback.
  String? get urlGoogleMaps => paginas_croqui.resolverUrlGoogleMapsPico(pico);

  /// Tamanho formatado em bytes vindo do catálogo disponível.
  String get tamanhoFormatado {
    final dataset = datasetRepo.activeDataset.value;
    ResumoPico? picoItem;
    try {
      picoItem = dataset?.picosDisponiveis.firstWhere((p) => p.id == cragId);
    } catch (_) {}
    return picoItem?.tamanhoFormatado ?? 'Offline';
  }

  /// Quantidade total de setores somando setores avulsos e setores dentro de grupos.
  int get totalSetores {
    int count = 0;
    for (final sg in pico.setoresOuGrupos) {
      if (sg.whichTipo() == SetorOuGrupo_Tipo.setor) {
        count++;
      } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo) {
        count += sg.grupo.conteudo.setores.length;
      }
    }
    return count;
  }

  /// Texto de dica do botão de pesquisa na barra superior.
  String get tooltipBusca {
    if (isPicoBoulderArea(pico)) {
      return t.pico.buscarBoulderTooltip;
    }
    return t.pico.buscarViaTooltip;
  }

  /// Data e hora formatada da última sincronização ou atualização do croqui.
  String get textoUltimaAtualizacao {
    final data = datasetRepo.obterDataAtualizacaoCroqui(cragId);
    return formatarTextoUltimaAtualizacao(data);
  }

  /// Localização geográfica formatada do pico (`"Cidade, UF"`, apenas `"Cidade"` ou apenas `"UF"`).
  String get localizacao {
    final cidade = croqui.cidade.trim().isNotEmpty
        ? croqui.cidade.trim()
        : pico.cidade.trim();
    final estado = (croqui.estado.trim().isNotEmpty
            ? croqui.estado.trim()
            : pico.estado.trim())
        .toUpperCase();
    if (cidade.isNotEmpty && estado.isNotEmpty) {
      return '$cidade, $estado';
    }
    if (cidade.isNotEmpty) {
      return cidade;
    }
    return estado;
  }

  /// Subtítulo consolidado com cidade/estado, total de setores e distribuição de modalidades.
  String get subtitulo {
    final int setoresCount = totalSetores;
    int totalVias = 0;
    int totalBoulders = 0;
    int totalEsportivas = 0;
    int totalMoveis = 0;
    int totalMultiplasEnfiadas = 0;
    int totalHighlines = 0;

    void processarEscaladas(Iterable<Escalada> escaladas) {
      for (final escalada in escaladas) {
        totalVias++;
        switch (escalada.whichTipo()) {
          case Escalada_Tipo.boulder:
            totalBoulders++;
            break;
          case Escalada_Tipo.viaEsportiva:
            totalEsportivas++;
            break;
          case Escalada_Tipo.viaMovel:
            totalMoveis++;
            break;
          case Escalada_Tipo.viaMultiplasEnfiadas:
            totalMultiplasEnfiadas++;
            break;
          case Escalada_Tipo.highline:
            totalHighlines++;
            break;
          default:
            break;
        }
      }
    }

    for (final sg in pico.setoresOuGrupos) {
      if (sg.whichTipo() == SetorOuGrupo_Tipo.setor) {
        processarEscaladas(sg.setor.conteudo.escaladas);
      } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo) {
        for (final s in sg.grupo.conteudo.setores) {
          processarEscaladas(s.conteudo.escaladas);
        }
      }
    }

    String statsText = '';
    if (totalVias > 0) {
      final List<String> modalidades = [];
      if (totalEsportivas > 0) {
        modalidades.add(
          '$totalEsportivas ${t.modalidades.esportivasMinusculo}',
        );
      }
      if (totalBoulders > 0) {
        modalidades.add(
          '$totalBoulders ${t.modalidades.bouldersMinusculo}',
        );
      }
      if (totalMoveis > 0) {
        modalidades.add('$totalMoveis ${t.modalidades.moveisMinusculo}');
      }
      if (totalMultiplasEnfiadas > 0) {
        modalidades.add(
          '$totalMultiplasEnfiadas ${t.modalidades.multiplasEnfiadasMinusculo}',
        );
      }
      if (totalHighlines > 0) {
        modalidades.add(
          '$totalHighlines ${t.modalidades.highlinesMinusculo}',
        );
      }

      statsText = ' • $totalVias ${t.modalidades.escaladasMinusculo}';
      if (modalidades.isNotEmpty) {
        statsText += ' (${modalidades.join(', ')})';
      }
    }

    final prefixoLocal = localizacao;
    final resumoSetores =
        '$setoresCount ${t.modalidades.setoresCaixaAlta}$statsText';
    return prefixoLocal.isNotEmpty
        ? '$prefixoLocal • $resumoSetores'
        : resumoSetores;
  }

  /// Inicia polling de verificação ETag caso o pico não esteja baixado e possua URL.
  void iniciarPollingOnlineSeNecessario() {
    final dataset = datasetRepo.activeDataset.value;
    if (!_isInitiallyDownloaded && dataset != null) {
      try {
        final picoItem = dataset.picosDisponiveis.firstWhere(
          (p) => p.id == cragId,
        );
        final url = picoItem.url;
        if (url.isNotEmpty) {
          _servicoCroquiOnline.iniciarPollingEtag(
            cragId,
            url,
            intervalo: intervaloPollingOnline,
            aoAtualizar: (picoId, croquiAtualizado) {
              datasetRepo.notificarAtualizacaoSessaoOnline(picoId);
              final isExperimental =
                  datasetRepo.editorDeCroqui.isExperimentalMode.value;
              if (isExperimental) {
                datasetRepo.editorDeCroqui.dispararPulsoRecarregamento();
              } else {
                datasetRepo.notificarCroquiOnlineAtualizadoNaUI(
                  pico.nome.isNotEmpty ? pico.nome : picoId,
                );
              }
              notifyListeners();
            },
          );
        }
      } catch (_) {}
    }
  }

  /// Cancela o polling online ativo para este pico.
  void cancelarPolling() {
    _servicoCroquiOnline.cancelarPolling(cragId);
  }

  /// Avalia se a navegação de retorno deve ser interceptada com modal de confirmação.
  bool deveInterceptarSaida({required bool staysInSameCroqui}) {
    if (staysInSameCroqui) {
      return false;
    }
    if (isDownloaded) {
      return false;
    }
    return true;
  }

  /// Inicia o download do croqui em segundo plano via [ServicoDownloadSegundoPlano].
  Future<bool> baixarPico({required SyncService? syncService}) async {
    final indice = datasetRepo.indiceData.value;
    if (indice == null) return false;

    final resumos = indice.croquis.where((r) => r.id == cragId).toList();
    if (resumos.isEmpty) return false;

    if (syncService == null) return false;
    final servicoDownload = ServicoDownloadSegundoPlano(syncService: syncService);
    final sucesso = await servicoDownload.executarDownload(resumos.first);

    if (sucesso) {
      cancelarPolling();
      _isInitiallyDownloaded = true;
      notifyListeners();
    }
    return sucesso;
  }

  /// Exclui o pico do armazenamento local e preserva em memória na sessão online.
  Future<bool> excluirPico() async {
    datasetRepo.gerenciadorSessaoOnline.registrarCroquiOnline(cragId, croqui);
    final sucesso = await datasetRepo.deleteCrag(cragId);
    notifyListeners();
    return sucesso;
  }

  /// Registra telemetria de ação executada sobre o croqui atual (ex.: `'buscar'`, `'excluir'`).
  void registrarAcaoCroqui(String acao) {
    TelemetryService.instance.logAcaoCroqui(cragId, acao);
  }

  /// Registra telemetria ao abrir o card de Setores & Escaladas no Hub do Pico.
  void registrarAberturaSetores() {
    TelemetryService.instance.logNavegacaoPicoHub(
      cragId,
      'abrir_setores_e_escaladas',
    );
  }

  /// Registra telemetria ao abrir o card Explorar Local no Hub do Pico.
  void registrarAberturaExplorarLocal() {
    TelemetryService.instance.logNavegacaoPicoHub(
      cragId,
      'abrir_explorar_local',
    );
  }

  /// Registra telemetria e decide se o card de Regras abre um modal direto ou submenu.
  DestinoSecaoTextoPico resolverAberturaRegras() {
    TelemetryService.instance.logNavegacaoPicoHub(cragId, 'abrir_regras');
    final conteudoBase = paginas_croqui.obterConteudoBaseRegras(croqui);
    final paginasRegras = regras;
    if (conteudoBase.isNotEmpty && paginasRegras.isEmpty) {
      return AbrirPaginaTextoDiretaPico(
        titulo: t.pico.cardRegrasTitulo,
        conteudo: conteudoBase,
        entidadeUid: croqui.uid,
        campoConteudo: CamposTraducaoCroqui.paginasRegrasConteudo,
      );
    }
    if (conteudoBase.isEmpty && paginasRegras.length == 1) {
      final unica = paginasRegras.first;
      return AbrirPaginaTextoDiretaPico(
        titulo: unica.titulo,
        conteudo: unica.conteudo.conteudo,
        entidadeUid: unica.uid,
        campoTitulo: CamposTraducaoCroqui.titulo,
        campoConteudo: CamposTraducaoCroqui.conteudo,
      );
    }
    return const AbrirSubpaginaSecaoPico();
  }

  /// Registra telemetria e decide se o card de Comunidade abre modal direto ou submenu.
  DestinoSecaoTextoPico resolverAberturaComunidade() {
    TelemetryService.instance.logNavegacaoPicoHub(cragId, 'abrir_comunidade');
    final conteudoBase = paginas_croqui.obterConteudoBaseComunidade(croqui);
    final paginasComunidade = comunidade;
    if (!temAssociacaoLocal) {
      if (conteudoBase.isNotEmpty && paginasComunidade.isEmpty) {
        return AbrirPaginaTextoDiretaPico(
          titulo: t.pico.cardComunidadeTitulo,
          conteudo: conteudoBase,
          entidadeUid: croqui.uid,
          campoConteudo: CamposTraducaoCroqui.paginasComunidadeConteudo,
        );
      }
      if (conteudoBase.isEmpty && paginasComunidade.length == 1) {
        final unica = paginasComunidade.first;
        return AbrirPaginaTextoDiretaPico(
          titulo: unica.titulo,
          conteudo: unica.conteudo.conteudo,
          entidadeUid: unica.uid,
          campoTitulo: CamposTraducaoCroqui.titulo,
          campoConteudo: CamposTraducaoCroqui.conteudo,
        );
      }
    }
    return const AbrirSubpaginaSecaoPico();
  }

  /// Resolve o destino e registra a telemetria apropriada para um resultado da busca interna do pico.
  ResultadoBuscaInternaPico? resolverResultadoBuscaInterna(Object? resultado) {
    if (resultado is Escalada) {
      final setor = findSetorForEscalada(pico, resultado);
      TelemetryService.instance.logAcaoEscalada(
        cragId,
        setor?.nome ?? 'Geral',
        getEscaladaNome(resultado),
        'abrir_detalhes',
        'busca',
      );
      return ResultadoBuscaEscaladaPico(escalada: resultado, setor: setor);
    }
    if (resultado is Setor) {
      TelemetryService.instance.logAbrirSetor(cragId, resultado.nome);
      return ResultadoBuscaSetorPico(resultado);
    }
    return null;
  }

  /// Monta o DTO imutável do cartão editorial de compartilhamento para o pico e croqui ativos.
  DadosCartaoCompartilhamento construirDadosCompartilhamento() {
    return ConstrutorCartaoCompartilhamento.dePico(
      idCroqui: cragId,
      croqui: croqui,
      pico: pico,
    );
  }
}
