// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [AssetBundle].
///
/// Permite servir assets binários e textuais diretamente da memória RAM e simular
/// falhas determinísticas de empacotamento por chave sem depender de assets reais do disco.
class AssetBundleFake extends CachingAssetBundle {
  /// Mapa de assets binários indexados pelo caminho lógico do asset.
  final Map<String, Uint8List> binarios;

  /// Mapa de assets textuais UTF-8 indexados pelo caminho lógico do asset.
  final Map<String, String> textos;

  /// Conjunto de chaves que devem falhar determinísticamente ao serem carregadas.
  final Set<String> chavesComErro;

  /// Histórico ordenado das chaves solicitadas em [load] ou [loadString].
  final List<String> chavesRequisitadas = [];

  /// Cria um [AssetBundleFake] com conteúdos binários, textuais e chaves de falha opcionais.
  AssetBundleFake({
    Map<String, List<int>> binariosIniciais = const {},
    Map<String, String> textosIniciais = const {},
    Set<String> chavesComErroIniciais = const {},
  }) : binarios = {
         for (final entry in binariosIniciais.entries)
           entry.key: Uint8List.fromList(entry.value),
       },
       textos = Map<String, String>.from(textosIniciais),
       chavesComErro = Set<String>.from(chavesComErroIniciais);

  @override
  Future<ByteData> load(String key) async {
    chavesRequisitadas.add(key);
    if (chavesComErro.contains(key)) {
      throw FlutterError('Falha simulada ao carregar asset: $key');
    }
    final bytes = binarios[key];
    if (bytes != null) {
      final copia = Uint8List.fromList(bytes);
      return ByteData.sublistView(copia);
    }
    final texto = textos[key];
    if (texto != null) {
      final codificado = Uint8List.fromList(utf8.encode(texto));
      return ByteData.sublistView(codificado);
    }
    throw FlutterError('Asset ausente no AssetBundleFake: $key');
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    chavesRequisitadas.add(key);
    if (chavesComErro.contains(key)) {
      throw FlutterError('Falha simulada ao carregar asset textual: $key');
    }
    final texto = textos[key];
    if (texto != null) {
      return texto;
    }
    final bytes = binarios[key];
    if (bytes != null) {
      return utf8.decode(bytes);
    }
    throw FlutterError('Asset textual ausente no AssetBundleFake: $key');
  }
}
