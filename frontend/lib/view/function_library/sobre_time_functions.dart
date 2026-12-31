// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../view_models/telemetria_ui_view_model.dart';

/// Abre um link externo a partir da tela Sobre o Time, delegando telemetria e tratamento de erros
/// ao [TelemetriaUiViewModel].
///
/// Utilizado para redes sociais das pessoas contribuidoras e links de autoria (ex.: GitHub, LinkedIn).
Future<void> abrirLinkSobreTime(String url, String servicoOuRede) async {
  await TelemetriaUiViewModel.abrirLinkSobreTimeAuditado(url, servicoOuRede);
}
