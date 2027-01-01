// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/identidade_perfil.dart';
import 'package:frontend/data/modelos/origem_foto_perfil.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/midia/seletor_foto_perfil.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/plataforma_seletor_imagem_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ImagePickerPlatform plataformaOriginal;
  late PlataformaSeletorImagemFake pickerFake;
  late AppLoggerFake loggerFake;

  setUp(() {
    plataformaOriginal = ImagePickerPlatform.instance;
    pickerFake = PlataformaSeletorImagemFake();
    ImagePickerPlatform.instance = pickerFake;
    loggerFake = AppLoggerFake();
    AppLogger.instance = loggerFake;
  });

  tearDown(() {
    ImagePickerPlatform.instance = plataformaOriginal;
    SeletorFotoPerfilNativo.redefinirParaTestes();
    AppLogger.resetForTesting();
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

    test('capturarImagemBruta delega corretamente para câmera e galeria nativas com resolução limitada', () async {
      final bytesFoto = Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xE0, 0x09]);
      pickerFake.bytesRetorno = bytesFoto;

      final seletor = SeletorFotoPerfilNativo();
      final bytesGaleria = await seletor.capturarImagemBruta(
        origem: OrigemFotoPerfil.galeria,
      );
      expect(bytesGaleria, equals(bytesFoto));
      expect(pickerFake.ultimaOrigem, ImageSource.gallery);
      expect(pickerFake.ultimasOpcoes?.maxWidth, 2048);
      expect(pickerFake.ultimasOpcoes?.maxHeight, 2048);
      expect(pickerFake.ultimasOpcoes?.imageQuality, 95);

      final bytesCamera = await seletor.capturarImagemBruta(
        origem: OrigemFotoPerfil.camera,
      );
      expect(bytesCamera, equals(bytesFoto));
      expect(pickerFake.ultimaOrigem, ImageSource.camera);
    });

    test('capturarImagemBruta retorna null em cancelamento, arquivo vazio, MissingPluginException e PlatformException (com logAviso)', () async {
      final seletor = SeletorFotoPerfilNativo();

      pickerFake.bytesRetorno = null;
      expect(await seletor.capturarImagemBruta(), isNull);

      pickerFake.bytesRetorno = Uint8List(0);
      expect(await seletor.capturarImagemBruta(), isNull);

      pickerFake.erroSimulado = MissingPluginException('sem plugin');
      expect(await seletor.capturarImagemBruta(), isNull);
      expect(loggerFake.recordedWarnings, isEmpty);

      pickerFake.erroSimulado = PlatformException(
        code: 'camera_access_denied',
        message: 'Permissão negada',
      );
      expect(
        await seletor.capturarImagemBruta(origem: OrigemFotoPerfil.camera),
        isNull,
      );
      expect(loggerFake.recordedWarnings, isNotEmpty);
      expect(loggerFake.recordedErrors, isEmpty);
    });

    test('suporta capturadorImagem customizado injetado (ex.: Smoke CI)', () async {
      final bytesInjetados = Uint8List.fromList(<int>[7, 8, 9]);
      OrigemFotoPerfil? origemRecebida;
      final seletor = SeletorFotoPerfilNativo(
        capturadorImagem: (origem) async {
          origemRecebida = origem;
          return bytesInjetados;
        },
      );

      final resultado = await seletor.capturarImagemBruta(
        origem: OrigemFotoPerfil.camera,
      );
      expect(resultado, equals(bytesInjetados));
      expect(origemRecebida, OrigemFotoPerfil.camera);
      expect(pickerFake.origensSolicitadas, isEmpty);
    });

    test('converterBytesParaWebp e converterBytesParaDataUriWebp preservam WebP válido <= 512 KB e convertem outros formatos', () async {
      final bytesWebpValido = Uint8List.fromList(const <int>[
        0x52, 0x49, 0x46, 0x46, 0x24, 0x00, 0x00, 0x00,
        0x57, 0x45, 0x42, 0x50, 0x01, 0x02,
      ]);
      final bytesConvertidos = Uint8List.fromList(const <int>[
        0x52, 0x49, 0x46, 0x46, 0x10, 0x00, 0x00, 0x00,
        0x57, 0x45, 0x42, 0x50, 0xAA,
      ]);

      final seletorComConversor = SeletorFotoPerfilNativo(
        conversorWebp: (_) async => bytesConvertidos,
      );
      expect(
        await seletorComConversor.converterBytesParaWebp(bytesWebpValido),
        equals(bytesWebpValido),
      );
      expect(
        await seletorComConversor.converterBytesParaDataUriWebp(bytesWebpValido),
        equals('data:image/webp;base64,${base64Encode(bytesWebpValido)}'),
      );

      // WebP acima de 512 KB aciona recomprimidor
      final webpAcimaLimite = Uint8List(limiteBytesAvatarWebp + 16);
      webpAcimaLimite.setRange(0, bytesWebpValido.length, bytesWebpValido);
      expect(
        await seletorComConversor.converterBytesParaWebp(webpAcimaLimite),
        equals(bytesConvertidos),
      );

      // JPEG convertido para WebP em Data URI
      final bytesJpeg = Uint8List.fromList(const <int>[0xFF, 0xD8, 0xFF, 0xE0]);
      expect(
        await seletorComConversor.converterBytesParaDataUriWebp(bytesJpeg),
        equals('data:image/webp;base64,${base64Encode(bytesConvertidos)}'),
      );

      // Contêiner RIFF não-WebP + conversor retornando vazio preserva bytes originais
      final bytesRiffWave = Uint8List.fromList(const <int>[
        0x52, 0x49, 0x46, 0x46, 0x24, 0x00, 0x00, 0x00,
        0x57, 0x41, 0x56, 0x45, 0x01, 0x02,
      ]);
      final seletorVazio = SeletorFotoPerfilNativo(
        conversorWebp: (_) async => Uint8List(0),
      );
      expect(
        await seletorVazio.converterBytesParaWebp(bytesRiffWave),
        equals(bytesRiffWave),
      );

      // Ambiente headless sem plugin FlutterImageCompress (MissingPluginException) preserva bytes originais sem logError
      final seletorPadrao = SeletorFotoPerfilNativo();
      expect(
        await seletorPadrao.converterBytesParaWebp(bytesJpeg),
        equals(bytesJpeg),
      );
      expect(loggerFake.recordedErrors, isEmpty);

      // Erro inesperado no conversor registra logAviso e preserva bytes originais
      final seletorErro = SeletorFotoPerfilNativo(
        conversorWebp: (_) async => throw StateError('codec corrompido'),
      );
      expect(
        await seletorErro.converterBytesParaWebp(bytesJpeg),
        equals(bytesJpeg),
      );
      expect(loggerFake.recordedWarnings, isNotEmpty);
      expect(loggerFake.recordedErrors, isEmpty);
    });
  });
}
