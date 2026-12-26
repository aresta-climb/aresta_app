// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/sincronizador_catalogo_sqlite.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';

class _PathTemp extends PathProviderPlatform with MockPlatformInterfaceMixin {
  final String path;
  _PathTemp(this.path);
  @override
  Future<String?> getApplicationDocumentsPath() async => path;
  @override
  Future<String?> getTemporaryPath() async => path;
}

void main() {
  test(
    'SincronizadorCatalogoSqlite detecta necessidade de migração, rebaixa croquis salvos e trata falhas de sync ou exceções',
    () async {
      final logger = AppLoggerFake();
      AppLogger.instance = logger;
      addTearDown(AppLogger.resetForTesting);

      final dir = await Directory.systemTemp.createTemp('sinc_cat_test_');
      PathProviderPlatform.instance = _PathTemp(dir.path);
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      addTearDown(() async {
        await repo.repositorioCatalogo.fechar();
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      SharedPreferences.setMockInitialValues({'cached_data_version': 0});
      expect(
        await SincronizadorCatalogoSqlite.verificarNecessidadeMigracao(),
        equals(NetworkConstants.kDataVersion > 0),
      );

      final okFalhaSync = await SincronizadorCatalogoSqlite.executarMigracao(
        datasetRepository: repo,
        obterSyncStatus: () => SyncStatus.error,
        executarSyncIndexManual: () async => const <String>[],
        obterTarefaMidiasEmSegundoPlano: () => null,
        baixarCroqui: (_) async => true,
      );
      expect(okFalhaSync, isFalse);

      final okExcecao = await SincronizadorCatalogoSqlite.executarMigracao(
        datasetRepository: repo,
        obterSyncStatus: () => SyncStatus.updated,
        executarSyncIndexManual: () async => throw StateError('boom'),
        obterTarefaMidiasEmSegundoPlano: () => null,
        baixarCroqui: (_) async => true,
      );
      expect(okExcecao, isFalse);

      final resumo = ResumoCroqui(id: 'cipo', caminhoRelativo: 'cipo.binarypb');
      repo.indiceData.value = Indice(croquis: [resumo]);
      repo.activeDataset.value = ConjuntoDadosCroqui(
        metadadosDisponiveis: [resumo],
        croquisBaixados: const [],
        picosDisponiveis: const [],
        picosBaixados: [
          const ResumoPico(
            id: 'cipo',
            nome: 'Cipó',
            local: 'Santana - MG',
            isDownloaded: true,
          ),
        ],
      );

      final baixados = <String>[];
      final okSucesso = await SincronizadorCatalogoSqlite.executarMigracao(
        datasetRepository: repo,
        obterSyncStatus: () => SyncStatus.updated,
        executarSyncIndexManual: () async => const <String>[],
        obterTarefaMidiasEmSegundoPlano: () => Future.value(const <String>[]),
        baixarCroqui: (r) async {
          baixados.add(r.id);
          return true;
        },
      );
      expect(okSucesso, isTrue);
      expect(baixados, equals(['cipo']));
      expect(
        await SincronizadorCatalogoSqlite.verificarNecessidadeMigracao(),
        isFalse,
      );
    },
  );
}
