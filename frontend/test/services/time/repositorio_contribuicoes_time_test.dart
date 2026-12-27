// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/time/repositorio_contribuicoes_time.dart';
import '../../fakes/asset_bundle_fake.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'carrega o asset real embarcado com as 4 pessoas, períodos corretos, resumos nos 9 idiomas e links HTTPS válidos',
    () async {
      final conjunto = await RepositorioContribuicoesTime().carregar();

      expect(
        conjunto.membros.map((m) => m.id),
        ['eduardo', 'evandro', 'lorena', 'renato'],
      );
      for (final m in conjunto.membros) {
        expect(m.areas, isNotEmpty, reason: m.nome);
        for (final idioma in IdiomaApp.values) {
          expect(m.resumoNoIdioma(idioma), isNotEmpty, reason: m.nome);
        }
        for (final url in [m.linkedin, m.github].where((u) => u.isNotEmpty)) {
          expect(Uri.parse(url).scheme, 'https', reason: url);
        }
      }
      expect(conjunto.membroPorId('eduardo').emAtividade, isTrue);
      expect(conjunto.membroPorId('renato').emAtividade, isTrue);
      expect(conjunto.membroPorId('evandro').emAtividade, isFalse);
      expect(conjunto.membroPorId('lorena').emAtividade, isFalse);
    },
  );

  test('falha explicitamente quando o asset está corrompido', () async {
    final repositorio = RepositorioContribuicoesTime(
      bundle: AssetBundleFake(textoPadrao: '{"gerado_em": "x", "membros": []}'),
    );
    await expectLater(repositorio.carregar(), throwsFormatException);
  });
}
