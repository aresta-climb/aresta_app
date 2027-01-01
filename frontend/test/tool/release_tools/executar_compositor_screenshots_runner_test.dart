// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/idiomas_oficiais.dart';

import '../../../tool/release_tools/executar_compositor_screenshots_runner.dart';
import '../../../tool/release_tools/validador_lojas_e_release_notes.dart';

final Uint8List _pngMinimo = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dirTemp;

  setUp(() {
    dirTemp = Directory.systemTemp.createTempSync('runner_compositor_aresta_');
  });

  tearDown(() {
    if (dirTemp.existsSync()) {
      dirTemp.deleteSync(recursive: true);
    }
  });

  test('executarCompositorScreenshots rejeita parâmetros vazios e compõe 90 PNGs em lote', () async {
    expect(
      () => executarCompositorScreenshots(
        dirMetadados: '../lojas/metadados',
        dirBrutos: '',
        dirSaida: '',
        dirFontesApp: 'fonts',
      ),
      throwsA(isA<ArgumentError>()),
    );

    final validacao = validarFichasLojas(Directory('../lojas/metadados'));
    expect(validacao.valido, isTrue, reason: validacao.erros.join('\n'));

    final dirBrutos = Directory('${dirTemp.path}/brutos');
    final dirSaida = Directory('${dirTemp.path}/saida');
    for (final idioma in catalogoIdiomasOficiaisAresta) {
      final pasta = Directory('${dirBrutos.path}/${idioma.codigoBcp47}')
        ..createSync(recursive: true);
      for (final tela in validacao.roteiro!.telas) {
        File('${pasta.path}/${tela.id}.png').writeAsBytesSync(_pngMinimo);
      }
    }

    final total = await executarCompositorScreenshots(
      dirMetadados: '../lojas/metadados',
      dirBrutos: dirBrutos.path,
      dirSaida: dirSaida.path,
      dirFontesApp: 'fonts',
      escalasReduzidasTeste: true,
    );
    expect(total, equals(90));
  });
}
