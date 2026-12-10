// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';

/// Assinatura para função de conversão de bytes de imagem para formato WebP (`512x512`, `q=80`).
typedef ConversorBytesWebp =
    Future<Uint8List> Function(Uint8List bytesOriginais);

/// Contrato para seleção, recorte e compressão da foto de perfil do escalador.
abstract class SeletorFotoPerfil {
  /// Abre o seletor nativo de imagens do dispositivo, corrige a orientação EXIF,
  /// recorta/comprime a imagem em formato quadrado (`512x512` WebP `q=80`) e retorna
  /// os bytes WebP puros ou `null` quando cancelado.
  Future<Uint8List?> selecionarFotoWebpBytes();

  /// Converte [bytesOriginais] (ex.: JPEG/PNG local ou baixado de provedor OAuth) para WebP `512x512` `q=80`.
  Future<Uint8List> converterBytesParaWebp(Uint8List bytesOriginais);

  /// Seleciona a foto e retorna como Data URI (`data:image/webp;base64,...`) para pré-visualização imediata na UI.
  Future<String?> selecionarFotoComoDataUri();
}

/// Implementação nativa de [SeletorFotoPerfil] baseada em [MethodChannel].
class SeletorFotoPerfilNativo implements SeletorFotoPerfil {
  static SeletorFotoPerfil? _instanciaCompartilhada;

  /// Instância compartilhada padrão do seletor de foto de perfil.
  static SeletorFotoPerfil get instancia =>
      _instanciaCompartilhada ??= SeletorFotoPerfilNativo();

  /// Substitui a instância compartilhada em testes.
  static set instancia(SeletorFotoPerfil? valor) {
    _instanciaCompartilhada = valor;
  }

  /// Redefine a instância compartilhada para o estado inicial em testes.
  static void redefinirParaTestes() {
    _instanciaCompartilhada = null;
  }

  static const MethodChannel _canalPadrao = MethodChannel(
    'app.escalada.croquis/seletor_midia',
  );

  final MethodChannel _canal;
  final ConversorBytesWebp _conversorWebp;

  /// Cria uma instância de [SeletorFotoPerfilNativo].
  SeletorFotoPerfilNativo({
    MethodChannel? canal,
    ConversorBytesWebp? conversorWebp,
  }) : _canal = canal ?? _canalPadrao,
       _conversorWebp = conversorWebp ?? _converterParaWebpPadrao;

  static Future<Uint8List> _converterParaWebpPadrao(Uint8List bytesOriginais) =>
      FlutterImageCompress.compressWithList(
        bytesOriginais,
        minWidth: tamanhoAvatarPx,
        minHeight: tamanhoAvatarPx,
        quality: qualidadeAvatarWebp,
        format: CompressFormat.webp,
        autoCorrectionAngle: true,
      );

  @override
  Future<Uint8List> converterBytesParaWebp(Uint8List bytesOriginais) async {
    if (validarAssinaturaWebp(bytesOriginais) &&
        bytesOriginais.length <= limiteBytesAvatarWebp) {
      return bytesOriginais;
    }
    try {
      final convertidos = await _conversorWebp(bytesOriginais);
      if (convertidos.isNotEmpty) {
        return convertidos;
      }
    } catch (_) {}
    return bytesOriginais;
  }

  @override
  Future<Uint8List?> selecionarFotoWebpBytes() async {
    try {
      final bytes = await _canal.invokeMethod<Uint8List>(
        'selecionarFotoPerfil',
      );
      if (bytes == null || bytes.isEmpty) {
        return null;
      }
      return await converterBytesParaWebp(bytes);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<String?> selecionarFotoComoDataUri() async {
    final bytesWebp = await selecionarFotoWebpBytes();
    if (bytesWebp == null || bytesWebp.isEmpty) {
      return null;
    }
    return 'data:image/webp;base64,${base64Encode(bytesWebp)}';
  }
}
