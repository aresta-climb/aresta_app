// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:typed_data';
import 'package:frontend/data/modelos/origem_foto_perfil.dart';
import 'package:frontend/services/midia/seletor_foto_perfil.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [SeletorFotoPerfil].
///
/// Substitui a câmera e a galeria nativas em testes de UI e no Robô Caótico,
/// devolvendo uma imagem WebP lossy/lossless real decodificável pela engine gráfica
/// do Flutter, cancelamento voluntário (`null`) ou falha simulada.
class SeletorFotoPerfilFake implements SeletorFotoPerfil {
  /// Bytes de uma imagem WebP VP8L 1x1 100% válida e decodificável pelo codec do Flutter.
  static final Uint8List webpMinimoValido = Uint8List.fromList(const <int>[
    0x52, 0x49, 0x46, 0x46, 0x1A, 0x00, 0x00, 0x00, // RIFF + tamanho (26)
    0x57, 0x45, 0x42, 0x50, // WEBP
    0x56, 0x50, 0x38, 0x4C, 0x0D, 0x00, 0x00, 0x00, // VP8L + tamanho (13)
    0x2F, 0x00, 0x00, 0x00, 0x10, 0x07, 0x10, 0x11,
    0x11, 0x88, 0x88, 0xFE, 0x07, 0x00,
  ]);

  /// Data URI padrão retornada quando a conversão conclui com sucesso.
  static final String dataUriWebpPadrao =
      'data:image/webp;base64,${base64Encode(webpMinimoValido)}';

  /// Bytes brutos devolvidos por [capturarImagemBruta].
  Uint8List bytesRetorno;

  /// Data URI customizável devolvida por [converterBytesParaDataUriWebp].
  String dataUriRetorno;

  /// Quando `true`, simula fechamento/cancelamento do seletor retornando `null`.
  bool cancelarProximaSelecao;

  /// Quando `true`, consome [cancelarProximaSelecao] após o primeiro cancelamento.
  final bool cancelarApenasUmaVez;

  /// Exceção determinística opcional lançada ao acionar captura ou conversão.
  Object? erroSimulado;

  /// Histórico ordenado das origens solicitadas (`galeria` ou `camera`).
  final List<OrigemFotoPerfil> origensSolicitadas = <OrigemFotoPerfil>[];

  /// Total de vezes que a captura foi invocada.
  int totalChamadas = 0;

  /// Total de capturas que devolveram imagem não nula.
  int totalSelecoesConcluidas = 0;

  /// Última origem solicitada, ou `null` quando nenhuma captura foi acionada.
  OrigemFotoPerfil? get ultimaOrigem =>
      origensSolicitadas.isEmpty ? null : origensSolicitadas.last;

  /// Cria uma instância configurável de [SeletorFotoPerfilFake].
  SeletorFotoPerfilFake({
    Uint8List? bytesRetorno,
    String? dataUriRetorno,
    this.cancelarProximaSelecao = false,
    this.cancelarApenasUmaVez = false,
    this.erroSimulado,
  }) : bytesRetorno = bytesRetorno ?? webpMinimoValido,
       dataUriRetorno = dataUriRetorno ?? dataUriWebpPadrao;

  @override
  Future<Uint8List?> capturarImagemBruta({
    OrigemFotoPerfil origem = OrigemFotoPerfil.galeria,
  }) async {
    totalChamadas++;
    origensSolicitadas.add(origem);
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
    return bytesRetorno;
  }

  @override
  Future<Uint8List> converterBytesParaWebp(Uint8List bytesOriginais) async {
    final erro = erroSimulado;
    if (erro != null) {
      Error.throwWithStackTrace(erro, StackTrace.current);
    }
    return webpMinimoValido;
  }

  @override
  Future<String> converterBytesParaDataUriWebp(Uint8List bytesOriginais) async {
    await converterBytesParaWebp(bytesOriginais);
    return dataUriRetorno;
  }
}
