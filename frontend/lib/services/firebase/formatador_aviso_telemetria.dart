// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'redator_eventos_sentry.dart';

/// Utilitário puro responsável por higienizar e truncar textos livres de avisos
/// operacionais e motivos de erro antes da transmissão ao Google Analytics 4.
///
/// Garante conformidade com o limite de 100 caracteres por valor de parâmetro no GA4
/// e aplica [RedatorEventosSentry.redigirTexto] para prevenir vazamento de segredos ou PII.
abstract final class FormatadorAvisoTelemetria {
  /// Limite máximo oficial de caracteres por valor de parâmetro de evento no GA4.
  static const int limiteCaracteresGa4 = 100;

  static final RegExp _padraoEspacosMultiplos = RegExp(r'\s+');

  /// Mascara dados sensíveis em [texto], colapsa quebras de linha e espaços múltiplos
  /// e trunca o resultado no máximo em [limite] caracteres.
  static String higienizarDetalhe(
    String texto, {
    int limite = limiteCaracteresGa4,
  }) {
    final redigido = RedatorEventosSentry.redigirTexto(texto)
        .replaceAll(_padraoEspacosMultiplos, ' ')
        .trim();
    if (redigido.length <= limite) {
      return redigido;
    }
    if (limite <= 3) {
      return redigido.substring(0, limite);
    }
    return '${redigido.substring(0, limite - 3)}...';
  }
}

/// Controlador de limitação de frequência (*throttle*) em memória para emissões
/// de avisos operacionais ao GA4, evitando inundação de eventos repetidos em rajada
/// (como dezenas de falhas de imagem ao navegar offline).
class ControladorThrottleAvisos {
  /// Intervalo mínimo entre emissões sucessivas para a mesma chave `(origem, acao)`.
  final Duration janela;

  final DateTime Function() _relogio;
  final Map<String, DateTime> _ultimaEmissaoPorChave = <String, DateTime>{};

  /// Cria um controlador com [janela] padrão de 60 segundos e relógio injetável
  /// para testes comportamentais determinísticos.
  ControladorThrottleAvisos({
    this.janela = const Duration(seconds: 60),
    DateTime Function()? relogio,
  }) : _relogio = relogio ?? DateTime.now;

  /// Retorna `true` se o par ([origem], [acao]) pode ser enviado ao GA4 agora,
  /// registrando o instante da emissão; retorna `false` se ainda estiver na janela de supressão.
  bool deveEmitir(String origem, String acao) {
    final agora = _relogio();
    final chave = '$origem|$acao';
    final anterior = _ultimaEmissaoPorChave[chave];
    if (anterior != null && agora.difference(anterior) < janela) {
      return false;
    }
    _ultimaEmissaoPorChave[chave] = agora;
    return true;
  }

  /// Limpa o histórico de emissões em memória (útil em reinicializações e testes).
  void limpar() {
    _ultimaEmissaoPorChave.clear();
  }
}
