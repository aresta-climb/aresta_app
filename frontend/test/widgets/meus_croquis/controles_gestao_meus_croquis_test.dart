// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/ordenacao_meus_croquis.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/meus_croquis/controles_gestao_meus_croquis.dart';

void main() {
  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  Widget montarEmApp(
    Widget filho, {
    TextDirection direcao = TextDirection.ltr,
  }) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: Directionality(
        textDirection: direcao,
        child: Scaffold(body: filho),
      ),
    );
  }

  group('BarraControleMeusCroquis', () {
    testWidgets(
      'exibe resumo com ou sem tamanho conhecido, alterna pílulas de ordenação e aciona entrada no modo de seleção',
      (tester) async {
        OrdenacaoMeusCroquis? ultimaOrdenacao;
        var entrouSelecao = false;

        await tester.pumpWidget(
          montarEmApp(
            BarraControleMeusCroquis(
              totalCroquis: 3,
              totalBytesFormatado: '142,8 MB',
              ordenacaoAtual: OrdenacaoMeusCroquis.recentes,
              modoSelecaoAtivo: false,
              possuiElegiveisSelecao: true,
              quantidadeSelecionada: 0,
              todosElegiveisSelecionados: false,
              aoSelecionarOrdenacao: (nova) => ultimaOrdenacao = nova,
              aoEntrarModoSelecao: () => entrouSelecao = true,
              aoAlternarSelecionarTodos: () {},
              aoCancelarModoSelecao: () {},
            ),
          ),
        );

        expect(
          find.text('3 croquis salvos • 142,8 MB no aparelho'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('btn_selecionar_meus_croquis')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Material>(
                find.descendant(
                  of: find.byKey(
                    const Key('chip_ordenacao_meus_croquis_recentes'),
                  ),
                  matching: find.byType(Material),
                ),
              )
              .color,
          equals(const Color(0xFFC04F34)),
        );
        expect(
          tester
              .widget<Material>(
                find.descendant(
                  of: find.byKey(
                    const Key('chip_ordenacao_meus_croquis_maiorTamanho'),
                  ),
                  matching: find.byType(Material),
                ),
              )
              .color,
          equals(AppColors.dark.caveShadow),
        );
        expect(
          tester
              .widget<Material>(
                find.descendant(
                  of: find.byKey(
                    const Key('chip_ordenacao_meus_croquis_alfabetica'),
                  ),
                  matching: find.byType(Material),
                ),
              )
              .color,
          equals(AppColors.dark.caveShadow),
        );

        await tester.tap(
          find.byKey(const Key('chip_ordenacao_meus_croquis_maiorTamanho')),
        );
        expect(ultimaOrdenacao, equals(OrdenacaoMeusCroquis.maiorTamanho));

        await tester.tap(
          find.byKey(const Key('chip_ordenacao_meus_croquis_alfabetica')),
        );
        expect(ultimaOrdenacao, equals(OrdenacaoMeusCroquis.alfabetica));

        await tester.tap(
          find.byKey(const Key('chip_ordenacao_meus_croquis_recentes')),
        );
        expect(ultimaOrdenacao, equals(OrdenacaoMeusCroquis.recentes));

        await tester.tap(find.byKey(const Key('btn_selecionar_meus_croquis')));
        expect(entrouSelecao, isTrue);

        // Sem tamanho conhecido exibe resumo honesto sem bytes fictícios e desabilita Selecionar quando não há elegíveis.
        await tester.pumpWidget(
          montarEmApp(
            BarraControleMeusCroquis(
              totalCroquis: 1,
              totalBytesFormatado: null,
              ordenacaoAtual: OrdenacaoMeusCroquis.alfabetica,
              modoSelecaoAtivo: false,
              possuiElegiveisSelecao: false,
              quantidadeSelecionada: 0,
              todosElegiveisSelecionados: false,
              aoSelecionarOrdenacao: (_) {},
              aoEntrarModoSelecao: () {},
              aoAlternarSelecionarTodos: () {},
              aoCancelarModoSelecao: () {},
            ),
          ),
        );
        expect(find.text('1 croqui salvo no aparelho'), findsOneWidget);
        final botaoSelecionar = tester.widget<TextButton>(
          find.byKey(const Key('btn_selecionar_meus_croquis')),
        );
        expect(botaoSelecionar.onPressed, isNull);
      },
    );

    testWidgets(
      'no modo de seleção exibe contagem, alterna Selecionar todos / Desmarcar todos, cancela e não estoura em 320px RTL árabe',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var alternouTodos = false;
        var cancelou = false;

        await tester.pumpWidget(
          montarEmApp(
            BarraControleMeusCroquis(
              totalCroquis: 12,
              totalBytesFormatado: '318,4 MB',
              ordenacaoAtual: OrdenacaoMeusCroquis.maiorTamanho,
              modoSelecaoAtivo: true,
              possuiElegiveisSelecao: true,
              quantidadeSelecionada: 2,
              todosElegiveisSelecionados: false,
              aoSelecionarOrdenacao: (_) {},
              aoEntrarModoSelecao: () {},
              aoAlternarSelecionarTodos: () => alternouTodos = true,
              aoCancelarModoSelecao: () => cancelou = true,
            ),
          ),
        );

        expect(find.text('2 selecionados'), findsOneWidget);
        expect(find.text('Selecionar todos'), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('btn_selecionar_todos_meus_croquis')),
        );
        expect(alternouTodos, isTrue);

        await tester.tap(
          find.byKey(const Key('btn_cancelar_selecao_meus_croquis')),
        );
        expect(cancelou, isTrue);

        // Todos marcados em árabe RTL em 320x640 sem overflow.
        ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(IdiomaApp.arabe);
        await tester.pumpWidget(
          montarEmApp(
            BarraControleMeusCroquis(
              totalCroquis: 5,
              totalBytesFormatado: '95.2 MB',
              ordenacaoAtual: OrdenacaoMeusCroquis.recentes,
              modoSelecaoAtivo: true,
              possuiElegiveisSelecao: true,
              quantidadeSelecionada: 5,
              todosElegiveisSelecionados: true,
              aoSelecionarOrdenacao: (_) {},
              aoEntrarModoSelecao: () {},
              aoAlternarSelecionarTodos: () {},
              aoCancelarModoSelecao: () {},
            ),
            direcao: TextDirection.rtl,
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('BarraInferiorExclusaoLoteMeusCroquis', () {
    testWidgets(
      'desabilita botão quando 0 selecionados ou excluindoEmLote, e exibe soma formatada ou contagem pura quando habilitado',
      (tester) async {
        var confirmou = false;

        // 0 selecionados -> desabilitado
        await tester.pumpWidget(
          montarEmApp(
            BarraInferiorExclusaoLoteMeusCroquis(
              quantidadeSelecionada: 0,
              bytesSelecionadosFormatado: null,
              excluindoEmLote: false,
              aoAcionarExclusao: () => confirmou = true,
            ),
          ),
        );
        expect(find.text('Nenhum croqui selecionado'), findsOneWidget);
        final btnZero = tester.widget<ElevatedButton>(
          find.byKey(const Key('btn_excluir_lote_meus_croquis')),
        );
        expect(btnZero.onPressed, isNull);

        // Com tamanho conhecido -> habilitado
        await tester.pumpWidget(
          montarEmApp(
            BarraInferiorExclusaoLoteMeusCroquis(
              quantidadeSelecionada: 4,
              bytesSelecionadosFormatado: '164,2 MB',
              excluindoEmLote: false,
              aoAcionarExclusao: () => confirmou = true,
            ),
          ),
        );
        expect(
          find.text('Excluir 4 croquis (liberar 164,2 MB)'),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('btn_excluir_lote_meus_croquis')),
        );
        expect(confirmou, isTrue);

        // Sem tamanho conhecido e excluindoEmLote true -> rótulo sem tamanho e botão desabilitado
        await tester.pumpWidget(
          montarEmApp(
            BarraInferiorExclusaoLoteMeusCroquis(
              quantidadeSelecionada: 2,
              bytesSelecionadosFormatado: null,
              excluindoEmLote: true,
              aoAcionarExclusao: () {},
            ),
          ),
        );
        expect(find.text('Excluir 2 croquis'), findsOneWidget);
        final btnOcupado = tester.widget<ElevatedButton>(
          find.byKey(const Key('btn_excluir_lote_meus_croquis')),
        );
        expect(btnOcupado.onPressed, isNull);
      },
    );
  });
}
