// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';

import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../i18n/generated/strings.g.dart';
import '../../services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import '../../services/dataset/modelos/metadados_indice.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/performance_telemetria.dart';
import '../../services/firebase/registro_primeira_visita.dart';
import '../../services/http/sync_dinamico_service.dart';
import '../../services/http/sync_service.dart';
import '../../services/repositorio_dataset.dart';
import 'card_croqui_view_model.dart';
import 'pico_proximo_view_model.dart';

/// Classificação tipada do desfecho de uma sincronização manual iniciada pelo usuário.
enum TipoResultadoSincronizacaoManual {
  versaoDesatualizada,
  sessaoExperimentalEncerrada,
  offline,
  erro,
  concluidoComFalhas,
  catalogoAtualizado,
  catalogoJaAtualizado,
  nenhumCroquiPrecisavaAtualizar,
  croquisAtualizados,
  offlineServing,
  erroServing,
  sincronizadoComFalhasServing,
  catalogoAtualizadoServing,
  catalogoJaRecenteServing,
}

/// Resultado de domínio puro produzido ao executar uma sincronização manual do catálogo e croquis.
@immutable
class ResultadoSincronizacaoManual {
  /// Tipo semântico do resultado alcançado.
  final TipoResultadoSincronizacaoManual tipo;

  /// Nomes dos croquis que falharam na sincronização em segundo plano, quando aplicável.
  final List<String> falhas;

  /// Cria um [ResultadoSincronizacaoManual] imutável.
  const ResultadoSincronizacaoManual(
    this.tipo, {
    this.falhas = const [],
  });

  /// Indica se a View deve limpar avisos transitórios sem exibir mensagem final (ex.: sessão prévia expirada).
  bool get silenciosoPosEncerramento =>
      tipo == TipoResultadoSincronizacaoManual.sessaoExperimentalEncerrada;

  /// Indica se a versão instalada do aplicativo está bloqueada para operações de rede.
  bool get ehVersaoDesatualizada =>
      tipo == TipoResultadoSincronizacaoManual.versaoDesatualizada;

  /// Indica se o desfecho representa falha de conectividade, erro de servidor ou falha parcial.
  bool get ehErro =>
      tipo == TipoResultadoSincronizacaoManual.offline ||
      tipo == TipoResultadoSincronizacaoManual.erro ||
      tipo == TipoResultadoSincronizacaoManual.concluidoComFalhas ||
      tipo == TipoResultadoSincronizacaoManual.offlineServing ||
      tipo == TipoResultadoSincronizacaoManual.erroServing ||
      tipo == TipoResultadoSincronizacaoManual.sincronizadoComFalhasServing;

  /// Indica se o resultado é informativo neutro (nenhuma atualização nova necessária).
  bool get ehNeutro =>
      tipo == TipoResultadoSincronizacaoManual.catalogoJaAtualizado ||
      tipo == TipoResultadoSincronizacaoManual.nenhumCroquiPrecisavaAtualizar ||
      tipo == TipoResultadoSincronizacaoManual.catalogoJaRecenteServing;

  /// Mensagem localizada correspondente ao desfecho para apresentação pela camada de View.
  String get mensagem => switch (tipo) {
        TipoResultadoSincronizacaoManual.versaoDesatualizada =>
          t.comum.versaoDesatualizadaToast,
        TipoResultadoSincronizacaoManual.sessaoExperimentalEncerrada => '',
        TipoResultadoSincronizacaoManual.offline => t.comum.semConexao,
        TipoResultadoSincronizacaoManual.erro =>
          t.comum.erroVerificarAtualizacoes,
        TipoResultadoSincronizacaoManual.concluidoComFalhas =>
          t.comum.concluidoComFalhas(falhas: falhas.join(', ')),
        TipoResultadoSincronizacaoManual.catalogoAtualizado =>
          t.comum.catalogoAtualizadoSucesso,
        TipoResultadoSincronizacaoManual.catalogoJaAtualizado =>
          t.comum.catalogoJaAtualizado,
        TipoResultadoSincronizacaoManual.nenhumCroquiPrecisavaAtualizar =>
          t.comum.nenhumCroquiPrecisavaAtualizar,
        TipoResultadoSincronizacaoManual.croquisAtualizados =>
          t.comum.croquisAtualizados,
        TipoResultadoSincronizacaoManual.offlineServing =>
          t.comum.semConexaoServing,
        TipoResultadoSincronizacaoManual.erroServing =>
          t.comum.erroSincronizarServing,
        TipoResultadoSincronizacaoManual.sincronizadoComFalhasServing =>
          t.comum.sincronizadoComFalhas(falhas: falhas.join(', ')),
        TipoResultadoSincronizacaoManual.catalogoAtualizadoServing =>
          t.comum.catalogoAtualizadoServing,
        TipoResultadoSincronizacaoManual.catalogoJaRecenteServing =>
          t.comum.catalogoJaRecenteServing,
      };
}

