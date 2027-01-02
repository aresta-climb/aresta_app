// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:url_launcher/url_launcher.dart';

import '../firebase/app_logger.dart';

/// Assinatura injetável para abertura externa de uma [Uri] no sistema operacional.
typedef LancadorUrlExterno = Future<bool> Function(Uri uri);

/// Centraliza as URLs canônicas oficiais da Google Play e da App Store, validação de
/// domínios Apple autorizados e abertura externa com fallback HTTPS para dispositivos
/// Android sem Google Play instalada.
///
/// Compartilhado entre `RemoteConfigService`, `VerificadorVersaoAppViewModel` e
/// `OrquestradorAvaliacaoLoja` para evitar duplicação de identificadores das lojas.
class ResolvedorUrlLoja {
  /// Esquema nativo da página oficial do Aresta Climb na Google Play Store.
  static const String urlPlayStoreMarketAndroid =
      'market://details?id=app.escalada.croquis';

  /// Endereço HTTPS de contingência para aparelhos Android sem aplicativo Google Play.
  static const String urlPlayStoreHttpsAndroid =
      'https://play.google.com/store/apps/details?id=app.escalada.croquis';

  /// Endereço canônico oficial do Aresta Climb na Apple App Store (id6776467893).
  static const String urlAppStoreIosPadrao =
      'https://apps.apple.com/app/id6776467893';

  static const Set<String> _dominiosAppleAutorizados = <String>{
    'apps.apple.com',
    'itunes.apple.com',
    'testflight.apple.com',
  };

  /// Valida se [urlBruta] usa HTTPS sem credenciais embutidas em um domínio Apple autorizado.
  ///
  /// Retorna a URL normalizada (sem espaços nas extremidades) quando válida, ou `null`
  /// quando vazia/em branco ou fora dos domínios autorizados (`apps.apple.com`,
  /// `itunes.apple.com`, `testflight.apple.com` e seus subdomínios).
  static String? validarUrlAppStoreIos(String? urlBruta) {
    if (urlBruta == null) return null;
    final limpa = urlBruta.trim();
    if (limpa.isEmpty) return null;

    final uri = Uri.tryParse(limpa);
    if (uri == null ||
        uri.scheme != 'https' ||
        !uri.hasAuthority ||
        uri.userInfo.isNotEmpty) {
      return null;
    }

    final host = uri.host.toLowerCase();
    final autorizado = _dominiosAppleAutorizados.any(
      (dominio) => host == dominio || host.endsWith('.$dominio'),
    );
    if (!autorizado) return null;
    return limpa;
  }

  /// Constrói a URL da App Store garantindo `action=write-review` na query string.
  ///
  /// Preserva parâmetros já presentes na [urlBaseIos] e recai em [urlAppStoreIosPadrao]
  /// caso a entrada seja vazia ou inválida.
  static String construirUrlAvaliacaoIos(String urlBaseIos) {
    final baseValida = validarUrlAppStoreIos(urlBaseIos) ?? urlAppStoreIosPadrao;
    final uri = Uri.parse(baseValida);
    final parametros = Map<String, String>.from(uri.queryParameters);
    parametros['action'] = 'write-review';
    return uri.replace(queryParameters: parametros).toString();
  }

  /// Resolve a URL oficial da loja para a plataforma em execução.
  ///
  /// No iOS, utiliza [urlStoreIos] se válida ou [urlAppStoreIosPadrao], anexando
  /// `action=write-review` quando [paraAvaliacao] for `true`. No Android, retorna
  /// [urlPlayStoreMarketAndroid].
  static String obterUrlLoja({
    required bool isIOS,
    required String urlStoreIos,
    bool paraAvaliacao = false,
  }) {
    if (!isIOS) {
      return urlPlayStoreMarketAndroid;
    }
    if (paraAvaliacao) {
      return construirUrlAvaliacaoIos(urlStoreIos);
    }
    return validarUrlAppStoreIos(urlStoreIos) ?? urlAppStoreIosPadrao;
  }

  /// Abre a loja oficial no sistema operacional com fallback HTTPS automático no Android.
  ///
  /// No Android, tenta primeiro [urlPlayStoreMarketAndroid] e, se o sistema operacional
  /// recusar ou lançar erro por ausência da Play Store, tenta [urlPlayStoreHttpsAndroid]
  /// no navegador externo. Exceções definitivas inesperadas são reportadas via
  /// [AppLogger.logError] com `StackTrace` completo.
  static Future<bool> abrirLojaExterna({
    required bool isIOS,
    required String urlStoreIos,
    bool paraAvaliacao = false,
    LancadorUrlExterno? lancador,
  }) async {
    final abrir =
        lancador ??
        (Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

    if (isIOS) {
      final url = obterUrlLoja(
        isIOS: true,
        urlStoreIos: urlStoreIos,
        paraAvaliacao: paraAvaliacao,
      );
      try {
        return await abrir(Uri.parse(url));
      } catch (e, stackTrace) {
        AppLogger.instance.logError(
          'Falha inesperada ao abrir App Store ($url)',
          error: e,
          stackTrace: stackTrace,
        );
        return false;
      }
    }

    try {
      final abriuPlay = await abrir(Uri.parse(urlPlayStoreMarketAndroid));
      if (abriuPlay) {
        return true;
      }
    } catch (_) {
      // Dispositivos Android sem Google Play (ex.: ROM customizada) recaem no navegador HTTPS.
    }

    try {
      return await abrir(Uri.parse(urlPlayStoreHttpsAndroid));
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha inesperada ao abrir Google Play via fallback HTTPS ($urlPlayStoreHttpsAndroid)',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
