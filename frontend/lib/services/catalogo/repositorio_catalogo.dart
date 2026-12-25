// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../aresta_api/openapi/generated/dart/catalogo.dart';
import '../../aresta_api/sql/generated/dart/catalogo_sql.dart';
import '../../utils/calculadora_distancia_estrada.dart';
import '../firebase/app_logger.dart';
import 'perfil_grau_pico.dart';

export 'perfil_grau_pico.dart';

/// Modelo enriquecido de uma entidade do catálogo SQLite (`catalogo_aresta`)
/// combinada via `LEFT JOIN` com os nomes do setor pai, grupo pai e metadados do croqui.
class ItemCatalogoBusca {
  /// Identificador universal imutável (NanoID 14c) da entidade.
  final String uid;

  /// Categoria da entidade (`'escalada'`, `'setor'` ou `'grupo'`).
  final String tipo;

  /// Identificador universal do croqui ao qual esta entidade pertence.
  final String croquiUid;

  /// Slug identificador do croqui (ex: `'br_mg_igarape_pedra_grande'`).
  final String idSlug;

  /// Nome da via, setor ou grupo.
  final String nome;

  /// Graduação formatada da escalada (ex: `'6sup'`, `'V4'`, `'45m'`) quando `tipo == 'escalada'`.
  final String? escaladaGrau;

  /// Modalidade da escalada (`'esportiva'`, `'tradicional'`, `'boulder'`, `'multienfiada'`, `'highline'`).
  final String? escaladaTipo;

  /// UID do setor pai imediato (quando aplicável).
  final String? setorUid;

  /// Nome do setor pai resolvido via `LEFT JOIN` (quando aplicável).
  final String? setorNome;

  /// UID do grupo pai (quando aplicável).
  final String? grupoUid;

  /// Nome do grupo pai resolvido via `LEFT JOIN` (quando aplicável).
  final String? grupoNome;

  /// Nome do pico/croqui hospedeiro.
  final String picoNome;

  /// Município onde o pico está localizado.
  final String? cidade;

  /// Sigla da unidade federativa (ex: `'MG'`, `'RJ'`, `'SP'`).
  final String? estado;

  const ItemCatalogoBusca({
    required this.uid,
    required this.tipo,
    required this.croquiUid,
    required this.idSlug,
    required this.nome,
    this.escaladaGrau,
    this.escaladaTipo,
    this.setorUid,
    this.setorNome,
    this.grupoUid,
    this.grupoNome,
    required this.picoNome,
    this.cidade,
    this.estado,
  });

  /// Constrói a instância a partir de uma linha da query relacional do SQLite.
  factory ItemCatalogoBusca.deMapa(Map<String, Object?> mapa) {
    return ItemCatalogoBusca(
      uid: (mapa['uid'] as String?) ?? '',
      tipo: (mapa['tipo'] as String?) ?? '',
      croquiUid: (mapa['croqui_uid'] as String?) ?? '',
      idSlug: (mapa['id_slug'] as String?) ?? '',
      nome: (mapa['nome'] as String?) ?? '',
      escaladaGrau: mapa['escalada_grau'] as String?,
      escaladaTipo: mapa['escalada_tipo'] as String?,
      setorUid: mapa['setor_uid'] as String?,
      setorNome: mapa['setor_nome'] as String?,
      grupoUid: mapa['grupo_uid'] as String?,
      grupoNome: mapa['grupo_nome'] as String?,
      picoNome: (mapa['pico_nome'] as String?) ?? '',
      cidade: mapa['cidade'] as String?,
      estado: mapa['estado'] as String?,
    );
  }
}

