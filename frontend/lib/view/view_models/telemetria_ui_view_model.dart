// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:url_launcher/url_launcher.dart';
import '../../services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/performance_telemetria.dart';
import '../../services/firebase/remote_config.dart';
import '../../services/firebase/telemetria.dart';
import '../../services/repositorio_dataset.dart';

/// Controlador de apresentação puro (sem `material.dart` nem `BuildContext`) responsável por
/// centralizar eventos analíticos de interação visual, abertura segura de links externos e
/// rastreamento pós-frame de transições internas entre componentes Dumb UI.
///
/// Mantém `lib/widgets/` e `lib/view/function_library/` livres de importações diretas de
/// `TelemetryService`, `AppLogger`, `RemoteConfigService`, `ServicoPerformance` e `DatasetRepository`.
abstract final class TelemetriaUiViewModel {
  static const List<String> _nomesAbasPrincipais = <String>[
    'inicio',
    'explorar',
    'perfil',
  ];

  /// Registra o toque no botão de salvar offline exibido no banner de navegação online.
  static void registrarSalvarOfflineBanner(String? cragId) {
    if (cragId != null && cragId.isNotEmpty) {
      TelemetryService.instance.logSalvarOfflineBanner(cragId);
    }
  }

  /// Registra a abertura direta de um setor a partir da pílula de localização de uma escalada.
  static void registrarAberturaSetorLocalizacao({
    required String cragId,
    required String nomeSetor,
    required String nomeVia,
  }) {
    TelemetryService.instance.logAcaoEscalada(
      cragId,
      nomeSetor,
      nomeVia,
      'abrir_setor',
      'linha_localizacao_setor',
    );
  }

  /// Registra interações com o modal Guardião de Saída de croquis explorados online.
  static void registrarAcaoGuardiaoSaida(String idCroqui, String acao) {
    TelemetryService.instance.logAcaoGuardiaoSaida(idCroqui, acao);
  }

  /// Registra interações de filtragem e abertura do painel unificado do índice de escaladas.
  static void registrarAcaoPainelFiltros({
    required String? cragId,
    required String acao,
    required String abaEfetiva,
    String? detalhe,
  }) {
    if (cragId != null && cragId.isNotEmpty) {
      TelemetryService.instance.logAcaoIndiceEscaladas(
        cragId,
        acao,
        modalidade: abaEfetiva,
        detalhe: detalhe,
      );
    }
  }

  /// Registra alterações de critério/direção de ordenação no painel de exploração.
  static void registrarOrdenacaoPainelFiltros({
    required String? cragId,
    required String abaEfetiva,
    required String detalhe,
  }) {
    registrarAcaoPainelFiltros(
      cragId: cragId,
      acao: 'alterar_ordenacao',
      abaEfetiva: abaEfetiva,
      detalhe: detalhe,
    );
    TelemetryService.instance.logAlterarOrdenacao(
      abaEfetiva.toLowerCase(),
      detalhe,
    );
  }

  /// Registra o acionamento de captura de feedback pelo usuário.
  static void registrarAberturaFeedback({
    required String origem,
    required bool temCroqui,
    String? idCroqui,
  }) {
    TelemetryService.instance.logAcaoFeedback(
      'abrir_feedback',
      origem: origem,
      temCroqui: temCroqui,
      idCroqui: idCroqui,
    );
  }

  /// Registra a troca de aba na barra de navegação inferior principal pelo índice selecionado.
  static void registrarNavegacaoAbaPorIndice(int indice) {
    final aba = (indice >= 0 && indice < _nomesAbasPrincipais.length)
        ? _nomesAbasPrincipais[indice]
        : 'desconhecida';
    TelemetryService.instance.logNavegarAba(aba);
  }

  /// Registra um evento analítico de navegação/ação na página de Comunidade.
  static void registrarEventoComunidade(String evento, {required String acao}) {
    TelemetryService.instance.logEvento(
      evento,
      parametros: {
        'acao': acao,
        'origem': 'comunidade',
      },
    );
  }

  /// Registra interações com o modal explicativo de Beta Aberto.
  static void registrarAcaoBetaAberto(
    String acao, {
    String? origem,
    String? canal,
  }) {
    TelemetryService.instance.logAcaoBetaAberto(
      acao,
      origem: origem,
      canal: canal,
    );
  }

