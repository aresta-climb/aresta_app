// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:frontend/services/notificacoes/gerenciador_notificacao_download.dart';

/// Registro imutável de progresso emitido durante um download monitorado pelo Fake.
class EventoProgressoNotificacaoFake {
  final String picoId;
  final String nomePico;
  final double progresso;

  const EventoProgressoNotificacaoFake({
    required this.picoId,
    required this.nomePico,
    required this.progresso,
  });
}

/// Registro imutável de falha emitida ao término mal-sucedido de um download.
class EventoFalhaNotificacaoFake {
  final String picoId;
  final String nomePico;
  final String? mensagemErro;

  const EventoFalhaNotificacaoFake({
    required this.picoId,
    required this.nomePico,
    this.mensagemErro,
  });
}

/// Fake determinístico em memória de [GerenciadorNotificacaoDownload] para testes comportamentais.
///
/// Substitui mocks legados (`mocktail`) permitindo pausar deterministicamente a solicitação de
/// permissão ([bloqueadorPermissao]) para exercitar janelas de concorrência e inspecionar todo o
/// histórico de progresso, conclusão e falhas.
class GerenciadorNotificacaoDownloadFake extends GerenciadorNotificacaoDownload {
  bool resultadoInicializar = true;
  bool resultadoPermissao = true;

  /// Quando preenchido, retém [solicitarPermissoes] até que este [Completer] seja concluído.
  Completer<bool>? bloqueadorPermissao;

  int chamadasInicializar = 0;
  int chamadasSolicitarPermissoes = 0;
  final List<String> idsCancelados = [];

  final List<EventoProgressoNotificacaoFake> progressosRegistrados = [];
  final List<({String picoId, String nomePico})> conclusoesRegistradas = [];
  final List<EventoFalhaNotificacaoFake> falhasRegistradas = [];

  GerenciadorNotificacaoDownloadFake();

  @override
  Future<bool> inicializar() async {
    chamadasInicializar++;
    return resultadoInicializar;
  }

  @override
  Future<bool> solicitarPermissoes() async {
    chamadasSolicitarPermissoes++;
    final bloqueador = bloqueadorPermissao;
    if (bloqueador != null) {
      return bloqueador.future;
    }
    return resultadoPermissao;
  }

  @override
  Future<void> atualizarProgresso(
    String picoId,
    String nomePico,
    double progresso,
  ) async {
    progressosRegistrados.add(
      EventoProgressoNotificacaoFake(
        picoId: picoId,
        nomePico: nomePico,
        progresso: progresso,
      ),
    );
  }

  @override
  Future<void> notificarConclusao(String picoId, String nomePico) async {
    conclusoesRegistradas.add((picoId: picoId, nomePico: nomePico));
  }

  @override
  Future<void> notificarFalha(
    String picoId,
    String nomePico, [
    String? mensagemErro,
  ]) async {
    falhasRegistradas.add(
      EventoFalhaNotificacaoFake(
        picoId: picoId,
        nomePico: nomePico,
        mensagemErro: mensagemErro,
      ),
    );
  }

  @override
  Future<void> cancelar(String picoId) async {
    idsCancelados.add(picoId);
  }
}
