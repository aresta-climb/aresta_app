// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Biblioteca `test-only` de Fake determinístico sobre a fronteira externa `dart:io` ([IOOverrides]).
///
/// Permite simular falhas determinísticas de sistema de arquivos ([FileSystemException])
/// em exclusões de diretórios, listagens, leituras de tamanho ou escritas de arquivo
/// para caminhos específicos no Windows, macOS e Linux CI, preservando os demais
/// arquivos e diretórios reais em `Directory.systemTemp` intactos.
final class SistemaArquivosIoOverridesFake extends IOOverrides {
  /// Fragmentos de caminho (normalizados com `/`) cuja exclusão de diretório deve lançar [FileSystemException].
  final Set<String> caminhosFalhaExclusaoDiretorio;

  /// Fragmentos de caminho (normalizados com `/`) cuja listagem de diretório deve lançar [FileSystemException].
  final Set<String> caminhosFalhaListagemDiretorio;

  /// Fragmentos de caminho (normalizados com `/`) cuja escrita de arquivo deve lançar [FileSystemException].
  final Set<String> caminhosFalhaEscritaArquivo;

  /// Cria uma instância configurável de [SistemaArquivosIoOverridesFake].
  SistemaArquivosIoOverridesFake({
    Set<String> caminhosFalhaExclusaoDiretorio = const <String>{},
    Set<String> caminhosFalhaListagemDiretorio = const <String>{},
    Set<String> caminhosFalhaEscritaArquivo = const <String>{},
  }) : caminhosFalhaExclusaoDiretorio = caminhosFalhaExclusaoDiretorio
           .map(_normalizar)
           .toSet(),
       caminhosFalhaListagemDiretorio = caminhosFalhaListagemDiretorio
           .map(_normalizar)
           .toSet(),
       caminhosFalhaEscritaArquivo = caminhosFalhaEscritaArquivo
           .map(_normalizar)
           .toSet();

  static String _normalizar(String caminho) => caminho.replaceAll('\\', '/');

  bool _casaAlgum(String caminho, Set<String> alvos) {
    if (alvos.isEmpty) return false;
    final norm = _normalizar(caminho);
    return alvos.any(norm.contains);
  }

  /// Executa [acao] sob este [IOOverrides] determinístico.
  Future<T> executar<T>(Future<T> Function() acao) =>
      IOOverrides.runWithIOOverrides(acao, this);

  @override
  Directory createDirectory(String path) {
    final real = super.createDirectory(path);
    final falharDelete = _casaAlgum(path, caminhosFalhaExclusaoDiretorio);
    final falharList = _casaAlgum(path, caminhosFalhaListagemDiretorio);
    if (!falharDelete && !falharList) {
      return real;
    }
    return _DiretorioComFalhaSimulada(
      real,
      falharExclusao: falharDelete,
      falharListagem: falharList,
    );
  }

  @override
  File createFile(String path) {
    final real = super.createFile(path);
    if (!_casaAlgum(path, caminhosFalhaEscritaArquivo)) {
      return real;
    }
    return _ArquivoComFalhaEscritaSimulada(real);
  }
}

class _DiretorioComFalhaSimulada implements Directory {
  final Directory _real;
  final bool falharExclusao;
  final bool falharListagem;

  const _DiretorioComFalhaSimulada(
    this._real, {
    required this.falharExclusao,
    required this.falharListagem,
  });

  Never _lancarExclusao() => throw FileSystemException(
    'Falha determinística simulada ao excluir diretório',
    _real.path,
  );

  Never _lancarListagem() => throw FileSystemException(
    'Falha determinística simulada ao listar diretório',
    _real.path,
  );

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) async {
    if (falharExclusao) _lancarExclusao();
    return _real.delete(recursive: recursive);
  }

  @override
  void deleteSync({bool recursive = false}) {
    if (falharExclusao) _lancarExclusao();
    _real.deleteSync(recursive: recursive);
  }

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) {
    if (falharListagem) {
      return Stream<FileSystemEntity>.error(
        FileSystemException(
          'Falha determinística simulada ao listar diretório',
          _real.path,
        ),
      );
    }
    return _real.list(recursive: recursive, followLinks: followLinks);
  }

  @override
  List<FileSystemEntity> listSync({
    bool recursive = false,
    bool followLinks = true,
  }) {
    if (falharListagem) _lancarListagem();
    return _real.listSync(recursive: recursive, followLinks: followLinks);
  }

  @override
  Directory get absolute => _real.absolute;

  @override
  Future<Directory> create({bool recursive = false}) =>
      _real.create(recursive: recursive);

  @override
  void createSync({bool recursive = false}) =>
      _real.createSync(recursive: recursive);

  @override
  Future<Directory> createTemp([String? prefix]) => _real.createTemp(prefix);

  @override
  Directory createTempSync([String? prefix]) => _real.createTempSync(prefix);

  @override
  Future<bool> exists() => _real.exists();

  @override
  bool existsSync() => _real.existsSync();

  @override
  bool get isAbsolute => _real.isAbsolute;

  @override
  Directory get parent => _real.parent;

  @override
  String get path => _real.path;

  @override
  Future<Directory> rename(String newPath) => _real.rename(newPath);

  @override
  Directory renameSync(String newPath) => _real.renameSync(newPath);

  @override
  Future<String> resolveSymbolicLinks() => _real.resolveSymbolicLinks();

  @override
  String resolveSymbolicLinksSync() => _real.resolveSymbolicLinksSync();

  @override
  Future<FileStat> stat() => _real.stat();

  @override
  FileStat statSync() => _real.statSync();

  @override
  Uri get uri => _real.uri;

  @override
  Stream<FileSystemEvent> watch({
    int events = FileSystemEvent.all,
    bool recursive = false,
  }) => _real.watch(events: events, recursive: recursive);
}

