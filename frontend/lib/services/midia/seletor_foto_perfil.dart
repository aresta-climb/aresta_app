// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../../data/modelos/origem_foto_perfil.dart';
import '../firebase/app_logger.dart';

/// Assinatura para função de conversão de bytes de imagem para formato WebP (`512x512`, `q=80`).
typedef ConversorBytesWebp =
    Future<Uint8List> Function(Uint8List bytesOriginais);

/// Assinatura para captura bruta de imagem a partir da câmera ou galeria nativa.
typedef CapturadorImagemOrigem =
    Future<Uint8List?> Function(OrigemFotoPerfil origem);

/// Contrato para captura (câmera ou galeria nativa) e compressão WebP da foto de perfil.
abstract class SeletorFotoPerfil {
  /// Abre a câmera ou a galeria nativa do sistema operacional (Android Photo Picker /
  /// iOS PHPicker) conforme [origem] e retorna os bytes da imagem pronta para o recorte
  /// circular na interface, ou `null` quando cancelado.
  Future<Uint8List?> capturarImagemBruta({
    OrigemFotoPerfil origem = OrigemFotoPerfil.galeria,
  });

  /// Converte [bytesOriginais] (ex.: PNG recortado, JPEG/HEIC ou avatar OAuth) para WebP `512x512` `q=80`.
  Future<Uint8List> converterBytesParaWebp(Uint8List bytesOriginais);

  /// Converte [bytesOriginais] para WebP `512x512` `q=80` e codifica em Data URI (`data:image/webp;base64,...`).
  Future<String> converterBytesParaDataUriWebp(Uint8List bytesOriginais);
}

/// Implementação nativa de [SeletorFotoPerfil] baseada no plugin oficial `image_picker`
/// (Photo Picker no Android, PHPicker no iOS e câmera nativa em ambas as plataformas).
class SeletorFotoPerfilNativo implements SeletorFotoPerfil {
  static SeletorFotoPerfil? _instanciaCompartilhada;

  /// Resolução máxima (em pixels) preservada na captura inicial antes do recorte interativo.
  static const double resolucaoMaximaCapturaPx = 2048.0;

  /// Qualidade intermediária (0-100) da captura antes da recompressão final em WebP `q=80`.
  static const int qualidadeCapturaInicial = 95;

  /// Instância compartilhada padrão do seletor de foto de perfil.
  static SeletorFotoPerfil get instancia =>
      _instanciaCompartilhada ??= SeletorFotoPerfilNativo();

  /// Substitui a instância compartilhada em testes ou no entrypoint descartável de Smoke CI.
  static set instancia(SeletorFotoPerfil? valor) {
    _instanciaCompartilhada = valor;
  }

  /// Redefine a instância compartilhada para o estado inicial em testes.
  static void redefinirParaTestes() {
    _instanciaCompartilhada = null;
  }

  final CapturadorImagemOrigem _capturadorImagem;
  final ConversorBytesWebp _conversorWebp;

  /// Cria uma instância de [SeletorFotoPerfilNativo].
  SeletorFotoPerfilNativo({
    CapturadorImagemOrigem? capturadorImagem,
    ConversorBytesWebp? conversorWebp,
  }) : _capturadorImagem = capturadorImagem ?? _capturarComImagePickerPadrao,
       _conversorWebp = conversorWebp ?? _converterParaWebpPadrao;

  static Future<Uint8List?> _capturarComImagePickerPadrao(
    OrigemFotoPerfil origem,
  ) async {
    final picker = ImagePicker();
    final arquivo = await picker.pickImage(
      source: origem == OrigemFotoPerfil.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: resolucaoMaximaCapturaPx,
      maxHeight: resolucaoMaximaCapturaPx,
      imageQuality: qualidadeCapturaInicial,
    );
    if (arquivo == null) {
      return null;
    }
    final bytes = await arquivo.readAsBytes();
    return bytes.isEmpty ? null : bytes;
  }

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
  Future<Uint8List?> capturarImagemBruta({
    OrigemFotoPerfil origem = OrigemFotoPerfil.galeria,
  }) async {
    try {
      final bytes = await _capturadorImagem(origem);
      if (bytes == null || bytes.isEmpty) {
        return null;
      }
      return bytes;
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      AppLogger.instance.logAviso(
        'Captura de foto de perfil interrompida pela plataforma (${e.code}): ${e.message ?? ''}',
        origem: 'seletor_foto_perfil',
        acao: 'falha_plataforma_captura',
      );
      return null;
    }
  }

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
    } catch (e) {
      if (e is! MissingPluginException && e is! UnimplementedError) {
        AppLogger.instance.logAviso(
          'Falha ao converter foto de perfil para WebP: $e',
          origem: 'seletor_foto_perfil',
          acao: 'falha_conversao_webp',
        );
      }
    }
    return bytesOriginais;
  }

  @override
  Future<String> converterBytesParaDataUriWebp(Uint8List bytesOriginais) async {
    final bytesWebp = await converterBytesParaWebp(bytesOriginais);
    return 'data:image/webp;base64,${base64Encode(bytesWebp)}';
  }
}
