// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../idioma/tradutor_app.dart';
import '../../data/modelos/modelos_clima_pico.dart';
import '../../services/clima/servico_clima_altimetria.dart';
import '../../services/http/servico_download_segundo_plano.dart';
import '../../services/http/sync_service.dart';
import '../../services/preferencias/controlador_exploracao_clima_beta.dart';
import '../../services/repositorio_dataset.dart';
import '../../utils/paginas_croqui.dart' as paginas_croqui;
import '../function_library/pico_functions.dart';

/// Modelo de apresentação e gerenciador de estado para a tela [PicoDetailsPage] (MVVM).
///
/// Encapsula a formatação estatística do pico (setores, modalidades, contagem de vias),
/// o ciclo de vida do polling de atualizações online (ETag), a interceptação de saída
/// para picos não salvos offline e operações de download/exclusão.
class PicoViewModel extends ChangeNotifier {
  /// Dados do pico obtidos a partir do croqui.
  final Pico pico;

  /// Objeto completo do croqui.
  final Croqui croqui;

  /// Identificador único do pico/crag.
  final String cragId;

  /// Repositório de dados com dataset ativo e gerenciamento de armazenamento.
  final DatasetRepository datasetRepo;

  final ServicoCroquiOnline _servicoCroquiOnline;
  final ServicoClimaAltimetria _servicoClima;
  final ControladorExploracaoClimaBeta _preferenciaBeta;
  bool _isInitiallyDownloaded;
  bool _disposed = false;

  PicoViewModel({
    required this.pico,
    required this.croqui,
    required this.cragId,
    required this.datasetRepo,
    ServicoCroquiOnline? servicoCroquiOnline,
    ServicoClimaAltimetria? servicoClima,
    ControladorExploracaoClimaBeta? preferenciaBeta,
  })  : _servicoCroquiOnline = servicoCroquiOnline ??
            ServicoCroquiOnline(
              sessaoOnline: datasetRepo.gerenciadorSessaoOnline,
              verificarPicoBaixado: (id) => datasetRepo.isPicoDownloaded(id),
            ),
        _servicoClima = servicoClima ?? ServicoClimaAltimetria.instancia,
        _preferenciaBeta =
            preferenciaBeta ?? ControladorExploracaoClimaBeta.instancia,
        _isInitiallyDownloaded = datasetRepo.isPicoDownloaded(cragId) {
    datasetRepo.activeDataset.addListener(_verificarStatusDownload);
    _servicoClima.addListener(notifyListeners);
    _preferenciaBeta.notificadorAtivo.addListener(_aoAlterarPreferenciaBeta);
    ControladorIdiomaApp.instancia.notificadorIdioma
        .addListener(notifyListeners);
    iniciarPollingOnlineSeNecessario();
    if (_preferenciaBeta.ativo) {
      unawaited(_inicializarClimaPico());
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
      unawaited(_inicializarClimaPico());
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

  @override
  void dispose() {
    _disposed = true;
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

  /// Indica se a tarja de condição hídrica deve ser exibida na `PicoDetailsPage`.
  bool get exibirStatusUmidade =>
      _preferenciaBeta.ativo &&
      (umidadePico.nivel.estaUmido || _servicoClima.temSnapshotClima);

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
      return tr(ChaveTexto.picoBuscarBoulderTooltip);
    }
    return tr(ChaveTexto.picoBuscarViaTooltip);
  }

  /// Data e hora formatada da última sincronização ou atualização do croqui.
  String get textoUltimaAtualizacao {
    final data = datasetRepo.obterDataAtualizacaoCroqui(cragId);
    return formatarTextoUltimaAtualizacao(data);
  }

  /// Subtítulo consolidado com estado, total de setores e distribuição de modalidades.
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
          '$totalEsportivas ${tr(ChaveTexto.modEsportivasMinusculo)}',
        );
      }
      if (totalBoulders > 0) {
        modalidades.add(
          '$totalBoulders ${tr(ChaveTexto.modBouldersMinusculo)}',
        );
      }
      if (totalMoveis > 0) {
        modalidades.add('$totalMoveis ${tr(ChaveTexto.modMoveisMinusculo)}');
      }
      if (totalMultiplasEnfiadas > 0) {
        modalidades.add(
          '$totalMultiplasEnfiadas ${tr(ChaveTexto.modMultiplasEnfiadasMinusculo)}',
        );
      }
      if (totalHighlines > 0) {
        modalidades.add(
          '$totalHighlines ${tr(ChaveTexto.modHighlinesMinusculo)}',
        );
      }

      statsText = ' • $totalVias ${tr(ChaveTexto.modEscaladasMinusculo)}';
      if (modalidades.isNotEmpty) {
        statsText += ' (${modalidades.join(', ')})';
      }
    }

    return '${pico.estado.toUpperCase()} • $setoresCount ${tr(ChaveTexto.modSetoresCaixaAlta)}$statsText';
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
}
