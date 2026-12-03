// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:url_launcher/url_launcher.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/telemetria.dart';

/// Abre um link externo a partir da tela Sobre o Time, registrando telemetria e tratando exceções via [AppLogger].
///
/// Utilizado para redes sociais das pessoas contribuidoras e links de contribuição (e.g. Discord).
Future<void> abrirLinkSobreTime(String url, String servicoOuRede) async {
  TelemetryService.instance.logLinkExterno(
    url,
    'sobre_time',
    detalhe: url,
  );
  try {
    final launched = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      AppLogger.instance.logError(
        'Falha ao abrir link do $servicoOuRede em sobre_time_functions ($url)',
        stackTrace: StackTrace.current,
      );
    }
  } catch (e, stackTrace) {
    AppLogger.instance.logError(
      'Erro ao abrir link do $servicoOuRede em sobre_time_functions ($url)',
      error: e,
      stackTrace: stackTrace,
    );
  }
}
