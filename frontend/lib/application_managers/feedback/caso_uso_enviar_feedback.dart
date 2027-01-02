// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Este arquivo é o Gerente/Coordenador acionado por ações do Usuário (UseCase).
/// Quando o usuário clica em 'Enviar', esta classe oculta a folha, consulta apenas o
/// indicador local em `SharedPreferences` (zero RPC), empacota o feedback na fila
/// persistente, exibe confirmação imediata e dispara o envio assíncrono em primeiro
/// plano (mantendo o WorkManager como contingência).
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:feedback/feedback.dart';
import '../../data/modelos/tipo_feedback.dart';
import '../../i18n/generated/strings.g.dart';
import '../../main.dart';
import '../../services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/telemetria.dart';
import '../../services/firebase/validador_app.dart';
import '../../services/feedback/feedback_metadata_collector.dart';
import '../../services/feedback/feedback_queue_service.dart';
import '../../theme/cores_app.dart';
import '../../widgets/feedback/construtor_feedback_usuario.dart';
import 'orquestrador_feedback.dart';

/// Caso de uso responsável pela submissão do feedback do usuário a partir da folha [BetterFeedback].
class SubmitFeedbackUseCase {
  static final ValueNotifier<bool> isFeedbackOpen = ValueNotifier<bool>(false);

  /// Indica se o fechamento mais recente da folha de feedback ocorreu por submissão concluída.
  static bool ultimoEnvioConcluido = false;

  final FeedbackMetadataCollector _metadataCollector;
  final FeedbackQueueService _queueService;
  final TelemetryService _telemetryService;
  final AppCheckService _appCheckService;
  final OrquestradorAvaliacaoLoja? _orquestradorAvaliacao;
  final bool _emModoRelease;
  final Future<bool> Function()? _processarFilaImediatamente;

  SubmitFeedbackUseCase({
    FeedbackMetadataCollector? metadataCollector,
    FeedbackQueueService? queueService,
    TelemetryService? telemetryService,
    AppCheckService? appCheckService,
    OrquestradorAvaliacaoLoja? orquestradorAvaliacao,
    bool? emModoReleaseOverride,
    Future<bool> Function()? processarFilaImediatamente,
  }) : _metadataCollector = metadataCollector ?? FeedbackMetadataCollector(),
       _queueService = queueService ?? FeedbackQueueService(),
       _telemetryService = telemetryService ?? TelemetryService.instance,
       _appCheckService = appCheckService ?? AppCheckService.instance,
       _orquestradorAvaliacao = orquestradorAvaliacao,
       _emModoRelease = emModoReleaseOverride ?? kModoReleaseOficial,
       _processarFilaImediatamente = processarFilaImediatamente;

  /// Executa o fluxo local e instantâneo de recebimento do feedback (zero RPC antes do SnackBar):
  /// 1. Oculta imediatamente a folha do [BetterFeedback].
  /// 2. Coleta metadados locais (com auditoria criptográfica em `Isolate.run`).
  /// 3. Em release oficial, consulta **apenas o bit local** (`SharedPreferences`) gravado pela
  ///    última execução do App Check: se estiver marcado como falho, exibe imediatamente o
  ///    `SnackBar` vermelho orientando os canais da comunidade e dispara re-verificação em
  ///    segundo plano (`unawaited`) para destravar automaticamente caso o ambiente seja corrigido.
  /// 4. Caso contrário, persiste o pacote na fila local em disco, agenda contingência no
  ///    `WorkManager`, exibe imediatamente o `SnackBar` `"Feedback recebido!"` e dispara o
  ///    despacho imediato em segundo plano (`foreground_imediato`) sem bloquear a UI.
  ///
  /// Caso o [context] de origem tenha sido desmontado (por exemplo, quando o feedback foi
  /// aberto a partir de um modal que se fechou), utiliza [appNavigatorKey.currentContext]
  /// como referência segura para fechar a folha e exibir o [SnackBar].
  Future<void> execute(BuildContext context, UserFeedback feedback) async {
    final ignorarContextoCroqui =
        GerenciadorFeedbackSheet.modoNeutroForcado.value;
    GerenciadorFeedbackSheet.modoNeutroForcado.value = false;

    final contextoAtivo = context.mounted
        ? context
        : appNavigatorKey.currentContext;

    isFeedbackOpen.value = false;
    ultimoEnvioConcluido = true;
    if (contextoAtivo != null && contextoAtivo.mounted) {
      BetterFeedback.of(contextoAtivo).hide();
    }

    final rawMetadata = await _metadataCollector.collect(
      context: contextoAtivo,
      ignorarContextoCroqui: ignorarContextoCroqui,
    );
    await (_orquestradorAvaliacao ?? OrquestradorAvaliacaoLoja.instancia)
        .registrarAtrito();
    final tipoSelecionado = TipoFeedback.fromString(
      feedback.extra?['tipo_feedback'] as String?,
    );
    final metadata = rawMetadata.copyWith(tipoFeedback: tipoSelecionado);
    final temCroqui =
        metadata.croquiId != null && metadata.croquiId!.isNotEmpty;
    final qtdCaracteres = feedback.text.trim().length;

    if (_emModoRelease &&
        await _appCheckService.consultarUltimaExecucaoFalhou()) {
      if (contextoAtivo != null && contextoAtivo.mounted) {
        ScaffoldMessenger.of(contextoAtivo).showSnackBar(
          SnackBar(
            content: Text(t.feedback.indisponivelSemAtestacao),
            backgroundColor: AppColors.light.rustIron,
          ),
        );
      }
      await _telemetryService.logAcaoFeedback(
        'bloqueado_atestacao',
        tipoFeedback: tipoSelecionado.valor,
        idCroqui: metadata.croquiId,
        temCroqui: temCroqui,
        qtdCaracteres: qtdCaracteres,
      );
      // Re-verifica silenciosamente em segundo plano sem travar a UI:
      // se a atestação voltar a funcionar, o bit local retorna para `false`.
      unawaited(_appCheckService.obterResultadoToken());
      return;
    }

    await _queueService.enqueueFeedback(
      description: feedback.text,
      screenshot: feedback.screenshot,
      metadata: metadata,
    );

    if (contextoAtivo != null && contextoAtivo.mounted) {
      ScaffoldMessenger.of(contextoAtivo).showSnackBar(
        SnackBar(
          content: Text(t.feedback.recebidoObrigado),
          backgroundColor: AppColors.light.beastHide,
        ),
      );
    }

    await _telemetryService.logAcaoFeedback(
      'enviar_feedback',
      tipoFeedback: tipoSelecionado.valor,
      idCroqui: metadata.croquiId,
      temCroqui: temCroqui,
      qtdCaracteres: qtdCaracteres,
    );

    // Dispara tentativa imediata sem bloquear a UI; o App Check e a rede rodam
    // apenas nesta etapa (com WorkManager como rede de segurança se o app fechar).
    final disparador =
        _processarFilaImediatamente ??
        () => FeedbackOrchestrator.processarFilaSemPropagarErro(
          dispatcher: 'foreground_imediato',
          getSupportDirectoryOverride:
              _queueService.getSupportDirectoryOverride,
          workmanager: _queueService.workmanager,
        );
    unawaited(disparador());
  }
}
