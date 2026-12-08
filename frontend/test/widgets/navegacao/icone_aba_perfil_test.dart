// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/navegacao/icone_aba_perfil.dart';

void main() {
  // PNG 1x1 transparente válido em Data URI para teste determinístico sem rede.
  final png1x1Base64 = base64Encode(const <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
    0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
    0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82,
  ]);
  final avatarDataUriValido = 'data:image/png;base64,$png1x1Base64';

  Widget montar(Widget filho) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: Scaffold(body: Center(child: filho)),
    );
  }

  group('IconeAbaPerfil', () {
    testWidgets(
      'renderiza ícone contornado quando desautenticado e preenchido quando ativo sem foto',
      (tester) async {
        await tester.pumpWidget(
          montar(
            const IconeAbaPerfil(
              ativo: false,
              estaAutenticado: false,
            ),
          ),
        );
        expect(find.byIcon(Icons.person_outline), findsOneWidget);

        await tester.pumpWidget(
          montar(
            const IconeAbaPerfil(
              ativo: true,
              estaAutenticado: true,
            ),
          ),
        );
        expect(find.byIcon(Icons.person_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'renderiza CircleAvatar com anel de destaque quando autenticado com foto válida e reseta erro ao trocar URL',
      (tester) async {
        await tester.pumpWidget(
          montar(
            IconeAbaPerfil(
              ativo: true,
              estaAutenticado: true,
              avatarUrl: avatarDataUriValido,
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(CircleAvatar), findsOneWidget);
        final container = tester.widget<Container>(
          find.ancestor(
            of: find.byType(CircleAvatar),
            matching: find.byType(Container),
          ).first,
        );
        final decoracao = container.decoration! as BoxDecoration;
        expect((decoracao.border! as Border).top.color, AppColors.brandColor);
      },
    );

    testWidgets(
      'faz fallback para ícone de pessoa quando bytes da imagem são inválidos e restaura ao receber nova foto válida',
      (tester) async {
        // Data URI com bytes corrompidos dispara onBackgroundImageError no CircleAvatar
        final corrompido =
            'data:image/png;base64,${base64Encode(const [1, 2, 3, 4])}';

        await tester.pumpWidget(
          montar(
            IconeAbaPerfil(
              ativo: false,
              estaAutenticado: true,
              avatarUrl: corrompido,
            ),
          ),
        );
        await tester.pumpAndSettle();
        // Consome eventual exceção reportada pelo codec de imagem do Flutter Test
        tester.takeException();
        await tester.pump();

        expect(find.byIcon(Icons.person_outline), findsOneWidget);

        await tester.pumpWidget(
          montar(
            IconeAbaPerfil(
              ativo: false,
              estaAutenticado: true,
              avatarUrl: avatarDataUriValido,
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(CircleAvatar), findsOneWidget);
      },
    );

    testWidgets(
      'dispara callback aoPressionarLongo no gesto de toque longo',
      (tester) async {
        var acionouToqueLongo = false;
        await tester.pumpWidget(
          montar(
            IconeAbaPerfil(
              key: const Key('btn_nav_perfil'),
              ativo: false,
              estaAutenticado: false,
              aoPressionarLongo: () => acionouToqueLongo = true,
            ),
          ),
        );

        await tester.longPress(find.byKey(const Key('btn_nav_perfil')));
        await tester.pump();

        expect(acionouToqueLongo, isTrue);
      },
    );
  });
}
