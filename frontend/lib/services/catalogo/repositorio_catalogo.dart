// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../aresta_api/openapi/generated/dart/catalogo.dart';
import '../../aresta_api/sql/generated/dart/catalogo_sql.dart';
import '../../data/modelos/item_catalogo_busca.dart';
import '../../utils/calculadora_distancia_estrada.dart';
import '../firebase/app_logger.dart';
import 'consultas_relacionais_catalogo.dart';
import 'perfil_grau_pico.dart';

export '../../data/modelos/item_catalogo_busca.dart';
export 'perfil_grau_pico.dart';

/// Repositório responsável por gerenciar o banco SQLite local do catálogo (`catalogo.db`).
///
/// Serializa abertura, migrações DDL, aplicação transacional de deltas (`apply_delta`),
/// substituição atômica validada em `full_download` e delega consultas relacionais de
/// leitura a [ConsultasRelacionaisCatalogo].
class RepositorioCatalogo {
  /// Limite máximo de variáveis SQLite por fatia em consultas `WHERE uid IN (?, ...)`.
  static const int tamanhoMaximoLoteUids =
      ConsultasRelacionaisCatalogo.tamanhoMaximoLoteUids;

  final Future<String> Function() _provedorCaminhoBanco;
  final DatabaseFactory? _fabricaBanco;
  Database? _banco;
  String? _caminhoAberto;
  Future<void>? _filaOperacoes;

  /// Notificador incrementado sempre que o banco de dados do catálogo é modificado.
  final ValueNotifier<int> versaoNotificador = ValueNotifier<int>(0);

  RepositorioCatalogo({
    Future<String> Function()? provedorCaminhoBanco,
    DatabaseFactory? fabricaBanco,
  }) : _provedorCaminhoBanco =
           provedorCaminhoBanco ?? _obterCaminhoPadraoCatalogo,
       _fabricaBanco = fabricaBanco;

  static Future<String> _obterCaminhoPadraoCatalogo() async {
    final diretorio = await getApplicationDocumentsDirectory();
    return '${diretorio.path}/catalogo.db';
  }

  Future<T> _executarSerializado<T>(Future<T> Function() operacao) async {
    final anterior = _filaOperacoes;
    final conclusao = Completer<void>();
    _filaOperacoes = conclusao.future;
    if (anterior != null) {
      await anterior;
    }
    try {
      return await operacao();
    } finally {
      if (identical(_filaOperacoes, conclusao.future)) {
        _filaOperacoes = null;
      }
      conclusao.complete();
    }
  }

