// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/gerenciador_artefatos_dinamicos_pico.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';

void main() {
  test(
    'GerenciadorArtefatosDinamicosPico bloqueia SSRF entre origens, sincroniza lote vazio e purga artefatos obsoletos',
    () async {
      final base = Uri.parse('https://dinamico.arestaclimb.com');
      expect(
        GerenciadorArtefatosDinamicosPico.resolverUriArtefatoSegura(
          base,
          'v1/picos/cipo/previsao.binarypb',
        ).toString(),
        equals('https://dinamico.arestaclimb.com/v1/picos/cipo/previsao.binarypb'),
      );
      expect(
        () => GerenciadorArtefatosDinamicosPico.resolverUriArtefatoSegura(
          base,
          'https://atacante.exemplo/p.bin',
        ),
        throwsFormatException,
      );

      final dirDocs = await Directory.systemTemp.createTemp('ger_art_docs_');
      final dirTemp = await Directory.systemTemp.createTemp('ger_art_temp_');
      addTearDown(() async {
        if (await dirDocs.exists()) await dirDocs.delete(recursive: true);
        if (await dirTemp.exists()) await dirTemp.delete(recursive: true);
      });

      final ger = GerenciadorArtefatosDinamicosPico(
        uriBase: base,
        armazemArtefato: ArmazemArtefatoSha256(),
        storage: const SyncStorage(),
        obterDiretorioDocumentos: () async => dirDocs,
        obterDiretorioTemporario: () async => dirTemp,
      );

      final loteVazio = await ger.sincronizarArtefatosPicosOficiais(
        indiceAtual: IndiceDinamico(),
        resumosPorPico: const {},
      );
      expect(loteVazio.atualizados, isEmpty);

      final arqObsoleto = File(
        '${dirDocs.path}/dinamico/picos/serra_cipo/comunidade.binarypb',
      );
      await arqObsoleto.parent.create(recursive: true);
      await arqObsoleto.writeAsBytes([1, 2, 3]);

      expect(
        await ger.obterComunidadePico(
          picoId: 'serra_cipo',
          indiceAtual: IndiceDinamico(),
          resumosPorPico: const {},
        ),
        isNull,
      );
      expect(await arqObsoleto.exists(), isFalse);

      await ger.removerArtefatosOfflinePico('serra_cipo');
      ger.invalidarCacheRamObsoleto(const {});
    },
  );
}
