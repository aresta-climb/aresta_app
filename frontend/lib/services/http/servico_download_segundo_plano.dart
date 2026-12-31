// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../aresta_api/proto/generated/indice.pb.dart';
import '../firebase/app_logger.dart';
import '../notificacoes/gerenciador_notificacao_download.dart';
import 'sync_service.dart';

/// Serviço responsável por orquestrar downloads de croquis completos para o armazenamento local,
/// permitindo execução resiliente em segundo plano e notificação contínua de progresso na bandeja do SO.
class ServicoDownloadSegundoPlano {
  final SyncService syncService;
  final GerenciadorNotificacaoDownload gerenciadorNotificacao;

  ServicoDownloadSegundoPlano({
    required this.syncService,
    GerenciadorNotificacaoDownload? gerenciadorNotificacao,
  }) : gerenciadorNotificacao =
            gerenciadorNotificacao ?? GerenciadorNotificacaoDownload.instancia;

  /// Executa o download de um croqui específico utilizando o [SyncService] e atualizando as notificações nativas.
  ///
  /// Chamadas concorrentes para o mesmo `resumo.id` são coalescidas atomicamente pelo [SyncService],
  /// mantendo o indicador em `downloadingCrags` desde antes do diálogo de permissões até o `rename` final.
  Future<bool> executarDownload(ResumoCroqui resumo) async {
    final picoId = resumo.id;
    final nomePico = resumo.nome.isNotEmpty ? resumo.nome : picoId;

    void atualizarNotificacaoProgresso() {
      final progresso = syncService.downloadingCrags.value[picoId];
      if (progresso != null) {
        gerenciadorNotificacao.atualizarProgresso(picoId, nomePico, progresso);
      }
    }

    AppLogger.instance.logInfo(
      '[ServicoDownloadSegundoPlano] Iniciando download do croqui $picoId ($nomePico)...',
    );
    syncService.downloadingCrags.addListener(atualizarNotificacaoProgresso);

    try {
      final sucesso = await syncService.downloadCrag(
        resumo,
        antesDeIniciar: () async {
          await gerenciadorNotificacao.solicitarPermissoes();
        },
      );

      if (sucesso) {
        await gerenciadorNotificacao.notificarConclusao(picoId, nomePico);
      } else {
        AppLogger.instance.logAviso(
          '[ServicoDownloadSegundoPlano] Falha no download do croqui $picoId ($nomePico) em segundo plano.',
          origem: 'download_segundo_plano',
          acao: 'falha_download_croqui',
        );
        await gerenciadorNotificacao.notificarFalha(picoId, nomePico);
      }

      AppLogger.instance.logInfo(
        '[ServicoDownloadSegundoPlano] Download de $picoId finalizado com status: $sucesso',
      );
      return sucesso;
    } finally {
      syncService.downloadingCrags.removeListener(atualizarNotificacaoProgresso);
    }
  }
}
