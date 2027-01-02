// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/origem_foto_perfil.dart';

void main() {
  group('OrigemFotoPerfil e AcaoFotoPerfil', () {
    test('expõe as duas origens de captura suportadas (galeria e câmera)', () {
      expect(
        OrigemFotoPerfil.values,
        equals(const <OrigemFotoPerfil>[
          OrigemFotoPerfil.galeria,
          OrigemFotoPerfil.camera,
        ]),
      );
    });

    test('converte ações de captura em OrigemFotoPerfil e devolve null para remoção', () {
      expect(AcaoFotoPerfil.camera.origemCaptura, OrigemFotoPerfil.camera);
      expect(AcaoFotoPerfil.galeria.origemCaptura, OrigemFotoPerfil.galeria);
      expect(AcaoFotoPerfil.remover.origemCaptura, isNull);
    });
  });
}
