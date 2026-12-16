// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/dicionario_pt.dart';
import 'package:frontend/idioma/modelo_idioma_app.dart';

void main() {
  group('dicionarioPortugues', () {
    test('contém tradução não vazia em português para todas as chaves de ChaveTexto', () {
      expect(dicionarioPortugues.keys.toSet(), equals(ChaveTexto.values.toSet()));
      for (final chave in ChaveTexto.values) {
        expect(
          dicionarioPortugues[chave],
          isNotNull,
          reason: 'Chave ausente em PT: ${chave.name}',
        );
        expect(
          dicionarioPortugues[chave]!.trim(),
          isNotEmpty,
          reason: 'Tradução vazia em PT: ${chave.name}',
        );
      }
    });

    test('mantém chaves de navegação e ações principais fiéis ao português brasileiro', () {
      expect(dicionarioPortugues[ChaveTexto.navInicio], 'INÍCIO');
      expect(dicionarioPortugues[ChaveTexto.navExplorar], 'EXPLORAR');
      expect(dicionarioPortugues[ChaveTexto.navMeusCroquis], 'CROQUIS');
      expect(dicionarioPortugues[ChaveTexto.navComunidade], 'COMUNIDADE');
      expect(dicionarioPortugues[ChaveTexto.navPerfil], 'PERFIL');
      expect(dicionarioPortugues[ChaveTexto.cadVerNaCaderneta], 'Ver na caderneta');
      expect(dicionarioPortugues[ChaveTexto.viaConsensoEmFormacao], 'Em formação');
      expect(
        dicionarioPortugues[ChaveTexto.viaMinimoVotosConsenso],
        'Mínimo de {minimo} votos ({atual}/{minimo})',
      );
      expect(
        dicionarioPortugues[ChaveTexto.cadVotoGrauSomenteCadena],
        contains('cadena'),
      );
      expect(dicionarioPortugues[ChaveTexto.configTitulo], 'Configurações');
      expect(
        dicionarioPortugues[ChaveTexto.authAbrirCroquisOffline],
        'Meus croquis offline',
      );
      expect(
        dicionarioPortugues[ChaveTexto.perfilMeusCroquisOffline],
        'Meus croquis offline',
      );
      expect(
        dicionarioPortugues[ChaveTexto.homeSalvosOfflineTitulo],
        'SALVOS OFFLINE ({n})',
      );
      expect(
        dicionarioPortugues[ChaveTexto.homeVerTodosCroquis],
        'VER TODOS ->',
      );
      expect(
        dicionarioPortugues[ChaveTexto.meusCroquisExplorarBtn],
        'Explorar croquis',
      );
    });
  });
}
