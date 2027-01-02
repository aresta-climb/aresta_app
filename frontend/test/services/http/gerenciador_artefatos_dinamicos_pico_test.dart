// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/gerenciador_artefatos_dinamicos_pico.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_rede.dart';
import '../../fakes/app_logger_fake.dart';

Uint8List _criarComunidadeBytes(String picoId) {
  return Uint8List.fromList(
    ComunidadePico(
      picoId: picoId,
      geradoEm: '2026-12-19T14:00:00Z',
      escaladas: [
        ComunidadeEscalada(
          escaladaUid: 'ESCALADAVALID1',
          votosGrau: [
            VotoGrauComunidade(
              autorIdPublico: 'AUTORA00000001',
              deltaGrau: 1,
              criadoEm: '2026-12-19T14:00:00Z',
            ),
          ],
        ),
      ],
    ).writeToBuffer(),
  );
}

Uint8List _criarShardBytes(String croquiUid) {
  return Uint8List.fromList(
    ShardConsensoClima(
      shardId: 0,
      geradoEm: '2026-12-19T14:00:00Z',
      incluiWeathernext3: true,
      versaoModelos: 'teste_v2',
      picos: [
        ConsensoClimaPico(
          croquiUid: croquiUid,
          geradoEm: '2026-12-19T14:00:00Z',
        ),
      ],
    ).writeToBuffer(),
  );
}

