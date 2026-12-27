// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/pages/sobre_time.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/fundo_campo_estrelas.dart';
import 'package:frontend/widgets/sobre_time/secao_creditos_mantenedores_croqui.dart';
import '../fakes/telemetria_service_fake.dart';

class _RemoteConfigFake extends Fake implements RemoteConfigService {
  @override
  String get discordCommunityUrl => 'https://discord.gg/NT9uSKJWYs';
}

class _UrlLauncherFake extends Fake
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {
  String? ultimaUrl;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    ultimaUrl = url;
    return true;
  }
}

void main() {
  late TelemetriaServiceFake telemetria;
  late _UrlLauncherFake launcher;

  setUp(() {
    telemetria = TelemetriaServiceFake();
    TelemetryService.instance = telemetria;
    launcher = _UrlLauncherFake();
    UrlLauncherPlatform.instance = launcher;
    RemoteConfigService.instance = _RemoteConfigFake();
  });

  /// Monta a página com movimento reduzido para que o céu estrelado não impeça o `pumpAndSettle`.
  Future<void> montar(
    WidgetTester tester, {
    bool movimentoReduzido = true,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppColors.dark]),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: movimentoReduzido,
          ),
          child: child!,
        ),
        home: const SobreTimePage(),
      ),
    );
    if (movimentoReduzido) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets(
    'mostra as 4 pessoas em ordem alfabética sobre o céu estrelado e a seção real de mantenedores de croqui',
    (tester) async {
      await montar(tester);

      expect(find.text('SOBRE O TIME'), findsOneWidget);
      expect(find.text('TODAS AS PESSOAS QUE CONSTRUÍRAM O ARESTA'), findsOneWidget);
      expect(find.byType(FundoCampoEstrelas), findsOneWidget);
      expect(find.byType(SecaoCreditosMantenedoresCroqui), findsOneWidget);
      expect(find.text('MANTENEDORES E AUTORES DE CROQUIS'), findsOneWidget);

      final nomes = ['Eduardo', 'Evandro', 'Lorena', 'Renato'];
      for (final nome in nomes) {
        expect(find.text(nome), findsOneWidget);
      }
      final posicoes = nomes.map((n) => tester.getTopLeft(find.text(n))).toList();
      for (var i = 1; i < posicoes.length; i++) {
        final antes = posicoes[i - 1];
        final depois = posicoes[i];
        expect(
          depois.dy > antes.dy || (depois.dy == antes.dy && depois.dx > antes.dx),
          isTrue,
        );
      }
      expect(find.text('Designer'), findsNothing);
      expect(find.text('Frontend'), findsNothing);
    },
  );

  testWidgets(
    'anima abertura e fechamento do painel ao clicar na foto (com e sem movimento reduzido) e exibe o intervalo mar 2026 a ≈ nov 2026 do Evandro',
    (tester) async {
      // 1. Com animações completas ativas (movimentoReduzido: false)
      await montar(tester, movimentoReduzido: false);

      await tester.tap(find.byKey(const Key('avatar_contribuidor_evandro')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      expect(find.byKey(const Key('painel_linha_tempo_contribuidor')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Evandro Jaconi'), findsOneWidget);
      expect(
        find.text('No projeto de ≈ mar 2026 a ≈ nov 2026'),
        findsOneWidget,
      );

      // Troca direta de pessoa com o painel já aberto e gesto de arrasto vertical interativo
      // Arrasto curto retorna suavemente para aberto (bounce-back)
      await tester.drag(
        find.byKey(const Key('alca_arrasto_linha_tempo')),
        const Offset(0, 36),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('painel_linha_tempo_contribuidor')), findsOneWidget);

      // Arrasto longo para baixo recolhe o painel animadamente
      await tester.drag(
        find.byKey(const Key('alca_arrasto_linha_tempo')),
        const Offset(0, 320),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('painel_linha_tempo_contribuidor')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('painel_linha_tempo_contribuidor')), findsNothing);

      // Reabre e fecha pelo X com animação reversa
      await tester.tap(find.byKey(const Key('avatar_contribuidor_evandro')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));
      await tester.tap(find.byKey(const Key('botao_fechar_linha_tempo')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('painel_linha_tempo_contribuidor')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.byKey(const Key('painel_linha_tempo_contribuidor')), findsNothing);

      // 2. Com movimento reduzido (pumpAndSettle)
      await montar(tester, movimentoReduzido: true);

      await tester.tap(find.byKey(const Key('avatar_contribuidor_lorena')));
      await tester.pumpAndSettle();
      expect(find.text('Lorena Carla'), findsOneWidget);
      expect(
        find.text('No projeto de ≈ mar 2026 a ≈ nov 2026'),
        findsOneWidget,
      );
      expect(find.text('≈ mar 2026'), findsOneWidget);
      expect(find.text('≈ nov 2026'), findsOneWidget);

      final topoEscurecido = tester.getTopLeft(
        find.byKey(const Key('fundo_escurecido_linha_tempo')),
      );
      await tester.tapAt(topoEscurecido + const Offset(180, 20));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('painel_linha_tempo_contribuidor')), findsNothing);

      await tester.tap(find.byKey(const Key('avatar_contribuidor_renato')));
      await tester.pumpAndSettle();
      expect(
        find.text('No projeto desde jan 2026 até o presente'),
        findsOneWidget,
      );
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('painel_linha_tempo_contribuidor')), findsNothing);

      // Sem linha do tempo aberta, o voltar delega à navegação em árvore
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.byType(SobreTimePage), findsOneWidget);
    },
  );

  testWidgets(
    'abre os links de cada pessoa, guia de autores e Discord registrando telemetria de origem sobre_time',
    (tester) async {
      await montar(tester);

      await tester.ensureVisible(find.text('O ARESTA É OPEN SOURCE'));
      await tester.tap(find.text('O ARESTA É OPEN SOURCE'));
      await tester.pumpAndSettle();
      expect(launcher.ultimaUrl, 'https://discord.gg/NT9uSKJWYs');
      expect(telemetria.recordedParams['link_externo']!['origem'], 'sobre_time');

      await tester.ensureVisible(
        find.byKey(const Key('botao_reivindicar_autoria_croqui')),
      );
      await tester.tap(find.byKey(const Key('botao_reivindicar_autoria_croqui')));
      await tester.pumpAndSettle();
      expect(
        launcher.ultimaUrl,
        SecaoCreditosMantenedoresCroqui.urlGuiaAutoresArestaDb,
      );

      await tester.ensureVisible(
        find.byKey(const Key('avatar_contribuidor_eduardo')),
      );
      await tester.tap(find.byKey(const Key('avatar_contribuidor_eduardo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('botao_perfil_github')));
      await tester.pumpAndSettle();
      expect(launcher.ultimaUrl, 'https://github.com/eduardoutsch');
    },
  );

  testWidgets(
    'o voltar do sistema na navegação em árvore fecha primeiro a linha do tempo e libera o interceptor ao sair',
    (tester) async {
      sqfliteFfiInit();
      final tempDir = await tester.runAsync(
        () => Directory.systemTemp.createTemp('sobre_time_nav_test_'),
      );
      addTearDown(() => tempDir!.deleteSync(recursive: true));
      SharedPreferences.setMockInitialValues({});
      final repo = DatasetRepository(
        editorDeCroqui: EditorDeCroqui(),
        repositorioCatalogo: RepositorioCatalogo(
          provedorCaminhoBanco: () async => '${tempDir!.path}/catalogo.db',
          fabricaBanco: databaseFactoryFfi,
        ),
      );
      final arvore = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(
          noAtual: SobreTimeNode(ComunidadeNode(HomeNode())),
        ),
      );
      final mostrarPagina = ValueNotifier<bool>(true);

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: repo,
            syncService: SyncService(datasetRepository: repo),
            treeController: arvore,
            child: ValueListenableBuilder<bool>(
              valueListenable: mostrarPagina,
              builder: (_, mostrar, _) =>
                  mostrar ? const SobreTimePage() : const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('avatar_contribuidor_lorena')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('painel_linha_tempo_contribuidor')), findsOneWidget);

      arvore.goBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('painel_linha_tempo_contribuidor')), findsNothing);
      expect(arvore.currentNode, isA<SobreTimeNode>());

      mostrarPagina.value = false;
      await tester.pumpAndSettle();
      expect(arvore.onBackInterceptor, isNull);
    },
  );

  testWidgets(
    'restaura o onBackInterceptor anterior ao desmontar SobreTimePage',
    (tester) async {
      sqfliteFfiInit();
      final tempDir = await tester.runAsync(
        () => Directory.systemTemp.createTemp('sobre_time_restore_test_'),
      );
      addTearDown(() => tempDir!.deleteSync(recursive: true));
      SharedPreferences.setMockInitialValues({});
      final repo = DatasetRepository(
        editorDeCroqui: EditorDeCroqui(),
        repositorioCatalogo: RepositorioCatalogo(
          provedorCaminhoBanco: () async => '${tempDir!.path}/catalogo.db',
          fabricaBanco: databaseFactoryFfi,
        ),
      );
      var interceptorAnteriorChamado = false;
      bool interceptorAnterior() {
        interceptorAnteriorChamado = true;
        return true;
      }

      final arvore = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(
          noAtual: SobreTimeNode(PicoNode(cragId: 'cipo', parent: HomeNode())),
        ),
      )..onBackInterceptor = interceptorAnterior;
      final mostrarPagina = ValueNotifier<bool>(true);

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: repo,
            syncService: SyncService(datasetRepository: repo),
            treeController: arvore,
            child: ValueListenableBuilder<bool>(
              valueListenable: mostrarPagina,
              builder: (_, mostrar, _) =>
                  mostrar ? const SobreTimePage() : const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enquanto aberta, SobreTimePage assume o interceptor
      expect(arvore.onBackInterceptor, isNot(equals(interceptorAnterior)));

      // Ao desmontar, o interceptor anterior deve ser restaurado intacto
      mostrarPagina.value = false;
      await tester.pumpAndSettle();
      expect(arvore.onBackInterceptor, equals(interceptorAnterior));
      expect(arvore.goBack(), isTrue);
      expect(interceptorAnteriorChamado, isTrue);
    },
  );
}
