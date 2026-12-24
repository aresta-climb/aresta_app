// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/contrato_servico_autenticacao.dart';

void main() {
  test('ExcecaoAutenticacaoCancelada descreve cancelamento voluntário', () {
    const cancelada = ExcecaoAutenticacaoCancelada();
    expect(cancelada.toString(), contains('cancelada'));
  });

  test('ExcecaoAutenticacao sem causa técnica usa padrões seguros', () {
    const semCausa = ExcecaoAutenticacao('Mensagem amigável');
    expect(semCausa.toString(), 'ExcecaoAutenticacao: Mensagem amigável');
    expect(semCausa.ehErroUsuario, isTrue);
    expect(semCausa.sessaoRevogada, isFalse);
    expect(semCausa.payloadMalformado, isFalse);
  });

  test(
    'ExcecaoAutenticacao com metadados de servidor e payloadMalformado inclui causa técnica',
    () {
      const comCausa = ExcecaoAutenticacao(
        'Sessão encerrada',
        codigoStatusHttp: 401,
        codigoErroServidor: 'refresh_token_not_found',
        sessaoRevogada: true,
        ehErroUsuario: false,
        segundosCooldownServidor: 30,
        semCredencialDispositivo: false,
        payloadMalformado: true,
        causaTecnica: 'HTTP 401',
      );
      expect(
        comCausa.toString(),
        'ExcecaoAutenticacao(HTTP 401): Sessão encerrada',
      );
      expect(comCausa.codigoStatusHttp, 401);
      expect(comCausa.codigoErroServidor, 'refresh_token_not_found');
      expect(comCausa.sessaoRevogada, isTrue);
      expect(comCausa.payloadMalformado, isTrue);
      expect(comCausa.segundosCooldownServidor, 30);
    },
  );

  test(
    'ResultadoProvedorAutenticacao preserva carência, idioma e origem remota',
    () {
      final dataUtc = DateTime.utc(2026, 12, 31, 4, 0);
      final resultado = ResultadoProvedorAutenticacao(
        userId: 'usr-1',
        nomeExibicao: 'Ana',
        exclusaoAgendadaEm: dataUtc,
        idiomaPreferido: 'pt-BR',
        perfilExisteNoServidor: true,
        respondeuDoServidor: true,
      );
      expect(resultado.userId, 'usr-1');
      expect(resultado.exclusaoAgendadaEm, dataUtc);
      expect(resultado.idiomaPreferido, 'pt-BR');
      expect(resultado.respondeuDoServidor, isTrue);
    },
  );
}
