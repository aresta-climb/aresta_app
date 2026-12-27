// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/view/view_models/resolvedor_midia_view_model.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import '../../fakes/app_logger_fake.dart';

class _PathProviderMidiaFake extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String caminho;
  _PathProviderMidiaFake(this.caminho);

  @override
  Future<String?> getApplicationDocumentsPath() async => caminho;

  @override
  Future<String?> getTemporaryPath() async => '$caminho/temp';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dirTemp;
  late PathProviderPlatform pathOriginal;

  setUp(() async {
    pathOriginal = PathProviderPlatform.instance;
    dirTemp = await Directory.systemTemp.createTemp('resolvedor_midia_vm_');
    PathProviderPlatform.instance = _PathProviderMidiaFake(dirTemp.path);
    EditorDeCroqui();
    AppLogger.instance = AppLoggerFake();
  });

  tearDown(() async {
    PathProviderPlatform.instance = pathOriginal;
    if (dirTemp.existsSync()) {
      await dirTemp.delete(recursive: true);
    }
  });

  test('ResolvedorMidiaViewModel resolve imagem local e pré-carrega arquivo em disco', () async {
    final png1x1 = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    final pastaMidia = Directory('${dirTemp.path}/downloads/pico_teste/media');
    await pastaMidia.create(recursive: true);
    final arquivoImg = File('${pastaMidia.path}/capa.png');
    await arquivoImg.writeAsBytes(png1x1);

    final provedor = await ResolvedorMidiaViewModel.resolver(
      picoId: 'pico_teste',
      caminho: 'media/capa.png',
      larguraAlvo: 120,
    );
    expect(provedor, isNotNull);

    final arquivoPrecarregado = await ResolvedorMidiaViewModel.preCarregarNoDisco(
      picoId: 'pico_teste',
      caminho: 'media/capa.png',
    );
    expect(arquivoPrecarregado?.existsSync(), isTrue);
  });
}
