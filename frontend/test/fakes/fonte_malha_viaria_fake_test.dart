// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'fonte_malha_viaria_fake.dart';

void main() {
  group('FonteMalhaViariaFake', () {
    test('retorna versão e snapshot configurados contabilizando chamadas', () async {
      final fake = FonteMalhaViariaFake(versaoRemota: 'hash-42');

      expect(await fake.consultarVersaoRemota(), 'hash-42');
      final snap = await fake.buscarSnapshotRemoto();
      expect(snap.versaoHash, 'hash-42');
      expect(fake.chamadasConsultarVersao, 1);
      expect(fake.chamadasBuscarSnapshot, 1);
    });

    test('propaga erros determinísticos em versão e download do snapshot', () async {
      final erroVersao = StateError('erro versao');
      final erroSnap = StateError('erro snap');
      final fake = FonteMalhaViariaFake(
        erroAoConsultarVersao: erroVersao,
        erroAoBuscarSnapshot: erroSnap,
      );

      await expectLater(fake.consultarVersaoRemota(), throwsA(same(erroVersao)));
      await expectLater(fake.buscarSnapshotRemoto(), throwsA(same(erroSnap)));
    });
  });
}