class _ArquivoComFalhaEscritaSimulada implements File {
  final File _real;

  const _ArquivoComFalhaEscritaSimulada(this._real);

  Never _lancarEscrita() => throw FileSystemException(
    'Falha determinística simulada ao gravar arquivo',
    _real.path,
  );

  @override
  Future<File> writeAsString(
    String contents, {
    FileMode mode = FileMode.write,
    Encoding encoding = utf8,
    bool flush = false,
  }) async => _lancarEscrita();

  @override
  void writeAsStringSync(
    String contents, {
    FileMode mode = FileMode.write,
    Encoding encoding = utf8,
    bool flush = false,
  }) => _lancarEscrita();

  @override
  Future<File> writeAsBytes(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) async => _lancarEscrita();

  @override
  void writeAsBytesSync(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) => _lancarEscrita();

  @override
  File get absolute => _real.absolute;

  @override
  Future<File> copy(String newPath) => _real.copy(newPath);

  @override
  File copySync(String newPath) => _real.copySync(newPath);

  @override
  Future<File> create({bool recursive = false, bool exclusive = false}) =>
      _real.create(recursive: recursive, exclusive: exclusive);

  @override
  void createSync({bool recursive = false, bool exclusive = false}) =>
      _real.createSync(recursive: recursive, exclusive: exclusive);

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) =>
      _real.delete(recursive: recursive);

  @override
  void deleteSync({bool recursive = false}) =>
      _real.deleteSync(recursive: recursive);

  @override
  Future<bool> exists() => _real.exists();

  @override
  bool existsSync() => _real.existsSync();

  @override
  bool get isAbsolute => _real.isAbsolute;

  @override
  Future<DateTime> lastAccessed() => _real.lastAccessed();

  @override
  DateTime lastAccessedSync() => _real.lastAccessedSync();

  @override
  Future<DateTime> lastModified() => _real.lastModified();

  @override
  DateTime lastModifiedSync() => _real.lastModifiedSync();

  @override
  Future<int> length() => _real.length();

  @override
  int lengthSync() => _real.lengthSync();

  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) =>
      _real.open(mode: mode);

  @override
  Stream<List<int>> openRead([int? start, int? end]) =>
      _real.openRead(start, end);

  @override
  RandomAccessFile openSync({FileMode mode = FileMode.read}) =>
      _real.openSync(mode: mode);

  @override
  IOSink openWrite({FileMode mode = FileMode.write, Encoding encoding = utf8}) =>
      _real.openWrite(mode: mode, encoding: encoding);

  @override
  Directory get parent => _real.parent;

  @override
  String get path => _real.path;

  @override
  Future<Uint8List> readAsBytes() => _real.readAsBytes();

  @override
  Uint8List readAsBytesSync() => _real.readAsBytesSync();

  @override
  Future<List<String>> readAsLines({Encoding encoding = utf8}) =>
      _real.readAsLines(encoding: encoding);

  @override
  List<String> readAsLinesSync({Encoding encoding = utf8}) =>
      _real.readAsLinesSync(encoding: encoding);

  @override
  Future<String> readAsString({Encoding encoding = utf8}) =>
      _real.readAsString(encoding: encoding);

  @override
  String readAsStringSync({Encoding encoding = utf8}) =>
      _real.readAsStringSync(encoding: encoding);

  @override
  Future<File> rename(String newPath) => _real.rename(newPath);

  @override
  File renameSync(String newPath) => _real.renameSync(newPath);

  @override
  Future<String> resolveSymbolicLinks() => _real.resolveSymbolicLinks();

  @override
  String resolveSymbolicLinksSync() => _real.resolveSymbolicLinksSync();

  @override
  Future setLastAccessed(DateTime time) => _real.setLastAccessed(time);

  @override
  void setLastAccessedSync(DateTime time) => _real.setLastAccessedSync(time);

  @override
  Future setLastModified(DateTime time) => _real.setLastModified(time);

  @override
  void setLastModifiedSync(DateTime time) => _real.setLastModifiedSync(time);

  @override
  Future<FileStat> stat() => _real.stat();

  @override
  FileStat statSync() => _real.statSync();

  @override
  Uri get uri => _real.uri;

  @override
  Stream<FileSystemEvent> watch({
    int events = FileSystemEvent.all,
    bool recursive = false,
  }) => _real.watch(events: events, recursive: recursive);
}
