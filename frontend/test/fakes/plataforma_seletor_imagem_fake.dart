// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Biblioteca `test-only` de Fake determinístico para [ImagePickerPlatform].
///
/// Substitui o seletor nativo de câmera e galeria (Android Photo Picker / iOS PHPicker)
/// em testes de unidade, widget e Smoke CI sem depender de plugins nativos.
class PlataformaSeletorImagemFake extends ImagePickerPlatform
    with MockPlatformInterfaceMixin {
  /// Histórico ordenado das origens solicitadas (`ImageSource.camera` / `ImageSource.gallery`).
  final List<ImageSource> origensSolicitadas = <ImageSource>[];

  /// Histórico ordenado das opções de captura recebidas em cada chamada.
  final List<ImagePickerOptions> opcoesSolicitadas = <ImagePickerOptions>[];

  /// Bytes retornados dentro do [XFile] simulado; quando `null`, simula cancelamento pelo usuário.
  Uint8List? bytesRetorno;

  /// Exceção determinística opcional lançada ao acionar o seletor (ex.: `PlatformException`).
  Object? erroSimulado;

  /// Atraso assíncrono opcional antes de devolver a imagem (para testes de concorrência/carregamento).
  Future<void> Function()? aoAntesDeRetornar;

  /// Última origem solicitada, ou `null` se nenhuma captura foi acionada.
  ImageSource? get ultimaOrigem =>
      origensSolicitadas.isEmpty ? null : origensSolicitadas.last;

  /// Últimas opções de captura recebidas, ou `null` se nenhuma captura foi acionada.
  ImagePickerOptions? get ultimasOpcoes =>
      opcoesSolicitadas.isEmpty ? null : opcoesSolicitadas.last;

  /// Cria uma instância configurável de [PlataformaSeletorImagemFake].
  PlataformaSeletorImagemFake({
    this.bytesRetorno,
    this.erroSimulado,
    this.aoAntesDeRetornar,
  });

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    origensSolicitadas.add(source);
    opcoesSolicitadas.add(options);
    final gancho = aoAntesDeRetornar;
    if (gancho != null) {
      await gancho();
    }
    final erro = erroSimulado;
    if (erro != null) {
      Error.throwWithStackTrace(erro, StackTrace.current);
    }
    final bytes = bytesRetorno;
    if (bytes == null) {
      return null;
    }
    return XFile.fromData(bytes, name: 'foto_perfil.jpg', mimeType: 'image/jpeg');
  }
}
