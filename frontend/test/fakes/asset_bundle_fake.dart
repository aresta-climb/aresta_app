// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [AssetBundle].
///
/// Permite servir assets binários e textuais diretamente da memória RAM, configurar
/// conteúdo padrão ou manipuladores assíncronos (ex.: `Completer`) e simular
/// falhas determinísticas por chave ou globais sem reimplementar stubs inline.
class AssetBundleFake extends CachingAssetBundle {
  /// Mapa de assets binários indexados pelo caminho lógico do asset.
  final Map<String, Uint8List> binarios;

  /// Mapa de assets textuais UTF-8 indexados pelo caminho lógico do asset.
  final Map<String, String> textos;

  /// Conjunto de chaves que devem falhar deterministicamente ao serem carregadas.
  final Set<String> chavesComErro;

  /// Conteúdo binário padrão retornado quando uma chave não consta em [binarios] nem [textos].
  Uint8List? binarioPadrao;

  /// Conteúdo textual padrão retornado quando uma chave não consta em [textos] nem [binarios].
  String? textoPadrao;

  /// Exceção determinística lançada para qualquer chave quando configurada.
  Object? erroPadrao;

  /// Gancho assíncrono opcional para interceptar [load].
  Future<ByteData> Function(String chave)? aoCarregar;

  /// Gancho assíncrono opcional para interceptar [loadString].
  Future<String> Function(String chave)? aoCarregarString;

  /// Histórico ordenado das chaves solicitadas em [load] ou [loadString].
  final List<String> chavesRequisitadas = [];

  /// Cria um [AssetBundleFake] com conteúdos binários, textuais, padrões e falhas opcionais.
  AssetBundleFake({
    Map<String, List<int>> binariosIniciais = const {},
    Map<String, String> textosIniciais = const {},
    Set<String> chavesComErroIniciais = const {},
    List<int>? binarioPadrao,
    this.textoPadrao,
    this.erroPadrao,
    this.aoCarregar,
    this.aoCarregarString,
  }) : binarios = {
         for (final entry in binariosIniciais.entries)
           entry.key: Uint8List.fromList(entry.value),
       },
       textos = Map<String, String>.from(textosIniciais),
       chavesComErro = Set<String>.from(chavesComErroIniciais),
       binarioPadrao = binarioPadrao == null
           ? null
           : Uint8List.fromList(binarioPadrao);

  /// Registra ou substitui um asset binário em memória.
  void registrarAsset(String chave, List<int> bytes) {
    binarios[chave] = Uint8List.fromList(bytes);
  }

  /// Registra ou substitui um asset textual UTF-8 em memória.
  void registrarTexto(String chave, String conteudo) {
    textos[chave] = conteudo;
  }

  @override
  Future<ByteData> load(String key) async {
    chavesRequisitadas.add(key);
    final callback = aoCarregar;
    if (callback != null) {
      return callback(key);
    }
    final erroGlobal = erroPadrao;
    if (erroGlobal != null) {
      throw erroGlobal;
    }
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
    if (binarioPadrao != null) {
      final copia = Uint8List.fromList(binarioPadrao!);
      return ByteData.sublistView(copia);
    }
    if (textoPadrao != null) {
      final codificado = Uint8List.fromList(utf8.encode(textoPadrao!));
      return ByteData.sublistView(codificado);
    }
    throw FlutterError('Asset ausente no AssetBundleFake: $key');
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    chavesRequisitadas.add(key);
    final callback = aoCarregarString;
    if (callback != null) {
      return callback(key);
    }
    final erroGlobal = erroPadrao;
    if (erroGlobal != null) {
      throw erroGlobal;
    }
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
    if (textoPadrao != null) {
      return textoPadrao!;
    }
    if (binarioPadrao != null) {
      return utf8.decode(binarioPadrao!);
    }
    throw FlutterError('Asset textual ausente no AssetBundleFake: $key');
  }
}
