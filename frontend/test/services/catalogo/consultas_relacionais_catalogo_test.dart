// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/catalogo.dart';
import 'package:frontend/services/catalogo/consultas_relacionais_catalogo.dart';
import 'package:frontend/services/catalogo/repositorio_catalogo.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test(
    'ConsultasRelacionaisCatalogo resolve id_slug, lotes de UIDs, malha rodoviária e perfis de grau',
    () async {
      final dir = await Directory.systemTemp.createTemp('consultas_cat_test_');
      final repo = RepositorioCatalogo(
        provedorCaminhoBanco: () async => '${dir.path}/catalogo.db',
        fabricaBanco: databaseFactoryFfi,
      );
      addTearDown(() async {
        await repo.fechar();
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      await repo.aplicarDelta(
        const RespostaSyncCatalogo(
          acao: 'apply_delta',
          versaoAtual: 'v1',
          versaoDestino: 'v1',
          upserts: UpsertsSyncCatalogo(
            croquis: [
              CatalogoCroqui(
                croquiUid: 'crq_1',
                idSlug: 'serra_cipo',
                nome: 'Serra do Cipó',
                cidade: 'Santana do Riacho',
                estado: 'MG',
              ),
            ],
            entidades: [
              CatalogoEntidade(
                uid: 'via_1',
                tipo: 'escalada',
                croquiUid: 'crq_1',
                nome: 'Via Solar',
                escaladaGrau: '7a',
                escaladaTipo: 'esportiva',
              ),
              CatalogoEntidade(
                uid: 'bld_1',
                tipo: 'escalada',
                croquiUid: 'crq_1',
                nome: 'Bloco Zen',
                escaladaGrau: 'V4',
                escaladaTipo: 'boulder',
              ),
            ],
            nosEstrada: [
              CatalogoNoEstrada(
                noOsmId: 101,
                latitudeE7: -193000000,
                longitudeE7: -436000000,
              ),
            ],
            distanciasEstrada: [
              CatalogoDistanciaEstrada(
                croquiUid: 'crq_1',
                noOsmId: 101,
                distanciaMetros: 1200,
                naBorda: 1,
                duracaoMinutos: 5,
              ),
            ],
          ),
        ),
      );

      expect(ConsultasRelacionaisCatalogo.tamanhoMaximoLoteUids, equals(500));
      expect(await repo.obterIdSlugPorUid('via_1'), equals('serra_cipo'));
      expect((await repo.obterItemPorUid('via_1'))?.nome, equals('Via Solar'));
      final lote = await repo.obterItensPorUids(['via_1', 'serra_cipo']);
      expect(lote.keys, containsAll(['via_1', 'serra_cipo']));
      expect(await repo.listarCroquis(), hasLength(1));
      expect(await repo.listarEntidadesDetalhadas(), hasLength(2));

      final malha = await repo.carregarMalhaEstrada();
      expect(malha.possuiMalha, isTrue);

      final perfis = await repo.carregarPerfisGrauPorCroqui();
      expect(perfis['serra_cipo']?.atendeIntervaloVia(null, null), isTrue);
      expect(perfis['serra_cipo']?.atendeIntervaloBoulder(null, null), isTrue);
    },
  );
}
