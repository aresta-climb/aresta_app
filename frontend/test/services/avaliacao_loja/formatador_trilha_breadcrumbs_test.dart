// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/avaliacao_loja/formatador_trilha_breadcrumbs.dart';

void main() {
  group('FormatadorTrilhaBreadcrumbs', () {
    test('retorna "nenhuma" quando o buffer está vazio ou só possui acao_avaliacao_loja', () {
      expect(formatarTrilhaBreadcrumbs(const []), 'nenhuma');
      expect(
        formatarTrilhaBreadcrumbs([
          {'evento': 'acao_avaliacao_loja', 'parametros': {'acao': 'suprimido_elegivel'}},
          {'evento': '   ', 'parametros': <String, dynamic>{}},
        ]),
        'nenhuma',
      );
    });

    test('monta tokens evento e evento:acao em ordem cronológica excluindo acao_avaliacao_loja', () {
      final trilha = formatarTrilhaBreadcrumbs([
        {'evento': 'navegar_aba', 'parametros': {'acao': 'explorar'}},
        {'evento': 'acao_avaliacao_loja', 'parametros': {'acao': 'suprimido_elegivel'}},
        {'evento': 'acao_croqui', 'parametros': {'acao': 'abrir_croqui'}},
        {'evento': 'abrir_setor', 'parametros': <String, dynamic>{}},
        {'evento': 'acao_escalada', 'parametros': {'acao': 'salvar cadena'}},
      ]);

      expect(
        trilha,
        'navegar_aba:explorar>acao_croqui:abrir_croqui>abrir_setor>acao_escalada:salvar_cadena',
      );
      expect(trilha.length, lessThanOrEqualTo(100));
    });

    test('omite :acao quando o parâmetro acao excede 32 caracteres ou não é texto válido', () {
      final trilha = formatarTrilhaBreadcrumbs([
        {'evento': 'evento_a', 'parametros': {'acao': 'a' * 33}},
        {'evento': 'evento_b', 'parametros': {'acao': 123}},
        {'evento': 'evento_c', 'parametros': {'acao': '   '}},
        {'evento': 'evento_d', 'parametros': {'acao': 'b' * 32}},
      ]);

      expect(trilha, 'evento_a>evento_b>evento_c>evento_d:${'b' * 32}');
    });

    test('preserva os eventos mais recentes respeitando estritamente o limite de 100 caracteres', () {
      final entradas = List.generate(
        15,
        (i) => <String, dynamic>{
          'evento': 'acao_croqui',
          'parametros': {'acao': 'passo_$i'},
        },
      );

      final trilha = formatarTrilhaBreadcrumbs(entradas);
      expect(trilha.length, lessThanOrEqualTo(100));
      expect(trilha, endsWith('acao_croqui:passo_14'));
      expect(trilha, contains('acao_croqui:passo_13>acao_croqui:passo_14'));
      expect(trilha.startsWith('>'), isFalse);
      // Nenhum token antigo quebrado no meio
      for (final segmento in trilha.split('>')) {
        expect(segmento, startsWith('acao_croqui:passo_'));
      }
    });

    test('trunca o token mais recente quando ele sozinho excede o limite de caracteres', () {
      final trilha = formatarTrilhaBreadcrumbs(
        [
          {'evento': 'evento_anterior', 'parametros': <String, dynamic>{}},
          {'evento': 'x' * 130, 'parametros': <String, dynamic>{}},
        ],
        limiteCaracteres: 100,
      );

      expect(trilha.length, 100);
      expect(trilha, 'x' * 100);
    });
  });
}
