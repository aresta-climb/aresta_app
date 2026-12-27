// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/pages/excluir_conta.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/excluir_conta_view_model.dart';

void main() {
  setUp(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  Widget criarApp({required Widget home}) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: home,
    );
  }

  group('PaginaExcluirConta', () {
    testWidgets(
      'exibe introdução neutra no topo, impactos reais enxutos no meio e concentra a Zona de Perigo no bloco de confirmação',
      (tester) async {
        await tester.pumpWidget(
          criarApp(
            home: PaginaExcluirConta(
              nomePublico: 'João Magalhães 🧗‍♂️',
              totalCadenas: 12,
              totalTentativas: 5,
              totalVias: 9,
              aoExecutarExclusao: () async => null,
            ),
          ),
        );

        expect(find.byKey(const Key('pagina_excluir_conta')), findsOneWidget);
        expect(find.text(t.perfil.excluirIntroducaoTitulo), findsOneWidget);
        expect(find.text(t.perfil.excluirIntroducaoCorpo), findsOneWidget);
        expect(find.text(t.perfil.excluirOQueSeraApagadoTitulo), findsOneWidget);
        expect(find.text(t.perfil.excluirPerdaEcossistema), findsOneWidget);
        expect(find.text(t.perfil.excluirPerdaInteracoes), findsOneWidget);
        expect(
          find.text(
            t.perfil.excluirPerdaCadernetaComDados(
              cadenas: 12,
              tentativas: 5,
              vias: 9,
            ),
          ),
          findsOneWidget,
        );
        expect(find.text(t.perfil.excluirOQuePermaneceTitulo), findsOneWidget);
        expect(
          find.text(t.perfil.excluirPermaneceCroquisOffline),
          findsOneWidget,
        );
        expect(
          find.text(t.perfil.excluirPermaneceContribuicoes),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('bloco_zona_perigo_exclusao_conta')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('bloco_zona_perigo_exclusao_conta')),
            matching: find.text(t.perfil.privacidadeZonaPerigo),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('bloco_zona_perigo_exclusao_conta')),
            matching: find.byKey(const Key('campo_confirmacao_exclusao_conta')),
          ),
          findsOneWidget,
        );
        expect(find.text('João Magalhães 🧗‍♂️'), findsOneWidget);

        // Hierarquia vertical progressiva: introdução -> apagado -> permanece -> zona de perigo
        final yIntro = tester
            .getTopLeft(find.text(t.perfil.excluirIntroducaoTitulo))
            .dy;
        final yApagado = tester
            .getTopLeft(find.text(t.perfil.excluirOQueSeraApagadoTitulo))
            .dy;
        final yPermanece = tester
            .getTopLeft(find.text(t.perfil.excluirOQuePermaneceTitulo))
            .dy;
        final yPerigo = tester
            .getTopLeft(find.byKey(const Key('bloco_zona_perigo_exclusao_conta')))
            .dy;
        expect(yIntro, lessThan(yApagado));
        expect(yApagado, lessThan(yPermanece));
        expect(yPermanece, lessThan(yPerigo));

        // Tipografia confortável para leitura em tela móvel
        final textoIntro = tester.widget<Text>(
          find.text(t.perfil.excluirIntroducaoCorpo),
        );
        expect(textoIntro.style?.fontSize, greaterThanOrEqualTo(15.0));
        final textoItem = tester.widget<Text>(
          find.text(t.perfil.excluirPerdaEcossistema),
        );
        expect(textoItem.style?.fontSize, greaterThanOrEqualTo(14.5));
      },
    );

    testWidgets(
      'exibe texto simples da caderneta quando não há ascensões registradas e usa fallback para nome só com emojis',
      (tester) async {
        await tester.pumpWidget(
          criarApp(
            home: PaginaExcluirConta(
              nomePublico: '🧗‍♂️⛰️',
              aoExecutarExclusao: () async => null,
            ),
          ),
        );

        expect(
          find.text(t.perfil.excluirPerdaCadernetaVazia),
          findsOneWidget,
        );
        expect(
          find.text(t.perfil.excluirInstrucaoPalavraChave),
          findsOneWidget,
        );
        expect(find.text(t.comum.excluirCaixaAlta), findsOneWidget);
      },
    );

    testWidgets(
      'só habilita o botão destrutivo com checkbox marcado e nome válido sem emojis extras',
      (tester) async {
        var executou = false;

        await tester.pumpWidget(
          criarApp(
            home: PaginaExcluirConta(
              nomePublico: 'João Magalhães 🧗‍♂️',
              aoExecutarExclusao: () async {
                executou = true;
                return null;
              },
            ),
          ),
        );

        ElevatedButton botaoConfirmar() => tester.widget<ElevatedButton>(
          find.byKey(const Key('btn_confirmar_exclusao_conta')),
        );

        // Inicialmente desabilitado
        expect(botaoConfirmar().onPressed, isNull);

        // Apenas marcar checkbox mantém desabilitado
        await tester.ensureVisible(
          find.byKey(const Key('checkbox_ciencia_exclusao_conta')),
        );
        await tester.tap(
          find.byKey(const Key('checkbox_ciencia_exclusao_conta')),
        );
        await tester.pump();
        expect(botaoConfirmar().onPressed, isNull);

        // Emoji diferente mantém desabilitado
        await tester.ensureVisible(
          find.byKey(const Key('campo_confirmacao_exclusao_conta')),
        );
        await tester.enterText(
          find.byKey(const Key('campo_confirmacao_exclusao_conta')),
          'joao magalhaes 😈',
        );
        await tester.pump();
        expect(botaoConfirmar().onPressed, isNull);

        // Nome válido sem acento e sem emoji habilita o botão
        await tester.enterText(
          find.byKey(const Key('campo_confirmacao_exclusao_conta')),
          'joao magalhaes',
        );
        await tester.pump();
        expect(botaoConfirmar().onPressed, isNotNull);

        expect(executou, isFalse);
      },
    );

    testWidgets(
      'bloqueia saída durante exclusão em andamento e fecha retornando true após sucesso',
      (tester) async {
        final completador = Completer<String?>();
        bool? resultadoRota;

        await tester.pumpWidget(
          criarApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      resultadoRota = await abrirPaginaExcluirConta(
                        context,
                        nomePublico: 'Renato S.',
                        totalCadenas: 2,
                        totalTentativas: 1,
                        totalVias: 2,
                        aoExecutarExclusao: () => completador.future,
                      );
                    },
                    child: const Text('Abrir'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('checkbox_ciencia_exclusao_conta')),
        );
        await tester.tap(
          find.byKey(const Key('checkbox_ciencia_exclusao_conta')),
        );
        await tester.ensureVisible(
          find.byKey(const Key('campo_confirmacao_exclusao_conta')),
        );
        await tester.enterText(
          find.byKey(const Key('campo_confirmacao_exclusao_conta')),
          'renato s.',
        );
        await tester.pump();

        await tester.ensureVisible(
          find.byKey(const Key('btn_confirmar_exclusao_conta')),
        );
        await tester.tap(find.byKey(const Key('btn_confirmar_exclusao_conta')));
        await tester.pump();

        // Carregamento bloqueante ativo: PopScope bloqueia pop e exibe progresso
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(
          find.text(t.perfil.excluirEmAndamento),
          findsOneWidget,
        );
        final popScope = tester.widget<PopScope>(find.byType(PopScope));
        expect(popScope.canPop, isFalse);

        // Conclui com sucesso e fecha a página retornando true
        completador.complete(null);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('pagina_excluir_conta')), findsNothing);
        expect(resultadoRota, isTrue);
      },
    );

    testWidgets(
      'mantém tela aberta com banner inline em caso de erro e permite cancelar retornando false',
      (tester) async {
        bool? resultadoRota;
        final vm = ExcluirContaViewModel(
          nomePublico: 'Carlos',
          palavraChaveFallback: 'EXCLUIR',
          aoExecutarExclusao: () async => 'Sem conexão com a internet.',
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          criarApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      resultadoRota = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          fullscreenDialog: true,
                          builder: (_) => PaginaExcluirConta(
                            nomePublico: 'Carlos',
                            aoExecutarExclusao: () async => null,
                            viewModel: vm,
                          ),
                        ),
                      );
                    },
                    child: const Text('Abrir'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('checkbox_ciencia_exclusao_conta')),
        );
        await tester.tap(
          find.byKey(const Key('checkbox_ciencia_exclusao_conta')),
        );
        await tester.ensureVisible(
          find.byKey(const Key('campo_confirmacao_exclusao_conta')),
        );
        await tester.enterText(
          find.byKey(const Key('campo_confirmacao_exclusao_conta')),
          'carlos',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // Permanece na tela exibindo banner de erro inline
        expect(find.byKey(const Key('pagina_excluir_conta')), findsOneWidget);
        expect(
          find.byKey(const Key('banner_erro_exclusao_conta')),
          findsOneWidget,
        );
        expect(find.text('Sem conexão com a internet.'), findsOneWidget);

        // Cancelar fecha a página retornando false
        await tester.ensureVisible(
          find.byKey(const Key('btn_cancelar_exclusao_conta')),
        );
        await tester.tap(find.byKey(const Key('btn_cancelar_exclusao_conta')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('pagina_excluir_conta')), findsNothing);
        expect(resultadoRota, isFalse);
      },
    );

    testWidgets(
      'permite fechar a tela pelo botão da barra superior retornando false',
      (tester) async {
        bool? resultadoRota;

        await tester.pumpWidget(
          criarApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      resultadoRota = await abrirPaginaExcluirConta(
                        context,
                        nomePublico: 'Marina',
                        aoExecutarExclusao: () async => null,
                      );
                    },
                    child: const Text('Abrir'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_fechar_excluir_conta')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('pagina_excluir_conta')), findsNothing);
        expect(resultadoRota, isFalse);
      },
    );

    testWidgets(
      'não causa overflow em tela ultracompacta (320x568) com escala de fonte aumentada (1.5x)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: PaginaExcluirConta(
              nomePublico: 'Escalador Com Nome Bem Longo 🧗‍♂️',
              totalCadenas: 42,
              totalTentativas: 18,
              totalVias: 27,
              aoExecutarExclusao: () async => null,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('pagina_excluir_conta')), findsOneWidget);
      },
    );

    testWidgets(
      'expõe buildFeedbackButton quando não está excluindo, oculta durante exclusão e desfoca campo via onTapOutside preservando texto',
      (tester) async {
        final bloqueioExclusao = Completer<String?>();
        await tester.pumpWidget(
          criarApp(
            home: PaginaExcluirConta(
              nomePublico: 'Marina',
              aoExecutarExclusao: () => bloqueioExclusao.future,
            ),
          ),
        );

        final btnFeedbackAppBar = find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.warning_amber_rounded),
        );
        expect(btnFeedbackAppBar, findsOneWidget);

        final campo = find.byKey(const Key('campo_confirmacao_exclusao_conta'));
        await tester.ensureVisible(campo);
        await tester.enterText(campo, 'Marina');
        await tester.pump();

        final editable = tester.widget<EditableText>(find.byType(EditableText));
        expect(editable.focusNode.hasFocus, isTrue);

        // Toca no título da AppBar para desfocar via onTapOutside sem apagar o texto
        await tester.tap(find.text('Excluir conta'));
        await tester.pump();
        expect(editable.focusNode.hasFocus, isFalse);
        expect(editable.controller.text, 'Marina');

        // Marca ciência e inicia exclusão: botão de feedback é ocultado enquanto excluindo == true
        final checkbox = find.byKey(
          const Key('checkbox_ciencia_exclusao_conta'),
        );
        await tester.ensureVisible(checkbox);
        await tester.tap(checkbox);
        await tester.pump();
        final btnConfirmar = find.byKey(
          const Key('btn_confirmar_exclusao_conta'),
        );
        await tester.ensureVisible(btnConfirmar);
        await tester.tap(btnConfirmar);
        await tester.pump();

        expect(btnFeedbackAppBar, findsNothing);
        bloqueioExclusao.complete('Cancelado no teste');
        await tester.pumpAndSettle();
        expect(btnFeedbackAppBar, findsOneWidget);
      },
    );
  });
}
