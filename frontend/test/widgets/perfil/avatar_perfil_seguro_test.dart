// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/widgets/perfil/avatar_perfil_seguro.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // PNG transparente 1x1 válido para testes determinísticos de MemoryImage
  final png1x1Base64 = base64Encode(const [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  group('construirProvedorAvatarPerfil', () {
    test('resolve Data URI base64 válida em MemoryImage e URL HTTP/HTTPS em NetworkImage', () {
      expect(
        construirProvedorAvatarPerfil('data:image/png;base64,$png1x1Base64'),
        isA<MemoryImage>(),
      );
      expect(
        construirProvedorAvatarPerfil('http://localhost/avatar.png'),
        isA<NetworkImage>(),
      );
      expect(
        construirProvedorAvatarPerfil('https://lh3.googleusercontent.com/a/f.jpg'),
        isA<NetworkImage>(),
      );
    });

    test('retorna null para entradas vazias, Data URI corrompida/vazia ou esquema não suportado', () {
      expect(construirProvedorAvatarPerfil(null), isNull);
      expect(construirProvedorAvatarPerfil('   '), isNull);
      expect(construirProvedorAvatarPerfil('data:image/png;base64'), isNull);
      expect(construirProvedorAvatarPerfil('data:image/png;base64,'), isNull);
      expect(
        construirProvedorAvatarPerfil('data:image/jpeg;base64,:::invalido:::'),
        isNull,
      );
      expect(construirProvedorAvatarPerfil('ftp://invalido'), isNull);
    });
  });

  group('AvatarPerfilSeguro', () {
    testWidgets('renderiza ícone de fallback quando avatarUrl é nulo ou vazio', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AvatarPerfilSeguro(
              avatarUrl: null,
              radius: 28,
              backgroundColor: Colors.black,
              iconeFallback: Icons.person,
              tamanhoIconeFallback: 24,
              corIconeFallback: Colors.white,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.person), findsOneWidget);
      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundImage, isNull);
    });

    testWidgets('exibe fallback de ícone quando imagem remota falha e restaura ao atualizar avatarUrl', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AvatarPerfilSeguro(
              avatarUrl:
                  'https://serving.arestaclimb.com/perfil/aut00000000001/avatar.webp',
              radius: 40,
              backgroundColor: Colors.black,
              iconeFallback: Icons.person,
              tamanhoIconeFallback: 42,
              corIconeFallback: Colors.white,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.person), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AvatarPerfilSeguro(
              avatarUrl: 'data:image/png;base64,$png1x1Base64',
              radius: 40,
              backgroundColor: Colors.black,
              iconeFallback: Icons.person,
              tamanhoIconeFallback: 42,
              corIconeFallback: Colors.white,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.person), findsNothing);
      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundImage, isA<MemoryImage>());
    });
  });
}
