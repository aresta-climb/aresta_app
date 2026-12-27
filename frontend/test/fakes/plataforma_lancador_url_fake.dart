// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

/// Biblioteca `test-only` determinística de [UrlLauncherPlatform] para validar
/// aberturas de links externos sem depender do navegador do sistema operacional.
class PlataformaLancadorUrlFake extends UrlLauncherPlatform
    with MockPlatformInterfaceMixin {
  /// Histórico ordenado de URLs acionadas na sessão de teste.
  final List<String> urlsAbertas = [];

  /// Histórico ordenado das opções [LaunchOptions] recebidas em cada chamada.
  final List<LaunchOptions> opcoesRegistradas = [];

  /// Define o valor retornado por [launchUrl] (e por [canLaunch] quando [resultadoCanLaunch] for nulo).
  bool resultadoSimulado = true;

  /// Sobrescrita opcional exclusiva para [canLaunch].
  bool? resultadoCanLaunch;

  /// Quando preenchido, lança esta exceção deterministicamente ao abrir qualquer URL.
  Object? erroSimulado;

  /// Gancho opcional para customizar o resultado por chamada (ex.: falhar apenas na 1ª tentativa).
  Future<bool> Function(String url, LaunchOptions options)? aoAbrirUrl;

  /// Última URL recebida em [launchUrl] ou [launch], ou `null` se nenhuma foi acionada.
  String? get ultimaUrl => urlsAbertas.isEmpty ? null : urlsAbertas.last;

  /// Últimas [LaunchOptions] recebidas, ou `null` se nenhuma chamada ocorreu.
  LaunchOptions? get ultimasOpcoes =>
      opcoesRegistradas.isEmpty ? null : opcoesRegistradas.last;

  /// Cria um [PlataformaLancadorUrlFake] configurável.
  PlataformaLancadorUrlFake({
    this.resultadoSimulado = true,
    this.resultadoCanLaunch,
    this.erroSimulado,
    this.aoAbrirUrl,
  });

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async =>
      resultadoCanLaunch ?? resultadoSimulado;

  @override
  Future<bool> launch(
    String url, {
    required bool useSafariVC,
    required bool useWebView,
    required bool enableJavaScript,
    required bool enableDomStorage,
    required bool universalLinksOnly,
    required Map<String, String> headers,
    String? webOnlyWindowName,
  }) => launchUrl(url, const LaunchOptions());

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    urlsAbertas.add(url);
    opcoesRegistradas.add(options);
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    final callback = aoAbrirUrl;
    if (callback != null) {
      return callback(url, options);
    }
    return resultadoSimulado;
  }
}
