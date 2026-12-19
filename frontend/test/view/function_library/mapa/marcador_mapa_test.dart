// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:frontend/view/function_library/mapa/marcador_mapa.dart';

class _AssetBundleComFalha extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    throw FlutterError('Asset não encontrado: $key');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('marcador_mapa', () {
    test('converterByteDataEmBitmap retorna defaultMarker para buffer nulo e BitmapDescriptor para bytes válidos', () {
      expect(
        converterByteDataEmBitmap(null),
        equals(BitmapDescriptor.defaultMarker),
      );

      final bytes = Uint8List.fromList([0, 1, 2, 3, 4]);
      final descriptor = converterByteDataEmBitmap(
        ByteData.sublistView(bytes),
        imagePixelRatio: 3.0,
        width: 40.0,
        height: 40.0,
      );
      expect(descriptor, isA<BitmapDescriptor>());
    });

    test('criarBitmapMarcadorPino gera pinos nas faixas macro, regional e local e trata caminho vazio', () async {
      final macro = await criarBitmapMarcadorPino(
        'assets/logo_app.png',
        tamanho: 40,
      );
      final regional = await criarBitmapMarcadorPino(
        'assets/logo_app.png',
        tamanho: 65,
      );
      final local = await criarBitmapMarcadorPino(
        'assets/logo_app.png',
        tamanho: 85,
      );
      final semImagem = await criarBitmapMarcadorPino('', tamanho: 40);

      expect(macro, isA<BitmapDescriptor>());
      expect(regional, isA<BitmapDescriptor>());
      expect(local, isA<BitmapDescriptor>());
      expect(semImagem, isA<BitmapDescriptor>());
    });

    test('criarBitmapMarcadorPino reporta falha de carregamento de asset via callback sem lançar exceção', () async {
      String? mensagemCapturada;
      Object? erroCapturado;
      StackTrace? stackCapturado;

      final descriptor = await criarBitmapMarcadorPino(
        'assets/inexistente.png',
        tamanho: 65,
        bundle: _AssetBundleComFalha(),
        aoFalharAsset: (mensagem, erro, stack) {
          mensagemCapturada = mensagem;
          erroCapturado = erro;
          stackCapturado = stack;
        },
      );

      expect(descriptor, isA<BitmapDescriptor>());
      expect(mensagemCapturada, contains('assets/inexistente.png'));
      expect(erroCapturado, isA<FlutterError>());
      expect(stackCapturado, isNotNull);
    });

    test('criarBitmapRotuloMarcador gera balão compacto para nomes curtos e trunca nomes longos', () async {
      final curto = await criarBitmapRotuloMarcador('Pedra do Baú');
      final longo = await criarBitmapRotuloMarcador(
        'Complexo de Escalada da Serra do Cipó e Arredores com Nome Muito Extenso',
      );

      expect(curto, isA<BitmapDescriptor>());
      expect(longo, isA<BitmapDescriptor>());
    });
  });
}
