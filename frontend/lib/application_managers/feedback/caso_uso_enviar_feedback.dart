// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Este arquivo é o Gerente/Coordenador acionado por ações do Usuário (UseCase).
/// Quando o usuário clica em 'Enviar', esta classe orquestra a coleta de metadados,
/// avaliação de integridade em release, persistência na fila local, confirmação imediata
/// e disparo imediato em primeiro plano (mantendo o WorkManager como rede de segurança).
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:feedback/feedback.dart';
import '../../data/modelos/tipo_feedback.dart';
import '../../i18n/generated/strings.g.dart';
import '../../main.dart';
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
  final bool _emModoRelease;
  final Future<bool> Function()? _processarFilaImediatamente;

  SubmitFeedbackUseCase({
    FeedbackMetadataCollector? metadataCollector,
    FeedbackQueueService? queueService,
    TelemetryService? telemetryService,
    AppCheckService? appCheckService,
    bool? emModoReleaseOverride,
    Future<bool> Function()? processarFilaImediatamente,
  }) : _metadataCollector = metadataCollector ?? FeedbackMetadataCollector(),
       _queueService = queueService ?? FeedbackQueueService(),
       _telemetryService = telemetryService ?? TelemetryService.instance,
       _appCheckService = appCheckService ?? AppCheckService.instance,
       _emModoRelease = emModoReleaseOverride ?? kModoReleaseOficial,
       _processarFilaImediatamente = processarFilaImediatamente;

  /// Executa o fluxo completo de envio de feedback: oculta a interface do [BetterFeedback],
  /// coleta metadados de diagnóstico, valida a elegibilidade de atestação em release
  /// (bloqueando apenas quando a allowlist confirma `naoAtestado` e preservando o
  /// enfileiramento tanto offline quanto em `erroInesperado`), persiste na fila local,
  /// exibe confirmação e dispara o envio imediato em primeiro plano sem bloquear a UI.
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
    final tipoSelecionado = TipoFeedback.fromString(
      feedback.extra?['tipo_feedback'] as String?,
    );
    final metadata = rawMetadata.copyWith(tipoFeedback: tipoSelecionado);
    final temCroqui =
        metadata.croquiId != null && metadata.croquiId!.isNotEmpty;
    final qtdCaracteres = feedback.text.trim().length;

    if (_emModoRelease) {
      final resultadoToken = await _appCheckService.obterResultadoToken();
      if (resultadoToken.status == StatusTokenAppCheck.naoAtestado) {
        await _telemetryService.logAcaoFeedback(
          'bloqueado_atestacao',
          tipoFeedback: tipoSelecionado.valor,
          idCroqui: metadata.croquiId,
          temCroqui: temCroqui,
          qtdCaracteres: qtdCaracteres,
        );
        if (contextoAtivo != null && contextoAtivo.mounted) {
          ScaffoldMessenger.of(contextoAtivo).showSnackBar(
            SnackBar(
              content: Text(t.feedback.indisponivelSemAtestacao),
              backgroundColor: AppColors.light.rustIron,
            ),
          );
        }
        return;
      }
    }

    await _telemetryService.logAcaoFeedback(
      'enviar_feedback',
      tipoFeedback: tipoSelecionado.valor,
      idCroqui: metadata.croquiId,
      temCroqui: temCroqui,
      qtdCaracteres: qtdCaracteres,
    );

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

    // Dispara tentativa imediata em primeiro plano sem travar a UI; se concluir
    // esvaziando a fila, o orquestrador cancela a tarefa redundante no WorkManager.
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
