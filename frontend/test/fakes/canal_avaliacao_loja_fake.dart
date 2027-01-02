// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:frontend/services/avaliacao_loja/canal_avaliacao_loja.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [CanalAvaliacaoLoja].
///
/// Simula a fronteira nativa Android/iOS (`app.escalada.croquis/avaliacao_loja`) sem
/// `mocktail`/`mockito`, permitindo validar respostas `'solicitado'`, `'indisponivel'`,
/// `'erro'` e sinalização de ambiente de teste.
class CanalAvaliacaoLojaFake implements CanalAvaliacaoLoja {
  /// Indica o retorno simulado de [estaEmAmbienteTeste].
  bool ambienteTeste;

  /// Resultado padrão retornado por [solicitarAvaliacaoNativa] quando [aoSolicitar] for nulo.
  ResultadoAvaliacaoLojaNativa resultadoSolicitacao;

  /// Gancho opcional para customizar o comportamento de [solicitarAvaliacaoNativa].
  Future<ResultadoAvaliacaoLojaNativa> Function()? aoSolicitar;

  /// Quantidade de consultas recebidas em [estaEmAmbienteTeste].
  int chamadasAmbienteTeste = 0;

  /// Quantidade de invocações recebidas em [solicitarAvaliacaoNativa].
  int chamadasSolicitar = 0;

  /// Cria um [CanalAvaliacaoLojaFake] configurável.
  CanalAvaliacaoLojaFake({
    this.ambienteTeste = false,
    this.resultadoSolicitacao = const ResultadoAvaliacaoLojaNativa.solicitado(),
    this.aoSolicitar,
  });

  @override
  Future<bool> estaEmAmbienteTeste() async {
    chamadasAmbienteTeste++;
    return ambienteTeste;
  }

  @override
  Future<ResultadoAvaliacaoLojaNativa> solicitarAvaliacaoNativa() async {
    chamadasSolicitar++;
    final callback = aoSolicitar;
    if (callback != null) {
      return callback();
    }
    return resultadoSolicitacao;
  }
}
