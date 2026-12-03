// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/time/repositorio_contribuicoes_time.dart';

/// Fronteira externa (bundle de assets) com conteúdo determinístico corrompido.
class _BundleConteudoFixo extends CachingAssetBundle {
  final String conteudo;
  _BundleConteudoFixo(this.conteudo);

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(conteudo.codeUnits));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'carrega o asset real embarcado com as 4 pessoas, links HTTPS válidos e contribuições do git e da equipe',
    () async {
      final conjunto = await RepositorioContribuicoesTime().carregar();

      expect(
        conjunto.membros.map((m) => m.id),
        ['eduardo', 'evandro', 'lorena', 'renato'],
      );
      for (final m in conjunto.membros) {
        expect(m.contribuicoes, isNotEmpty, reason: m.nome);
        for (final url in [m.linkedin, m.github].where((u) => u.isNotEmpty)) {
          expect(Uri.parse(url).scheme, 'https', reason: url);
        }
      }
      expect(conjunto.membroPorId('eduardo').contribuicoesDatadas, isNotEmpty);
      expect(conjunto.membroPorId('lorena').contribuicoesSemData, isNotEmpty);
    },
  );

  test('falha explicitamente quando o asset está corrompido', () async {
    final repositorio = RepositorioContribuicoesTime(
      bundle: _BundleConteudoFixo('{"gerado_em": "x", "membros": []}'),
    );
    await expectLater(repositorio.carregar(), throwsFormatException);
  });
}
