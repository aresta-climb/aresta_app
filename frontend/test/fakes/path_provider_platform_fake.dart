// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Biblioteca `test-only` de Fake determinístico para [PathProviderPlatform].
///
/// Aponta diretórios de documentos, suporte, biblioteca e cache/temporários para um
/// diretório real de sistema (`Directory.systemTemp`) e permite simular falhas
/// determinísticas de I/O sem reimplementar stubs inline em cada arquivo de teste.
class PathProviderPlatformFake extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  /// Diretório raiz retornado por padrão para documentos, suporte e biblioteca.
  final String caminhoBase;

  /// Diretório opcional exclusivo para [getApplicationDocumentsPath].
  final String? caminhoDocumentos;

  /// Diretório opcional exclusivo para [getApplicationSupportPath].
  final String? caminhoSuporte;

  /// Diretório opcional exclusivo para [getLibraryPath].
  final String? caminhoBiblioteca;

  /// Diretório opcional retornado por [getTemporaryPath] e [getApplicationCachePath].
  final String? caminhoTemporario;

  /// Exceção determinística opcional lançada por [getApplicationDocumentsPath].
  Object? erroDocumentos;

  /// Exceção determinística opcional lançada por [getApplicationSupportPath].
  Object? erroSuporte;

  /// Exceção determinística opcional lançada por [getLibraryPath].
  Object? erroBiblioteca;

  /// Exceção determinística opcional lançada por [getTemporaryPath] e [getApplicationCachePath].
  Object? erroTemporario;

  /// Exceção determinística padrão lançada por qualquer método quando um erro específico não é definido.
  Object? erroPadrao;

  /// Contador de chamadas a [getApplicationDocumentsPath] para verificar deduplicação de leituras.
  int totalChamadasDocumentos = 0;

  /// Bloqueador assíncrono opcional aguardado por [getApplicationDocumentsPath] antes de responder.
  Completer<void>? bloqueadorDocumentos;

  /// Cria um [PathProviderPlatformFake] apontando para [caminhoBase].
  PathProviderPlatformFake(
    this.caminhoBase, {
    this.caminhoDocumentos,
    this.caminhoSuporte,
    this.caminhoBiblioteca,
    this.caminhoTemporario,
    this.erroDocumentos,
    this.erroSuporte,
    this.erroBiblioteca,
    this.erroTemporario,
    this.erroPadrao,
  });

  /// Cria um [PathProviderPlatformFake] a partir de um [Directory] já criado.
  factory PathProviderPlatformFake.deDiretorio(
    Directory diretorio, {
    String? caminhoDocumentos,
    String? caminhoSuporte,
    String? caminhoBiblioteca,
    String? caminhoTemporario,
    Object? erroDocumentos,
    Object? erroSuporte,
    Object? erroBiblioteca,
    Object? erroTemporario,
    Object? erroPadrao,
  }) => PathProviderPlatformFake(
    diretorio.path,
    caminhoDocumentos: caminhoDocumentos,
    caminhoSuporte: caminhoSuporte,
    caminhoBiblioteca: caminhoBiblioteca,
    caminhoTemporario: caminhoTemporario,
    erroDocumentos: erroDocumentos,
    erroSuporte: erroSuporte,
    erroBiblioteca: erroBiblioteca,
    erroTemporario: erroTemporario,
    erroPadrao: erroPadrao,
  );

  /// Cria um [PathProviderPlatformFake] configurado para lançar [erro] em todas as consultas.
  factory PathProviderPlatformFake.comErro(Object erro) =>
      PathProviderPlatformFake('', erroPadrao: erro);

  @override
  Future<String?> getApplicationDocumentsPath() async {
    totalChamadasDocumentos++;
    final bloqueador = bloqueadorDocumentos;
    if (bloqueador != null && !bloqueador.isCompleted) {
      await bloqueador.future;
    }
    final erro = erroDocumentos ?? erroPadrao;
    if (erro != null) {
      throw erro;
    }
    return caminhoDocumentos ?? caminhoBase;
  }

  @override
  Future<String?> getApplicationSupportPath() async {
    final erro = erroSuporte ?? erroPadrao;
    if (erro != null) {
      throw erro;
    }
    return caminhoSuporte ?? caminhoBase;
  }

  @override
  Future<String?> getLibraryPath() async {
    final erro = erroBiblioteca ?? erroPadrao;
    if (erro != null) {
      throw erro;
    }
    return caminhoBiblioteca ?? caminhoBase;
  }

  @override
  Future<String?> getTemporaryPath() async {
    final erro = erroTemporario ?? erroPadrao;
    if (erro != null) {
      throw erro;
    }
    return caminhoTemporario ?? caminhoBase;
  }

  @override
  Future<String?> getApplicationCachePath() async {
    final erro = erroTemporario ?? erroPadrao;
    if (erro != null) {
      throw erro;
    }
    return caminhoTemporario ?? caminhoBase;
  }
}

/// Remove recursivamente um diretório temporário de teste, tolerando bloqueios
/// transitórios do sistema de arquivos (ex.: handles abertos no Windows durante `tearDown`).
void excluirDiretorioTemporarioSeguro(Directory diretorio) {
  if (!diretorio.existsSync()) {
    return;
  }
  try {
    diretorio.deleteSync(recursive: true);
  } on FileSystemException {
    // Bloqueio transitório do SO em tearDown não invalida o resultado do teste.
  }
}
