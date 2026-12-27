// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:typed_data';
import 'package:frontend/services/midia/seletor_foto_perfil.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [SeletorFotoPerfil].
///
/// Substitui o seletor nativo de galeria do sistema operacional em testes de UI
/// e no Robô Caótico, devolvendo uma imagem WebP lossy/lossless real decodificável
/// pela engine gráfica do Flutter, cancelamento voluntário (`null`) ou falha simulada.
class SeletorFotoPerfilFake implements SeletorFotoPerfil {
  /// Bytes de uma imagem WebP VP8L 1x1 100% válida e decodificável pelo codec do Flutter.
  static final Uint8List webpMinimoValido = Uint8List.fromList(const <int>[
    0x52, 0x49, 0x46, 0x46, 0x1A, 0x00, 0x00, 0x00, // RIFF + tamanho (26)
    0x57, 0x45, 0x42, 0x50, // WEBP
    0x56, 0x50, 0x38, 0x4C, 0x0D, 0x00, 0x00, 0x00, // VP8L + tamanho (13)
    0x2F, 0x00, 0x00, 0x00, 0x10, 0x07, 0x10, 0x11,
    0x11, 0x88, 0x88, 0xFE, 0x07, 0x00,
  ]);

  /// Data URI padrão retornada quando a seleção conclui com sucesso.
  static final String dataUriWebpPadrao =
      'data:image/webp;base64,${base64Encode(webpMinimoValido)}';

  /// Data URI customizável devolvida pelo Fake.
  String dataUriRetorno;

  /// Quando `true`, simula fechamento/cancelamento do seletor retornando `null`.
  bool cancelarProximaSelecao;

  /// Quando `true`, consome [cancelarProximaSelecao] após o primeiro cancelamento.
  final bool cancelarApenasUmaVez;

  /// Exceção determinística opcional lançada ao acionar o seletor.
  Object? erroSimulado;

  /// Total de vezes que o seletor foi invocado.
  int totalChamadas = 0;

  /// Total de seleções que devolveram uma foto não nula.
  int totalSelecoesConcluidas = 0;

  /// Cria uma instância configurável de [SeletorFotoPerfilFake].
  SeletorFotoPerfilFake({
    String? dataUriRetorno,
    this.cancelarProximaSelecao = false,
    this.cancelarApenasUmaVez = false,
    this.erroSimulado,
  }) : dataUriRetorno = dataUriRetorno ?? dataUriWebpPadrao;

  @override
  Future<Uint8List> converterBytesParaWebp(Uint8List bytesOriginais) async {
    final erro = erroSimulado;
    if (erro != null) {
      Error.throwWithStackTrace(erro, StackTrace.current);
    }
    return webpMinimoValido;
  }

  @override
  Future<Uint8List?> selecionarFotoWebpBytes() async {
    final uri = await selecionarFotoComoDataUri();
    if (uri == null) return null;
    final indiceVirgula = uri.indexOf(',');
    if (indiceVirgula != -1) {
      try {
        return base64Decode(uri.substring(indiceVirgula + 1));
      } on FormatException {
        return webpMinimoValido;
      }
    }
    return webpMinimoValido;
  }

  @override
  Future<String?> selecionarFotoComoDataUri() async {
    totalChamadas++;
    final erro = erroSimulado;
    if (erro != null) {
      Error.throwWithStackTrace(erro, StackTrace.current);
    }
    if (cancelarProximaSelecao) {
      if (cancelarApenasUmaVez) {
        cancelarProximaSelecao = false;
      }
      return null;
    }
    totalSelecoesConcluidas++;
    return dataUriRetorno;
  }
}
