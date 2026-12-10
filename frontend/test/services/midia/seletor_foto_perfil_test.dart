// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/identidade_perfil.dart';
import 'package:frontend/services/midia/seletor_foto_perfil.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const canal = MethodChannel('app.escalada.croquis/seletor_midia');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canal, null);
    SeletorFotoPerfilNativo.redefinirParaTestes();
  });

  group('SeletorFotoPerfilNativo', () {
    test('expõe instância singleton configurável e redefinível para testes', () {
      final padrao = SeletorFotoPerfilNativo.instancia;
      final custom = SeletorFotoPerfilNativo();
      SeletorFotoPerfilNativo.instancia = custom;
      expect(identical(SeletorFotoPerfilNativo.instancia, custom), isTrue);

      SeletorFotoPerfilNativo.redefinirParaTestes();
      expect(identical(SeletorFotoPerfilNativo.instancia, custom), isFalse);
      expect(SeletorFotoPerfilNativo.instancia, isA<SeletorFotoPerfil>());
      expect(padrao, isA<SeletorFotoPerfil>());
    });

    test('retorna bytes WebP e Data URI WebP base64 quando o canal nativo devolve WebP <= 512 KB ou converte JPEG / WebP acima do limite', () async {
      final bytesWebpNativo = Uint8List.fromList([
        0x52, 0x49, 0x46, 0x46, 0x24, 0x00, 0x00, 0x00,
        0x57, 0x45, 0x42, 0x50, 0x01, 0x02,
      ]);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (call) async {
            if (call.method == 'selecionarFotoPerfil') {
              return bytesWebpNativo;
            }
            return null;
          });

      final seletor = SeletorFotoPerfilNativo();
      expect(await seletor.selecionarFotoWebpBytes(), equals(bytesWebpNativo));
      expect(
        await seletor.selecionarFotoComoDataUri(),
        equals('data:image/webp;base64,${base64Encode(bytesWebpNativo)}'),
      );

      // WebP acima de 512 KB aciona recomprimidor
      final webpAcimaLimite = Uint8List(limiteBytesAvatarWebp + 16);
      webpAcimaLimite.setRange(0, bytesWebpNativo.length, bytesWebpNativo);
      final bytesConvertidos = Uint8List.fromList([
        0x52, 0x49, 0x46, 0x46, 0x10, 0x00, 0x00, 0x00,
        0x57, 0x45, 0x42, 0x50, 0xAA,
      ]);
      final seletorComConversor = SeletorFotoPerfilNativo(
        conversorWebp: (_) async => bytesConvertidos,
      );
      expect(
        await seletorComConversor.converterBytesParaWebp(webpAcimaLimite),
        equals(bytesConvertidos),
      );

      // JPEG convertido para WebP
      final bytesJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x01, 0x02]);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (_) async => bytesJpeg);

      expect(
        await seletorComConversor.selecionarFotoComoDataUri(),
        equals('data:image/webp;base64,${base64Encode(bytesConvertidos)}'),
      );

      // Fallback seguro quando o plugin nativo não está registrado em ambiente headless de teste
      expect(
        await seletor.selecionarFotoComoDataUri(),
        equals('data:image/webp;base64,${base64Encode(bytesJpeg)}'),
      );
    });

    test('distingue contêineres RIFF não-WebP e preserva bytes originais quando o conversor devolve lista vazia', () async {
      final bytesRiffWave = Uint8List.fromList([
        0x52, 0x49, 0x46, 0x46, 0x24, 0x00, 0x00, 0x00,
        0x57, 0x41, 0x56, 0x45, 0x01, 0x02,
      ]);
      var conversorAcionado = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (_) async => bytesRiffWave);

      final seletorVazio = SeletorFotoPerfilNativo(
        conversorWebp: (_) async {
          conversorAcionado = true;
          return Uint8List(0);
        },
      );
      final resultado = await seletorVazio.selecionarFotoComoDataUri();
      expect(conversorAcionado, isTrue);
      expect(
        resultado,
        equals('data:image/webp;base64,${base64Encode(bytesRiffWave)}'),
      );
    });

    test('retorna null quando o usuário cancela a seleção, bytes vêm vazios ou ocorre exceção de plataforma', () async {
      final seletor = SeletorFotoPerfilNativo();

      expect(await seletor.selecionarFotoComoDataUri(), isNull);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (_) async => null);
      expect(await seletor.selecionarFotoComoDataUri(), isNull);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (_) async => Uint8List(0));
      expect(await seletor.selecionarFotoComoDataUri(), isNull);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            canal,
            (_) async => throw PlatformException(code: 'ERRO_GALERIA'),
          );
      expect(await seletor.selecionarFotoComoDataUri(), isNull);
    });
  });
}
