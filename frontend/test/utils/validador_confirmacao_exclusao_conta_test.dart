// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/utils/validador_confirmacao_exclusao_conta.dart';

void main() {
  group('resolverAlvoConfirmacaoExclusao', () {
    test(
      'seleciona o nome público aparado quando contém caracteres textuais digitáveis',
      () {
        final alvo = resolverAlvoConfirmacaoExclusao(
          nomePublico: '  João Magalhães 🧗‍♂️  ',
          palavraChaveFallback: 'EXCLUIR',
        );

        expect(alvo.modo, ModoConfirmacaoExclusao.nomePublico);
        expect(alvo.usaPalavraChaveFallback, isFalse);
        expect(alvo.textoExibicao, 'João Magalhães 🧗‍♂️');
      },
    );

    test(
      'usa palavra-chave de fallback quando o nome público contém apenas emojis',
      () {
        final alvo = resolverAlvoConfirmacaoExclusao(
          nomePublico: '🧗‍♂️ ⛰️ 🇧🇷',
          palavraChaveFallback: 'EXCLUIR',
        );

        expect(alvo.modo, ModoConfirmacaoExclusao.palavraChaveFallback);
        expect(alvo.usaPalavraChaveFallback, isTrue);
        expect(alvo.textoExibicao, 'EXCLUIR');
      },
    );

    test(
      'usa palavra-chave de fallback quando o nome público está vazio ou só com espaços',
      () {
        final alvo = resolverAlvoConfirmacaoExclusao(
          nomePublico: '   ',
          palavraChaveFallback: '  DELETE  ',
        );

        expect(alvo.modo, ModoConfirmacaoExclusao.palavraChaveFallback);
        expect(alvo.usaPalavraChaveFallback, isTrue);
        expect(alvo.textoExibicao, 'DELETE');
      },
    );
  });

  group('confirmacaoExclusaoCorresponde', () {
    test(
      'aceita correspondência ignorando maiúsculas, minúsculas e espaços extras',
      () {
        final alvo = resolverAlvoConfirmacaoExclusao(
          nomePublico: 'Renato Silva',
          palavraChaveFallback: 'EXCLUIR',
        );

        expect(
          confirmacaoExclusaoCorresponde(
            textoDigitado: '  renato   SILVA ',
            alvo: alvo,
          ),
          isTrue,
        );
      },
    );

    test(
      'ignora acentos pré-compostos e diacríticos combinantes Unicode nos dois lados',
      () {
        final alvo = resolverAlvoConfirmacaoExclusao(
          nomePublico: 'João Cláudio Weiß Ção',
          palavraChaveFallback: 'EXCLUIR',
        );

        // Sem acentos
        expect(
          confirmacaoExclusaoCorresponde(
            textoDigitado: 'joao claudio weiss cao',
            alvo: alvo,
          ),
          isTrue,
        );

        // Com acentos parciais e forma NFD combinante (a + U+0303)
        expect(
          confirmacaoExclusaoCorresponde(
            textoDigitado: 'Joa\u0303o Cláudio Weiß C\u0327a\u0303o',
            alvo: alvo,
          ),
          isTrue,
        );
      },
    );

    test(
      'aceita omitir emojis originais e colapsar espaços resultantes no meio do nome',
      () {
        final alvo = resolverAlvoConfirmacaoExclusao(
          nomePublico: 'João 🧗‍♂️ Silva ⛰️',
          palavraChaveFallback: 'EXCLUIR',
        );

        expect(
          confirmacaoExclusaoCorresponde(
            textoDigitado: 'joao silva',
            alvo: alvo,
          ),
          isTrue,
        );
      },
    );

    test(
      'aceita digitar todos ou parte dos emojis originais inclusive variando seletor FE0F',
      () {
        final alvo = resolverAlvoConfirmacaoExclusao(
          nomePublico: 'Ana 🧗🏽‍♀️ ⛰️ 🇧🇷 1️⃣',
          palavraChaveFallback: 'EXCLUIR',
        );

        expect(
          confirmacaoExclusaoCorresponde(
            textoDigitado: 'ana 🧗🏽‍♀️ ⛰ 🇧🇷 1\u20E3',
            alvo: alvo,
          ),
          isTrue,
        );

        expect(
          confirmacaoExclusaoCorresponde(
            textoDigitado: 'ana ⛰️ 1️⃣',
            alvo: alvo,
          ),
          isTrue,
        );
      },
    );

    test(
      'rejeita qualquer emoji adicionado que não exista no nome original',
      () {
        final alvoComEmoji = resolverAlvoConfirmacaoExclusao(
          nomePublico: 'João 🧗‍♂️',
          palavraChaveFallback: 'EXCLUIR',
        );
        final alvoSemEmoji = resolverAlvoConfirmacaoExclusao(
          nomePublico: 'Renato Magalhães',
          palavraChaveFallback: 'EXCLUIR',
        );

        expect(
          confirmacaoExclusaoCorresponde(
            textoDigitado: 'joao 😈',
            alvo: alvoComEmoji,
          ),
          isFalse,
        );
        expect(
          confirmacaoExclusaoCorresponde(
            textoDigitado: 'renato magalhaes ⛰️',
            alvo: alvoSemEmoji,
          ),
          isFalse,
        );
      },
    );

    test('rejeita repetição de emoji além da quantidade do nome original', () {
      final alvo = resolverAlvoConfirmacaoExclusao(
        nomePublico: 'João 🧗‍♂️',
        palavraChaveFallback: 'EXCLUIR',
      );

      expect(
        confirmacaoExclusaoCorresponde(
          textoDigitado: 'joao 🧗‍♂️ 🧗‍♂️',
          alvo: alvo,
        ),
        isFalse,
      );
    });

    test('rejeita texto vazio ou diferente do nome esperado', () {
      final alvo = resolverAlvoConfirmacaoExclusao(
        nomePublico: 'Maria Escaladora',
        palavraChaveFallback: 'EXCLUIR',
      );

      expect(
        confirmacaoExclusaoCorresponde(textoDigitado: '', alvo: alvo),
        isFalse,
      );
      expect(
        confirmacaoExclusaoCorresponde(
          textoDigitado: 'Maria Escalador',
          alvo: alvo,
        ),
        isFalse,
      );
    });

    test(
      'valida palavra-chave de fallback sem aceitar vazio nem emoji extra quando nome só tem emojis',
      () {
        final alvo = resolverAlvoConfirmacaoExclusao(
          nomePublico: '🧗‍♂️⛰️',
          palavraChaveFallback: 'LÖSCHEN',
        );

        expect(
          confirmacaoExclusaoCorresponde(textoDigitado: '', alvo: alvo),
          isFalse,
        );
        expect(
          confirmacaoExclusaoCorresponde(textoDigitado: '🧗‍♂️⛰️', alvo: alvo),
          isFalse,
        );
        expect(
          confirmacaoExclusaoCorresponde(textoDigitado: 'loschen', alvo: alvo),
          isTrue,
        );
        expect(
          confirmacaoExclusaoCorresponde(
            textoDigitado: 'loschen ⛰️',
            alvo: alvo,
          ),
          isFalse,
        );
      },
    );

    test('preserva dígitos comuns que não são keycaps emoji', () {
      final alvo = resolverAlvoConfirmacaoExclusao(
        nomePublico: 'Escalador 10',
        palavraChaveFallback: 'EXCLUIR',
      );

      expect(
        confirmacaoExclusaoCorresponde(
          textoDigitado: 'escalador 10',
          alvo: alvo,
        ),
        isTrue,
      );
      expect(
        confirmacaoExclusaoCorresponde(
          textoDigitado: 'escalador 1',
          alvo: alvo,
        ),
        isFalse,
      );
    });

    test('retorna falso se o alvo recebido possuir texto de exibição vazio', () {
      const alvoVazio = AlvoConfirmacaoExclusao(
        modo: ModoConfirmacaoExclusao.palavraChaveFallback,
        textoExibicao: '',
      );

      expect(
        confirmacaoExclusaoCorresponde(textoDigitado: '', alvo: alvoVazio),
        isFalse,
      );
    });
  });
}
