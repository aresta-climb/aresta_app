// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/firebase/registro_primeira_visita.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/meus_croquis_view_model.dart';
import 'package:frontend/view/view_models/orquestrador_sincronizacao_abertura_view_model.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/path_provider_platform_fake.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DatasetRepository repositorio;
  late SyncService servicoSync;
  late MeusCroquisViewModel viewModel;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RegistroPrimeiraVisita.resetForTesting();
    ServicoPerformance.resetarParaTestes();
    TelemetryService.resetForTesting();
    tempDir = Directory.systemTemp.createTempSync('aresta_meus_croquis_vm_test_');
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    final editor = EditorDeCroqui();
    repositorio = DatasetRepository(editorDeCroqui: editor);
    servicoSync = SyncService(datasetRepository: repositorio);
    viewModel = MeusCroquisViewModel(
      datasetRepo: repositorio,
      syncService: servicoSync,
    );
  });

  tearDown(() async {
    viewModel.dispose();
    await repositorio.repositorioCatalogo.fechar();
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    }
  });

  group('MeusCroquisViewModel', () {
    test('inicialmente sem croquis baixados retorna lista vazia e estaVazio true', () {
      expect(viewModel.croquisSalvos, isEmpty);
      expect(viewModel.estaVazio, isTrue);
    });

    test('ao atualizar dataset notifica ouvintes e mapeia para CardCroquiViewModel', () {
      bool notificado = false;
      viewModel.addListener(() {
        notificado = true;
      });

      final croqui = Croqui(
        id: 'pico_offline_teste',
        nome: 'Falésia Paraíso',
        caminhoThumbnail: 'thumbnails/pico_offline_teste.webp',
        picos: [
          Pico(
            estado: 'Minas Gerais',
            precomputados: PrecomputadosCroqui(totalSetores: 4, totalEscaladas: 28),
          ),
        ],
      );

      repositorio.activeDataset.value = TopoDataset(
        availablePicos: [],
        croquisBaixados: [croqui],
      );

      expect(notificado, isTrue);
      expect(viewModel.estaVazio, isFalse);
      expect(viewModel.croquisSalvos.length, equals(1));

      final card = viewModel.croquisSalvos.first;
      expect(card.id, equals('pico_offline_teste'));
      expect(card.titulo, equals('FALÉSIA PARAÍSO'));
      expect(card.localizacao, equals('MINAS GERAIS'));
      expect(card.textoEstatisticas, equals('4 setores • 28 escaladas'));
      expect(card.caminhoMiniatura, equals('thumbnails/pico_offline_teste.webp'));
    });

    test('excluirCroqui remove a pasta real do guia e informa o resultado sem depender de widgets', () async {
      final pasta = Directory('${tempDir.path}/downloads/pico_para_excluir')
        ..createSync(recursive: true);
      File('${pasta.path}/compilado.binarypb').writeAsBytesSync([0]);

      expect(await viewModel.excluirCroqui('pico_para_excluir'), isTrue);
      expect(pasta.existsSync(), isFalse);

      expect(await viewModel.excluirCroqui('pico_inexistente'), isFalse);
    });

    testWidgets(
      'abrirCroqui retorna ResultadoAberturaCroqui puro e dispara telemetria abrir_croqui exatamente uma vez via callback pós-frame',
      (tester) async {
        final mockTelemetry = TelemetriaServiceFake();
        TelemetryService.instance = mockTelemetry;

        final croqui = Croqui(
          id: 'pico_meus_croquis_1',
          nome: 'Pico Offline',
          picos: [Pico(nome: 'Pico Offline')],
        );

        late ResultadoAberturaCroqui resultado;
        await tester.runAsync(() async {
          resultado = await viewModel.abrirCroqui(
            'pico_meus_croquis_1',
            croquiPrecarregado: croqui,
          );
          final telemetriaFuture = resultado.concluirTelemetriaPosNavegacao!();
          await Future<void>.delayed(Duration.zero);
          tester.binding.scheduleFrame();
          await tester.pump();
          await telemetriaFuture;
        });

        expect(resultado.sucesso, isTrue);
        expect(resultado.pico?.nome, equals('Pico Offline'));
        expect(
          mockTelemetry.recordedEvents.where((e) => e == 'acao_croqui').length,
          equals(1),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['acao'],
          equals('abrir_croqui'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['origem'],
          equals('meus_croquis'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['modo_acesso'],
          equals('offline'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['detalhe'],
          equals('offline'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['primeira_visita'],
          equals('true'),
        );
        expect(
          ServicoPerformance.instancia.tracesRegistradas
              .where((t) => t.nome == 'abrir_croqui')
              .length,
          equals(1),
        );

        // Segunda abertura em memória na mesma sessão: preserva detalhe 'offline' mesmo com modo_acesso 'memoria'
        mockTelemetry.clear();
        await tester.runAsync(() async {
          final resultado2 = await viewModel.abrirCroqui('pico_meus_croquis_1');
          final telemetriaFuture2 = resultado2.concluirTelemetriaPosNavegacao!();
          tester.binding.scheduleFrame();
          await tester.pump();
          await telemetriaFuture2;
        });
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['modo_acesso'],
          equals('memoria'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['detalhe'],
          equals('offline'),
        );
        expect(
          File('${tempDir.path}/recent_picos.yaml').existsSync(),
          isTrue,
        );
      },
    );

    testWidgets(
      'abrirCroqui propaga origemAbertura customizada (perfil_meus_croquis e login_offline) na telemetria e reporta exatamente 1 logError no Sentry quando croqui salvo falha sem duplicar exceção de desserialização',
      (tester) async {
        final mockTelemetry = TelemetriaServiceFake();
        TelemetryService.instance = mockTelemetry;
        final loggerFake = AppLoggerFake();
        AppLogger.instance = loggerFake;
        addTearDown(AppLogger.resetForTesting);

        // 1. Arquivo ausente em disco via MeusCroquisPage (origem 'perfil_meus_croquis') -> 1 logError
        final vmPerfil = MeusCroquisViewModel(
          datasetRepo: repositorio,
          syncService: servicoSync,
          origemAbertura: 'perfil_meus_croquis',
        );
        addTearDown(vmPerfil.dispose);

        final resultadoAusente = await tester.runAsync(
          () => vmPerfil.abrirCroqui('pico_inexistente_local'),
        );
        expect(resultadoAusente!.sucesso, isFalse);
        expect(resultadoAusente.status, equals(StatusAberturaCroqui.erroIntegridadeOffline));
        expect(mockTelemetry.recordedEvents, isNot(contains('acao_croqui')));
        expect(ServicoPerformance.instancia.tracesRegistradas, isEmpty);
        expect(loggerFake.recordedErrors, hasLength(1));
        expect(loggerFake.recordedErrors.single['stackTrace'], isNotNull);

        // 2. Arquivo .binarypb corrompido em disco -> 1 logError (sem duplicar entre GerenciadorArquivosLocais e Orquestrador)
        loggerFake.recordedErrors.clear();
        final pastaCorrompida = Directory('${tempDir.path}/downloads/pico_bytes_invalidos')
          ..createSync(recursive: true);
        File('${pastaCorrompida.path}/compilado.binarypb')
            .writeAsBytesSync(<int>[0xFF, 0xFF, 0xFF, 0x00]);
        final resultadoCorrompido = await tester.runAsync(
          () => vmPerfil.abrirCroqui('pico_bytes_invalidos'),
        );
        expect(resultadoCorrompido!.status, equals(StatusAberturaCroqui.erroIntegridadeOffline));
        expect(loggerFake.recordedErrors, hasLength(1));

        // 3. Croqui válido propaga 'perfil_meus_croquis' e 'login_offline' em acao_croqui.origem após pump de frame
        final croquiPerfil = Croqui(
          id: 'pico_perfil_offline',
          nome: 'Pico Perfil',
          picos: [Pico(nome: 'Pico Perfil')],
        );
        await tester.runAsync(() async {
          final resPerfil = await vmPerfil.abrirCroqui(
            'pico_perfil_offline',
            croquiPrecarregado: croquiPerfil,
          );
          expect(resPerfil.sucesso, isTrue);
          final futuroTelemetriaPerfil = resPerfil.concluirTelemetriaPosNavegacao!();
          tester.binding.scheduleFrame();
          await tester.pump();
          await futuroTelemetriaPerfil;
        });
        expect(
          mockTelemetry.recordedParams['acao_croqui']?['origem'],
          equals('perfil_meus_croquis'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']?['detalhe'],
          equals('offline'),
        );

        mockTelemetry.clear();
        final vmLogin = MeusCroquisViewModel(
          datasetRepo: repositorio,
          syncService: servicoSync,
          origemAbertura: 'login_offline',
        );
        addTearDown(vmLogin.dispose);
        final croquiLogin = Croqui(
          id: 'pico_login_offline',
          nome: 'Pico Login',
          picos: [Pico(nome: 'Pico Login')],
        );
        await tester.runAsync(() async {
          final resOk = await vmLogin.abrirCroqui(
            'pico_login_offline',
            croquiPrecarregado: croquiLogin,
          );
          expect(resOk.sucesso, isTrue);
          final futuroTelemetriaLogin = resOk.concluirTelemetriaPosNavegacao!();
          tester.binding.scheduleFrame();
          await tester.pump();
          await futuroTelemetriaLogin;
        });
        expect(
          mockTelemetry.recordedParams['acao_croqui']?['origem'],
          equals('login_offline'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']?['detalhe'],
          equals('offline'),
        );

        var iniciou = false;
        final resSync = await tester.runAsync(
          () async {
            final res = await viewModel.sincronizarManual(
              aoIniciarVerificacao: () => iniciou = true,
            );
            await repositorio.repositorioCatalogo.fechar();
            await Future<void>.delayed(const Duration(milliseconds: 30));
            return res;
          },
        );
        expect(iniciou, isTrue);
        expect(resSync, isA<ResultadoSincronizacaoManual>());
      },
    );
  });
}
