// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/telemetria.dart';
import '../../services/http/sync_service.dart';

/// Etapas do processo de migração obrigatória de formato de dados (`kDataVersion`).
enum EtapaMigracao {
  /// Verificando conexão e preparando ambiente local.
  verificando,

  /// Baixando o novo índice e metadados estruturais da CDN.
  sincronizando,

  /// Migração concluída com sucesso.
  concluido,

  /// Falha na migração (sem internet ou erro de rede).
  erro,
}

/// Modelo de apresentação (MVVM) da tela de migração obrigatória de banco/formato de dados.
///
/// Orquestra a execução de [SyncService.executarMigracao], o auto-retry reativo quando a
/// conectividade de rede é restabelecida e a observabilidade em [TelemetryService] e [AppLogger].
class MigracaoBancoViewModel extends ChangeNotifier {
  final SyncService _syncService;
  final VoidCallback aoConcluirMigracao;
  StreamSubscription<List<ConnectivityResult>>? _assinaturaConectividade;

  EtapaMigracao _etapa = EtapaMigracao.verificando;
  bool _descartado = false;

  /// Cria uma instância de [MigracaoBancoViewModel] e inicia imediatamente a migração.
  MigracaoBancoViewModel({
    required Object syncService,
    required this.aoConcluirMigracao,
    Stream<List<ConnectivityResult>>? connectivityStream,
  }) : _syncService = syncService as SyncService {
    TelemetryService.instance.logDatabaseMigrationScreenOpened();
    final stream = connectivityStream ?? Connectivity().onConnectivityChanged;
    _assinaturaConectividade = stream.listen((resultados) {
      if (!resultados.contains(ConnectivityResult.none) &&
          _etapa == EtapaMigracao.erro) {
        unawaited(iniciarMigracao());
      }
    });
    unawaited(iniciarMigracao());
  }

  /// Etapa atual do fluxo de migração.
  EtapaMigracao get etapa => _etapa;

  /// Indica se a verificação ou o download está em andamento.
  bool get carregando =>
      _etapa == EtapaMigracao.verificando ||
      _etapa == EtapaMigracao.sincronizando;

  /// Indica se a última tentativa terminou em erro.
  bool get temErro => _etapa == EtapaMigracao.erro;

  /// Inicia ou repete a sincronização forçada do novo catálogo de croquis.
  Future<void> iniciarMigracao() async {
    if (_descartado) return;
    if (_etapa == EtapaMigracao.erro) {
      TelemetryService.instance.logDatabaseMigrationTryAgain();
    }
    _atualizarEtapa(EtapaMigracao.sincronizando);

    try {
      final sucesso = await _syncService.executarMigracao();
      if (_descartado) return;
      if (sucesso) {
        _atualizarEtapa(EtapaMigracao.concluido);
        aoConcluirMigracao();
      } else {
        _atualizarEtapa(EtapaMigracao.erro);
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro inesperado na tela de migração de banco',
        error: e,
        stackTrace: stackTrace,
      );
      _atualizarEtapa(EtapaMigracao.erro);
    }
  }

  void _atualizarEtapa(EtapaMigracao nova) {
    if (_descartado) return;
    _etapa = nova;
    notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    _assinaturaConectividade?.cancel();
    super.dispose();
  }
}
