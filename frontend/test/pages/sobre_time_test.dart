// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/pages/sobre_time.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/sobre_time/secao_creditos_mantenedores_croqui.dart';
import 'package:frontend/widgets/sobre_time/secao_outros_contribuidores.dart';
import '../fakes/telemetria_service_fake.dart';
import '../fakes/plataforma_lancador_url_fake.dart';

void main() {
  late TelemetriaServiceFake telemetria;
  late PlataformaLancadorUrlFake launcher;

  setUp(() {
    telemetria = TelemetriaServiceFake();
    TelemetryService.instance = telemetria;
    launcher = PlataformaLancadorUrlFake();
    UrlLauncherPlatform.instance = launcher;
  });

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
    'exibe layout sóbrio com time atual no topo, mantenedores de croqui no meio, Outros Contribuidores no fim e sem referências ao Discord',
    (tester) async {
      await montar(tester);

      expect(find.text('SOBRE O TIME'), findsOneWidget);
      expect(find.text('QUEM MANTÉM O ARESTA'), findsOneWidget);
      expect(find.byType(SecaoCreditosMantenedoresCroqui), findsOneWidget);
      expect(find.text('MANTENEDORES E AUTORES DE CROQUIS'), findsOneWidget);
      expect(find.byType(SecaoOutrosContribuidores), findsOneWidget);
      expect(find.text('OUTROS CONTRIBUIDORES'), findsOneWidget);

      // Zero referências ao Discord na página
      expect(find.textContaining('Discord'), findsNothing);
      expect(find.textContaining('DISCORD'), findsNothing);

      // Ordem vertical: Eduardo & Renato acima dos mantenedores; Evandro & Lorena abaixo dos mantenedores
      final yEduardo = tester.getTopLeft(find.text('Eduardo Utsch')).dy;
      final yRenato = tester.getTopLeft(find.text('Renato Utsch')).dy;
      final yMantenedores = tester
          .getTopLeft(find.text('MANTENEDORES E AUTORES DE CROQUIS'))
          .dy;
      final yOutros = tester.getTopLeft(find.text('OUTROS CONTRIBUIDORES')).dy;
      final yEvandro = tester.getTopLeft(find.text('Evandro Jaconi')).dy;
      final yLorena = tester.getTopLeft(find.text('Lorena Carla')).dy;

      expect(yEduardo, lessThan(yRenato));
      expect(yRenato, lessThan(yMantenedores));
      expect(yMantenedores, lessThan(yOutros));
      expect(yOutros, lessThan(yEvandro));
      expect(yEvandro, lessThan(yLorena));
    },
  );

  testWidgets(
    'anima abertura e fechamento do painel ao tocar em contribuidores ativos e em Outros Contribuidores (com e sem movimento reduzido)',
    (tester) async {
      // 1. Com animações completas ativas (movimentoReduzido: false)
      await montar(tester, movimentoReduzido: false);

      await tester.ensureVisible(
        find.byKey(const Key('avatar_contribuidor_evandro')),
      );
      await tester.tap(find.byKey(const Key('avatar_contribuidor_evandro')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      expect(find.byKey(const Key('painel_linha_tempo_contribuidor')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('No projeto de ≈ mar 2026 a ≈ nov 2026'),
        findsOneWidget,
      );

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

      await tester.ensureVisible(
        find.byKey(const Key('avatar_contribuidor_lorena')),
      );
      await tester.tap(find.byKey(const Key('avatar_contribuidor_lorena')));
      await tester.pumpAndSettle();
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

      await tester.ensureVisible(
        find.byKey(const Key('avatar_contribuidor_renato')),
      );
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
    'abre links do guia de autores e de cada pessoa registrando telemetria de origem sobre_time',
    (tester) async {
      await montar(tester);

      await tester.ensureVisible(
        find.byKey(const Key('botao_reivindicar_autoria_croqui')),
      );
      await tester.tap(find.byKey(const Key('botao_reivindicar_autoria_croqui')));
      await tester.pumpAndSettle();
      expect(
        launcher.ultimaUrl,
        SecaoCreditosMantenedoresCroqui.urlGuiaAutoresArestaDb,
      );
      expect(telemetria.recordedParams['link_externo']!['origem'], 'sobre_time');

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
          noAtual: SobreTimeNode(PerfilNode(HomeNode())),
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

      await tester.ensureVisible(
        find.byKey(const Key('avatar_contribuidor_lorena')),
      );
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

      expect(arvore.onBackInterceptor, isNot(equals(interceptorAnterior)));

      mostrarPagina.value = false;
      await tester.pumpAndSettle();
      expect(arvore.onBackInterceptor, equals(interceptorAnterior));
      expect(arvore.goBack(), isTrue);
      expect(interceptorAnteriorChamado, isTrue);
    },
  );
}
