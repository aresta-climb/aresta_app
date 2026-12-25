// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:frontend/services/firebase/redator_eventos_sentry.dart';

void main() {
  group('RedatorEventosSentry - Redação de Texto e Estruturas', () {
    test('mascara Bearer token, JWT avulso, refresh_token, access_token e apikey em texto livre', () {
      const jwtFalso =
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.'
          'eyJzdWIiOiIxMjM0NTY3ODkwIiwiZW1haWwiOiJ1c2VyQGV4YW1wbGUuY29tIn0.'
          'SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c';
      const entrada =
          'Falha HTTP 401 com Authorization: Bearer $jwtFalso, '
          'jwt_solto=$jwtFalso, refresh_token=rt_segredo_9988&access_token="at_12345" '
          'apikey: sb_secret_abc';

      final resultado = RedatorEventosSentry.redigirTexto(entrada);

      expect(resultado, isNot(contains('eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9')));
      expect(resultado, isNot(contains('rt_segredo_9988')));
      expect(resultado, isNot(contains('at_12345')));
      expect(resultado, isNot(contains('sb_secret_abc')));
      expect(resultado, contains('Bearer [REDACTED]'));
      expect(resultado, contains('[JWT_REDACTED]'));
      expect(resultado, contains('[TOKEN_REDACTED]'));
    });

    test('mascara endereços de e-mail e códigos de sessão de previa.arestaclimb.com preservando rotas públicas', () {
      const entrada =
          'Erro ao sincronizar conta escalador.teste+vip@dominio.com.br '
          'na sessão https://previa.arestaclimb.com/K9X2-P83A/indice.binarypb '
          'ou resumo https://previa.arestaclimb.com/resumo/pr0042abc e deep link '
          'aresta://previa/m7q9x1z2 mas mantendo https://previa.arestaclimb.com/health '
          'e https://previa.arestaclimb.com/sessoes intactos';

      final resultado = RedatorEventosSentry.redigirTexto(entrada);

      expect(resultado, isNot(contains('escalador.teste+vip@dominio.com.br')));
      expect(resultado, contains('[EMAIL_REDACTED]'));
      expect(resultado, isNot(contains('K9X2-P83A')));
      expect(resultado, isNot(contains('pr0042abc')));
      expect(resultado, isNot(contains('m7q9x1z2')));
      expect(
        resultado,
        contains('https://previa.arestaclimb.com/[CODIGO_PREVIA_REDACTED]/indice.binarypb'),
      );
      expect(
        resultado,
        contains('https://previa.arestaclimb.com/resumo/[CODIGO_PREVIA_REDACTED]'),
      );
      expect(resultado, contains('aresta://previa/[CODIGO_PREVIA_REDACTED]'));
      expect(resultado, contains('https://previa.arestaclimb.com/health'));
      expect(resultado, contains('https://previa.arestaclimb.com/sessoes'));
    });

    test('redige recursivamente mapas, listas e chaves sensíveis preservando tipos primitivos', () {
      final estrutura = <String, dynamic>{
        'Authorization': 'Bearer segredo_curto',
        'refresh_token': 'rt_valor',
        'cookie': 'sb-token=xyz',
        'email': 'ana@aresta.cc',
        'status': 500,
        'ativo': true,
        'nulo': null,
        'aninhado': {
          'mensagem': 'Falha para bruno@escalada.org',
          'itens': [
            'https://previa.arestaclimb.com/ABCD1234/catalogo.db',
            42,
          ],
        },
      };

      final redigido =
          RedatorEventosSentry.redigirEstrutura(estrutura) as Map<String, dynamic>;

      expect(redigido['Authorization'], equals('[REDACTED]'));
      expect(redigido['refresh_token'], equals('[REDACTED]'));
      expect(redigido['cookie'], equals('[REDACTED]'));
      expect(redigido['email'], equals('[REDACTED]'));
      expect(redigido['status'], equals(500));
      expect(redigido['ativo'], isTrue);
      expect(redigido['nulo'], isNull);
      final aninhado = redigido['aninhado'] as Map<String, dynamic>;
      expect(aninhado['mensagem'], equals('Falha para [EMAIL_REDACTED]'));
      expect(
        (aninhado['itens'] as List<dynamic>).first,
        equals('https://previa.arestaclimb.com/[CODIGO_PREVIA_REDACTED]/catalogo.db'),
      );
      expect((aninhado['itens'] as List<dynamic>).last, equals(42));
    });
  });

  group('RedatorEventosSentry - SentryEvent e Breadcrumb', () {
    test('higieniza SentryEvent completo (mensagem, exceções, request, breadcrumbs, contextos, tags e usuário)', () {
      final contextos = Contexts();
      contextos['contexto_erro'] = {
        'detalhe': 'Erro com refresh_token=tok_ctx e carlos@aresta.cc',
        'Authorization': 'Bearer abc',
      };

      final evento = SentryEvent(
        message: SentryMessage(
          'Falha para maria@aresta.cc',
          template: 'Falha %s em https://previa.arestaclimb.com/ZXCV9876/meta',
          params: ['maria@aresta.cc', 200],
        ),
        exceptions: [
          SentryException(
            type: 'HttpException',
            value: '401 Bearer super_secreto_token para maria@aresta.cc',
          ),
        ],
        request: SentryRequest(
          url: 'https://previa.arestaclimb.com/ZXCV9876/indice.binarypb',
          method: 'GET',
          queryString: 'access_token=q_tok_1&modo=rapido',
          cookies: 'sessao=123',
          fragment: 'refresh_token=frag_tok',
          headers: {
            'Authorization': 'Bearer header_jwt',
            'X-Custom': 'contato pedro@aresta.cc',
          },
          env: {'SUPABASE_USER': 'pedro@aresta.cc'},
          data: {'refresh_token': 'body_rt', 'nota': 'ok'},
        ),
        breadcrumbs: [
          Breadcrumb(
            message: 'Abrindo aresta://previa/ZXCV9876 com joao@aresta.cc',
            data: {
              'url': 'https://previa.arestaclimb.com/ZXCV9876/meta',
              'apikey': 'chave_api',
            },
          ),
        ],
        tags: {
          'origem': 'conta maria@aresta.cc',
        },
        user: SentryUser(
          id: 'uid_123',
          email: 'maria@aresta.cc',
          ipAddress: '203.0.113.10',
          username: 'maria@aresta.cc',
          name: 'Maria maria@aresta.cc',
          data: {'access_token': 'usr_tok'},
        ),
        contexts: contextos,
      );

      final processado = RedatorEventosSentry.redigirEvento(
        evento,
        emRoboLoja: true,
      );

      expect(processado.message?.formatted, equals('Falha para [EMAIL_REDACTED]'));
      expect(
        processado.message?.template,
        equals('Falha %s em https://previa.arestaclimb.com/[CODIGO_PREVIA_REDACTED]/meta'),
      );
      expect(processado.message?.params, equals(['[EMAIL_REDACTED]', 200]));
      expect(
        processado.exceptions?.single.value,
        equals('401 Bearer [REDACTED] para [EMAIL_REDACTED]'),
      );
      expect(
        processado.request?.url,
        equals('https://previa.arestaclimb.com/[CODIGO_PREVIA_REDACTED]/indice.binarypb'),
      );
      expect(
        processado.request?.queryString,
        contains('[TOKEN_REDACTED]'),
      );
      expect(processado.request?.cookies, equals('[REDACTED]'));
      expect(processado.request?.fragment, contains('[TOKEN_REDACTED]'));
      expect(processado.request?.headers['Authorization'], equals('[REDACTED]'));
      expect(
        processado.request?.headers['X-Custom'],
        equals('contato [EMAIL_REDACTED]'),
      );
      expect(processado.request?.env['SUPABASE_USER'], equals('[EMAIL_REDACTED]'));
      expect(
        (processado.request?.data as Map)['refresh_token'],
        equals('[REDACTED]'),
      );
      expect(
        processado.breadcrumbs?.single.message,
        equals('Abrindo aresta://previa/[CODIGO_PREVIA_REDACTED] com [EMAIL_REDACTED]'),
      );
      expect(
        processado.breadcrumbs?.single.data?['url'],
        equals('https://previa.arestaclimb.com/[CODIGO_PREVIA_REDACTED]/meta'),
      );
      expect(
        processado.breadcrumbs?.single.data?['apikey'],
        equals('[REDACTED]'),
      );
      expect(processado.tags?['origem'], equals('conta [EMAIL_REDACTED]'));
      expect(processado.tags?['robo_loja'], equals('true'));
      expect(processado.user?.id, equals('uid_123'));
      expect(processado.user?.email, equals('[EMAIL_REDACTED]'));
      expect(processado.user?.ipAddress, isNull);
      expect(processado.user?.username, equals('[EMAIL_REDACTED]'));
      expect(processado.user?.name, equals('Maria [EMAIL_REDACTED]'));
      expect(processado.user?.data?['access_token'], equals('[REDACTED]'));

      final ctxErro = processado.contexts['contexto_erro'] as Map<String, dynamic>;
      expect(ctxErro['Authorization'], equals('[REDACTED]'));
      expect(ctxErro['detalhe'], isNot(contains('tok_ctx')));
      expect(ctxErro['detalhe'], isNot(contains('carlos@aresta.cc')));
    });

    test('remove SentryUser quando possuir apenas ipAddress sem outro identificador seguro', () {
      final evento = SentryEvent(
        user: SentryUser(ipAddress: '198.51.100.7'),
      );

      final processado = RedatorEventosSentry.redigirEvento(evento);

      expect(processado.user, isNull);
      expect(processado.tags?.containsKey('robo_loja') ?? false, isFalse);
    });
  });
}
