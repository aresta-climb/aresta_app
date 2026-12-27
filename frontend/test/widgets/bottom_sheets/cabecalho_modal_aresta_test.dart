// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/bottom_sheets/cabecalho_modal_aresta.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  Widget envolver(Widget filho, {TextDirection direcao = TextDirection.ltr}) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: Directionality(
        textDirection: direcao,
        child: Scaffold(body: filho),
      ),
    );
  }

  testWidgets(
    'renderiza alça 36x4, título, subtítulo, leading, ações e botão fechar >= 48x48 que fecha o modal por padrão',
    (tester) async {
      await tester.pumpWidget(
        envolver(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showModalBottomSheet<void>(
                context: ctx,
                useRootNavigator: true,
                builder: (_) => CabecalhoModalAresta(
                  titulo: 'Registrar Ascensão',
                  subtitulo: 'Via do Diedro Clássico',
                  leading: const Icon(Icons.bolt_rounded),
                  acoes: [
                    TextButton(
                      key: const Key('acao_limpar_teste'),
                      onPressed: () {},
                      child: const Text('Limpar'),
                    ),
                  ],
                  chaveBotaoFechar: const Key('btn_fechar_teste'),
                ),
              ),
              child: const Text('Abrir Modal'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir Modal'));
      await tester.pumpAndSettle();

      expect(find.text('Registrar Ascensão'), findsOneWidget);
      expect(find.text('Via do Diedro Clássico'), findsOneWidget);
      expect(find.byIcon(Icons.bolt_rounded), findsOneWidget);
      expect(find.byKey(const Key('acao_limpar_teste')), findsOneWidget);
      expect(
        find.byKey(const Key('alca_arraste_cabecalho_modal')),
        findsOneWidget,
      );
      final alcaSize = tester.getSize(
        find.byKey(const Key('alca_arraste_cabecalho_modal')),
      );
      expect(alcaSize.width, 36.0);
      expect(alcaSize.height, 4.0);

      final btnFechar = find.byKey(const Key('btn_fechar_teste'));
      final tamanhoBotao = tester.getSize(btnFechar);
      expect(tamanhoBotao.width, greaterThanOrEqualTo(48.0));
      expect(tamanhoBotao.height, greaterThanOrEqualTo(48.0));

      final iconBtn = tester.widget<IconButton>(btnFechar);
      expect(iconBtn.tooltip, 'Fechar');

      await tester.tap(btnFechar);
      await tester.pumpAndSettle();
      expect(find.text('Registrar Ascensão'), findsNothing);
    },
  );

  testWidgets(
    'suporta modo usarIconeVoltar no início em RTL sem alça, callback aoFechar customizado e largura 320px sem overflow',
    (tester) async {
      await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.arabe);
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var fechouCustomizado = false;
      await tester.pumpWidget(
        envolver(
          CabecalhoModalAresta(
            titulo:
                'عنوان طويل جدا لاختبار عدم حدوث أي تجاوز أفقي في الشاشات الضيقة',
            exibirAlcaArraste: false,
            usarIconeVoltar: true,
            estiloTitulo: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
            chaveBotaoFechar: const Key('btn_voltar_rtl_teste'),
            aoFechar: () => fechouCustomizado = true,
            acoes: [
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.warning_amber_rounded),
              ),
            ],
          ),
          direcao: TextDirection.rtl,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('alca_arraste_cabecalho_modal')),
        findsNothing,
      );
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      final btnVoltar = find.byKey(const Key('btn_voltar_rtl_teste'));
      final tamanhoBotao = tester.getSize(btnVoltar);
      expect(tamanhoBotao.width, greaterThanOrEqualTo(48.0));
      expect(tamanhoBotao.height, greaterThanOrEqualTo(48.0));

      await tester.tap(btnVoltar);
      expect(fechouCustomizado, isTrue);
    },
  );
}
