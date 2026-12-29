// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/pages/tela_migracao_banco.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import '../fakes/app_logger_fake.dart';
import '../fakes/cliente_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/shared_preferences_platform_fake.dart';
import '../fakes/telemetria_service_fake.dart';

void main() {
  group('DatabaseMigrationScreen - Tela de Migração', () {
    late SyncService syncService;
    late Future<void> Function() limparSync;
    late StreamController<List<ConnectivityResult>> connectivityController;
    late SharedPreferencesPlatformFake prefsFake;
    late int chamadasIndice;
    late bool falharServidor;

    setUp(() async {
      AppLogger.instance = AppLoggerFake();
      TelemetryService.instance = TelemetriaServiceFake();
      SharedPreferences.setMockInitialValues({});
      prefsFake = SharedPreferencesPlatformFake();
      SharedPreferencesStorePlatform.instance = prefsFake;
      chamadasIndice = 0;
      falharServidor = false;

      final clienteHttp = ClienteHttpFake.comRequisicao((req) async {
        if (req.url.path.endsWith('indice.binarypb')) {
          chamadasIndice++;
          if (falharServidor) {
            return http.Response('Erro interno', 500);
          }
          return http.Response.bytes(Indice(croquis: const []).writeToBuffer(), 200);
        }
        return http.Response('Não encontrado', 404);
      });

      final bundle = await criarSyncEDatasetReaisTeste(
        prefixoDir: 'tela_migracao_test_',
        clienteHttp: clienteHttp,
      );
      syncService = bundle.syncService;
      limparSync = bundle.limpar;
      connectivityController =
          StreamController<List<ConnectivityResult>>.broadcast();
    });

    tearDown(() async {
      await connectivityController.close();
      await limparSync();
      AppLogger.resetForTesting();
      TelemetryService.resetForTesting();
    });

    Future<void> aguardarCondicao(
      WidgetTester tester,
      bool Function() condicao,
    ) async {
      await tester.runAsync(() async {
        for (var i = 0; i < 60 && !condicao(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
    }

    testWidgets(
      'Deve exibir fases de progresso e mensagem contextual de diagnóstico',
      (WidgetTester tester) async {
        var concluiu = false;

        await tester.runAsync(() async {
          await tester.pumpWidget(
            MaterialApp(
              home: DatabaseMigrationScreen(
                syncService: syncService,
                connectivityStream: connectivityController.stream,
                onMigrationComplete: () => concluiu = true,
              ),
            ),
          );
          for (var i = 0; i < 60 && !concluiu; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await tester.pump();
        await tester.pump(const Duration(seconds: 5));

        expect(
          find.textContaining(
            'Esta nova versão do aplicativo inclui atualizações',
          ),
          findsOneWidget,
        );
        expect(concluiu, isTrue);
        expect(chamadasIndice, 1);
      },
    );

    testWidgets(
      'Deve exibir mensagem de erro e permitir retentativa manual com botão',
      (WidgetTester tester) async {
        falharServidor = true;
        var concluiu = false;

        await tester.runAsync(() async {
          await tester.pumpWidget(
            MaterialApp(
              home: DatabaseMigrationScreen(
                syncService: syncService,
                connectivityStream: connectivityController.stream,
                onMigrationComplete: () => concluiu = true,
              ),
            ),
          );
          for (var i = 0; i < 60 && chamadasIndice == 0; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          await Future<void>.delayed(const Duration(milliseconds: 30));
        });
        await tester.pump();

        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        expect(find.text('Tentar Novamente'), findsOneWidget);
        final tentativasIniciais = chamadasIndice;
        expect(tentativasIniciais, greaterThanOrEqualTo(1));

        falharServidor = false;
        await tester.runAsync(() async {
          await tester.tap(find.text('Tentar Novamente'));
          for (var i = 0; i < 60 && !concluiu; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await tester.pump();
        await tester.pump(const Duration(seconds: 5));

        expect(concluiu, isTrue);
        expect(chamadasIndice, greaterThan(tentativasIniciais));
      },
    );

    testWidgets(
      'Deve capturar exceções inesperadas na persistência da migração e entrar em estado de erro',
      (WidgetTester tester) async {
        prefsFake.erroAoGravar = StateError('Falha inesperada ao gravar versão');

        await tester.runAsync(() async {
          await tester.pumpWidget(
            MaterialApp(
              home: DatabaseMigrationScreen(
                syncService: syncService,
                connectivityStream: connectivityController.stream,
                onMigrationComplete: () {},
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        await tester.pump(const Duration(seconds: 5));

        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        expect(find.text('Tentar Novamente'), findsOneWidget);
      },
    );

    testWidgets(
      'Deve executar auto-retry reativo quando a conexão for restabelecida pelo Connectivity stream',
      (WidgetTester tester) async {
        falharServidor = true;
        var concluiu = false;

        await tester.runAsync(() async {
          await tester.pumpWidget(
            MaterialApp(
              home: DatabaseMigrationScreen(
                syncService: syncService,
                connectivityStream: connectivityController.stream,
                onMigrationComplete: () => concluiu = true,
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        final tentativasAntes = chamadasIndice;
        expect(find.text('Tentar Novamente'), findsOneWidget);

        falharServidor = false;
        await tester.runAsync(() async {
          connectivityController.add([ConnectivityResult.wifi]);
          for (var i = 0; i < 60 && !concluiu; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await aguardarCondicao(tester, () => concluiu);

        expect(concluiu, isTrue);
        expect(chamadasIndice, greaterThan(tentativasAntes));
      },
    );
  });
}
