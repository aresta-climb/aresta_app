// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/gerenciador_artefatos_dinamicos_pico.dart';
import 'package:frontend/services/http/gerenciador_shards_consenso.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_rede.dart';
import '../../fakes/app_logger_fake.dart';

String _uidIndice(int i) => 'crqShrd${i.toString().padLeft(7, '0')}';

Uint8List _criarShardBytes({
  required int shardId,
  required List<String> uids,
  String geradoEm = '2026-12-19T14:00:00Z',
  double mmEsperado = 1.5,
  bool incluirNan = false,
}) {
  final shard = ShardConsensoClima(
    shardId: shardId,
    geradoEm: geradoEm,
    incluiWeathernext3: true,
    versaoModelos: 'onnx_v2_teste',
    picos: [
      for (final uid in uids)
        ConsensoClimaPico(
          croquiUid: uid,
          geradoEm: geradoEm,
          chuvaPassada24hMm: incluirNan ? double.nan : 0.5,
          chuvaPassada48hMm: 1.0,
          chuvaPassada72hMm: 1.5,
          chuvaPassada120hMm: 2.0,
          chuvaFutura24h: [
            DiaChuvaConsenso24h(
              dataLocal: '2026-12-19',
              mmEsperado: mmEsperado,
              mmP90: mmEsperado + 1.0,
              prob0p2mm: 0.4,
              prob2mm: 0.2,
              prob10mm: 0.05,
            ),
          ],
          atmosferaFutura: incluirNan
              ? SerieAtmosferaSecagem(
                  timestampUtcS: [Int64(1797688800)],
                  tempC: [double.nan],
                )
              : null,
        ),
    ],
  );
  return Uint8List.fromList(shard.writeToBuffer());
}

Future<void> _gravarCroquiOficial(
  Directory dirDocs,
  String picoId,
  String uid, {
  bool usarLegado = false,
}) async {
  final dir = Directory('${dirDocs.path}/downloads/$picoId');
  await dir.create(recursive: true);
  final bytes = Croqui(id: picoId, uid: uid, nome: picoId).writeToBuffer();
  final nome = usarLegado ? '$picoId.binarypb' : 'compilado.binarypb';
  await File('${dir.path}/$nome').writeAsBytes(bytes);
}

