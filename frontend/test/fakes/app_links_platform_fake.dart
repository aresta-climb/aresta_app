// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:app_links_platform_interface/app_links_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Biblioteca Fake determinística de [AppLinksPlatform] para testes de deep links sem canal nativo.
class AppLinksPlatformFake extends AppLinksPlatform
    with MockPlatformInterfaceMixin {
  /// Link inicial retornado no arranque frio (*cold start*).
  Uri? initialLink;

  /// Exceção determinística opcional lançada ao consultar o link inicial.
  Object? erroLinkInicial;

  /// Exceção determinística opcional lançada sincronamente ao acessar os streams de link.
  Object? erroAoObterStream;

  /// Controlador em memória para emissão determinística de deep links em *warm start*.
  final StreamController<Uri> uriStreamController =
      StreamController<Uri>.broadcast();

  @override
  Future<Uri?> getInitialLink() async {
    final erro = erroLinkInicial;
    if (erro != null) {
      throw erro;
    }
    return initialLink;
  }

  @override
  Future<String?> getInitialLinkString() async {
    final erro = erroLinkInicial;
    if (erro != null) {
      throw erro;
    }
    return initialLink?.toString();
  }

  @override
  Future<Uri?> getLatestLink() async => initialLink;

  @override
  Future<String?> getLatestLinkString() async => initialLink?.toString();

  @override
  Stream<String> get stringLinkStream {
    final erro = erroAoObterStream;
    if (erro != null) {
      throw erro;
    }
    return uriStreamController.stream.map((uri) => uri.toString());
  }

  @override
  Stream<Uri> get uriLinkStream {
    final erro = erroAoObterStream;
    if (erro != null) {
      throw erro;
    }
    return uriStreamController.stream;
  }

  /// Restaura o estado configurável entre testes mantendo o stream aberto para o singleton [AppLinks].
  void resetar() {
    initialLink = null;
    erroLinkInicial = null;
    erroAoObterStream = null;
  }

  /// Libera o stream em memória ao final do teste.
  void dispose() {
    uriStreamController.close();
  }
}
