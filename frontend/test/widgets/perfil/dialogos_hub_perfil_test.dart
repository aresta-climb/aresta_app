// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
      'pré-preenche nome/foto, omite seletor de clube/associação, exibe aviso público, permite trocar ou voltar ao avatar padrão e recolhe teclado ao tocar fora',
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
                    clubeAtual: 'Clube Alpino Paulista',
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
          find.byKey(const Key('btn_selecionar_clube_perfil')),
          findsNothing,
        );
        expect(find.text(t.perfil.clubeAssociacaoLabel), findsNothing);
        expect(
          find.byKey(const Key('aviso_visibilidade_nome_publico')),
          findsOneWidget,
        );
        final campoFinder = find.byKey(const Key('campo_editar_perfil_nome'));
        expect(
          tester.widget<TextField>(campoFinder).controller?.text,
          'Fernanda Rocha',
        );

        // Valida recolhimento ergonômico do teclado ao tocar fora (iOS)
        await tester.tap(campoFinder);
        await tester.pump();
        final editNome = tester.widget<EditableText>(
          find.descendant(of: campoFinder, matching: find.byType(EditableText)),
        );
        expect(editNome.focusNode.hasFocus, isTrue);
        await tester.tap(find.text(t.perfil.dialogEditarTitulo));
        await tester.pump();
        expect(editNome.focusNode.hasFocus, isFalse);

        // Troca foto e depois reverte ao avatar padrão do Aresta
        await tester.tap(find.byKey(const Key('btn_alterar_foto_dialogo')));
        await tester.pumpAndSettle();
        expect(selecionouFoto, isTrue);

        await tester.tap(
          find.byKey(const Key('btn_usar_avatar_padrao_dialogo')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(campoFinder, '  Roberta Rocha  ');
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_salvar_editar_perfil')));
        await tester.pumpAndSettle();

        expect(resultado, isNotNull);
        expect(resultado!.nome, equals('Roberta Rocha'));
        expect(resultado!.removerFoto, isTrue);
        expect(resultado!.fotoUrl, isNull);
        expect(resultado!.clubeAssociacao, equals('Clube Alpino Paulista'));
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