  Future<Database> _obterBanco() async {
    final caminho = await _provedorCaminhoBanco();
    if (_banco != null && _bancoEstaAberto && _caminhoAberto == caminho) {
      return _banco!;
    }
    await _fecharInterno();

    final arquivo = File(caminho);
    if (!arquivo.parent.existsSync()) {
      arquivo.parent.createSync(recursive: true);
    }

    final db = await (_fabricaBanco ?? databaseFactory).openDatabase(
      caminho,
      options: OpenDatabaseOptions(
        version: 1,
        onOpen: (db) async {
          final infoCroquis = await db.rawQuery(
            'PRAGMA table_info(catalogo_croquis)',
          );
          final nomesColunas = infoCroquis
              .map((c) => c['name'] as String?)
              .toSet();
          if (nomesColunas.isNotEmpty) {
            if (nomesColunas.contains('uf') &&
                !nomesColunas.contains('estado')) {
              await db.execute(
                'ALTER TABLE catalogo_croquis RENAME COLUMN uf TO estado',
              );
            }
            if (nomesColunas.contains('atualizado_em')) {
              await db.execute(
                'ALTER TABLE catalogo_croquis DROP COLUMN atualizado_em',
              );
            }
            if (!nomesColunas.contains('latitude_e7')) {
              await db.execute(
                'ALTER TABLE catalogo_croquis ADD COLUMN latitude_e7 INTEGER',
              );
            }
            if (!nomesColunas.contains('longitude_e7')) {
              await db.execute(
                'ALTER TABLE catalogo_croquis ADD COLUMN longitude_e7 INTEGER',
              );
            }
            if (!nomesColunas.contains('url_google_maps')) {
              await db.execute(
                'ALTER TABLE catalogo_croquis ADD COLUMN url_google_maps TEXT',
              );
            }
          }
          final ddlDistancias = await db.rawQuery(
            "SELECT sql FROM sqlite_master WHERE type='table' AND name='catalogo_distancias_estrada'",
          );
          final sqlDistancias = ddlDistancias.isNotEmpty
              ? (ddlDistancias.first['sql'] as String).toUpperCase()
              : '';
          final precisaMigrarDistancias =
              ddlDistancias.isNotEmpty &&
              (!sqlDistancias.contains('WITHOUT ROWID') ||
                  !sqlDistancias.contains('DURACAO_MINUTOS'));
          List<Map<String, Object?>> distanciasLegadas = const [];
          if (precisaMigrarDistancias) {
            distanciasLegadas = await db.query('catalogo_distancias_estrada');
            await db.execute('DROP TABLE catalogo_distancias_estrada');
          }
          await db.execute(
            'DROP INDEX IF EXISTS idx_catalogo_distancias_estrada_no',
          );
          for (final ddl in comandosDdlCatalogo) {
            await db.execute(ddl);
          }
          if (distanciasLegadas.isNotEmpty) {
            final lote = db.batch();
            for (final linha in distanciasLegadas) {
              lote.insert(
                'catalogo_distancias_estrada',
                linha,
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
            }
            await lote.commit(noResult: true);
          }
        },
      ),
    );
    _banco = db;
    _caminhoAberto = caminho;
    return db;
  }

  bool get _bancoEstaAberto => _banco != null && _banco!.isOpen;

  Future<bool> _arquivoExiste() async {
    final caminho = await _provedorCaminhoBanco();
    return File(caminho).existsSync();
  }

  /// Lê o hash `versao_catalogo` diretamente da tabela `catalogo_meta`.
  Future<String> obterVersaoCatalogo() {
    return _executarSerializado(() async {
      if (!await _arquivoExiste()) {
        return '';
      }
      final db = await _obterBanco();
      final linhas = await db.query(
        'catalogo_meta',
        columns: ['valor'],
        where: "chave = 'versao_catalogo'",
        limit: 1,
      );
      if (linhas.isNotEmpty) {
        final valor = linhas.first['valor'] as String?;
        if (valor != null && valor.isNotEmpty) {
          return valor;
        }
      }
      return '';
    });
  }

  /// Aplica transacionalmente um pacote de sincronização incremental ([RespostaSyncCatalogo]).
  Future<void> aplicarDelta(RespostaSyncCatalogo delta) {
    return _executarSerializado(() async {
      final db = await _obterBanco();
      await db.transaction((txn) async {
        final batch = txn.batch();

        for (final uid in delta.deletes?.entidades ?? const <String>[]) {
          batch.delete('catalogo_aresta', where: 'uid = ?', whereArgs: [uid]);
        }
        for (final croquiUid in delta.deletes?.croquis ?? const <String>[]) {
          batch.delete(
            'catalogo_croquis',
            where: 'croqui_uid = ?',
            whereArgs: [croquiUid],
          );
          batch.delete(
            'catalogo_aresta',
            where: 'croqui_uid = ?',
            whereArgs: [croquiUid],
          );
          batch.delete(
            'catalogo_distancias_estrada',
            where: 'croqui_uid = ?',
            whereArgs: [croquiUid],
          );
        }
        for (final noOsmId in delta.deletes?.nosEstrada ?? const <int>[]) {
          batch.delete(
            'catalogo_nos_estrada',
            where: 'no_osm_id = ?',
            whereArgs: [noOsmId],
          );
          batch.delete(
            'catalogo_distancias_estrada',
            where: 'no_osm_id = ?',
            whereArgs: [noOsmId],
          );
        }
        for (final croquiUid
            in delta.deletes?.distanciasEstrada ?? const <String>[]) {
          batch.delete(
            'catalogo_distancias_estrada',
            where: 'croqui_uid = ?',
            whereArgs: [croquiUid],
          );
        }

        for (final c in delta.upserts?.croquis ?? const <CatalogoCroqui>[]) {
          batch.insert(
            'catalogo_croquis',
            LinhaCatalogoCroquis(
              croquiUid: c.croquiUid,
              idSlug: c.idSlug,
              nome: c.nome,
              cidade: c.cidade,
              estado: c.estado,
              latitudeE7: c.latitudeE7,
              longitudeE7: c.longitudeE7,
              urlGoogleMaps: c.urlGoogleMaps,
            ).toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        for (final e
            in delta.upserts?.entidades ?? const <CatalogoEntidade>[]) {
          batch.insert(
            'catalogo_aresta',
            LinhaCatalogoAresta(
              uid: e.uid,
              tipo: e.tipo,
              croquiUid: e.croquiUid,
              nome: e.nome,
              escaladaGrau: e.escaladaGrau,
              escaladaTipo: e.escaladaTipo,
              setorUid: e.setorUid,
              grupoUid: e.grupoUid,
            ).toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        for (final n
            in delta.upserts?.nosEstrada ?? const <CatalogoNoEstrada>[]) {
          batch.insert(
            'catalogo_nos_estrada',
            LinhaCatalogoNosEstrada(
              noOsmId: n.noOsmId,
              latitudeE7: n.latitudeE7,
              longitudeE7: n.longitudeE7,
            ).toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        for (final d
            in delta.upserts?.distanciasEstrada ??
                const <CatalogoDistanciaEstrada>[]) {
          batch.insert(
            'catalogo_distancias_estrada',
            LinhaCatalogoDistanciasEstrada(
              croquiUid: d.croquiUid,
              noOsmId: d.noOsmId,
              distanciaMetros: d.distanciaMetros,
              naBorda: d.naBorda ?? 0,
              duracaoMinutos: d.duracaoMinutos ?? 0,
            ).toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        final versaoDestino = delta.versaoDestino ?? delta.versaoAtual;
        if (versaoDestino != null && versaoDestino.isNotEmpty) {
          batch.insert(
            'catalogo_meta',
            LinhaCatalogoMeta(
              chave: 'versao_catalogo',
              valor: versaoDestino,
            ).toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        await batch.commit(noResult: true);
      });

      versaoNotificador.value++;
    });
  }

  static const List<int> _assinaturaCabecalhoSqlite = <int>[
    0x53, 0x51, 0x4c, 0x69, 0x74, 0x65, 0x20, 0x66,
    0x6f, 0x72, 0x6d, 0x61, 0x74, 0x20, 0x33, 0x00,
  ];

  static bool _possuiCabecalhoSqliteValido(Uint8List bytes) {
    if (bytes.length < 100) return false;
    for (var i = 0; i < _assinaturaCabecalhoSqlite.length; i++) {
      if (bytes[i] != _assinaturaCabecalhoSqlite[i]) {
        return false;
      }
    }
    return true;
  }

  static void _validarCabecalhoEGravarTemp(
    String caminhoTemp,
    Uint8List bytesNovoBanco,
  ) {
    if (!_possuiCabecalhoSqliteValido(bytesNovoBanco)) {
      throw const FormatException(
        'Cabeçalho SQLite inválido em catalogo.db recebido.',
      );
    }
    final arquivoTemp = File(caminhoTemp);
    if (!arquivoTemp.parent.existsSync()) {
      arquivoTemp.parent.createSync(recursive: true);
    }
    arquivoTemp.writeAsBytesSync(bytesNovoBanco, flush: true);
  }

  static Future<void> _executarValidacaoCabecalhoEmIsolate(
    String caminhoTemp,
    Uint8List bytesNovoBanco,
  ) {
    return Isolate.run(
      () => _validarCabecalhoEGravarTemp(caminhoTemp, bytesNovoBanco),
    );
  }

  /// Substitui atomicamente o arquivo `catalogo.db` local pelos [bytesNovoBanco] validados.
  Future<void> substituirBancoCompleto(Uint8List bytesNovoBanco) {
    return _executarSerializado(() async {
      final caminho = await _provedorCaminhoBanco();
      final caminhoTemp = '$caminho.tmp';
      final arquivoTemp = File(caminhoTemp);

      try {
        await _executarValidacaoCabecalhoEmIsolate(caminhoTemp, bytesNovoBanco);

        Database? dbTemp;
        var integro = false;
        try {
          dbTemp = await (_fabricaBanco ?? databaseFactory).openDatabase(
            caminhoTemp,
            options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
          );
          final verificacao = await dbTemp.rawQuery('PRAGMA quick_check');
          integro =
              verificacao.length == 1 &&
              verificacao.first.values.first?.toString().toLowerCase() == 'ok';
        } finally {
          await dbTemp?.close();
        }

        if (!integro) {
          throw const FormatException(
            'Catálogo SQLite reprovado em PRAGMA quick_check.',
          );
        }
      } catch (erro, stackTrace) {
        if (arquivoTemp.existsSync()) {
          arquivoTemp.deleteSync();
        }
        AppLogger.instance.logError(
          'Falha na validação estrutural de catalogo.db antes da substituição atômica',
          error: erro,
          stackTrace: stackTrace,
        );
        if (erro is FormatException) rethrow;
        throw FormatException('Catálogo SQLite inválido ou corrompido: $erro');
      }

      await _fecharInterno();
      for (final sufixo in const ['-wal', '-shm', '-journal']) {
        final arquivoAuxiliar = File('$caminho$sufixo');
        if (arquivoAuxiliar.existsSync()) {
          arquivoAuxiliar.deleteSync();
        }
      }
      await arquivoTemp.rename(caminho);
      versaoNotificador.value++;
    });
  }

  Future<String?> obterIdSlugPorUid(String uid) => _executarSerializado(
    () async => !await _arquivoExiste()
        ? null
        : ConsultasRelacionaisCatalogo.obterIdSlugPorUid(
            await _obterBanco(),
            uid,
          ),
  );

  Future<ItemCatalogoBusca?> obterItemPorUid(String uid) =>
      _executarSerializado(
        () async => !await _arquivoExiste()
            ? null
            : ConsultasRelacionaisCatalogo.obterItemPorUid(
                await _obterBanco(),
                uid,
              ),
      );

  Future<Map<String, ItemCatalogoBusca>> obterItensPorUids(
    Iterable<String> uids,
  ) {
    final unicos = uids
        .where((u) => u.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (unicos.isEmpty) {
      return Future<Map<String, ItemCatalogoBusca>>.value(
        const <String, ItemCatalogoBusca>{},
      );
    }
    return _executarSerializado(
      () async => !await _arquivoExiste()
          ? const <String, ItemCatalogoBusca>{}
          : ConsultasRelacionaisCatalogo.obterItensPorUids(
              await _obterBanco(),
              unicos,
            ),
    );
  }

  Future<List<LinhaCatalogoCroquis>> listarCroquis() => _executarSerializado(
    () async => !await _arquivoExiste()
        ? const []
        : ConsultasRelacionaisCatalogo.listarCroquis(await _obterBanco()),
  );

  Future<List<ItemCatalogoBusca>> listarEntidadesDetalhadas() =>
      _executarSerializado(
        () async => !await _arquivoExiste()
            ? const []
            : ConsultasRelacionaisCatalogo.listarEntidadesDetalhadas(
                await _obterBanco(),
              ),
      );

  Future<CalculadoraDistanciaEstrada> carregarMalhaEstrada() =>
      _executarSerializado(
        () async => !await _arquivoExiste()
            ? const CalculadoraDistanciaEstrada.vazia()
            : ConsultasRelacionaisCatalogo.carregarMalhaEstrada(
                await _obterBanco(),
              ),
      );

  Future<Map<String, PerfilGrauPico>> carregarPerfisGrauPorCroqui() =>
      _executarSerializado(
        () async => !await _arquivoExiste()
            ? const <String, PerfilGrauPico>{}
            : ConsultasRelacionaisCatalogo.carregarPerfisGrauPorCroqui(
                await _obterBanco(),
              ),
      );

  Future<void> _fecharInterno() async {
    final db = _banco;
    _banco = null;
    _caminhoAberto = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  Future<void> fechar() {
    if (_banco == null && _filaOperacoes == null) {
      return Future<void>.value();
    }
    return _executarSerializado(_fecharInterno);
  }
}
