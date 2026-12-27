// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:sqflite/sqflite.dart';

import '../../aresta_api/sql/generated/dart/catalogo_sql.dart';
import '../../data/modelos/item_catalogo_busca.dart';
import '../../utils/calculadora_distancia_estrada.dart';
import 'perfil_grau_pico.dart';

/// Executor puro de consultas relacionais de leitura sobre uma conexão [Database] do `catalogo.db`.
///
/// Mantém todas as queries parametrizadas como `static const` para reutilização dos
/// `sqlite3_stmt` compilados no driver nativo e respeita `SQLITE_MAX_VARIABLE_NUMBER`
/// fatiando consultas em lotes `<= 500`.
abstract final class ConsultasRelacionaisCatalogo {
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

  static const String _sqlObterIdSlugPorUid = '''
    SELECT id_slug FROM catalogo_croquis WHERE croqui_uid = ? OR id_slug = ?
    UNION ALL
    SELECT c.id_slug
    FROM catalogo_aresta a
    JOIN catalogo_croquis c ON c.croqui_uid = a.croqui_uid
    WHERE a.uid = ?
    LIMIT 1
  ''';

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

  static Future<String?> obterIdSlugPorUid(Database db, String uid) async {
    final linhas = await db.rawQuery(_sqlObterIdSlugPorUid, [uid, uid, uid]);
    if (linhas.isNotEmpty) {
      return linhas.first['id_slug'] as String?;
    }
    return null;
  }

  static Future<ItemCatalogoBusca?> obterItemPorUid(
    Database db,
    String uid,
  ) async {
    final linhas = await db.rawQuery(_sqlObterItemPorUid, [uid, uid, uid]);
    if (linhas.isNotEmpty) {
      return ItemCatalogoBusca.deMapa(linhas.first);
    }
    return null;
  }

  static Future<Map<String, ItemCatalogoBusca>> obterItensPorUids(
    Database db,
    List<String> unicos,
  ) async {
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
  }

  static Future<List<LinhaCatalogoCroquis>> listarCroquis(Database db) async {
    final linhas = await db.query(
      'catalogo_croquis',
      orderBy: 'nome COLLATE NOCASE ASC',
    );
    return linhas.map(LinhaCatalogoCroquis.fromMap).toList();
  }

  static Future<List<ItemCatalogoBusca>> listarEntidadesDetalhadas(
    Database db,
  ) async {
    final linhas = await db.rawQuery(_sqlListarEntidadesDetalhadas);
    return linhas.map(ItemCatalogoBusca.deMapa).toList();
  }

  static Future<CalculadoraDistanciaEstrada> carregarMalhaEstrada(
    Database db,
  ) async {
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
  }

  static Future<Map<String, PerfilGrauPico>> carregarPerfisGrauPorCroqui(
    Database db,
  ) async {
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
      final tipoEscalada = ((linha['escalada_tipo'] as String?) ?? '')
          .toLowerCase();

      if (tipoEscalada == 'boulder') {
        final pesoBld = PerfilGrauPico.converterGrauBoulderParaPeso(grauTxt);
        if (pesoBld != null) {
          final mapa = bouldersPorUid.putIfAbsent(
            croquiUid,
            () => <int, int>{},
          );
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
  }
}