/// Repositório responsável por gerenciar o banco SQLite local do catálogo (`catalogo.db`).
///
/// Fornece leitura da versão lógica em `catalogo_meta`, aplicação transacional de deltas
/// (`apply_delta`), substituição atômica em `full_download`, resolução de `id_slug` por UID
/// em $O(1)$ e consultas relacionais para a Busca Global, serializando todas as operações
/// de acesso a disco e SQLite para evitar race conditions.
class RepositorioCatalogo {
  /// Limite máximo de variáveis SQLite por fatia em consultas `WHERE uid IN (?, ...)` (`<= 500 < 999`).
  static const int tamanhoMaximoLoteUids = 500;
  static const int _tamanhoMaximoLoteCroquis = 400;

  static const String _sqlPrefixoEntidadesPorUids = '''
    SELECT
      e.uid,
      e.tipo,
      e.croqui_uid,
      c.id_slug,
      e.nome,
      e.escalada_grau,
      e.escalada_tipo,
      e.setor_uid,
      s.nome AS setor_nome,
      e.grupo_uid,
      g.nome AS grupo_nome,
      c.nome AS pico_nome,
      c.cidade,
      c.estado
    FROM catalogo_aresta e
    JOIN catalogo_croquis c ON c.croqui_uid = e.croqui_uid
    LEFT JOIN catalogo_aresta s ON s.uid = e.setor_uid
    LEFT JOIN catalogo_aresta g ON g.uid = e.grupo_uid
  ''';

  static const String _sqlPrefixoCroquisPorUids = '''
    SELECT
      c.croqui_uid AS uid,
      'pico' AS tipo,
      c.croqui_uid,
      c.id_slug,
      c.nome,
      NULL AS escalada_grau,
      NULL AS escalada_tipo,
      NULL AS setor_uid,
      NULL AS setor_nome,
      NULL AS grupo_uid,
      NULL AS grupo_nome,
      c.nome AS pico_nome,
      c.cidade,
      c.estado
    FROM catalogo_croquis c
  ''';

  /// Query parametrizada estática para resolução de `id_slug` por UID.
  ///
  /// Mantida como `static const` com placeholders `?` para garantir reutilização
  /// do statement compilado (`sqlite3_stmt`) no cache LRU do driver SQLite nativo.
  static const String _sqlObterIdSlugPorUid = '''
    SELECT id_slug FROM catalogo_croquis WHERE croqui_uid = ? OR id_slug = ?
    UNION ALL
    SELECT c.id_slug
    FROM catalogo_aresta a
    JOIN catalogo_croquis c ON c.croqui_uid = a.croqui_uid
    WHERE a.uid = ?
    LIMIT 1
  ''';

  /// Query parametrizada estática para resolução de metadados enriquecidos por UID ou `id_slug`.
  ///
  /// Mantida como `static const` com placeholders `?` para garantir reutilização
  /// do statement compilado (`sqlite3_stmt`) no cache LRU do driver SQLite nativo.
  static const String _sqlObterItemPorUid = '''
    SELECT
      e.uid,
      e.tipo,
      e.croqui_uid,
      c.id_slug,
      e.nome,
      e.escalada_grau,
      e.escalada_tipo,
      e.setor_uid,
      s.nome AS setor_nome,
      e.grupo_uid,
      g.nome AS grupo_nome,
      c.nome AS pico_nome,
      c.cidade,
      c.estado
    FROM catalogo_aresta e
    JOIN catalogo_croquis c ON c.croqui_uid = e.croqui_uid
    LEFT JOIN catalogo_aresta s ON s.uid = e.setor_uid
    LEFT JOIN catalogo_aresta g ON g.uid = e.grupo_uid
    WHERE e.uid = ?
    UNION ALL
    SELECT
      c.croqui_uid AS uid,
      'pico' AS tipo,
      c.croqui_uid,
      c.id_slug,
      c.nome,
      NULL AS escalada_grau,
      NULL AS escalada_tipo,
      NULL AS setor_uid,
      NULL AS setor_nome,
      NULL AS grupo_uid,
      NULL AS grupo_nome,
      c.nome AS pico_nome,
      c.cidade,
      c.estado
    FROM catalogo_croquis c
    WHERE c.croqui_uid = ? OR c.id_slug = ?
    LIMIT 1
  ''';