/// Estado tipado do carregamento de um croqui antes da transição de navegação na camada de View.
enum StatusAberturaCroqui {
  entradaVazia,
  sucesso,
  erroIntegridadeOffline,
  indisponivelOnline,
}

/// Resultado de domínio puro da resolução de um croqui para navegação até a tela de detalhes do Pico.
@immutable
class ResultadoAberturaCroqui {
  /// Situação final da resolução do croqui.
  final StatusAberturaCroqui status;

  /// Identificador canônico do croqui solicitado.
  final String cragId;

  /// Primeiro [Pico] contido no croqui resolvido, disponível quando [status] é [StatusAberturaCroqui.sucesso].
  final Pico? pico;

  /// Objeto [Croqui] completo resolvido, disponível quando [status] é [StatusAberturaCroqui.sucesso].
  final Croqui? croqui;

  /// Ação assíncrona opcional que a View deve aguardar após disparar `AppNav.toPico` para
  /// concluir a medição pós-frame de performance/telemetria e atualizar prioridades.
  final Future<void> Function()? concluirTelemetriaPosNavegacao;

  /// Cria um [ResultadoAberturaCroqui] imutável.
  const ResultadoAberturaCroqui({
    required this.status,
    required this.cragId,
    this.pico,
    this.croqui,
    this.concluirTelemetriaPosNavegacao,
  });

  /// Verdadeiro quando o croqui e seu pico principal estão prontos para navegação.
  bool get sucesso =>
      status == StatusAberturaCroqui.sucesso && pico != null && croqui != null;
}

/// Executa o fluxo de domínio da sincronização manual sem qualquer dependência de widgets ou [BuildContext].
Future<ResultadoSincronizacaoManual> executarSincronizacaoManualDominio(
  DatasetRepository datasetRepo,
  SyncService syncService, {
  SyncDinamicoService? syncDinamicoService,
  VoidCallback? aoIniciarVerificacao,
}) async {
  if (await syncService.isNetworkDisabled()) {
    return const ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.versaoDesatualizada,
    );
  }

  aoIniciarVerificacao?.call();

  final estavaEmModoExperimental =
      datasetRepo.editorDeCroqui.isExperimentalMode.value;
  final dataset = datasetRepo.activeDataset.value;
  final possuiBaixados = dataset != null && dataset.downloadedPicos.isNotEmpty;

  final dinamico = syncDinamicoService ?? syncService.syncDinamicoService;
  final futuroDinamico = dinamico?.sincronizar(forcar: true);

  await syncService.syncIndex(auto: false);
  final falhas = await syncService.tarefaMidiasEmSegundoPlano;
  if (futuroDinamico != null) {
    await futuroDinamico;
  }

  if (estavaEmModoExperimental &&
      !datasetRepo.editorDeCroqui.isExperimentalMode.value) {
    return const ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.sessaoExperimentalEncerrada,
    );
  }

  final status = syncService.syncStatus.value;
  if (status == SyncStatus.offline) {
    return const ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.offline,
    );
  }
  if (falhas.isNotEmpty) {
    return ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.concluidoComFalhas,
      falhas: falhas,
    );
  }
  if (status == SyncStatus.error) {
    return const ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.erro,
    );
  }
  if (!possuiBaixados) {
    return ResultadoSincronizacaoManual(
      status == SyncStatus.justUpdated
          ? TipoResultadoSincronizacaoManual.catalogoAtualizado
          : TipoResultadoSincronizacaoManual.catalogoJaAtualizado,
    );
  }
  if (status == SyncStatus.noNewUpdates || status == SyncStatus.updated) {
    return const ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.nenhumCroquiPrecisavaAtualizar,
    );
  }
  return const ResultadoSincronizacaoManual(
    TipoResultadoSincronizacaoManual.croquisAtualizados,
  );
}