  /// Abre o link oficial da comunidade WhatsApp configurado em [RemoteConfigService] a partir do modal Beta Aberto.
  static Future<void> abrirWhatsappBetaAberto() async {
    final url = RemoteConfigService.instance.whatsappCommunityUrl;
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro ao abrir link da comunidade WhatsApp ($url)',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Abre o perfil oficial do Instagram do Aresta Climb a partir do modal Beta Aberto.
  static Future<void> abrirInstagramBetaAberto() async {
    const url = 'https://www.instagram.com/arestaclimb/';
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro ao abrir link do Instagram ($url)',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Abre a loja oficial de avaliação a partir do modal Beta Aberto (`origem: 'modal_beta'`),
  /// silenciando convites automáticos pela janela configurada (`PMA-0056`).
  static Future<bool> abrirAvaliacaoLojaModalBeta({
    OrquestradorAvaliacaoLoja? orquestrador,
  }) => (orquestrador ?? OrquestradorAvaliacaoLoja.instancia)
      .abrirLojaManualmente(origem: OrigemAvaliacaoManual.modalBeta);

  /// Conclui a medição pós-frame de navegação interna para um setor ou grupo do croqui [cragId].
  static void registrarNavegacaoInternaCroqui({
    required String cragId,
    required String destino,
    required Stopwatch cronometro,
    String? nomeSetor,
    String? nomeGrupo,
  }) {
    final modoAcesso =
        (DatasetRepository.instance?.isPicoDownloaded(cragId) ?? false)
            ? 'offline'
            : 'online';
    ServicoPerformance.instancia.concluirMedicaoPosFrame(
      cronometro,
      (duracaoMs) =>
          ServicoPerformance.instancia.registrarNavegacaoInternaCroqui(
            idCroqui: cragId,
            destino: destino,
            modoAcesso: modoAcesso,
            duracaoMs: duracaoMs,
            nomeSetor: nomeSetor,
            nomeGrupo: nomeGrupo,
          ),
    );
  }

  /// Abre uma URL externa validada apenas para esquemas `http`/`https` a partir de Markdown offline,
  /// registrando bloqueios de esquema em [AppLogger.logAviso] e falhas inesperadas em [AppLogger.logError].
  static Future<bool> abrirLinkMarkdownAuditado(String href) async {
    final uri = Uri.tryParse(href.trim());
    final esquema = uri?.scheme.toLowerCase();
    if (uri == null ||
        !uri.hasAuthority ||
        (esquema != 'https' && esquema != 'http')) {
      AppLogger.instance.logAviso(
        '[OfflineMarkdown] Esquema de link externo bloqueado: $href',
        origem: 'link_externo',
        acao: 'esquema_url_bloqueado',
      );
      return false;
    }
    TelemetryService.instance.logLinkExterno(href, 'markdown_offline');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return true;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'abrir_link_markdown',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Abre um link externo da tela Sobre o Time registrando telemetria e reportando recusas ou exceções.
  static Future<bool> abrirLinkSobreTimeAuditado(
    String url,
    String servicoOuRede,
  ) async {
    TelemetryService.instance.logLinkExterno(
      url,
      'sobre_time',
      detalhe: url,
    );
    try {
      final abriu = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!abriu) {
        AppLogger.instance.logError(
          'Falha ao abrir link do $servicoOuRede em sobre_time_functions ($url)',
          stackTrace: StackTrace.current,
        );
        return false;
      }
      return true;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro ao abrir link do $servicoOuRede em sobre_time_functions ($url)',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Abre uma URL externa com [LaunchMode.platformDefault], registrando telemetria `link_externo`,
  /// rebaixando recusas do SO para [AppLogger.logAviso] e reportando exceções em [AppLogger.logError].
  static Future<bool> abrirLinkExternoAuditado(
    String url,
    String nomeServico, {
    required String origem,
  }) async {
    TelemetryService.instance.logLinkExterno(
      url,
      origem,
      detalhe: url,
    );
    try {
      final abriu = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.platformDefault,
      );
      if (!abriu) {
        AppLogger.instance.logAviso(
          'Falha ao abrir link do $nomeServico ($url): recusado pelo sistema operacional.',
          origem: 'link_externo',
          acao: 'abertura_recusada_so',
        );
        return false;
      }
      return true;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro ao abrir link do $nomeServico ($url)',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Abre uma URL externa com fallback para [LaunchMode.externalApplication] e reporta exceções ao [AppLogger].
  static Future<bool> abrirUrlComFallbackExterno(
    String url, {
    String contextoErro = 'Falha ao abrir link externo',
    bool tentarModoPadraoPrimeiro = true,
  }) async {
    final uri = Uri.parse(url);
    try {
      if (tentarModoPadraoPrimeiro) {
        final abriu = await launchUrl(uri, mode: LaunchMode.platformDefault);
        if (!abriu) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      } else {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return true;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '$contextoErro ($url)',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