void main() {
  late Directory dirDocs;
  late Directory dirTemp;

  setUp(() async {
    AppLogger.instance = AppLoggerFake();
    dirDocs = await Directory.systemTemp.createTemp('ger_art_docs_');
    dirTemp = await Directory.systemTemp.createTemp('ger_art_temp_');
  });

  tearDown(() async {
    if (await dirDocs.exists()) await dirDocs.delete(recursive: true);
    if (await dirTemp.exists()) await dirTemp.delete(recursive: true);
  });

  test(
    'bloqueia SSRF entre origens e sincroniza COMUNIDADE + shard compartilhado preservando ou expurgando conforme o índice',
    () async {
      final base = Uri.parse('https://dinamico.arestaclimb.com');
      expect(
        GerenciadorArtefatosDinamicosPico.resolverUriArtefatoSegura(
          base,
          'v2/consenso/shards/s00.binarypb?v=${'a' * 64}',
        ).toString(),
        equals(
          'https://dinamico.arestaclimb.com/v2/consenso/shards/s00.binarypb?v=${'a' * 64}',
        ),
      );
      expect(
        () => GerenciadorArtefatosDinamicosPico.resolverUriArtefatoSegura(
          base,
          'https://atacante.exemplo/s00.binarypb',
        ),
        throwsFormatException,
      );

      const picoId = 'serra_cipo';
      const uidCipo = 'crqGerArt00001';
      final comBytes = _criarComunidadeBytes(picoId);
      final shaCom = sha256.convert(comBytes).toString();
      final shardBytes = _criarShardBytes(uidCipo);
      final shaShard = sha256.convert(shardBytes).toString();

      var statusCom = HttpStatus.ok;
      var statusShard = HttpStatus.ok;
      var reqShard = 0;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        if (req.uri.path == '/v1/picos/$picoId/comunidade.binarypb') {
          req.response.statusCode = statusCom;
          if (statusCom == HttpStatus.ok) req.response.add(comBytes);
        } else if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
          reqShard++;
          req.response.statusCode = statusShard;
          if (statusShard == HttpStatus.ok) req.response.add(shardBytes);
        } else {
          req.response.statusCode = HttpStatus.notFound;
        }
        await req.response.close();
      });

      final ger = GerenciadorArtefatosDinamicosPico(
        uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        armazemArtefato: ArmazemArtefatoSha256(
          network: SyncNetwork(ClienteHttpAresta.instancia, Duration.zero),
        ),
        storage: const SyncStorage(),
        obterDiretorioDocumentos: () async => dirDocs,
        obterDiretorioTemporario: () async => dirTemp,
      );

      // Lote vazio quando não há picos em downloads/
      final loteVazio = await ger.sincronizarArtefatosPicosOficiais(
        indiceAtual: IndiceDinamico(),
        resumosPorPico: const {},
      );
      expect(loteVazio.atualizados, isEmpty);

      // Cria pico oficial em downloads/
      final dirPico = Directory('${dirDocs.path}/downloads/$picoId')
        ..createSync(recursive: true);
      await File('${dirPico.path}/compilado.binarypb').writeAsBytes(
        Croqui(id: picoId, uid: uidCipo, nome: 'Cipo').writeToBuffer(),
      );

      final resumosCom = <String, ResumoDinamicoPico>{
        picoId: ResumoDinamicoPico(
          picoId: picoId,
          atualizadoEm: '2026-12-19T14:00:00Z',
          alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
          arquivos: [
            ArtefatoDinamicoPico(
              tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
              caminhoRelativo: 'v1/picos/$picoId/comunidade.binarypb',
              checksumSha256: shaCom,
            ),
          ],
        ),
      };
      final metaShard = <int, MetadadoShardConsenso>{
        0: MetadadoShardConsenso(
          shardId: 0,
          caminhoRelativoVersionado:
              'v2/consenso/shards/s00.binarypb?v=$shaShard',
        ),
      };
      final consensos = <String, ResumoConsensoPicoMapa>{
        uidCipo: ResumoConsensoPicoMapa(croquiUid: uidCipo, shardId: 0),
      };
      final idxCom = IndiceDinamico(
        geradoEm: '2026-12-19T14:00:00Z',
        consensoGeradoEm: '2026-12-19T14:00:00Z',
        consensoDataInicialLocal: '2026-12-19',
        shardsConsenso: metaShard.values,
        consensosPicos: consensos.values,
        resumosPicos: resumosCom.values,
      );

      // 1. sincronizarArtefatosPicosOficiais baixa COMUNIDADE + shard sem purgar COMUNIDADE declarada
      final lote1 = await ger.sincronizarArtefatosPicosOficiais(
        indiceAtual: idxCom,
        resumosPorPico: resumosCom,
        shardsConsensoPorId: metaShard,
        consensosPorUid: consensos,
      );
      expect(lote1.falhas, isEmpty);
      expect(lote1.atualizados, hasLength(2));
      final arqCom = File('${dirDocs.path}/dinamico/picos/$picoId/comunidade.binarypb');
      final arqShard = File('${dirDocs.path}/dinamico/shards/s00.binarypb');
      expect(await arqCom.exists(), isTrue);
      expect(await arqShard.exists(), isTrue);

      // 2. Com indiceAtual == null (offline sem índice), sincronizarArtefatosPicosOficiais NÃO purga COMUNIDADE
      await ger.sincronizarArtefatosPicosOficiais(
        indiceAtual: null,
        resumosPorPico: const {},
      );
      expect(await arqCom.exists(), isTrue);

      // 3. obterArtefatoPico e obterComunidadePico com artefato declarado e com indiceAtual == null funcionam sem purgar
      final leituraCom = await ger.obterArtefatoPico(
        picoId: picoId,
        tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
        indiceAtual: idxCom,
        resumosPorPico: resumosCom,
      );
      expect(leituraCom?.bytes, equals(comBytes));
      final comLida = await ger.obterComunidadePico(
        picoId: picoId,
        indiceAtual: idxCom,
        resumosPorPico: resumosCom,
      );
      expect(comLida?.picoId, equals(picoId));

      // Sem índice carregado (indiceAtual == null), leitura offline funciona e preserva arquivo
      final gerFrio = GerenciadorArtefatosDinamicosPico(
        uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        armazemArtefato: ArmazemArtefatoSha256(
          network: SyncNetwork(ClienteHttpAresta.instancia, Duration.zero),
        ),
        storage: const SyncStorage(),
        obterDiretorioDocumentos: () async => dirDocs,
        obterDiretorioTemporario: () async => dirTemp,
      );
      expect(
        (await gerFrio.obterArtefatoPico(
          picoId: picoId,
          tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
          indiceAtual: null,
          resumosPorPico: const {},
        ))?.bytes,
        equals(comBytes),
      );
      expect(
        (await gerFrio.obterComunidadePico(
          picoId: picoId,
          indiceAtual: null,
          resumosPorPico: const {},
        ))?.picoId,
        equals(picoId),
      );
      expect(await arqCom.exists(), isTrue);

      // 4. Quando índice carregado omite COMUNIDADE, sincronizarArtefatosPicosOficiais / obterArtefatoPico / obterComunidadePico purgam
      await ger.sincronizarArtefatosPicosOficiais(
        indiceAtual: IndiceDinamico(geradoEm: '2026-12-19T14:10:00Z'),
        resumosPorPico: const {},
      );
      expect(await arqCom.exists(), isFalse);

      await arqCom.parent.create(recursive: true);
      await arqCom.writeAsBytes(comBytes);
      expect(
        await ger.obterArtefatoPico(
          picoId: picoId,
          tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
          indiceAtual: IndiceDinamico(geradoEm: '2026-12-19T14:10:00Z'),
          resumosPorPico: const {},
        ),
        isNull,
      );
      expect(await arqCom.exists(), isFalse);

      await arqCom.writeAsBytes(comBytes);
      expect(
        await ger.obterComunidadePico(
          picoId: picoId,
          indiceAtual: IndiceDinamico(geradoEm: '2026-12-19T14:10:00Z'),
          resumosPorPico: const {},
        ),
        isNull,
      );
      expect(await arqCom.exists(), isFalse);

      // 5. garantirArtefatosOfflinePico: sucesso completo, falha parcial em COMUNIDADE (404), falha em shard (404) e curto-circuito 503
      await arqShard.delete();
      expect(
        await ger.garantirArtefatosOfflinePico(
          picoId: picoId,
          croquiUid: uidCipo,
          resumosPorPico: resumosCom,
          shardsConsensoPorId: metaShard,
          consensosPorUid: consensos,
        ),
        isTrue,
      );
      expect(await arqCom.exists(), isTrue);
      expect(await arqShard.exists(), isTrue);

      // COMUNIDADE falha 404 enquanto shard já está íntegro (todosOk == false, shardOk == true -> false!)
      await arqCom.delete();
      statusCom = HttpStatus.notFound;
      expect(
        await ger.garantirArtefatosOfflinePico(
          picoId: picoId,
          croquiUid: uidCipo,
          resumosPorPico: resumosCom,
          shardsConsensoPorId: metaShard,
          consensosPorUid: consensos,
        ),
        isFalse,
      );

      // COMUNIDADE ok, shard falha 404 (todosOk == true, shardOk == false -> false!)
      statusCom = HttpStatus.ok;
      statusShard = HttpStatus.notFound;
      await arqShard.delete();
      expect(
        await ger.garantirArtefatosOfflinePico(
          picoId: picoId,
          croquiUid: uidCipo,
          resumosPorPico: resumosCom,
          shardsConsensoPorId: metaShard,
          consensosPorUid: consensos,
        ),
        isFalse,
      );

      // COMUNIDADE falha 503 (conectividade) -> curto-circuito retorna false SEM requisitar shard
      await arqCom.delete();
      statusCom = HttpStatus.serviceUnavailable;
      final reqShardAntes = reqShard;
      expect(
        await ger.garantirArtefatosOfflinePico(
          picoId: picoId,
          croquiUid: uidCipo,
          resumosPorPico: resumosCom,
          shardsConsensoPorId: metaShard,
          consensosPorUid: consensos,
        ),
        isFalse,
      );
      expect(reqShard, equals(reqShardAntes));

      // Restaura e valida obterConsensoPico + removerArtefatosOfflinePico
      statusCom = HttpStatus.ok;
      statusShard = HttpStatus.ok;
      expect(
        await ger.garantirArtefatosOfflinePico(
          picoId: picoId,
          croquiUid: uidCipo,
          resumosPorPico: resumosCom,
          shardsConsensoPorId: metaShard,
          consensosPorUid: consensos,
        ),
        isTrue,
      );
      final consenso = await ger.obterConsensoPico(
        croquiUid: uidCipo,
        indiceAtual: idxCom,
        shardsConsensoPorId: metaShard,
        consensosPorUid: consensos,
      );
      expect(consenso?.croquiUid, equals(uidCipo));

      await dirPico.delete(recursive: true);
      await ger.removerArtefatosOfflinePico(
        picoId,
        indiceAtual: idxCom,
        consensosPorUid: consensos,
      );
      expect(await arqShard.exists(), isFalse);
      ger.invalidarCacheRamObsoleto(const {});
    },
  );
}
