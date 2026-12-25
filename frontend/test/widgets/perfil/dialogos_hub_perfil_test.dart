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

  group('exibirModalDadosPrivacidade', () {
    testWidgets(
      'exibe identificador NanoID público, oculta exclusão quando desautenticado e aciona aoCopiarId fechando o modal',
      (tester) async {
        var copiou = false;

        await tester.pumpWidget(
          envolverComTema(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  exibirModalDadosPrivacidade(
                    context,
                    autorIdPublico: 'abc123xyz78901',
                    aoCopiarId: () => copiou = true,
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        expect(find.text('Dados e Privacidade'), findsOneWidget);
        expect(find.text('abc123xyz78901'), findsOneWidget);
        expect(find.byKey(const Key('btn_abrir_exclusao_conta')), findsNothing);

        await tester.tap(find.byKey(const Key('btn_copiar_id_privacidade')));
        await tester.pumpAndSettle();

        expect(copiou, isTrue);
        expect(find.text('Dados e Privacidade'), findsNothing);
      },
    );

    testWidgets(
      'exibe opção discreta de excluir conta sem cabeçalho de Zona de Perigo quando autenticado, com tipografia legível e sem overflow em tela ultracompacta',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var solicitouExclusao = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    exibirModalDadosPrivacidade(
                      context,
                      autorIdPublico: 'abc123xyz78901',
                      aoCopiarId: () {},
                      aoSolicitarExclusaoConta: () => solicitouExclusao = true,
                    );
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text(t.perfil.privacidadeCorpo), findsOneWidget);
        expect(find.text(t.perfil.privacidadeZonaPerigo), findsNothing);
        expect(find.text('ZONA DE PERIGO'), findsNothing);

        final textoCorpo = tester.widget<Text>(
          find.text(t.perfil.privacidadeCorpo),
        );
        expect(textoCorpo.style?.fontSize, greaterThanOrEqualTo(15.0));

        expect(
          find.byKey(const Key('btn_abrir_exclusao_conta')),
          findsOneWidget,
        );

        await tester.ensureVisible(
          find.byKey(const Key('btn_abrir_exclusao_conta')),
        );
        await tester.tap(find.byKey(const Key('btn_abrir_exclusao_conta')));
        await tester.pumpAndSettle();

        expect(solicitouExclusao, isTrue);
        expect(find.text('Dados e Privacidade'), findsNothing);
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
