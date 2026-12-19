// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:sentry_flutter/sentry_flutter.dart';
import '../../aresta_api/openapi/generated/dart/previa.dart';

/// Higienizador determinístico de eventos e breadcrumbs do Sentry (`beforeSend` / `beforeBreadcrumb`).
///
/// Garante que segredos de sessão (`Bearer`, JWTs, `access_token`, `refresh_token`, `apikey`),
/// dados pessoais identificáveis (e-mails e IPs de usuário) e códigos efêmeros de prévia
/// (`previa.arestaclimb.com/<codigo>` / `aresta://previa/<codigo>`) nunca deixem o dispositivo
/// em telemetria de falhas.
class RedatorEventosSentry {
  static final RegExp _padraoBearer = RegExp(
    r'\bBearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );

  static final RegExp _padraoJwt = RegExp(
    r'\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\b',
  );

  static final RegExp _padraoChaveToken = RegExp(
    r'\b(access_token|refresh_token|id_token|provider_token|apikey)(\s*[:=]\s*["\x27]?)([^"\x27\s,&;}]+)',
    caseSensitive: false,
  );

  static final RegExp _padraoEmail = RegExp(
    r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b',
  );

  static final String _hostPreviaEscapado = RegExp.escape(
    Uri.parse(urlServidorPadraoPrevia).host,
  );

  static final RegExp _padraoPreviaHttp = RegExp(
    '(https?://$_hostPreviaEscapado/(?:resumo/)?)(?!(?:health|sessoes|sessions|ws|events|\\.well-known)(?:/|\\?|\$|\\s))([A-Za-z0-9_-]{4,})',
    caseSensitive: false,
  );

  static final RegExp _padraoPreviaDeepLink = RegExp(
    r'(aresta://previa/)([A-Za-z0-9_-]{4,})',
    caseSensitive: false,
  );

  static const Set<String> _chavesSensiveis = {
    'authorization',
    'access_token',
    'refresh_token',
    'id_token',
    'provider_token',
    'apikey',
    'cookie',
    'set-cookie',
    'email',
  };

  /// Mascara tokens, JWTs, e-mails e códigos de sessão de prévia em [texto].
  static String redigirTexto(String texto) {
    return texto
        .replaceAll(_padraoBearer, 'Bearer [REDACTED]')
        .replaceAll(_padraoJwt, '[JWT_REDACTED]')
        .replaceAllMapped(
          _padraoChaveToken,
          (m) => '${m[1]}${m[2]}[TOKEN_REDACTED]',
        )
        .replaceAll(_padraoEmail, '[EMAIL_REDACTED]')
        .replaceAllMapped(
          _padraoPreviaHttp,
          (m) => '${m[1]}[CODIGO_PREVIA_REDACTED]',
        )
        .replaceAllMapped(
          _padraoPreviaDeepLink,
          (m) => '${m[1]}[CODIGO_PREVIA_REDACTED]',
        );
  }

  /// Higieniza recursivamente strings, mapas e coleções, mascarando chaves sensíveis.
  static dynamic redigirEstrutura(dynamic valor) {
    if (valor is String) {
      return redigirTexto(valor);
    }
    if (valor is Map) {
      final resultado = <String, dynamic>{};
      for (final entrada in valor.entries) {
        final chave = entrada.key.toString();
        final valorEntrada = entrada.value;
        if (valorEntrada != null &&
            _chavesSensiveis.contains(chave.toLowerCase())) {
          resultado[chave] = '[REDACTED]';
        } else {
          resultado[chave] = redigirEstrutura(valorEntrada);
        }
      }
      return resultado;
    }
    if (valor is Iterable) {
      return valor.map(redigirEstrutura).toList();
    }
    return valor;
  }

  static Map<String, String> _redigirMapaStrings(Map<String, String> origem) {
    final resultado = <String, String>{};
    for (final entrada in origem.entries) {
      if (_chavesSensiveis.contains(entrada.key.toLowerCase())) {
        resultado[entrada.key] = '[REDACTED]';
      } else {
        resultado[entrada.key] = redigirTexto(entrada.value);
      }
    }
    return resultado;
  }

  /// Higieniza um [Breadcrumb] antes de ser anexado ao buffer do Sentry.
  static Breadcrumb redigirBreadcrumb(Breadcrumb breadcrumb, [Hint? hint]) {
    return Breadcrumb(
      message: breadcrumb.message != null
          ? redigirTexto(breadcrumb.message!)
          : null,
      timestamp: breadcrumb.timestamp,
      category: breadcrumb.category,
      data: breadcrumb.data != null
          ? redigirEstrutura(breadcrumb.data!) as Map<String, dynamic>
          : null,
      level: breadcrumb.level,
      type: breadcrumb.type,
    );
  }

  /// Higieniza um [SentryEvent] completo antes da transmissão ao servidor do Sentry
  /// e aplica opcionalmente a tag `robo_loja: "true"` em execuções do Firebase Test Lab.
  static SentryEvent redigirEvento(
    SentryEvent evento, {
    Hint? hint,
    bool emRoboLoja = false,
  }) {
    final mensagemAtual = evento.message;
    if (mensagemAtual != null) {
      evento.message = SentryMessage(
        redigirTexto(mensagemAtual.formatted),
        template: mensagemAtual.template != null
            ? redigirTexto(mensagemAtual.template!)
            : null,
        params: mensagemAtual.params != null
            ? redigirEstrutura(mensagemAtual.params!) as List<dynamic>
            : null,
      );
    }

    final excecoes = evento.exceptions;
    if (excecoes != null) {
      for (final excecao in excecoes) {
        if (excecao.value != null) {
          excecao.value = redigirTexto(excecao.value!);
        }
      }
    }

    final requisicao = evento.request;
    if (requisicao != null) {
      evento.request = SentryRequest(
        url: requisicao.url != null ? redigirTexto(requisicao.url!) : null,
        method: requisicao.method,
        queryString: requisicao.queryString != null
            ? redigirTexto(requisicao.queryString!)
            : null,
        cookies: requisicao.cookies != null ? '[REDACTED]' : null,
        fragment: requisicao.fragment != null
            ? redigirTexto(requisicao.fragment!)
            : null,
        apiTarget: requisicao.apiTarget,
        data: redigirEstrutura(requisicao.data),
        headers: _redigirMapaStrings(requisicao.headers),
        env: _redigirMapaStrings(requisicao.env),
      );
    }

    final breadcrumbs = evento.breadcrumbs;
    if (breadcrumbs != null) {
      evento.breadcrumbs = breadcrumbs.map(redigirBreadcrumb).toList();
    }

    for (final chave in evento.contexts.keys.toList()) {
      final valorContexto = evento.contexts[chave];
      if (valorContexto is Map) {
        evento.contexts[chave] = redigirEstrutura(valorContexto);
      }
    }

    final tagsRedigidas = evento.tags != null
        ? _redigirMapaStrings(evento.tags!)
        : <String, String>{};
    if (emRoboLoja) {
      tagsRedigidas['robo_loja'] = 'true';
    }
    if (tagsRedigidas.isNotEmpty) {
      evento.tags = tagsRedigidas;
    }

    final usuario = evento.user;
    if (usuario != null) {
      final emailRedigido = usuario.email != null ? '[EMAIL_REDACTED]' : null;
      final usernameRedigido = usuario.username != null
          ? redigirTexto(usuario.username!)
          : null;
      if (usuario.id == null &&
          usernameRedigido == null &&
          emailRedigido == null) {
        evento.user = null;
      } else {
        evento.user = SentryUser(
          id: usuario.id,
          username: usernameRedigido,
          email: emailRedigido,
          name: usuario.name != null ? redigirTexto(usuario.name!) : null,
          data: usuario.data != null
              ? redigirEstrutura(usuario.data!) as Map<String, dynamic>
              : null,
        );
      }
    }

    return evento;
  }
}