  /// Query estática para listagem completa das entidades pesquisáveis na Busca Global.
  static const String _sqlListarEntidadesDetalhadas = '''
    SELECT
      e.uid,
      e.tipo,
      e.croqui_uid,
      c.id_slug,
      e.nome,
      e.escalada_grau,
      e.escalada_tipo,
      e.setor_uid,
      s.nome AS setor_nome,
      e.grupo_uid,
      g.nome AS grupo_nome,
      c.nome AS pico_nome,
      c.cidade,
      c.estado
    FROM catalogo_aresta e
    JOIN catalogo_croquis c ON c.croqui_uid = e.croqui_uid
    LEFT JOIN catalogo_aresta s ON s.uid = e.setor_uid
    LEFT JOIN catalogo_aresta g ON g.uid = e.grupo_uid
    WHERE e.tipo IN ('escalada', 'setor', 'grupo')
    ORDER BY e.nome COLLATE NOCASE ASC
  ''';

  /// Query estática para carregar as distâncias e durações rodoviárias associadas tanto ao `croqui_uid`
  /// quanto ao `id_slug` correspondente.
  static const String _sqlCarregarDistanciasEstrada = '''
    SELECT
      d.croqui_uid,
      c.id_slug,
      d.no_osm_id,
      d.distancia_metros,
      d.na_borda,
      d.duracao_minutos
    FROM catalogo_distancias_estrada d
    LEFT JOIN catalogo_croquis c ON c.croqui_uid = d.croqui_uid
  ''';

