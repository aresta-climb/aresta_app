// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:app_links_platform_interface/app_links_platform_interface.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'mocks/mock_app_links_platform.dart';

/// Configuração global executada pelo executor de testes do Flutter antes de cada arquivo de teste.
///
/// Fixa o ambiente de testes em Português Brasileiro (`pt_BR`) e inicializa as tabelas de data do
/// `intl` para manter a suíte determinística sem inserir detecção de ambiente de teste na produção.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppLinksPlatform.instance = MockAppLinksPlatform();
  await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
  ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  await testMain();
}
