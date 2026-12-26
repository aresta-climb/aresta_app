// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/clima/carregador_ativos_globo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(CarregadorAtivosGlobo.limparCachesParaTestes);

  group('CarregadorAtivosGlobo', () {
    test('carrega e memoriza malha geográfica e textura NASA com deduplicação concorrente e bypass opcional de cache', () async {
      CarregadorAtivosGlobo.limparCachesParaTestes();
      expect(CarregadorAtivosGlobo.cacheMalhaMemoria, isNull);
      expect(CarregadorAtivosGlobo.cacheTexturaMemoria, isNull);

      final malha = await CarregadorAtivosGlobo.carregarMalha();
      expect(malha.estados, hasLength(27));
      expect(CarregadorAtivosGlobo.cacheMalhaMemoria, same(malha));
      expect(await CarregadorAtivosGlobo.carregarMalha(), same(malha));

      final malhaSemCache = await CarregadorAtivosGlobo.carregarMalha(
        usarCache: false,
      );
      expect(identical(malhaSemCache, malha), isFalse);

      final concorrentes = await Future.wait([
        CarregadorAtivosGlobo.carregarTexturaNasa(larguraAlvo: 512),
        CarregadorAtivosGlobo.carregarTexturaNasa(larguraAlvo: 512),
      ]);
      final textura = concorrentes.first;
      expect(concorrentes.last, same(textura));
      expect(textura.width, equals(512));
      expect(CarregadorAtivosGlobo.cacheTexturaMemoria, same(textura));

      final emCache = await CarregadorAtivosGlobo.carregarTexturaNasa();
      expect(emCache, same(textura));

      final semCache = await CarregadorAtivosGlobo.carregarTexturaNasa(
        usarCache: false,
        larguraAlvo: 256,
      );
      expect(semCache.width, equals(256));
    });
  });
}