void main() {
  late Directory dirDocs;
  late Directory dirTemp;
  late AppLoggerFake logger;

  setUp(() async {
    logger = AppLoggerFake();
    AppLogger.instance = logger;
    dirDocs = await Directory.systemTemp.createTemp('ger_shards_docs_');
    dirTemp = await Directory.systemTemp.createTemp('ger_shards_temp_');
  });

  tearDown(() async {
    if (await dirDocs.exists()) await dirDocs.delete(recursive: true);
    if (await dirTemp.exists()) await dirTemp.delete(recursive: true);
  });

  Future<Set<String>> listarDownloads() async {
    final dirDownloads = Directory('${dirDocs.path}/downloads');
    if (!await dirDownloads.exists()) return const <String>{};
    final ids = <String>{};
    await for (final e in dirDownloads.list()) {
      if (e is Directory) {
        ids.add(e.path.replaceAll(r'\', '/').split('/').last);
      }
    }
    return ids;
  }

  GerenciadorShardsConsenso criarGerenciador(
    Uri uriBase, {
    FutureOr<String?> Function(String picoId)? resolverUid,
    int limiteCacheShardsPorHash = 8,
  }) {
    const storage = SyncStorage();
    return GerenciadorShardsConsenso(
      uriBase: uriBase,
      armazemArtefato: ArmazemArtefatoSha256(
        storage: storage,
        network: SyncNetwork(ClienteHttpAresta.instancia, Duration.zero),
      ),
      storage: storage,
      resolverUriSegura:
          GerenciadorArtefatosDinamicosPico.resolverUriArtefatoSegura,
      listarPicosBaixadosOficiais: listarDownloads,
      resolverCroquiUidPorPicoId: resolverUid,
      limiteCacheShardsPorHash: limiteCacheShardsPorHash,
    );
  }

  group('GerenciadorShardsConsenso', () {
    test(
      'deduplica 10 picos no mesmo shard em exatamente 1 GET com ?v=<sha256> e decodifica 50 picos com NaN preservado em Isolate.run',
      () async {
        final uids50 = List<String>.generate(50, _uidIndice);
        final shard0Bytes = _criarShardBytes(
          shardId: 0,
          uids: uids50,
          mmEsperado: 2.75,
          incluirNan: true,
        );
        final sha0 = sha256.convert(shard0Bytes).toString();

        for (var i = 0; i < 10; i++) {
          await _gravarCroquiOficial(dirDocs, 'pico_$i', uids50[i]);
        }

        var getsShard0 = 0;
        String? queryRecebida;
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
            getsShard0++;
            queryRecebida = req.uri.query;
            req.response
              ..statusCode = HttpStatus.ok
              ..add(shard0Bytes);
          } else {
            req.response.statusCode = HttpStatus.notFound;
          }
          await req.response.close();
        });

        final ger = criarGerenciador(
          Uri.parse('http://127.0.0.1:${server.port}'),
        );
        final shardsPorId = <int, MetadadoShardConsenso>{
          0: MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado: 'v2/consenso/shards/s00.binarypb?v=$sha0',
          ),
        };
        final consensosPorUid = <String, ResumoConsensoPicoMapa>{
          for (final uid in uids50)
            uid: ResumoConsensoPicoMapa(croquiUid: uid, shardId: 0),
        };
        final indice = IndiceDinamico(
          geradoEm: '2026-12-19T14:00:00Z',
          consensoGeradoEm: '2026-12-19T14:00:00Z',
          consensoDataInicialLocal: '2026-12-19',
          shardsConsenso: shardsPorId.values,
          consensosPicos: consensosPorUid.values,
        );

        final lote = await ger.sincronizarShardsPicosOficiais(
          picosOficiais: await listarDownloads(),
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: indice,
          shardsConsensoPorId: shardsPorId,
          consensosPorUid: consensosPorUid,
          curtoCircuitoConectividade: false,
        );

        expect(lote.falhas, isEmpty);
        expect(lote.atualizados, equals(['shard_0/s00.binarypb']));
        expect(getsShard0, equals(1));
        expect(queryRecebida, equals('v=$sha0'));
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isTrue,
        );

        // Leitura do 50º pico a partir do shard offline + hit subsequente em RAM com NaN preservado
        final c49 = await ger.obterConsensoPico(
          croquiUid: uids50[49],
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: indice,
          shardsConsensoPorId: shardsPorId,
          consensosPorUid: consensosPorUid,
        );
        expect(c49, isNotNull);
        expect(c49!.chuvaPassada24hMm.isNaN, isTrue);
        expect(c49.atmosferaFutura.tempC.single.isNaN, isTrue);
        expect(c49.chuvaFutura24h.single.mmEsperado, closeTo(2.75, 1e-4));

        // 2ª leitura acerta RAM (0 GET adicional)
        final cRam = await ger.obterConsensoPico(
          croquiUid: uids50[0],
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: indice,
          shardsConsensoPorId: shardsPorId,
          consensosPorUid: consensosPorUid,
        );
        expect(cRam?.croquiUid, equals(uids50[0]));
        expect(getsShard0, equals(1));
      },
    );

    test(
      'rebalanceamento s00 -> s01 com falha de rede preserva s00.binarypb e salva-vidas offline, expurgando s00 apenas quando s01 baixa sem falhas',
      () async {
        final uid = _uidIndice(1);
        await _gravarCroquiOficial(dirDocs, 'pico_rebal', uid);

        final s00Bytes = _criarShardBytes(
          shardId: 0,
          uids: [uid],
          geradoEm: '2026-12-19T12:00:00Z',
          mmEsperado: 3.0,
        );
        final sha0 = sha256.convert(s00Bytes).toString();
        final s01Bytes = _criarShardBytes(
          shardId: 1,
          uids: [uid],
          geradoEm: '2026-12-19T15:00:00Z',
          mmEsperado: 6.5,
        );
        final sha1 = sha256.convert(s01Bytes).toString();

        var falharS01 = true;
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(s00Bytes);
          } else if (req.uri.path == '/v2/consenso/shards/s01.binarypb') {
            if (falharS01) {
              req.response.statusCode = HttpStatus.serviceUnavailable;
            } else {
              req.response
                ..statusCode = HttpStatus.ok
                ..add(s01Bytes);
            }
          } else {
            req.response.statusCode = HttpStatus.notFound;
          }
          await req.response.close();
        });

        final ger = criarGerenciador(
          Uri.parse('http://127.0.0.1:${server.port}'),
        );

        // 1. Estado inicial: pico em s00 baixado com sucesso
        final meta0 = {
          0: MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado: 'v2/consenso/shards/s00.binarypb?v=$sha0',
          ),
        };
        final cons0 = {uid: ResumoConsensoPicoMapa(croquiUid: uid, shardId: 0)};
        final idx0 = IndiceDinamico(
          geradoEm: '2026-12-19T12:00:00Z',
          consensoGeradoEm: '2026-12-19T12:00:00Z',
          consensoDataInicialLocal: '2026-12-19',
          shardsConsenso: meta0.values,
          consensosPicos: cons0.values,
        );
        final lote0 = await ger.sincronizarShardsPicosOficiais(
          picosOficiais: {'pico_rebal'},
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: idx0,
          shardsConsensoPorId: meta0,
          consensosPorUid: cons0,
          curtoCircuitoConectividade: false,
        );
        expect(lote0.falhas, isEmpty);
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isTrue,
        );

        // 2. Rebalanceamento para s01 com 503: s00.binarypb NÃO é apagado e salva-vidas offline devolve s00!
        final meta1 = {
          1: MetadadoShardConsenso(
            shardId: 1,
            caminhoRelativoVersionado: 'v2/consenso/shards/s01.binarypb?v=$sha1',
          ),
        };
        final cons1 = {uid: ResumoConsensoPicoMapa(croquiUid: uid, shardId: 1)};
        final idx1 = IndiceDinamico(
          geradoEm: '2026-12-19T15:00:00Z',
          consensoGeradoEm: '2026-12-19T15:00:00Z',
          consensoDataInicialLocal: '2026-12-19',
          shardsConsenso: meta1.values,
          consensosPicos: cons1.values,
        );
        final loteRebalFalho = await ger.sincronizarShardsPicosOficiais(
          picosOficiais: {'pico_rebal'},
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: idx1,
          shardsConsensoPorId: meta1,
          consensosPorUid: cons1,
          curtoCircuitoConectividade: false,
        );
        expect(loteRebalFalho.falhas, isNotEmpty);
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isTrue,
        );

        // Leitura com novo índice apontando para s01 (ausente) cai no salva-vidas em s00.binarypb
        final lidoSalvaVidas = await ger.obterConsensoPico(
          croquiUid: uid,
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: idx1,
          shardsConsensoPorId: meta1,
          consensosPorUid: cons1,
        );
        expect(lidoSalvaVidas?.chuvaFutura24h.single.mmEsperado, closeTo(3.0, 1e-4));

        // 2ª leitura offline sem índice aproveita _cacheShardsPorHash e escolhe o geradoEm mais recente entre shards locais
        await File('${dirDocs.path}/dinamico/shards/s02.binarypb')
            .writeAsBytes(s01Bytes);
        await File('${dirDocs.path}/dinamico/shards/ignorar.txt')
            .writeAsString('nao-e-shard');
        final lidoMaisRecente = await ger.obterConsensoPico(
          croquiUid: uid,
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: null,
          shardsConsensoPorId: const {},
          consensosPorUid: const {},
        );
        expect(
          lidoMaisRecente?.chuvaFutura24h.single.mmEsperado,
          closeTo(6.5, 1e-4),
        );

        // 3. Rede volta: s01 baixa com sucesso -> s00 e s02 órfãos são expurgados!
        falharS01 = false;
        final loteRebalOk = await ger.sincronizarShardsPicosOficiais(
          picosOficiais: {'pico_rebal'},
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: idx1,
          shardsConsensoPorId: meta1,
          consensosPorUid: cons1,
          curtoCircuitoConectividade: false,
        );
        expect(loteRebalOk.falhas, isEmpty);
        expect(
          await File('${dirDocs.path}/dinamico/shards/s01.binarypb').exists(),
          isTrue,
        );
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isFalse,
        );
        expect(
          await File('${dirDocs.path}/dinamico/shards/s02.binarypb').exists(),
          isFalse,
        );
      },
    );

    test(
      'preserva shard compartilhado enquanto restar pico irmão, protege contra corrida na trava por shard e rejeita SHA divergente ou shardId trocado',
      () async {
        final uidA = _uidIndice(10);
        final uidB = _uidIndice(11);
        await _gravarCroquiOficial(dirDocs, 'pico_a', uidA);
        await _gravarCroquiOficial(dirDocs, 'pico_b', uidB, usarLegado: true);

        final shardV1 = _criarShardBytes(
          shardId: 0,
          uids: [uidA, uidB],
          geradoEm: '2026-12-19T10:00:00Z',
          mmEsperado: 1.0,
        );
        final shaV1 = sha256.convert(shardV1).toString();
        final shardV2 = _criarShardBytes(
          shardId: 0,
          uids: [uidA, uidB],
          geradoEm: '2026-12-19T16:00:00Z',
          mmEsperado: 9.0,
        );
        final shaV2 = sha256.convert(shardV2).toString();
        final shardIdErrado = _criarShardBytes(
          shardId: 7,
          uids: [uidA],
          geradoEm: '2026-12-19T16:00:00Z',
        );
        final shaIdErrado = sha256.convert(shardIdErrado).toString();

        var respostaAtual = shardV1;
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(respostaAtual);
          } else {
            req.response.statusCode = HttpStatus.notFound;
          }
          await req.response.close();
        });

        final ger = criarGerenciador(
          Uri.parse('http://127.0.0.1:${server.port}'),
          resolverUid: (id) => id == 'pico_a' ? uidA : null,
        );

        final metaV1 = {
          0: MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado: 'v2/consenso/shards/s00.binarypb?v=$shaV1',
          ),
        };
        final consensos = {
          uidA: ResumoConsensoPicoMapa(croquiUid: uidA, shardId: 0),
          uidB: ResumoConsensoPicoMapa(croquiUid: uidB, shardId: 0),
        };
        final idxV1 = IndiceDinamico(
          geradoEm: '2026-12-19T10:00:00Z',
          consensoGeradoEm: '2026-12-19T10:00:00Z',
          consensoDataInicialLocal: '2026-12-19',
          shardsConsenso: metaV1.values,
          consensosPicos: consensos.values,
        );

        // 1. Leitura online popula temp_cache com V1; depois CDN serve V1 válido quando índice pede V2 ->
        // SHA-256 divergente rejeita sem sobrescrever e devolve salvaVidasCache (1.0 mm)!
        final onlineV1 = await ger.obterConsensoPico(
          croquiUid: uidA,
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: idxV1,
          shardsConsensoPorId: metaV1,
          consensosPorUid: consensos,
        );
        expect(onlineV1?.chuvaFutura24h.single.mmEsperado, closeTo(1.0, 1e-4));

        final metaV2 = {
          0: MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado: 'v2/consenso/shards/s00.binarypb?v=$shaV2',
          ),
        };
        ger.invalidarCacheRamObsoleto(metaV2);
        final onlineShaErrado = await ger.obterConsensoPico(
          croquiUid: uidA,
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: idxV1,
          shardsConsensoPorId: metaV2,
          consensosPorUid: consensos,
        );
        expect(
          onlineShaErrado?.chuvaFutura24h.single.mmEsperado,
          closeTo(1.0, 1e-4),
        );
        // 2ª leitura (outro pico no mesmo shard salva-vidas) reaproveita _cacheShardsPorHash validando shardIdEsperado
        final onlineShaErradoB = await ger.obterConsensoPico(
          croquiUid: uidB,
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: idxV1,
          shardsConsensoPorId: metaV2,
          consensosPorUid: consensos,
        );
        expect(
          onlineShaErradoB?.chuvaFutura24h.single.mmEsperado,
          closeTo(1.0, 1e-4),
        );

        // 2. Payload remoto com SHA correspondente mas shardId != 0 é rejeitado em validarBytes
        respostaAtual = shardIdErrado;
        final metaIdErrado = {
          0: MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                'v2/consenso/shards/s00.binarypb?v=$shaIdErrado',
          ),
        };
        ger.invalidarCacheRamObsoleto(const {});
        final resIdErrado = await ger.obterConsensoPico(
          croquiUid: uidA,
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: idxV1,
          shardsConsensoPorId: metaIdErrado,
          consensosPorUid: consensos,
        );
        // Cai para salva-vidas válido V1
        expect(resIdErrado?.chuvaFutura24h.single.mmEsperado, closeTo(1.0, 1e-4));

        // 3. garantirShardOfflinePico: valida ordem FIFO da trava, rejeição de UID inválido e sucesso com UID válido
        final ordemTrava = <String>[];
        final primeiroIniciou = Completer<void>();
        final liberarPrimeiro = Completer<void>();
        final fT1 = ger.executarSerializadoPorShard(9, () async {
          ordemTrava.add('inicio_1');
          primeiroIniciou.complete();
          await liberarPrimeiro.future;
          ordemTrava.add('fim_1');
        });
        await primeiroIniciou.future;
        final fT2 = ger.executarSerializadoPorShard(9, () async {
          ordemTrava.add('inicio_2');
        });
        liberarPrimeiro.complete();
        await Future.wait([fT1, fT2]);
        expect(ordemTrava, equals(['inicio_1', 'fim_1', 'inicio_2']));

        respostaAtual = shardV1;
        // UID malformado é ignorado e cai para resolução oficial (pico_sem_consenso -> sem shard -> true sem baixar)
        expect(
          await ger.garantirShardOfflinePico(
            picoId: 'pico_sem_consenso',
            croquiUid: 'uid-curto',
            dirDocs: dirDocs,
            dirTemp: dirTemp,
            shardsConsensoPorId: metaV1,
            consensosPorUid: consensos,
          ),
          isTrue,
        );
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isFalse,
        );

        // UID explícito válido é usado diretamente (mesmo sem callback nem arquivo compilado para pico_uid_direto)
        final dirDireto = Directory('${dirDocs.path}/downloads/pico_uid_direto')
          ..createSync(recursive: true);
        await File('${dirDireto.path}/compilado.binarypb').writeAsBytes([1, 2]);
        expect(
          await ger.garantirShardOfflinePico(
            picoId: 'pico_uid_direto',
            croquiUid: uidA,
            dirDocs: dirDocs,
            dirTemp: dirTemp,
            shardsConsensoPorId: metaV1,
            consensosPorUid: consensos,
          ),
          isTrue,
        );
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isTrue,
        );
        await dirDireto.delete(recursive: true);
        ger.esquecerCroquiUid('pico_uid_direto');
        await File('${dirDocs.path}/dinamico/shards/s00.binarypb').delete();

        expect(
          await ger.garantirShardOfflinePico(
            picoId: 'pico_a',
            croquiUid: uidA,
            dirDocs: dirDocs,
            dirTemp: dirTemp,
            shardsConsensoPorId: metaV1,
            consensosPorUid: consensos,
          ),
          isTrue,
        );

        // 4. Excluir pico_a preserva s00.binarypb porque pico_b (layout legado) ainda usa shard 0
        await Directory('${dirDocs.path}/downloads/pico_a')
            .delete(recursive: true);
        ger.esquecerCroquiUid('pico_a');
        await ger.purgarShardsOrfaosOffline(
          dirDocs: dirDocs,
          indiceAtual: idxV1,
          consensosPorUid: consensos,
        );
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isTrue,
        );

        // 5. Corrida sob trava por shard: trava mantida enquanto pico_a retorna antes do delete
        await Directory('${dirDocs.path}/downloads/pico_b')
            .delete(recursive: true);
        final travaRetida = Completer<void>();
        final travaAdquirida = Completer<void>();
        final fTrava = ger.executarSerializadoPorShard(0, () async {
          travaAdquirida.complete();
          await travaRetida.future;
        });
        await travaAdquirida.future;

        final fPurgaConcorrente = ger.purgarShardsOrfaosOffline(
          dirDocs: dirDocs,
          indiceAtual: idxV1,
          consensosPorUid: consensos,
        );
        // Re-cria pico_a enquanto fPurgaConcorrente aguarda a trava do shard 0
        await _gravarCroquiOficial(dirDocs, 'pico_a', uidA);
        travaRetida.complete();
        await Future.wait([fTrava, fPurgaConcorrente]);
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isTrue,
        );

        // 6. Excluir o último pico remove s00.binarypb!
        await Directory('${dirDocs.path}/downloads/pico_a')
            .delete(recursive: true);
        await ger.purgarShardsOrfaosOffline(
          dirDocs: dirDocs,
          indiceAtual: idxV1,
          consensosPorUid: consensos,
        );
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isFalse,
        );

        // 7. Curto-circuito de conectividade aborta lote de shards sem requisitar rede
        await _gravarCroquiOficial(dirDocs, 'pico_a', uidA);
        final loteCurto = await ger.sincronizarShardsPicosOficiais(
          picosOficiais: {'pico_a'},
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: idxV1,
          shardsConsensoPorId: metaV1,
          consensosPorUid: consensos,
          curtoCircuitoConectividade: true,
        );
        expect(loteCurto.teveFalhaConectividade, isTrue);
        expect(loteCurto.falhas, equals(['shard_0/s00.binarypb']));

        // 8. Croqui corrompido em downloads/ registra aviso e impede purga conservadora de shards
        final dirCorrupto = Directory('${dirDocs.path}/downloads/pico_corrupto')
          ..createSync(recursive: true);
        await File('${dirCorrupto.path}/compilado.binarypb')
            .writeAsBytes([0xFF, 0xFF, 0xFF]);
        expect(
          await ger.resolverCroquiUidOficial('pico_corrupto', dirDocs: dirDocs),
          isNull,
        );
        expect(
          logger.recordedWarnings.any(
            (w) => w.contains('croqui_uid local'),
          ),
          isTrue,
        );

        // 9. Shard offline em disco corrompido ou com shardId errado registra logError sem duplicar
        final arqShardOff = File('${dirDocs.path}/dinamico/shards/s00.binarypb');
        await arqShardOff.parent.create(recursive: true);
        await arqShardOff.writeAsBytes(shardIdErrado);
        // Remove temp_cache para forçar leitura offline direta
        if (await dirTemp.exists()) {
          await dirTemp.delete(recursive: true);
          await dirTemp.create(recursive: true);
        }
        logger.recordedErrors.clear();
        final gerFrio = criarGerenciador(
          Uri.parse('http://127.0.0.1:${server.port}'),
        );
        final erroShardOff = await gerFrio.obterConsensoPico(
          croquiUid: uidA,
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: idxV1,
          shardsConsensoPorId: metaIdErrado,
          consensosPorUid: consensos,
        );
        expect(erroShardOff, isNull);
        expect(logger.recordedErrors, hasLength(1));

        // 10. Resumo ausente com índice carregado retorna null imediatamente
        expect(
          await gerFrio.obterConsensoPico(
            croquiUid: _uidIndice(99),
            dirDocs: dirDocs,
            dirTemp: dirTemp,
            indiceAtual: idxV1,
            shardsConsensoPorId: metaV1,
            consensosPorUid: consensos,
          ),
          isNull,
        );

        // 11. purgarShardsOrfaosOffline com picos restantes e índice nulo ou UID não resolvido preserva disco
        await gerFrio.purgarShardsOrfaosOffline(
          dirDocs: dirDocs,
          indiceAtual: null,
          consensosPorUid: const {},
        );
        await gerFrio.purgarShardsOrfaosOffline(
          dirDocs: dirDocs,
          indiceAtual: idxV1,
          consensosPorUid: consensos,
        );
        expect(await arqShardOff.exists(), isTrue);
      },
    );

    test(
      'poda _cacheShardsPorHash em invalidarCacheRamObsoleto, purgarShardsOrfaosOffline e impõe teto FIFO sem vazamento em sessões multi-dia',
      () async {
        final uid = _uidIndice(50);
        final dirShards = Directory('${dirDocs.path}/dinamico/shards')
          ..createSync(recursive: true);

        final s0 = _criarShardBytes(
          shardId: 0,
          uids: [uid],
          geradoEm: '2026-12-19T10:00:00Z',
          mmEsperado: 1.0,
        );
        final s1 = _criarShardBytes(
          shardId: 1,
          uids: [uid],
          geradoEm: '2026-12-19T11:00:00Z',
          mmEsperado: 2.0,
        );
        final s2 = _criarShardBytes(
          shardId: 2,
          uids: [uid],
          geradoEm: '2026-12-19T12:00:00Z',
          mmEsperado: 3.0,
        );
        await File('${dirShards.path}/s00.binarypb').writeAsBytes(s0);
        await File('${dirShards.path}/s01.binarypb').writeAsBytes(s1);
        await File('${dirShards.path}/s02.binarypb').writeAsBytes(s2);

        final gerLimitado = criarGerenciador(
          Uri.parse('https://dinamico.arestaclimb.com'),
          limiteCacheShardsPorHash: 2,
        );

        // 1. Varredura de 3 shards distintos respeita o teto FIFO = 2 entradas em RAM
        final consenso = await gerLimitado.obterConsensoPico(
          croquiUid: uid,
          dirDocs: dirDocs,
          dirTemp: dirTemp,
          indiceAtual: null,
          shardsConsensoPorId: const {},
          consensosPorUid: const {},
        );
        expect(consenso?.chuvaFutura24h.single.mmEsperado, closeTo(3.0, 1e-4));
        expect(gerLimitado.tamanhoCacheShardsPorHash, equals(2));

        // 2. invalidarCacheRamObsoleto retém apenas hashes presentes no índice ativo
        final shaS2 = sha256.convert(s2).toString();
        gerLimitado.invalidarCacheRamObsoleto({
          2: MetadadoShardConsenso(
            shardId: 2,
            caminhoRelativoVersionado:
                'v2/consenso/shards/s02.binarypb?v=$shaS2',
          ),
        });
        expect(gerLimitado.tamanhoCacheShardsPorHash, lessThanOrEqualTo(1));

        // 3. purgarShardsOrfaosOffline limpa hashes do shard removido
        await gerLimitado.purgarShardsOrfaosOffline(
          dirDocs: dirDocs,
          indiceAtual: null,
          consensosPorUid: const {},
        );
        expect(gerLimitado.tamanhoCacheShardsPorHash, equals(0));
      },
    );
  });
}
