// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Biblioteca `test-only` de [ImageProvider] síncrono em memória para testes de
/// renderização de croquis e mapas sem I/O assíncrono de rede ou disco.
class ProvedorImagemTesteFake extends ImageProvider<ProvedorImagemTesteFake> {
  /// Quadro de imagem pré-decodificado entregue quando [erroSimulado] é nulo.
  final ImageInfo? info;

  /// Exceção determinística emitida pelo stream quando configurada.
  final Object? erroSimulado;

  /// Cria um [ProvedorImagemTesteFake] entregando [info] de forma síncrona.
  const ProvedorImagemTesteFake(this.info) : erroSimulado = null;

  /// Cria um [ProvedorImagemTesteFake] que sempre falha deterministicamente com [erro].
  const ProvedorImagemTesteFake.comFalha([
    Object erro = const SocketException(
      'Failed host lookup: serving.arestaclimb.com',
    ),
  ]) : info = null,
       erroSimulado = erro;

  @override
  Future<ProvedorImagemTesteFake> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<ProvedorImagemTesteFake>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    ProvedorImagemTesteFake key,
    ImageDecoderCallback decode,
  ) {
    final erro = erroSimulado;
    if (erro != null) {
      return OneFrameImageStreamCompleter(Future<ImageInfo>.error(erro));
    }
    return OneFrameImageStreamCompleter(
      SynchronousFuture<ImageInfo>(info!.clone()),
    );
  }
}
