// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/identidade_perfil.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/edicao_perfil_view_model.dart';
import 'package:frontend/widgets/perfil/dialogos_hub_perfil.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget envolverComTema(Widget filho) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: Scaffold(body: filho),
    );
  }

  group('exibirDialogoEditarPerfil', () {
    testWidgets(
      'pré-preenche nome/foto/clube, exibe aviso público, permite trocar ou voltar ao avatar padrão e selecionar clube pesquisável ou Outro',
      (tester) async {
        ResultadoEdicaoPerfil? resultado;
        var selecionouFoto = false;

        await tester.pumpWidget(
          envolverComTema(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  resultado = await exibirDialogoEditarPerfil(
                    context,
                    nomeAtual: 'Fernanda Rocha',
                    fotoUrlAtual:
                        'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
                    aoSelecionarNovaFoto: () async {
                      selecionouFoto = true;
                      return 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
                    },
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        expect(find.text('Editar Perfil'), findsOneWidget);
        expect(
          find.byKey(const Key('aviso_visibilidade_nome_publico')),
          findsOneWidget,
        );
        final campoFinder = find.byKey(const Key('campo_editar_perfil_nome'));
        expect(
          tester.widget<TextField>(campoFinder).controller?.text,
          'Fernanda Rocha',
        );

        // Troca foto e depois reverte ao avatar padrão do Aresta
        await tester.tap(find.byKey(const Key('btn_alterar_foto_dialogo')));
        await tester.pumpAndSettle();
        expect(selecionouFoto, isTrue);

        await tester.tap(
          find.byKey(const Key('btn_usar_avatar_padrao_dialogo')),
        );
        await tester.pumpAndSettle();

        // Abre seletor pesquisável de clubes, pesquisa FEMERJ e seleciona o ListTile
        await tester.tap(find.byKey(const Key('btn_selecionar_clube_perfil')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('campo_pesquisar_clube_perfil')),
          'FEMERJ',
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(
            ListTile,
            'FEMERJ — Federação de Esportes de Montanha do Estado do Rio de Janeiro',
          ),
        );
        await tester.pumpAndSettle();

        // Troca para "Outro" filtrando a lista e informa clube personalizado
        await tester.tap(find.byKey(const Key('btn_selecionar_clube_perfil')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('campo_pesquisar_clube_perfil')),
          'zzz_nenhum_clube',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, opcaoOutroClube));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('campo_clube_outro_perfil')),
          '  Clube Cipó  ',
        );

        await tester.enterText(campoFinder, '  Roberta Rocha  ');
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_salvar_editar_perfil')));
        await tester.pumpAndSettle();

        expect(resultado, isNotNull);
        expect(resultado!.nome, equals('Roberta Rocha'));
        expect(resultado!.removerFoto, isTrue);
        expect(resultado!.fotoUrl, isNull);
        expect(resultado!.clubeAssociacao, equals('Clube Cipó'));
      },
    );

    testWidgets(
      'bloqueia salvamento com nome em branco exibindo erro explícito, suporta modoOnboardingPrimeiroLogin e cancelamento limpo',
      (tester) async {
        ResultadoEdicaoPerfil? resultado;
        var fechouDialogo = false;

        await tester.pumpWidget(
          envolverComTema(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  resultado = await exibirDialogoEditarPerfil(
                    context,
                    nomeAtual: '',
                    modoOnboardingPrimeiroLogin: true,
                  );
                  fechouDialogo = true;
                },
                child: const Text('Abrir Onboarding'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Onboarding'));
        await tester.pumpAndSettle();

        expect(find.text('Completar Perfil'), findsOneWidget);
        expect(find.text('Salvar e continuar'), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          find.byKey(const Key('btn_selecionar_clube_perfil')),
          findsNothing,
        );
        expect(find.text(t.perfil.clubeAssociacaoLabel), findsNothing);
        final tamanhoTela = tester.getSize(find.byType(DialogoEditarPerfil));
        expect(tamanhoTela.width, greaterThanOrEqualTo(790.0));
        expect(tamanhoTela.height, greaterThanOrEqualTo(590.0));

        // Tentar salvar em branco mantém o diálogo aberto e exibe erro obrigatório
        await tester.tap(find.byKey(const Key('btn_salvar_editar_perfil')));
        await tester.pumpAndSettle();
        expect(fechouDialogo, isFalse);
        expect(
          find.text('Informe seu nome público de exibição (até 50 caracteres).'),
          findsOneWidget,
        );

        // Cancelar/Sair retorna null sem exceções de controlador descartado
        await tester.tap(find.text('Sair'));
        await tester.pumpAndSettle();
        expect(fechouDialogo, isTrue);
        expect(resultado, isNull);
        expect(tester.takeException(), isNull);

        // Suporta EdicaoPerfilViewModel injetado externamente sem descartá-lo
        final vmExterno = EdicaoPerfilViewModel(nomeInicial: 'Injetado');
        addTearDown(vmExterno.dispose);
        await tester.pumpWidget(
          envolverComTema(
            DialogoEditarPerfil(nomeAtual: 'Ignorado', viewModel: vmExterno),
          ),
        );
        expect(find.text('Injetado'), findsOneWidget);
      },
    );

    testWidgets(
      'seletor pesquisável de clubes expõe botão fechar >= 48x48 no rootNavigator e recolhe teclado ao tocar fora preservando busca no iOS',
      (tester) async {
        await tester.pumpWidget(
          envolverComTema(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  exibirDialogoEditarPerfil(
                    context,
                    nomeAtual: 'Carla Montanha',
                    clubeAtual: 'Clube Alpino Paulista',
                  );
                },
                child: const Text('Abrir Perfil'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Perfil'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_selecionar_clube_perfil')));
        await tester.pumpAndSettle();

        final btnFecharClube = find.byKey(
          const Key('btn_fechar_seletor_clube_perfil'),
        );
        expect(btnFecharClube, findsOneWidget);
        final tam = tester.getSize(btnFecharClube);
        expect(tam.width, greaterThanOrEqualTo(48.0));
        expect(tam.height, greaterThanOrEqualTo(48.0));

        final campoBusca = find.byKey(
          const Key('campo_pesquisar_clube_perfil'),
        );
        await tester.tap(campoBusca);
        await tester.enterText(campoBusca, 'FEMERJ');
        await tester.pumpAndSettle();
        await tester.tap(find.text(t.perfil.clubeAssociacaoLabel).last);
        await tester.pump();
        expect(
          tester.widget<EditableText>(
            find.descendant(
              of: campoBusca,
              matching: find.byType(EditableText),
            ),
          ).focusNode.hasFocus,
          isFalse,
        );
        expect(
          find.widgetWithText(
            ListTile,
            'FEMERJ — Federação de Esportes de Montanha do Estado do Rio de Janeiro',
          ),
          findsOneWidget,
        );

        // Fecha o seletor sem trocar o clube original ("Outro" selecionado inicialmente) e valida onTapOutside nos campos do diálogo
        await tester.tap(btnFecharClube);
        await tester.pumpAndSettle();
        expect(btnFecharClube, findsNothing);
        final campoClubeOutro = find.byKey(
          const Key('campo_clube_outro_perfil'),
        );
        expect(campoClubeOutro, findsOneWidget);

        await tester.enterText(campoClubeOutro, 'Clube Alpino Paulista');
        await tester.pump();
        final editClubeOutro = tester.widget<EditableText>(
          find.descendant(
            of: campoClubeOutro,
            matching: find.byType(EditableText),
          ),
        );
        expect(editClubeOutro.focusNode.hasFocus, isTrue);
        await tester.tap(find.text(t.perfil.dialogEditarTitulo));
        await tester.pump();
        expect(editClubeOutro.focusNode.hasFocus, isFalse);
        expect(editClubeOutro.controller.text, 'Clube Alpino Paulista');

        final campoNome = find.byKey(const Key('campo_editar_perfil_nome'));
        await tester.tap(campoNome);
        await tester.pump();
        final editNome = tester.widget<EditableText>(
          find.descendant(of: campoNome, matching: find.byType(EditableText)),
        );
        expect(editNome.focusNode.hasFocus, isTrue);
        await tester.tap(find.text(t.perfil.dialogEditarTitulo));
        await tester.pump();
        expect(editNome.focusNode.hasFocus, isFalse);
      },
    );
  });

  group('exibirDialogoConfirmarSaida', () {
    testWidgets(
      'retorna false ao cancelar e true ao confirmar saída',
      (tester) async {
        bool? confirmou;

        await tester.pumpWidget(
          envolverComTema(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  confirmou = await exibirDialogoConfirmarSaida(context);
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();
        expect(find.text('Deseja realmente sair?'), findsOneWidget);
        expect(
          find.textContaining('salvos com segurança na sua conta'),
          findsOneWidget,
        );
        expect(
          find.textContaining('croquis salvos offline continuam disponíveis'),
          findsOneWidget,
        );

        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(confirmou, isFalse);

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_confirmar_saida')));
        await tester.pumpAndSettle();
        expect(confirmou, isTrue);
      },
    );
  });
}
