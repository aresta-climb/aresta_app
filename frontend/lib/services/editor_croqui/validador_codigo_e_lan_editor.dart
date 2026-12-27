// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import '../../aresta_api/openapi/generated/dart/previa.dart';

/// Evento disparado quando o Editor Desktop solicita uma atualização em tempo real (Live Reload).
class LiveReloadEvent {
  final String? setorId;
  final DateTime timestamp;

  const LiveReloadEvent({this.setorId, required this.timestamp});

  /// Instancia o evento a partir do payload bruto recebido via WebSocket.
  static LiveReloadEvent? deMensagem(String mensagem) {
    try {
      final decodificado = jsonDecode(mensagem);
      return decodificado is Map
          ? deMapa(Map<String, dynamic>.from(decodificado))
          : null;
    } catch (_) {
      return null;
    }
  }

  /// Constrói o evento a partir do mapa do evento WebSocket.
  static LiveReloadEvent? deMapa(Map<String, dynamic> dados) {
    final tipo = dados['tipo'];
    final evento = dados['evento'];
    if (tipo == 'recarregar' ||
        evento == 'recarregar' ||
        tipo == 'evento' ||
        dados.containsKey('setor')) {
      final subDados = dados['dados'] is Map
          ? Map<String, dynamic>.from(dados['dados'] as Map)
          : null;
      final setorId = (dados['setor'] ??
              subDados?['setor'] ??
              subDados?['id_croqui'])
          ?.toString();
      return LiveReloadEvent(setorId: setorId, timestamp: DateTime.now());
    }
    return null;
  }
}

/// Validador puro de códigos de sessão de prévia (`previa.arestaclimb.com`), Pull Requests (`pr*`),
/// endereços IPv4 privados RFC-1918 e handshakes locais LAN do Editor Desktop.
abstract final class ValidadorCodigoELanEditor {
  /// Domínio canônico do servidor de prévia derivado de `aresta_api`.
  static final String dominioPrevia = Uri.parse(urlServidorPadraoPrevia).host;

  /// Normaliza códigos alfanuméricos em Base36 (`>= 8` caracteres).
  static String normalizarCodigo(String codigo) {
    return codigo.replaceAll(RegExp(r'[\s\-]+'), '').toLowerCase();
  }

  /// Formata um código de 8 ou mais caracteres adicionando hífen após o quarto caractere (`k9x2-p83a`).
  static String formatarCodigo(String codigo) {
    final norm = normalizarCodigo(codigo);
    if (norm.length >= 8) {
      return '${norm.substring(0, 4)}-${norm.substring(4)}';
    }
    return norm;
  }

  static bool ehSegmentoCodigoValido(String bruto) {
    final limpo = bruto.trim().toLowerCase();
    if (!RegExp(r'^[0-9a-z]{4}[\s\-]?[0-9a-z]{4,}$').hasMatch(limpo)) {
      return false;
    }
    final norm = normalizarCodigo(limpo);
    if (norm.startsWith('pr')) {
      return RegExp(r'^pr0*[1-9]\d*$').hasMatch(norm);
    }
    return norm.length == 8 && RegExp(r'^[0-9a-z]{8}$').hasMatch(norm);
  }

  /// Verifica se o código ou URL pertence a uma instância estática de Pull Request (`pr*`).
  static bool ehCodigoPullRequest(String codigoOuUrl) {
    final codigo =
        extrairCodigoPrevia(codigoOuUrl) ?? normalizarCodigo(codigoOuUrl);
    return codigo.length >= 8 && RegExp(r'^pr0*[1-9]\d*$').hasMatch(codigo);
  }

  /// Extrai o código de sessão de prévia (`>= 8` caracteres) de uma URL ou string digitada.
  static String? extrairCodigoPrevia(String input) {
    final limpo = input.trim();
    if (limpo.isEmpty) return null;

    final uri = Uri.tryParse(limpo.contains('://') ? limpo : 'https://$limpo');
    if (uri != null && uri.host.toLowerCase() == dominioPrevia) {
      final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      if (segments.isNotEmpty) {
        if (segments.first.toLowerCase() == 'resumo') {
          return null;
        }
        if (ehSegmentoCodigoValido(segments.first)) {
          return normalizarCodigo(segments.first);
        }
      }
    }

    if (ehSegmentoCodigoValido(limpo)) {
      return normalizarCodigo(limpo);
    }
    return null;
  }

  /// Extrai o código de prévia a partir de um Deep Link (`https://previa.../<codigo>` ou `aresta://previa/<codigo>`).
  static String? extrairCodigoPreviaDeLink(dynamic entrada) {
    if (entrada == null) return null;
    final uri = entrada is Uri
        ? entrada
        : Uri.tryParse(entrada.toString().trim());
    if (uri == null) return null;

    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();

    if ((scheme == 'https' || scheme == 'http') && host == dominioPrevia) {
      if (segments.isNotEmpty &&
          segments.first.toLowerCase() != 'resumo' &&
          ehSegmentoCodigoValido(segments.first)) {
        return normalizarCodigo(segments.first);
      }
    } else if (scheme == 'aresta' && host == 'previa') {
      if (segments.isNotEmpty && ehSegmentoCodigoValido(segments.first)) {
        return normalizarCodigo(segments.first);
      }
    }
    return null;
  }

  /// Identifica estritamente se [host] é um literal IPv4 privado RFC-1918 (`10/8`, `172.16/12`, `192.168/16`).
  static bool ehIpv4PrivadoRfc1918(String host) {
    final partes = host.trim().split('.');
    if (partes.length != 4) return false;
    final octetos = <int>[];
    for (final parte in partes) {
      if (parte.isEmpty || parte.length > 3) return false;
      final valor = int.tryParse(parte);
      if (valor == null ||
          valor < 0 ||
          valor > 255 ||
          valor.toString() != parte) {
        return false;
      }
      octetos.add(valor);
    }
    final o0 = octetos[0];
    final o1 = octetos[1];
    return o0 == 10 ||
        (o0 == 172 && o1 >= 16 && o1 <= 31) ||
        (o0 == 192 && o1 == 168);
  }

  /// Normaliza e valida uma URL candidata de atalho LAN (`http://{ip_rfc1918}:{1024..65535}`).
  static String? normalizarUrlLanRfc1918(String? bruta) {
    if (bruta == null || bruta.trim().isEmpty) return null;
    final uri = Uri.tryParse(bruta.trim());
    if (uri == null ||
        uri.scheme != 'http' ||
        uri.userInfo.isNotEmpty ||
        !uri.hasPort ||
        uri.port < 1024 ||
        uri.port > 65535 ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasQuery ||
        uri.hasFragment ||
        !ehIpv4PrivadoRfc1918(uri.host)) {
      return null;
    }
    return 'http://${uri.host}:${uri.port}';
  }

  /// Verifica se o corpo JSON de `/handshake` confirma conexão ativa do Editor Desktop.
  static bool ehHandshakeEditorValido(String corpo) {
    try {
      final decodificado = jsonDecode(corpo);
      if (decodificado is Map) {
        return decodificado['status'] == 'conectado';
      }
    } catch (_) {}
    return false;
  }

  /// Constrói a URL canônica de prévia a partir de um código (`https://previa.arestaclimb.com/abcd-efgh`).
  static String urlPreviaParaCodigo(String codigo, {bool comHifen = true}) {
    final norm = normalizarCodigo(codigo);
    final codExibicao = (comHifen && norm.length >= 8)
        ? '${norm.substring(0, 4)}-${norm.substring(4)}'
        : norm;
    return 'https://$dominioPrevia/$codExibicao';
  }
}
