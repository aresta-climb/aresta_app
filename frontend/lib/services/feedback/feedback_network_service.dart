// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Este arquivo atua como o 'Trabalhador' (Worker) de Rede de Feedback.
/// É responsável estritamente por pegar um payload de feedback e fazer a requisição HTTP POST para o endpoint seguro do Supabase.
library;

import 'dart:convert';
import 'dart:io';
import 'package:http_parser/http_parser.dart';
import '../../aresta_api/openapi/generated/dart/feedback.dart';
import '../../data/modelos/metadados_feedback.dart';
import '../firebase/app_logger.dart';
import '../http/cliente_http_aresta.dart';

/// Exceção tipada lançada quando a Edge Function `app-feedback` responde com código fora da faixa `2xx`.
///
/// Implementa [ExcecaoComStatusHttp] para permitir distinção determinística entre indisponibilidades
/// transitórias (`408`, `429`, `502`, `503`, `504`), rejeições permanentes de atestação (`401`, `403`)
/// e falhas de contrato ou servidor (`400`, `422`, `500`).
class ExcecaoHttpFeedback implements Exception, ExcecaoComStatusHttp {
  @override
  final int codigoStatusHttp;

  /// Corpo textual retornado pela Edge Function para diagnóstico.
  final String corpoResposta;

  /// Cria uma [ExcecaoHttpFeedback] com o [codigoStatusHttp] e o [corpoResposta] recebidos.
  const ExcecaoHttpFeedback({
    required this.codigoStatusHttp,
    required this.corpoResposta,
  });

  @override
  String toString() =>
      'HTTP Status $codigoStatusHttp - Resposta: $corpoResposta';
}

/// Serviço de comunicação HTTP para despacho de feedbacks dos usuários.
///
/// Encapsula a construção do formulário multipart (`description`, `metadata`, `screenshot`),
/// a anexação do token criptográfico do Firebase App Check e a validação do status code de resposta.
class FeedbackNetworkService {
  /// Cliente HTTP compartilhado ou injetável para testes.
  final ClienteHttpAresta httpClient;

  /// URL absoluta da Edge Function do Supabase (ex: `https://.../functions/v1/app-feedback`).
  final String edgeFunctionUrl;

  /// Token JWT dinâmico de atestação gerado pelo Firebase App Check.
  final String? appCheckToken;

  FeedbackNetworkService({
    required this.httpClient,
    required this.edgeFunctionUrl,
    this.appCheckToken,
  });

  /// Envia o feedback através de uma requisição HTTP multipart/form-data.
  ///
  /// Lança [ExcecaoHttpFeedback] caso o servidor retorne um status code fora da faixa 2xx
  /// (ex: 400, 403, 429, 500, 503), permitindo que o orquestrador diferencie rejeições
  /// terminais de falhas elegíveis a retentativa com backoff.
  Future<void> sendFeedback({
    required String description,
    required dynamic metadata,
    required String dispatcher,
    File? screenshotFile,
    File? pngFile,
    File? indiceFile,
    File? croquiFile,
  }) async {
    final request = MultipartRequest('POST', Uri.parse(edgeFunctionUrl));

    // Anexa o token de atestação do Firebase App Check se disponível
    if (appCheckToken != null && appCheckToken!.isNotEmpty) {
      request.headers['X-Firebase-AppCheck'] = appCheckToken!;
    }

    final Map<String, dynamic> finalMetadata = switch (metadata) {
      final MetadadosFeedbackApp dto => dto.toJson(),
      final FeedbackMetadata dominio => dominio.toJson(),
      final Map mapa => Map<String, dynamic>.from(mapa),
      _ => throw ArgumentError('Tipo de metadados de feedback inválido: ${metadata.runtimeType}'),
    };
    finalMetadata['dispatcher'] = dispatcher;
    final camposTexto = RequisicaoMultipartFeedbackApp(
      description: description,
      metadata: jsonEncode(finalMetadata),
    ).toJson();
    request.fields['description'] = camposTexto['description'] as String;
    request.fields['metadata'] = camposTexto['metadata'] as String;

    final arquivoImagem = screenshotFile ?? pngFile;
    if (arquivoImagem != null && arquivoImagem.existsSync()) {
      final isWebp = arquivoImagem.path.toLowerCase().endsWith('.webp');
      final contentType = isWebp
          ? MediaType('image', 'webp')
          : MediaType('image', 'png');
      final filename = isWebp ? 'screenshot.webp' : 'screenshot.png';

      request.files.add(
        await MultipartFile.fromPath(
          'screenshot',
          arquivoImagem.path,
          filename: filename,
          contentType: contentType,
        ),
      );
    }

    if (indiceFile != null && indiceFile.existsSync()) {
      request.files.add(
        await MultipartFile.fromPath(
          'indice_file',
          indiceFile.path,
          filename: 'indice.binarypb',
        ),
      );
    }

    if (croquiFile != null && croquiFile.existsSync()) {
      request.files.add(
        await MultipartFile.fromPath(
          'croqui_file',
          croquiFile.path,
          filename: 'compilado.binarypb',
        ),
      );
    }

    // Envia a requisição com Timeout longo (120s) para não gerar falsos-positivos
    // (timeouts) em conexões muito lentas de montanha, o que causaria reenvio duplicado.
    final response = await httpClient
        .send(request)
        .timeout(const Duration(seconds: 120));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final responseBody = await response.stream.bytesToString();
      throw ExcecaoHttpFeedback(
        codigoStatusHttp: response.statusCode,
        corpoResposta: responseBody,
      );
    }
  }
}