/// Executa o fluxo de domínio da sincronização forçada com o serving ativo (`forceBypassCache: true`).
Future<ResultadoSincronizacaoManual> executarSincronizacaoServingDominio(
  DatasetRepository datasetRepo,
  SyncService syncService, {
  SyncDinamicoService? syncDinamicoService,
  VoidCallback? aoIniciarVerificacao,
}) async {
  if (await syncService.isNetworkDisabled()) {
    return const ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.versaoDesatualizada,
    );
  }

  aoIniciarVerificacao?.call();

  final estavaEmModoExperimental =
      datasetRepo.editorDeCroqui.isExperimentalMode.value;
  final dinamico = syncDinamicoService ?? syncService.syncDinamicoService;
  final futuroDinamico = dinamico?.sincronizar(forcar: true);

  await syncService.syncIndex(auto: false, forceBypassCache: true);
  final falhas = await syncService.tarefaMidiasEmSegundoPlano;
  if (futuroDinamico != null) {
    await futuroDinamico;
  }

  if (estavaEmModoExperimental &&
      !datasetRepo.editorDeCroqui.isExperimentalMode.value) {
    return const ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.sessaoExperimentalEncerrada,
    );
  }

  final status = syncService.syncStatus.value;
  if (status == SyncStatus.offline) {
    return const ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.offlineServing,
    );
  }
  if (falhas.isNotEmpty) {
    return ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.sincronizadoComFalhasServing,
      falhas: falhas,
    );
  }
  if (status == SyncStatus.error) {
    return const ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.erroServing,
    );
  }
  if (status == SyncStatus.justUpdated || status == SyncStatus.updated) {
    return const ResultadoSincronizacaoManual(
      TipoResultadoSincronizacaoManual.catalogoAtualizadoServing,
    );
  }
  return const ResultadoSincronizacaoManual(
    TipoResultadoSincronizacaoManual.catalogoJaRecenteServing,
  );
}

/// Adaptador tipado na fronteira ViewModel para disparar sincronização manual sem expor tipos de `services/` à camada Dumb UI.
Future<ResultadoSincronizacaoManual> executarSincronizacaoManualPorFonte(
  Object datasetRepo,
  Object syncService, {
  Object? syncDinamicoService,
  VoidCallback? aoIniciarVerificacao,
}) =>
    executarSincronizacaoManualDominio(
      datasetRepo as DatasetRepository,
      syncService as SyncService,
      syncDinamicoService: syncDinamicoService as SyncDinamicoService?,
      aoIniciarVerificacao: aoIniciarVerificacao,
    );

/// Adaptador tipado na fronteira ViewModel para disparar sincronização de serving sem expor tipos de `services/` à camada Dumb UI.
Future<ResultadoSincronizacaoManual> executarSincronizacaoServingPorFonte(
  Object datasetRepo,
  Object syncService, {
  Object? syncDinamicoService,
  VoidCallback? aoIniciarVerificacao,
}) =>
    executarSincronizacaoServingDominio(
      datasetRepo as DatasetRepository,
      syncService as SyncService,
      syncDinamicoService: syncDinamicoService as SyncDinamicoService?,
      aoIniciarVerificacao: aoIniciarVerificacao,
    );

/// Adaptador tipado na fronteira ViewModel para resolver abertura de croqui sem expor tipos de `services/` à camada Dumb UI.
Future<ResultadoAberturaCroqui> resolverAberturaCroquiPorFonte(
  Object datasetRepo,
  Object? alvo, {
  required String origem,
  Object? registroPrimeiraVisita,
  bool agendarResetHome = false,
}) =>
    resolverAberturaCroquiDominio(
      datasetRepo as DatasetRepository,
      alvo,
      origem: origem,
      registroPrimeiraVisita: registroPrimeiraVisita as RegistroPrimeiraVisita?,
      agendarResetHome: agendarResetHome,
    );

/// Extrai o identificador canônico de croqui a partir de modelos de apresentação ou mapas legados.
String extrairIdentificadorAlvoCroqui(Object? alvo) {
  if (alvo is CardCroquiViewModel) return alvo.id;
  if (alvo is PicoProximoViewModel) return alvo.id;
  if (alvo is MetadadosIndice) return alvo.id;
  if (alvo is ResumoPico) return alvo.id;
  if (alvo is Map) return alvo['id']?.toString() ?? '';
  if (alvo is String) return alvo;
  return '';
}