  /// Query estática para agregação rápida dos graus por croqui na aba `Explorar`.
  static const String _sqlListarGrausEscaladas = '''
    SELECT
      e.croqui_uid,
      c.id_slug,
      e.escalada_grau,
      e.escalada_tipo
    FROM catalogo_aresta e
    LEFT JOIN catalogo_croquis c ON c.croqui_uid = e.croqui_uid
    WHERE e.tipo = 'escalada' AND e.escalada_grau IS NOT NULL
  ''';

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
  })  : _provedorCaminhoBanco =
            provedorCaminhoBanco ?? _obterCaminhoPadraoCatalogo,
        _fabricaBanco = fabricaBanco;

  static Future<String> _obterCaminhoPadraoCatalogo() async {
    final diretorio = await getApplicationDocumentsDirectory();
    return '${diretorio.path}/catalogo.db';
  }

  /// Enfileira [operacao] para execução estritamente sequencial, impedindo que abertura,
  /// substituição de arquivo, consultas e fechamento colidam concorrentemente.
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

  /// Abre ou reutiliza a conexão ativa com o banco SQLite, garantindo o schema DDL.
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
          final infoCroquis =
              await db.rawQuery('PRAGMA table_info(catalogo_croquis)');
          final nomesColunas =
              infoCroquis.map((c) => c['name'] as String?).toSet();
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
          final precisaMigrarDistancias = ddlDistancias.isNotEmpty &&
              (!sqlDistancias.contains('WITHOUT ROWID') ||
                  !sqlDistancias.contains('DURACAO_MINUTOS'));
          List<Map<String, Object?>> distanciasLegadas = const [];
          if (precisaMigrarDistancias) {
            distanciasLegadas =
                await db.query('catalogo_distancias_estrada');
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

  /// Verifica se o arquivo físico do banco `catalogo.db` já existe no armazenamento local.
  Future<bool> _arquivoExiste() async {
    final caminho = await _provedorCaminhoBanco();
    return File(caminho).existsSync();
  }

  /// Lê o hash `versao_catalogo` diretamente da tabela `catalogo_meta`.
  ///
  /// Retorna string vazia (`""`) caso o arquivo `catalogo.db` ainda não exista ou não possua versão.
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

  /// Aplica transacionalmente um pacote de sincronização incremental ([RespostaSyncCatalogo])
  /// executando deleções, inserções/atualizações e a gravação da nova `versao_catalogo` em um único batch.
  Future<void> aplicarDelta(RespostaSyncCatalogo delta) {
    return _executarSerializado(() async {
      final db = await _obterBanco();
      await db.transaction((txn) async {
        final batch = txn.batch();

        final entidadesRemover = delta.deletes?.entidades ?? const <String>[];
        for (final uid in entidadesRemover) {
          batch.delete('catalogo_aresta', where: 'uid = ?', whereArgs: [uid]);
        }

        final croquisRemover = delta.deletes?.croquis ?? const <String>[];
        for (final croquiUid in croquisRemover) {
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

        final nosEstradaRemover = delta.deletes?.nosEstrada ?? const <int>[];
        for (final noOsmId in nosEstradaRemover) {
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

        final distanciasEstradaRemover =
            delta.deletes?.distanciasEstrada ?? const <String>[];
        for (final croquiUid in distanciasEstradaRemover) {
          batch.delete(
            'catalogo_distancias_estrada',
            where: 'croqui_uid = ?',
            whereArgs: [croquiUid],
          );
        }

        final croquisInserir =
            delta.upserts?.croquis ?? const <CatalogoCroqui>[];
        for (final c in croquisInserir) {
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

        final entidadesInserir =
            delta.upserts?.entidades ?? const <CatalogoEntidade>[];
        for (final e in entidadesInserir) {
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

        final nosEstradaInserir =
            delta.upserts?.nosEstrada ?? const <CatalogoNoEstrada>[];
        for (final n in nosEstradaInserir) {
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

        final distanciasEstradaInserir = delta.upserts?.distanciasEstrada ??
            const <CatalogoDistanciaEstrada>[];
        for (final d in distanciasEstradaInserir) {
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

  /// Assinatura binária obrigatória de 16 bytes do cabeçalho SQLite 3 (`"SQLite format 3\x00"`).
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

  /// Substitui atomicamente o arquivo `catalogo.db` local pelos [bytesNovoBanco] baixados em `full_download`,
  /// validando previamente em background o cabeçalho `"SQLite format 3\x00"` e `PRAGMA quick_check == "ok"`
  /// sobre `.tmp` antes de fechar a conexão ativa e remover resíduos (`-wal`, `-shm`, `-journal`).
  Future<void> substituirBancoCompleto(Uint8List bytesNovoBanco) {
    return _executarSerializado(() async {
      final caminho = await _provedorCaminhoBanco();
      final caminhoTemp = '$caminho.tmp';
      final arquivoTemp = File(caminhoTemp);

      try {
        await _executarValidacaoCabecalhoEmIsolate(
          caminhoTemp,
          bytesNovoBanco,
        );

        Database? dbTemp;
        bool integro = false;
        try {
          dbTemp = await (_fabricaBanco ?? databaseFactory).openDatabase(
            caminhoTemp,
            options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
          );
          final verificacao = await dbTemp.rawQuery('PRAGMA quick_check');
          integro = verificacao.length == 1 &&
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
        throw FormatException(
          'Catálogo SQLite inválido ou corrompido: $erro',
        );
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

  /// Resolve em $O(1)$ a qual `id_slug` de croqui um determinado [uid] (de croqui, grupo, setor, escalada ou botão) pertence.
  Future<String?> obterIdSlugPorUid(String uid) {
    return _executarSerializado(() async {
      if (!await _arquivoExiste()) {
        return null;
      }
      final db = await _obterBanco();
      final linhas = await db.rawQuery(
        _sqlObterIdSlugPorUid,
        [uid, uid, uid],
      );
      if (linhas.isNotEmpty) {
        return linhas.first['id_slug'] as String?;
      }
      return null;
    });
  }

  /// Resolve em $O(1)$ os metadados enriquecidos ([ItemCatalogoBusca]) de uma entidade
  /// (`escalada`, `setor`, `grupo`, `pagina` ou `pico`) a partir do seu [uid] ou `id_slug`.
  ///
  /// Retorna `null` caso o banco `catalogo.db` ainda não exista ou o [uid] não conste no catálogo.
  Future<ItemCatalogoBusca?> obterItemPorUid(String uid) {
    return _executarSerializado(() async {
      if (!await _arquivoExiste()) {
        return null;
      }
      final db = await _obterBanco();
      final linhas = await db.rawQuery(
        _sqlObterItemPorUid,
        [uid, uid, uid],
      );
      if (linhas.isNotEmpty) {
        return ItemCatalogoBusca.deMapa(linhas.first);
      }
      return null;
    });
  }

  /// Resolve em lote os metadados enriquecidos ([ItemCatalogoBusca]) de múltiplos [uids] ou `id_slug`s,
  /// fatiando as cláusulas `WHERE ... IN (?, ...)` em lotes `<= 500` sob [_executarSerializado]
  /// para eliminar laços `N+1` e respeitar `SQLITE_MAX_VARIABLE_NUMBER`.
  Future<Map<String, ItemCatalogoBusca>> obterItensPorUids(
    Iterable<String> uids,
  ) {
    final unicos =
        uids.where((u) => u.isNotEmpty).toSet().toList(growable: false);
    if (unicos.isEmpty) {
      return Future<Map<String, ItemCatalogoBusca>>.value(
        const <String, ItemCatalogoBusca>{},
      );
    }

    return _executarSerializado(() async {
      if (!await _arquivoExiste()) {
        return const <String, ItemCatalogoBusca>{};
      }
      final db = await _obterBanco();
      final resultado = <String, ItemCatalogoBusca>{};

      for (var inicio = 0;
          inicio < unicos.length;
          inicio += tamanhoMaximoLoteUids) {
        final fim = math.min(inicio + tamanhoMaximoLoteUids, unicos.length);
        final fatia = unicos.sublist(inicio, fim);
        final marcadores = List<String>.filled(fatia.length, '?').join(',');
        final linhas = await db.rawQuery(
          '$_sqlPrefixoEntidadesPorUids WHERE e.uid IN ($marcadores)',
          fatia,
        );
        for (final linha in linhas) {
          final item = ItemCatalogoBusca.deMapa(linha);
          resultado[item.uid] = item;
        }
      }

      final restantes = unicos
          .where((u) => !resultado.containsKey(u))
          .toSet()
          .toList(growable: false);
      if (restantes.isNotEmpty) {
        final conjuntoRestantes = restantes.toSet();
        for (var inicio = 0;
            inicio < restantes.length;
            inicio += _tamanhoMaximoLoteCroquis) {
          final fim = math.min(
            inicio + _tamanhoMaximoLoteCroquis,
            restantes.length,
          );
          final fatia = restantes.sublist(inicio, fim);
          final marcadores = List<String>.filled(fatia.length, '?').join(',');
          final linhas = await db.rawQuery(
            '$_sqlPrefixoCroquisPorUids WHERE c.croqui_uid IN ($marcadores) OR c.id_slug IN ($marcadores)',
            <Object?>[...fatia, ...fatia],
          );
          for (final linha in linhas) {
            final item = ItemCatalogoBusca.deMapa(linha);
            if (conjuntoRestantes.contains(item.uid)) {
              resultado[item.uid] = item;
            }
            if (conjuntoRestantes.contains(item.idSlug)) {
              resultado[item.idSlug] = item;
            }
          }
        }
      }

      return resultado;
    });
  }

  /// Lista todos os croquis registrados em `catalogo_croquis` ordenados alfabeticamente por nome.
  Future<List<LinhaCatalogoCroquis>> listarCroquis() {
    return _executarSerializado(() async {
      if (!await _arquivoExiste()) {
        return const [];
      }
      final db = await _obterBanco();
      final linhas = await db.query(
        'catalogo_croquis',
        orderBy: 'nome COLLATE NOCASE ASC',
      );
      return linhas.map(LinhaCatalogoCroquis.fromMap).toList();
    });
  }

  /// Lista todas as entidades pesquisáveis (`escalada`, `setor` e `grupo`) enriquecidas
  /// via `LEFT JOIN` com os nomes do setor pai, grupo pai e metadados do pico.
  Future<List<ItemCatalogoBusca>> listarEntidadesDetalhadas() {
    return _executarSerializado(() async {
      if (!await _arquivoExiste()) {
        return const [];
      }
      final db = await _obterBanco();
      final linhas = await db.rawQuery(_sqlListarEntidadesDetalhadas);
      return linhas.map(ItemCatalogoBusca.deMapa).toList();
    });
  }

  /// Carrega a malha de nós rodoviários (`catalogo_nos_estrada`) e distâncias até os croquis
  /// (`catalogo_distancias_estrada`) do banco SQLite local, construindo a [CalculadoraDistanciaEstrada]
  /// indexada tanto por `croqui_uid` quanto por `id_slug`.
  Future<CalculadoraDistanciaEstrada> carregarMalhaEstrada() {
    return _executarSerializado(() async {
      if (!await _arquivoExiste()) {
        return const CalculadoraDistanciaEstrada.vazia();
      }
      final db = await _obterBanco();
      final linhasNos = await db.query('catalogo_nos_estrada');
      if (linhasNos.isEmpty) {
        return const CalculadoraDistanciaEstrada.vazia();
      }

      final coordenadasPorNo = <int, (double, double)>{};
      final distanciasPorNo = <int, Map<String, int>>{};
      final duracoesPorNo = <int, Map<String, int>>{};
      for (final linha in linhasNos) {
        final no = LinhaCatalogoNosEstrada.fromMap(linha);
        coordenadasPorNo[no.noOsmId] = (
          no.latitudeE7 / 1e7,
          no.longitudeE7 / 1e7,
        );
        distanciasPorNo[no.noOsmId] = <String, int>{};
        duracoesPorNo[no.noOsmId] = <String, int>{};
      }

      final portaisPorCroqui = <String, List<PortalBordaPico>>{};
      final linhasDistancias = await db.rawQuery(_sqlCarregarDistanciasEstrada);
      for (final linha in linhasDistancias) {
        final croquiUid = linha['croqui_uid'] as String;
        final idSlug = linha['id_slug'] as String?;
        final noOsmId = linha['no_osm_id'] as int;
        final distanciaMetros = linha['distancia_metros'] as int;
        final naBorda = ((linha['na_borda'] as int?) ?? 0) != 0;
        final duracaoMinutos = (linha['duracao_minutos'] as int?) ?? 0;

        final mapaDistanciasNo = distanciasPorNo[noOsmId];
        final mapaDuracoesNo = duracoesPorNo[noOsmId];
        final coords = coordenadasPorNo[noOsmId];
        if (mapaDistanciasNo != null && mapaDuracoesNo != null && coords != null) {
          mapaDistanciasNo[croquiUid] = distanciaMetros;
          mapaDuracoesNo[croquiUid] = duracaoMinutos;
          if (idSlug != null && idSlug.isNotEmpty) {
            mapaDistanciasNo[idSlug] = distanciaMetros;
            mapaDuracoesNo[idSlug] = duracaoMinutos;
          }

          if (naBorda) {
            final portal = PortalBordaPico(
              noOsmId: noOsmId,
              latitude: coords.$1,
              longitude: coords.$2,
              distanciaEstradaAtePicoMetros: distanciaMetros,
            );
            portaisPorCroqui
                .putIfAbsent(croquiUid, () => <PortalBordaPico>[])
                .add(portal);
            if (idSlug != null && idSlug.isNotEmpty) {
              portaisPorCroqui
                  .putIfAbsent(idSlug, () => <PortalBordaPico>[])
                  .add(portal);
            }
          }
        }
      }

      final nos = <NoEstrada>[
        for (final entry in coordenadasPorNo.entries)
          NoEstrada(
            noOsmId: entry.key,
            latitude: entry.value.$1,
            longitude: entry.value.$2,
            distanciasPorCroquiMetros: distanciasPorNo[entry.key]!,
            duracoesPorCroquiMinutos: duracoesPorNo[entry.key]!,
          ),
      ];

      return CalculadoraDistanciaEstrada(
        nos: nos,
        portaisPorCroqui: portaisPorCroqui,
      );
    });
  }

  /// Agrega offline todos os graus de vias e boulders do `catalogo.db` por `id_slug` e `croqui_uid`,
  /// viabilizando filtragem nacional por dificuldade na aba `Explorar` sem abrir cada `.binarypb`.
  Future<Map<String, PerfilGrauPico>> carregarPerfisGrauPorCroqui() {
    return _executarSerializado(() async {
      if (!await _arquivoExiste()) {
        return const <String, PerfilGrauPico>{};
      }
      final db = await _obterBanco();
      final linhas = await db.rawQuery(_sqlListarGrausEscaladas);

      final viasPorUid = <String, Map<int, int>>{};
      final bouldersPorUid = <String, Map<int, int>>{};
      final slugPorUid = <String, String>{};

      for (final linha in linhas) {
        final croquiUid = (linha['croqui_uid'] as String?) ?? '';
        if (croquiUid.isEmpty) continue;
        final idSlug = linha['id_slug'] as String?;
        if (idSlug != null && idSlug.isNotEmpty) {
          slugPorUid[croquiUid] = idSlug;
        }
        final grauTxt = linha['escalada_grau'] as String?;
        final tipoEscalada =
            ((linha['escalada_tipo'] as String?) ?? '').toLowerCase();

        if (tipoEscalada == 'boulder') {
          final pesoBld = PerfilGrauPico.converterGrauBoulderParaPeso(grauTxt);
          if (pesoBld != null) {
            final mapa = bouldersPorUid.putIfAbsent(croquiUid, () => <int, int>{});
            mapa[pesoBld] = (mapa[pesoBld] ?? 0) + 1;
          }
        } else if (tipoEscalada != 'highline') {
          final pesoVia = PerfilGrauPico.converterGrauViaParaPeso(grauTxt);
          if (pesoVia != null) {
            final mapa = viasPorUid.putIfAbsent(croquiUid, () => <int, int>{});
            mapa[pesoVia] = (mapa[pesoVia] ?? 0) + 1;
          }
        }
      }

      final resultado = <String, PerfilGrauPico>{};
      final todosUids = <String>{...viasPorUid.keys, ...bouldersPorUid.keys};
      for (final uid in todosUids) {
        final perfil = PerfilGrauPico(
          contagemPorPesoVia: Map<int, int>.unmodifiable(
            viasPorUid[uid] ?? const <int, int>{},
          ),
          contagemPorPesoBoulder: Map<int, int>.unmodifiable(
            bouldersPorUid[uid] ?? const <int, int>{},
          ),
        );
        resultado[uid] = perfil;
        final slug = slugPorUid[uid];
        if (slug != null) {
          resultado[slug] = perfil;
        }
      }
      return resultado;
    });
  }

  /// Fecha a conexão ativa com o banco SQLite internamente (para uso dentro de bloco já serializado).
  Future<void> _fecharInterno() async {
    final db = _banco;
    _banco = null;
    _caminhoAberto = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  /// Fecha a conexão ativa com o banco SQLite de forma serializada.
  Future<void> fechar() {
    if (_banco == null && _filaOperacoes == null) {
      return Future<void>.value();
    }
    return _executarSerializado(_fecharInterno);
  }
}