/// Resolve o croqui local ou remoto, registra sessão/mídias e prepara o fechamento de telemetria
/// pós-frame sem acoplamento com `BuildContext` ou `Navigator`.
Future<ResultadoAberturaCroqui> resolverAberturaCroquiDominio(
  DatasetRepository datasetRepo,
  Object? alvo, {
  required String origem,
  Croqui? croquiPrecarregado,
  RegistroPrimeiraVisita? registroPrimeiraVisita,
  OrquestradorAvaliacaoLoja? orquestradorAvaliacao,
  bool agendarResetHome = false,
  String? detalheModoAcessoForcado,
}) async {
  final id = extrairIdentificadorAlvoCroqui(alvo);
  if (id.isEmpty) {
    return const ResultadoAberturaCroqui(
      status: StatusAberturaCroqui.entradaVazia,
      cragId: '',
    );
  }

  final cronometro = Stopwatch()..start();
  final isBaixado = datasetRepo.isPicoDownloaded(id);
  final detalheAcesso =
      detalheModoAcessoForcado ?? (isBaixado ? 'offline' : 'online');

  final croqui = croquiPrecarregado ?? await datasetRepo.getCroqui(id);

  if (croqui != null && croqui.picos.isNotEmpty) {
    datasetRepo.gerenciadorArquivosLocais.consumirFalhaCarregamentoReportada(
      id,
    );
    datasetRepo.gerenciadorSessaoOnline.registrarCroquiOnline(id, croqui);
    datasetRepo.indexarMidiasDoCroqui(id, croqui);
    await (orquestradorAvaliacao ?? OrquestradorAvaliacaoLoja.instancia)
        .registrarDiaUsoCroqui();

    return ResultadoAberturaCroqui(
      status: StatusAberturaCroqui.sucesso,
      cragId: id,
      pico: croqui.picos.first,
      croqui: croqui,
      concluirTelemetriaPosNavegacao: () async {
        final registro =
            registroPrimeiraVisita ?? RegistroPrimeiraVisita.instancia;
        final primeiraVisita =
            await registro.registrarEVerificarPrimeiraVisita(id);
        final camadaResolucao =
            datasetRepo.obterUltimaOrigemResolucao(id) ?? detalheAcesso;
        await ServicoPerformance.instancia.concluirMedicaoPosFrame(
          cronometro,
          (duracaoMs) => ServicoPerformance.instancia.registrarAbrirCroqui(
            idCroqui: id,
            origem: origem,
            modoAcesso: camadaResolucao,
            primeiraVisita: primeiraVisita,
            duracaoMs: duracaoMs,
            detalhe: detalheAcesso,
          ),
        );
        if (agendarResetHome) {
          Future<void>.delayed(const Duration(milliseconds: 300), () {
            datasetRepo.updatePriorityAfterNavigation(id);
            datasetRepo.triggerHomeReset();
          });
        } else {
          await datasetRepo.updatePriorityAfterNavigation(id);
        }
      },
    );
  }

  if (isBaixado || detalheModoAcessoForcado == 'offline') {
    final erroDeserializacaoJaReportado = datasetRepo.gerenciadorArquivosLocais
        .consumirFalhaCarregamentoReportada(id);
    if (!erroDeserializacaoJaReportado) {
      AppLogger.instance.logError(
        'Falha de integridade ao abrir croqui salvo offline: $id (origem: $origem)',
        error: Exception(
          'Croqui nulo ou sem picos após consulta ao armazenamento local',
        ),
        stackTrace: StackTrace.current,
      );
    }
    await (orquestradorAvaliacao ?? OrquestradorAvaliacaoLoja.instancia)
        .registrarAtrito();
    return ResultadoAberturaCroqui(
      status: StatusAberturaCroqui.erroIntegridadeOffline,
      cragId: id,
    );
  }

  AppLogger.instance.logAviso(
    'Não foi possível abrir o croqui online $id (origem: $origem): sem conexão ou indisponível.',
    origem: 'abertura_croqui',
    acao: 'croqui_online_indisponivel',
  );
  return ResultadoAberturaCroqui(
    status: StatusAberturaCroqui.indisponivelOnline,
    cragId: id,
  );
}
