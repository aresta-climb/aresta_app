// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/cliente_http_fake.dart';

const String _uidCipo = 'crqSyncCipo001';
const String _uidUrca = 'crqSyncUrca001';
const String _uidLapinha = 'crqSyncLapi001';
const String _uidLegado = 'crqSyncLega001';

Uint8List _criarShardBytes({
  int shardId = 0,
  required List<String> uids,
  String geradoEm = '2026-12-19T14:00:00Z',
  double mmEsperado = 2.0,
}) {
  final shard = ShardConsensoClima(
    shardId: shardId,
    geradoEm: geradoEm,
    incluiWeathernext3: true,
    versaoModelos: 'onnx_v2',
    picos: [
      for (final uid in uids)
        ConsensoClimaPico(
          croquiUid: uid,
          geradoEm: geradoEm,
          chuvaPassada24hMm: 0.5,
          chuvaPassada72hMm: 1.5,
          chuvaFutura24h: [
            DiaChuvaConsenso24h(
              dataLocal: '2026-12-19',
              mmEsperado: mmEsperado,
              mmP90: mmEsperado + 1.0,
              prob0p2mm: 0.5,
              prob2mm: 0.25,
              prob10mm: 0.05,
            ),
          ],
        ),
    ],
  );
  return Uint8List.fromList(shard.writeToBuffer());
}

Uint8List _criarComunidadeBytes(
  String picoId, {
  String geradoEm = '2026-12-24T05:00:00Z',
  String comentarioTexto = 'Crux tecnico.',
}) {
  return Uint8List.fromList(
    ComunidadePico(
      picoId: picoId,
      geradoEm: geradoEm,
      escaladas: [
        ComunidadeEscalada(
          escaladaUid: 'ESCALADAVALID1',
          votosGrau: [
            VotoGrauComunidade(
              autorIdPublico: 'AUTORA00000001',
              deltaGrau: 0,
              criadoEm: geradoEm,
            ),
          ],
          comentarios: [
            ComentarioComunidade(
              uid: 'com-001',
              autorIdPublico: 'AUTORA00000001',
              autorNomePublico: 'Alice',
              texto: comentarioTexto,
              criadoEm: geradoEm,
            ),
          ],
        ),
      ],
    ).writeToBuffer(),
  );
}

Uint8List _criarIndiceBytes({
  String geradoEm = '2026-12-19T14:30:00Z',
  Map<int, ({String caminhoRelativoVersionado})> shardsPorId = const {},
  Map<String, int> shardIdPorUid = const {},
  Map<String, ({String caminhoRelativo, String sha256})> comunidadesPorPico =
      const {},
}) {
  final resumos = comunidadesPorPico.entries.map((entry) {
    return ResumoDinamicoPico(
      picoId: entry.key,
      atualizadoEm: geradoEm,
      alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
      arquivos: [
        ArtefatoDinamicoPico(
          tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
          caminhoRelativo: entry.value.caminhoRelativo,
          checksumSha256: entry.value.sha256,
        ),
      ],
    );
  }).toList();

  final temConsenso = shardsPorId.isNotEmpty || shardIdPorUid.isNotEmpty;
  final indice = IndiceDinamico(
    geradoEm: geradoEm,
    consensoGeradoEm: temConsenso ? geradoEm : '',
    consensoDataInicialLocal: temConsenso ? '2026-12-19' : '',
    shardsConsenso: [
      for (final e in shardsPorId.entries)
        MetadadoShardConsenso(
          shardId: e.key,
          caminhoRelativoVersionado: e.value.caminhoRelativoVersionado,
        ),
    ],
    consensosPicos: [
      for (final e in shardIdPorUid.entries)
        ResumoConsensoPicoMapa(croquiUid: e.key, shardId: e.value),
    ],
    resumosPicos: resumos,
    saudeFontes: [
      SaudeFonteDinamica(
        fonteId: 'rainviewer',
        status: StatusSaudeFonteDinamica_Enum.OK,
        verificadoEm: geradoEm,
      ),
    ],
  );
  return Uint8List.fromList(indice.writeToBuffer());
}

Future<void> _criarPicoOficialBaixado(
  Directory dirDocs,
  String picoId,
  String croquiUid, {
  bool usarLegado = false,
}) async {
  final dir = Directory('${dirDocs.path}/downloads/$picoId');
  await dir.create(recursive: true);
  final nome = usarLegado ? '$picoId.binarypb' : 'compilado.binarypb';
  await File('${dir.path}/$nome').writeAsBytes(
    Croqui(id: picoId, uid: croquiUid, nome: picoId).writeToBuffer(),
  );
}

void main() {
  late Directory dirDocs;
  late Directory dirTemp;
  late HttpServer server;
  late DateTime agoraSimulado;

  setUp(() async {
    AppLogger.instance = AppLoggerFake();
    dirDocs = await Directory.systemTemp.createTemp('aresta_dyn_docs_');
    dirTemp = await Directory.systemTemp.createTemp('aresta_dyn_temp_');
    agoraSimulado = DateTime.utc(2026, 12, 19, 14, 30);
  });

  tearDown(() async {
    if (await dirDocs.exists()) await dirDocs.delete(recursive: true);
    if (await dirTemp.exists()) await dirTemp.delete(recursive: true);
  });

  SyncDinamicoService criarServico({
    required Uri uriBase,
    Duration intervalo = const Duration(minutes: 10),
    Future<bool> Function()? redeDesabilitada,
    FutureOr<String?> Function(String picoId)? resolverCroquiUidPorPicoId,
  }) {
    const storage = SyncStorage();
    final network = SyncNetwork(ClienteHttpAresta.instancia, Duration.zero);
    return SyncDinamicoService(
      uriBase: uriBase,
      buscadorIndice: BuscadorIndiceEtag(
        client: ClienteHttpAresta.instancia,
        retryDelay: Duration.zero,
      ),
      armazemArtefato: ArmazemArtefatoSha256(
        storage: storage,
        network: network,
      ),
      storage: storage,
      obterDiretorioDocumentos: () async => dirDocs,
      obterDiretorioTemporario: () async => dirTemp,
      relogio: () => agoraSimulado,
      intervaloSincronizacao: intervalo,
      redeDesabilitada: redeDesabilitada,
      resolverCroquiUidPorPicoId: resolverCroquiUidPorPicoId,
    );
  }

  group('SyncDinamicoService', () {
    test(
      'sincroniza índice com ETag, baixa shards compartilhados apenas de picos oficiais, ignora Modo Experimental e retoma em 304',
      () async {
        final shard0 = _criarShardBytes(shardId: 0, uids: [_uidCipo]);
        final sha0 = sha256.convert(shard0).toString();
        final shard1 = _criarShardBytes(shardId: 1, uids: [_uidUrca]);
        final sha1 = sha256.convert(shard1).toString();

        final indiceBytes = _criarIndiceBytes(
          shardsPorId: {
            0: (
              caminhoRelativoVersionado: 'v2/consenso/shards/s00.binarypb?v=$sha0',
            ),
            1: (
              caminhoRelativoVersionado: 'v2/consenso/shards/s01.binarypb?v=$sha1',
            ),
          },
          shardIdPorUid: {_uidCipo: 0, _uidUrca: 1},
        );

        await _criarPicoOficialBaixado(dirDocs, 'cipo', _uidCipo);
        await Directory('${dirDocs.path}/downloads/thumbnails')
            .create(recursive: true);
        final dirExp =
            Directory('${dirDocs.path}/experimental_preview/downloads/urca');
        await dirExp.create(recursive: true);
        await File('${dirExp.path}/compilado.binarypb').writeAsBytes(
          Croqui(id: 'urca', uid: _uidUrca, nome: 'Urca Exp').writeToBuffer(),
        );

        var reqIndice = 0;
        var reqS00 = 0;
        var reqS01 = 0;
        String? ultimoIfNoneMatch;

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            reqIndice++;
            ultimoIfNoneMatch = req.headers.value('if-none-match');
            if (ultimoIfNoneMatch == '"etag-v1"') {
              req.response
                ..statusCode = HttpStatus.notModified
                ..headers.set('etag', '"etag-v1"');
              await req.response.close();
              return;
            }
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"etag-v1"')
              ..add(indiceBytes);
          } else if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
            reqS00++;
            req.response
              ..statusCode = HttpStatus.ok
              ..add(shard0);
          } else if (req.uri.path == '/v2/consenso/shards/s01.binarypb') {
            reqS01++;
            req.response
              ..statusCode = HttpStatus.ok
              ..add(shard1);
          } else {
            req.response.statusCode = HttpStatus.notFound;
          }
          await req.response.close();
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        var notificacoes = 0;
        servico.addListener(() => notificacoes++);

        final res1 = await servico.sincronizar();
        expect(res1.sucesso, isTrue);
        expect(res1.indiceAtualizado, isTrue);
        expect(res1.artefatosAtualizados, equals(1));
        expect(servico.ultimaSincronizacaoEm, equals(agoraSimulado));
        expect(servico.uriBase.port, equals(server.port));
        expect(reqIndice, equals(1));
        expect(reqS00, equals(1));
        expect(reqS01, equals(0));
        expect(notificacoes, equals(1));
        expect(servico.indiceAtual, isNotNull);
        expect(servico.etagAtual, equals('"etag-v1"'));
        expect(servico.shardsConsensoPorId.keys, containsAll([0, 1]));
        expect(servico.consensosPorUid.keys, containsAll([_uidCipo, _uidUrca]));
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isTrue,
        );
        expect(
          await File('${dirDocs.path}/dinamico/shards/s01.binarypb').exists(),
          isFalse,
        );

        // Dentro do TTL -> no-op
        agoraSimulado = agoraSimulado.add(const Duration(minutes: 5));
        final resTtl = await servico.sincronizar();
        expect(resTtl.sucesso, isTrue);
        expect(resTtl.ignoradoPorTtl, isTrue);
        expect(reqIndice, equals(1));

        // Após vencer TTL -> 304 sem rebaixar s00 íntegro
        agoraSimulado = agoraSimulado.add(const Duration(minutes: 6));
        final res304 = await servico.sincronizar();
        expect(res304.sucesso, isTrue);
        expect(res304.indiceAtualizado, isFalse);
        expect(ultimoIfNoneMatch, equals('"etag-v1"'));
        expect(reqIndice, equals(2));
        expect(reqS00, equals(1));

        // Mesmo em HTTP 304, se s00.binarypb sumiu do disco, a Fase 2 o retoma!
        await File('${dirDocs.path}/dinamico/shards/s00.binarypb').delete();
        agoraSimulado = agoraSimulado.add(const Duration(minutes: 11));
        final res304Retomada = await servico.sincronizar();
        expect(res304Retomada.sucesso, isTrue);
        expect(res304Retomada.artefatosAtualizados, equals(1));
        expect(reqIndice, equals(3));
        expect(reqS00, equals(2));
      },
    );

    test(
      'retenta 1x com forceBypassCache sem If-None-Match em divergência de SHA-256 na Fase 2 e lê consenso atualizado',
      () async {
        final sV1 = _criarShardBytes(
          shardId: 0,
          uids: [_uidCipo],
          mmEsperado: 1.5,
        );
        final shaV1 = sha256.convert(sV1).toString();
        final sV2 = _criarShardBytes(
          shardId: 0,
          uids: [_uidCipo],
          mmEsperado: 8.0,
        );
        final shaV2 = sha256.convert(sV2).toString();

        final idxV1 = _criarIndiceBytes(
          geradoEm: '2026-12-19T14:00:00Z',
          shardsPorId: {
            0: (
              caminhoRelativoVersionado:
                  'v2/consenso/shards/s00.binarypb?v=$shaV1',
            ),
          },
          shardIdPorUid: {_uidCipo: 0},
        );
        final idxV2 = _criarIndiceBytes(
          geradoEm: '2026-12-19T14:10:00Z',
          shardsPorId: {
            0: (
              caminhoRelativoVersionado:
                  'v2/consenso/shards/s00.binarypb?v=$shaV2',
            ),
          },
          shardIdPorUid: {_uidCipo: 0},
        );

        await _criarPicoOficialBaixado(dirDocs, 'cipo', _uidCipo);

        var chamadasIndice = 0;
        final ifNoneMatchRecebidos = <String?>[];
        final queriesBypassRecebidas = <bool>[];

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            chamadasIndice++;
            ifNoneMatchRecebidos.add(req.headers.value('if-none-match'));
            queriesBypassRecebidas.add(req.uri.queryParameters.containsKey('t'));
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', chamadasIndice == 1 ? '"e1"' : '"e2"')
              ..add(chamadasIndice == 1 ? idxV1 : idxV2);
          } else if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(sV2);
          }
          await req.response.close();
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        final res = await servico.sincronizar();
        expect(res.sucesso, isTrue);
        expect(chamadasIndice, equals(2));
        expect(ifNoneMatchRecebidos, equals([null, null]));
        expect(queriesBypassRecebidas, equals([false, true]));

        final consenso = await servico.obterConsensoPico(_uidCipo);
        expect(consenso, isNotNull);
        expect(consenso!.chuvaFutura24h.single.mmEsperado, closeTo(8.0, 1e-4));
      },
    );

    test(
      'rejeita índice corrompido sem sobrescrever índice válido nem .etag anteriores em disco e memória',
      () async {
        final sVal = _criarShardBytes(shardId: 0, uids: [_uidCipo]);
        final shaVal = sha256.convert(sVal).toString();
        final idxValido = _criarIndiceBytes(
          geradoEm: '2026-12-19T14:00:00Z',
          shardsPorId: {
            0: (
              caminhoRelativoVersionado:
                  'v2/consenso/shards/s00.binarypb?v=$shaVal',
            ),
          },
          shardIdPorUid: {_uidCipo: 0},
        );

        var servirCorrompido = false;
        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set(
                'etag',
                servirCorrompido ? '"etag-ruim"' : '"etag-bom"',
              )
              ..add(
                servirCorrompido
                    ? utf8.encode('<html>portal cativo</html>')
                    : idxValido,
              );
          }
          await req.response.close();
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        expect((await servico.sincronizar()).sucesso, isTrue);
        expect(servico.indiceAtual!.geradoEm, equals('2026-12-19T14:00:00Z'));

        servirCorrompido = true;
        expect((await servico.sincronizar(forcar: true)).sucesso, isFalse);
        expect(servico.indiceAtual!.geradoEm, equals('2026-12-19T14:00:00Z'));
        expect(
          await File('${dirDocs.path}/dinamico/indice.binarypb.etag')
              .readAsString(),
          equals('"etag-bom"'),
        );
      },
    );

    test(
      'coalesce chamadas concorrentes e enfileira rodada única de bypass quando forcar: true chega durante sync em voo',
      () async {
        final indiceBytes = _criarIndiceBytes();
        final primeiraIniciada = Completer<void>();
        final liberarPrimeira = Completer<void>();
        var chamadas = 0;
        final teveBypass = <bool>[];

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            chamadas++;
            teveBypass.add(req.uri.queryParameters.containsKey('t'));
            if (chamadas == 1) {
              primeiraIniciada.complete();
              await liberarPrimeira.future;
            }
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"e-$chamadas"')
              ..add(indiceBytes);
          }
          await req.response.close();
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        final f1 = servico.sincronizar();
        await primeiraIniciada.future;
        expect(servico.sincronizando, isTrue);

        final f2 = servico.sincronizar(forcar: true);
        final f3 = servico.sincronizar(forcar: true);
        final f4 = servico.sincronizar();

        liberarPrimeira.complete();
        final resultados = await Future.wait([f1, f2, f3, f4]);

        expect(resultados.every((r) => r.sucesso), isTrue);
        expect(chamadas, equals(2));
        expect(teveBypass, equals([false, true]));
      },
    );

    test(
      'serializa garantirArtefatosOfflinePico e removerArtefatosOfflinePico sem arquivos zumbis após exclusão',
      () async {
        final s0 = _criarShardBytes(shardId: 0, uids: [_uidCipo]);
        final sha0 = sha256.convert(s0).toString();
        final comCipo = _criarComunidadeBytes('cipo');
        final shaCom = sha256.convert(comCipo).toString();
        final idxBytes = _criarIndiceBytes(
          shardsPorId: {
            0: (
              caminhoRelativoVersionado:
                  'v2/consenso/shards/s00.binarypb?v=$sha0',
            ),
          },
          shardIdPorUid: {_uidCipo: 0},
          comunidadesPorPico: {
            'cipo': (
              caminhoRelativo: 'v1/picos/cipo/comunidade.binarypb',
              sha256: shaCom,
            ),
          },
        );

        final downloadIniciado = Completer<void>();
        final liberarDownload = Completer<void>();

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"e1"')
              ..add(idxBytes);
          } else if (req.uri.path == '/v1/picos/cipo/comunidade.binarypb') {
            if (!downloadIniciado.isCompleted) downloadIniciado.complete();
            await liberarDownload.future;
            req.response
              ..statusCode = HttpStatus.ok
              ..add(comCipo);
          } else if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(s0);
          }
          await req.response.close();
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        await servico.sincronizar();
        await _criarPicoOficialBaixado(dirDocs, 'cipo', _uidCipo);
        final fGarantir = servico.garantirArtefatosOfflinePico(
          'cipo',
          croquiUid: _uidCipo,
        );
        await downloadIniciado.future;

        await Directory('${dirDocs.path}/downloads/cipo')
            .delete(recursive: true);
        final fRemover = servico.removerArtefatosOfflinePico('cipo');

        liberarDownload.complete();
        final okGarantir = await fGarantir;
        await fRemover;

        expect(okGarantir, isFalse);
        expect(
          await Directory('${dirDocs.path}/dinamico/picos/cipo').exists(),
          isFalse,
        );
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isFalse,
        );
      },
    );

    test(
      'obterConsensoPico resolve 4 camadas (RAM, offline, temp_cache, CDN/salva-vidas) e protege cache contra portal cativo',
      () async {
        final sV1 = _criarShardBytes(
          shardId: 0,
          uids: [_uidUrca],
          mmEsperado: 2.5,
        );
        final shaV1 = sha256.convert(sV1).toString();
        final sV2 = _criarShardBytes(
          shardId: 0,
          uids: [_uidUrca],
          mmEsperado: 7.5,
        );
        final shaV2 = sha256.convert(sV2).toString();

        var responderPortalCativo = false;
        var hashAtual = shaV1;
        var bytesAtuais = sV1;
        var reqShard = 0;

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            final idx = _criarIndiceBytes(
              shardsPorId: {
                0: (
                  caminhoRelativoVersionado:
                      'v2/consenso/shards/s00.binarypb?v=$hashAtual',
                ),
              },
              shardIdPorUid: {_uidUrca: 0},
            );
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"etag-$hashAtual"')
              ..add(idx);
          } else if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
            reqShard++;
            req.response
              ..statusCode = HttpStatus.ok
              ..add(
                responderPortalCativo
                    ? utf8.encode('<html>Login Wi-Fi</html>')
                    : bytesAtuais,
              );
          }
          await req.response.close();
        });

        final servico1 = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico1.dispose);
        await servico1.sincronizar();

        // 1) CDN -> temp_cache
        final c1 = await servico1.obterConsensoPico(_uidUrca);
        expect(c1?.chuvaFutura24h.single.mmEsperado, closeTo(2.5, 1e-4));
        expect(reqShard, equals(1));

        // 2) RAM hit
        final cRam = await servico1.obterConsensoPico(_uidUrca);
        expect(cRam?.chuvaFutura24h.single.mmEsperado, closeTo(2.5, 1e-4));
        expect(reqShard, equals(1));

        // 3) Novo serviço (RAM fria) hidrata índice do disco e lê temp_cache (0 GET)
        final servico2 = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico2.dispose);
        final cCache = await servico2.obterConsensoPico(_uidUrca);
        expect(cCache?.chuvaFutura24h.single.mmEsperado, closeTo(2.5, 1e-4));
        expect(reqShard, equals(1));

        // 4) Novo hash + portal cativo -> salvaVidasCache devolve V1 (2.5 mm)
        hashAtual = shaV2;
        bytesAtuais = sV2;
        responderPortalCativo = true;
        await servico2.sincronizar(forcar: true);

        final cSalvaVidas = await servico2.obterConsensoPico(_uidUrca);
        expect(cSalvaVidas?.chuvaFutura24h.single.mmEsperado, closeTo(2.5, 1e-4));
        expect(reqShard, equals(2));

        // 5) Rede volta -> baixa V2 (7.5 mm)
        responderPortalCativo = false;
        final cV2 = await servico2.obterConsensoPico(_uidUrca);
        expect(cV2?.chuvaFutura24h.single.mmEsperado, closeTo(7.5, 1e-4));
        expect(reqShard, equals(3));
      },
    );

    test(
      'tolera índice corrompido no boot, lê shard offline sem índice, respeita guarda de rede e valida argumentos Fail-Fast',
      () async {
        final dirDinamico = Directory('${dirDocs.path}/dinamico')
          ..createSync(recursive: true);
        await File('${dirDinamico.path}/indice.binarypb')
            .writeAsBytes([0xFF, 0xFF, 0xFF]);
        await File('${dirDinamico.path}/indice.binarypb.etag')
            .writeAsString('"etag-corrompido"');

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          req.response.statusCode = HttpStatus.internalServerError;
          await req.response.close();
        });

        var redeOff = true;
        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
          redeDesabilitada: () async => redeOff,
        );
        addTearDown(servico.dispose);

        await servico.inicializar();
        expect(servico.indiceAtual, isNull);

        // Sem índice carregado, salva-vidas lê shard local em <docs>/dinamico/shards/s00.binarypb
        final sLocal = _criarShardBytes(
          shardId: 0,
          uids: [_uidCipo],
          mmEsperado: 4.2,
        );
        final dirShards = Directory('${dirDocs.path}/dinamico/shards')
          ..createSync(recursive: true);
        await File('${dirShards.path}/s00.binarypb').writeAsBytes(sLocal);

        final cOfflineSemIndice = await servico.obterConsensoPico(_uidCipo);
        expect(
          cOfflineSemIndice?.chuvaFutura24h.single.mmEsperado,
          closeTo(4.2, 1e-4),
        );

        final resDesabilitada = await servico.sincronizar(forcar: true);
        expect(resDesabilitada.sucesso, isFalse);
        expect(resDesabilitada.ignoradoPorRedeDesabilitada, isTrue);

        expect(
          () => servico.obterConsensoPico('uid-invalido'),
          throwsFormatException,
        );
        expect(
          () => servico.garantirArtefatosOfflinePico('a/b'),
          throwsFormatException,
        );
        expect(
          () => servico.removerArtefatosOfflinePico(''),
          throwsFormatException,
        );
        expect(
          () => servico.obterArtefatoPico(
            'cipo',
            TipoArtefatoDinamico_Enum.INDEFINIDO,
          ),
          throwsArgumentError,
        );

        redeOff = false;
        expect((await servico.sincronizar(forcar: true)).sucesso, isFalse);

        // Shard offline corrompido retorna null com log no Sentry
        await File('${dirShards.path}/s00.binarypb')
            .writeAsBytes([0xFF, 0xFF, 0xFF]);
        final servicoLimpo = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servicoLimpo.dispose);
        expect(await servicoLimpo.obterConsensoPico(_uidCipo), isNull);

        // Anti-SSRF
        final padrao = SyncDinamicoService();
        addTearDown(padrao.dispose);
        expect(padrao.uriBase.host, isNotEmpty);
        expect(
          () => SyncDinamicoService.resolverUriArtefatoSegura(
            padrao.uriBase,
            'https://evil.example/s00.binarypb',
          ),
          throwsFormatException,
        );
        expect(
          () => SyncDinamicoService.resolverUriArtefatoSegura(
            padrao.uriBase,
            '//evil.example/s00.binarypb',
          ),
          throwsFormatException,
        );
      },
    );

    test(
      'garantirArtefatosOfflinePico sem índice em memória hidrata sob demanda (inclusive layout legado e Modo Experimental isolado) e gerencia ETag em 304/200',
      () async {
        final sLegado = _criarShardBytes(
          shardId: 0,
          uids: [_uidLegado],
          mmEsperado: 5.5,
        );
        final shaLegado = sha256.convert(sLegado).toString();
        final idxBytes = _criarIndiceBytes(
          shardsPorId: {
            0: (
              caminhoRelativoVersionado:
                  'v2/consenso/shards/s00.binarypb?v=$shaLegado',
            ),
          },
          shardIdPorUid: {_uidLegado: 0},
        );

        await _criarPicoOficialBaixado(
          dirDocs,
          'pico_legado',
          _uidLegado,
          usarLegado: true,
        );

        var modoResposta = '200_com_etag';
        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            if (modoResposta == '304_novo_etag') {
              req.response
                ..statusCode = HttpStatus.notModified
                ..headers.set('etag', 'W/"etag-v1"');
              await req.response.close();
              return;
            }
            req.response.statusCode = HttpStatus.ok;
            if (modoResposta == '200_com_etag') {
              req.response.headers.set('etag', '"etag-v1"');
            }
            req.response.add(idxBytes);
          } else if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(sLegado);
          }
          await req.response.close();
        });

        // Integra DatasetRepository em Modo Experimental para provar isolamento do mapa oficial
        final editor = EditorDeCroqui();
        late final DatasetRepository repo;
        const storage = SyncStorage();
        final servico = SyncDinamicoService(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
          buscadorIndice: BuscadorIndiceEtag(
            client: ClienteHttpAresta.instancia,
            retryDelay: Duration.zero,
          ),
          armazemArtefato: ArmazemArtefatoSha256(
            storage: storage,
            network: SyncNetwork(ClienteHttpAresta.instancia, Duration.zero),
          ),
          storage: storage,
          obterDiretorioDocumentos: () async => dirDocs,
          obterDiretorioTemporario: () async => dirTemp,
          resolverCroquiUidPorPicoId: (id) => repo.obterCroquiUidPorPicoId(id),
        );
        repo = DatasetRepository(
          editorDeCroqui: editor,
          syncDinamicoService: servico,
        );
        addTearDown(() async {
          servico.dispose();
          await repo.repositorioCatalogo.fechar();
        });

        // Mesmo com Modo Experimental ligado, sync/garantir oficial usa UID real do disco/oficial
        editor.isExperimentalMode.value = true;
        final ok = await servico.garantirArtefatosOfflinePico(
          'pico_legado',
          croquiUid: _uidLegado,
        );
        expect(ok, isTrue);
        expect(servico.ultimaSincronizacaoEm, isNotNull);
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isTrue,
        );

        // 304 com ETag distinto atualiza .etag em disco
        modoResposta = '304_novo_etag';
        await servico.sincronizar(forcar: true);
        expect(
          await File('${dirDocs.path}/dinamico/indice.binarypb.etag')
              .readAsString(),
          equals('W/"etag-v1"'),
        );

        // 200 sem cabeçalho ETag remove .etag obsoleto
        modoResposta = '200_sem_etag';
        await servico.sincronizar(forcar: true);
        expect(
          await File('${dirDocs.path}/dinamico/indice.binarypb.etag').exists(),
          isFalse,
        );
      },
    );

    test(
      'agendamento periódico dispara ticks consecutivos sem bloqueio por TTL, usa NetworkConstants e cancela em dispose',
      () async {
        expect(
          SyncDinamicoService().uriBase,
          equals(Uri.parse(NetworkConstants.urlPadraoClimaDinamico)),
        );

        final indiceBytes = _criarIndiceBytes();
        var chamadas = 0;
        final segundaChamada = Completer<void>();

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            chamadas++;
            agoraSimulado = agoraSimulado.add(const Duration(milliseconds: 15));
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"e-$chamadas"')
              ..add(indiceBytes);
            await req.response.close();
            if (chamadas >= 2 && !segundaChamada.isCompleted) {
              segundaChamada.complete();
            }
          }
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
          intervalo: const Duration(milliseconds: 40),
        );

        servico.aoRetornarAoPrimeiroPlano();
        await segundaChamada.future.timeout(const Duration(seconds: 5));
        expect(chamadas, greaterThanOrEqualTo(2));

        servico.pararAgendamentoPeriodico();
        await servico.sincronizar();
        final chamadasAntesTtl = chamadas;
        final resTtl = await servico.sincronizar();
        expect(resTtl.ignoradoPorTtl, isTrue);
        expect(chamadas, equals(chamadasAntesTtl));

        servico.dispose();
      },
    );

    test(
      'dispose completa rodada forçada enfileirada sem pendurar Future e garante retorno false pós-dispose',
      () async {
        final indiceBytes = _criarIndiceBytes();
        final indiceIniciado = Completer<void>();
        final bloqueioIndice = Completer<void>();

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            if (!indiceIniciado.isCompleted) indiceIniciado.complete();
            await bloqueioIndice.future;
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"e-disp"')
              ..add(indiceBytes);
          }
          await req.response.close();
        });

        final servicoDispose = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(() {
          if (!bloqueioIndice.isCompleted) bloqueioIndice.complete();
        });

        final fAuto = servicoDispose.sincronizar(forcar: false);
        await indiceIniciado.future;
        final fForcada = servicoDispose.sincronizar(forcar: true);
        // Permite concluir o await inicial de estaComRedeDesabilitada() e enfileirar _completerForcadaPendente
        await Future<void>.microtask(() {});
        await Future<void>.microtask(() {});
        servicoDispose.dispose();

        final resForcada = await fForcada.timeout(const Duration(seconds: 2));
        expect(resForcada.sucesso, isFalse);
        final resPosDispose = await servicoDispose.sincronizar(forcar: true);
        expect(resPosDispose.sucesso, isFalse);
        bloqueioIndice.complete();
        await fAuto;
      },
    );

    test(
      'propaga teveFalhaConectividade apenas em queda de rede (Fase 1 e Fase 2), mantendo false em HTTP 500, e interrompe garantirArtefatosOfflinePico',
      () async {
        final clienteOffline = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao(
            (_) async => throw const SocketException('Sem rede'),
          ),
        );
        const storage = SyncStorage();
        final servicoOffline = SyncDinamicoService(
          uriBase: Uri.parse('https://dinamico.arestaclimb.com'),
          buscadorIndice: BuscadorIndiceEtag(
            client: clienteOffline,
            retryDelay: Duration.zero,
          ),
          armazemArtefato: ArmazemArtefatoSha256(
            storage: storage,
            network: SyncNetwork(clienteOffline, Duration.zero),
          ),
          storage: storage,
          obterDiretorioDocumentos: () async => dirDocs,
          obterDiretorioTemporario: () async => dirTemp,
          relogio: () => agoraSimulado,
        );
        addTearDown(servicoOffline.dispose);

        final resF1Off = await servicoOffline.sincronizar(forcar: true);
        expect(resF1Off.sucesso, isFalse);
        expect(resF1Off.teveFalhaConectividade, isTrue);

        // garantirArtefatosOfflinePico quando índice não pôde ser obtido retorna false
        expect(await servicoOffline.garantirArtefatosOfflinePico('cipo'), isFalse);

        var statusIndice = HttpStatus.internalServerError;
        var statusCom = HttpStatus.serviceUnavailable;
        final comCipo = _criarComunidadeBytes('cipo');
        final shaCom = sha256.convert(comCipo).toString();
        final s0 = _criarShardBytes(shardId: 0, uids: [_uidCipo]);
        final sha0 = sha256.convert(s0).toString();
        final idxBytes = _criarIndiceBytes(
          shardsPorId: {
            0: (
              caminhoRelativoVersionado:
                  'v2/consenso/shards/s00.binarypb?v=$sha0',
            ),
          },
          shardIdPorUid: {_uidCipo: 0},
          comunidadesPorPico: {
            'cipo': (
              caminhoRelativo: 'v1/picos/cipo/comunidade.binarypb',
              sha256: shaCom,
            ),
          },
        );
        await _criarPicoOficialBaixado(dirDocs, 'cipo', _uidCipo);

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            req.response.statusCode = statusIndice;
            if (statusIndice == HttpStatus.ok) {
              req.response
                ..headers.set('etag', '"e-conn"')
                ..add(idxBytes);
            }
          } else if (req.uri.path == '/v1/picos/cipo/comunidade.binarypb') {
            req.response.statusCode = statusCom;
          } else if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
            req.response.statusCode = HttpStatus.serviceUnavailable;
          }
          await req.response.close();
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        final res500 = await servico.sincronizar(forcar: true);
        expect(res500.sucesso, isFalse);
        expect(res500.teveFalhaConectividade, isFalse);

        statusIndice = HttpStatus.ok;
        statusCom = HttpStatus.serviceUnavailable;
        final resF2Off = await servico.sincronizar(forcar: true);
        expect(resF2Off.sucesso, isFalse);
        expect(resF2Off.teveFalhaConectividade, isTrue);

        final loggerLocal = AppLogger.instance as AppLoggerFake;
        loggerLocal.recordedErrors.clear();
        expect(await servico.garantirArtefatosOfflinePico('cipo'), isFalse);
        expect(loggerLocal.recordedErrors, isEmpty);
      },
    );

    test(
      'divergência de SHA-256 recuperada no bypass gera apenas logAviso, mas persistente registra logError no Sentry',
      () async {
        await _criarPicoOficialBaixado(dirDocs, 'cipo', _uidCipo);

        final sValido = _criarShardBytes(shardId: 0, uids: [_uidCipo]);
        final shaValido = sha256.convert(sValido).toString();
        final shaErrado =
            sha256.convert(utf8.encode('hash_inconsistente')).toString();

        final idxStale = _criarIndiceBytes(
          shardsPorId: {
            0: (
              caminhoRelativoVersionado:
                  'v2/consenso/shards/s00.binarypb?v=$shaErrado',
            ),
          },
          shardIdPorUid: {_uidCipo: 0},
        );
        final idxFresco = _criarIndiceBytes(
          shardsPorId: {
            0: (
              caminhoRelativoVersionado:
                  'v2/consenso/shards/s00.binarypb?v=$shaValido',
            ),
          },
          shardIdPorUid: {_uidCipo: 0},
        );

        var corrigirNoBypass = true;
        var chamadasIndice = 0;
        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            chamadasIndice++;
            final ehBypass =
                chamadasIndice > 1 && req.uri.queryParameters.containsKey('t');
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', ehBypass ? '"e-bypass"' : '"e-stale"')
              ..add((ehBypass && corrigirNoBypass) ? idxFresco : idxStale);
          } else if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(sValido);
          }
          await req.response.close();
        });

        final loggerLocal = AppLogger.instance as AppLoggerFake;
        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        final resRec = await servico.sincronizar(forcar: true);
        expect(resRec.sucesso, isTrue);
        expect(chamadasIndice, equals(2));
        expect(loggerLocal.recordedErrors, isEmpty);

        await File('${dirDocs.path}/dinamico/shards/s00.binarypb').delete();
        corrigirNoBypass = false;
        chamadasIndice = 0;
        loggerLocal.recordedErrors.clear();

        final resPers = await servico.sincronizar(forcar: true);
        expect(resPers.sucesso, isFalse);
        expect(resPers.teveFalhaConectividade, isFalse);
        expect(chamadasIndice, equals(2));
        expect(
          loggerLocal.recordedErrors.any(
            (e) => (e['contextMessage'] as String).contains(
              'Divergência de integridade persistente após bypass de cache',
            ),
          ),
          isTrue,
        );
      },
    );

    test(
      'supervisiona aoRetornarAoPrimeiroPlano e ticks periódicos contra falha de I/O local sem vazar erro na Zone',
      () async {
        final loggerLocal = AppLogger.instance as AppLoggerFake;
        loggerLocal.recordedErrors.clear();

        const storage = SyncStorage();
        final clienteOffline = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao(
            (_) async => throw const SocketException('Sem rede'),
          ),
        );
        final segundoTickCapturado = Completer<void>();
        var chamadasDisco = 0;
        final servicoDiscoFalho = SyncDinamicoService(
          uriBase: Uri.parse('https://dinamico.arestaclimb.com'),
          buscadorIndice: BuscadorIndiceEtag(
            client: clienteOffline,
            retryDelay: Duration.zero,
          ),
          armazemArtefato: ArmazemArtefatoSha256(
            storage: storage,
            network: SyncNetwork(clienteOffline, Duration.zero),
          ),
          storage: storage,
          obterDiretorioDocumentos: () async {
            chamadasDisco++;
            if (chamadasDisco >= 2 && !segundoTickCapturado.isCompleted) {
              segundoTickCapturado.complete();
            }
            throw const FileSystemException(
              'Diretório de documentos inacessível',
            );
          },
          obterDiretorioTemporario: () async => dirTemp,
          intervaloSincronizacao: const Duration(milliseconds: 25),
          relogio: () => agoraSimulado,
        );
        addTearDown(servicoDiscoFalho.dispose);

        final errosZona = <Object>[];
        await runZonedGuarded(() async {
          servicoDiscoFalho.aoRetornarAoPrimeiroPlano();
          await segundoTickCapturado.future.timeout(const Duration(seconds: 5));
          servicoDiscoFalho.pararAgendamentoPeriodico();
        }, (erro, _) => errosZona.add(erro));

        expect(errosZona, isEmpty);
        expect(chamadasDisco, greaterThanOrEqualTo(2));
        expect(loggerLocal.recordedErrors, isNotEmpty);
      },
    );

    test(
      'sincroniza COMUNIDADE + shards em 4 camadas e purga COMUNIDADE sem vestígios quando omitido do índice preservando shard compartilhado',
      () async {
        await _criarPicoOficialBaixado(dirDocs, 'cipo', _uidCipo);
        await _criarPicoOficialBaixado(dirDocs, 'lapinha', _uidLapinha);

        final s0 = _criarShardBytes(shardId: 0, uids: [_uidCipo, _uidLapinha]);
        final sha0 = sha256.convert(s0).toString();
        final comCipo = _criarComunidadeBytes('cipo');
        final shaComCipo = sha256.convert(comCipo).toString();
        final comLapinha = _criarComunidadeBytes('lapinha');
        final shaComLapinha = sha256.convert(comLapinha).toString();
        final comUrcaV1 =
            _criarComunidadeBytes('urca', comentarioTexto: 'Beta V1');
        final shaComUrcaV1 = sha256.convert(comUrcaV1).toString();
        final comUrcaV2 =
            _criarComunidadeBytes('urca', comentarioTexto: 'Beta V2');
        final shaComUrcaV2 = sha256.convert(comUrcaV2).toString();

        var publicarComunidade = true;
        var usarUrcaV2 = false;
        var reqComUrca = 0;

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            final idxBytes = _criarIndiceBytes(
              geradoEm: publicarComunidade
                  ? '2026-12-24T05:00:00Z'
                  : '2026-12-24T05:10:00Z',
              shardsPorId: {
                0: (
                  caminhoRelativoVersionado:
                      'v2/consenso/shards/s00.binarypb?v=$sha0',
                ),
              },
              shardIdPorUid: {_uidCipo: 0, _uidLapinha: 0},
              comunidadesPorPico: {
                if (publicarComunidade)
                  'cipo': (
                    caminhoRelativo: 'v1/picos/cipo/comunidade.binarypb',
                    sha256: shaComCipo,
                  ),
                if (publicarComunidade)
                  'lapinha': (
                    caminhoRelativo: 'v1/picos/lapinha/comunidade.binarypb',
                    sha256: shaComLapinha,
                  ),
                if (publicarComunidade)
                  'urca': (
                    caminhoRelativo: 'v1/picos/urca/comunidade.binarypb',
                    sha256: usarUrcaV2 ? shaComUrcaV2 : shaComUrcaV1,
                  ),
              },
            );
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set(
                'etag',
                !publicarComunidade
                    ? '"etag-com-off"'
                    : (usarUrcaV2 ? '"etag-com-v2"' : '"etag-com-on"'),
              )
              ..add(idxBytes);
          } else if (req.uri.path == '/v2/consenso/shards/s00.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(s0);
          } else if (req.uri.path == '/v1/picos/cipo/comunidade.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(comCipo);
          } else if (req.uri.path == '/v1/picos/lapinha/comunidade.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(comLapinha);
          } else if (req.uri.path == '/v1/picos/urca/comunidade.binarypb') {
            reqComUrca++;
            req.response
              ..statusCode = HttpStatus.ok
              ..add(usarUrcaV2 ? comUrcaV2 : comUrcaV1);
          } else {
            req.response.statusCode = HttpStatus.notFound;
          }
          await req.response.close();
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        expect((await servico.sincronizar(forcar: true)).sucesso, isTrue);
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isTrue,
        );
        expect(
          await File('${dirDocs.path}/dinamico/picos/cipo/comunidade.binarypb')
              .exists(),
          isTrue,
        );
        expect(
          await File(
            '${dirDocs.path}/dinamico/picos/lapinha/comunidade.binarypb',
          ).exists(),
          isTrue,
        );

        final u1 = await servico.obterComunidadePico('urca');
        expect(u1?.picoId, equals('urca'));
        expect(reqComUrca, equals(1));
        final uRam = await servico.obterComunidadePico('urca');
        expect(uRam?.picoId, equals('urca'));
        expect(reqComUrca, equals(1));

        final c1 = await servico.obterComunidadePico('cipo');
        expect(c1?.escaladas.single.votosGrau.single.deltaGrau, equals(0));

        usarUrcaV2 = true;
        expect((await servico.sincronizar(forcar: true)).sucesso, isTrue);
        final u2 = await servico.obterComunidadePico('urca');
        expect(u2?.escaladas.single.comentarios.single.texto, equals('Beta V2'));
        expect(reqComUrca, equals(2));

        final tmpOrfaoOffline = File(
          '${dirDocs.path}/dinamico/picos/cipo/comunidade.binarypb.orfao.tmp',
        );
        await tmpOrfaoOffline.writeAsBytes(const <int>[1, 2, 3], flush: true);
        publicarComunidade = false;
        expect((await servico.sincronizar(forcar: true)).sucesso, isTrue);

        // Shard compartilhado preservado; comunidade e .tmp órfão removidos!
        expect(
          await File('${dirDocs.path}/dinamico/shards/s00.binarypb').exists(),
          isTrue,
        );
        expect(await tmpOrfaoOffline.exists(), isFalse);
        expect(
          await File('${dirDocs.path}/dinamico/picos/cipo/comunidade.binarypb')
              .exists(),
          isFalse,
        );
        expect(
          await File(
            '${dirDocs.path}/dinamico/picos/lapinha/comunidade.binarypb',
          ).exists(),
          isFalse,
        );
        expect(await servico.obterComunidadePico('cipo'), isNull);
        expect(await servico.obterComunidadePico('lapinha'), isNull);

        expect(
          await servico.obterArtefatoPico(
            'urca',
            TipoArtefatoDinamico_Enum.COMUNIDADE,
          ),
          isNull,
        );
        expect(await servico.obterComunidadePico('urca'), isNull);
        final arquivosTempUrca = Directory(
          '${dirTemp.path}/temp_cache/dinamico/urca',
        )
            .listSync()
            .where((e) => e.path.contains('comunidade.binarypb'))
            .toList();
        expect(arquivosTempUrca, isEmpty);

        final fantasma = File(
          '${dirDocs.path}/dinamico/picos/lapinha/comunidade.binarypb',
        );
        await fantasma.parent.create(recursive: true);
        await fantasma.writeAsBytes(comLapinha);
        expect(await servico.garantirArtefatosOfflinePico('lapinha'), isTrue);
        expect(await fantasma.exists(), isFalse);
      },
    );

    test(
      'obterComunidadePico suporta cold start offline sem índice e rejeita pico_id divergente em rede e disco com logError',
      () async {
        final comLocal = _criarComunidadeBytes('cipo');
        final comOutroPico = _criarComunidadeBytes('outro_pico');
        final shaOutro = sha256.convert(comOutroPico).toString();

        final arqOffCipo = File(
          '${dirDocs.path}/dinamico/picos/cipo/comunidade.binarypb',
        );
        await arqOffCipo.parent.create(recursive: true);
        await arqOffCipo.writeAsBytes(comLocal);

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            final idxBytes = _criarIndiceBytes(
              comunidadesPorPico: {
                'serra_alvo': (
                  caminhoRelativo: 'v1/picos/serra_alvo/comunidade.binarypb',
                  sha256: shaOutro,
                ),
              },
            );
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"e-alvo"')
              ..add(idxBytes);
          } else if (req.uri.path == '/v1/picos/serra_alvo/comunidade.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(comOutroPico);
          } else {
            req.response.statusCode = HttpStatus.notFound;
          }
          await req.response.close();
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        expect((await servico.obterComunidadePico('cipo'))?.picoId, equals('cipo'));

        await servico.sincronizar(forcar: true);
        expect(await servico.obterComunidadePico('serra_alvo'), isNull);
        expect(
          Directory('${dirTemp.path}/temp_cache/dinamico/serra_alvo')
              .existsSync(),
          isFalse,
        );

        final loggerLocal = AppLogger.instance as AppLoggerFake;
        final arqOffErrado = File(
          '${dirDocs.path}/dinamico/picos/serra_alvo/comunidade.binarypb',
        );
        await arqOffErrado.parent.create(recursive: true);
        await arqOffErrado.writeAsBytes(comOutroPico);
        expect(await servico.obterComunidadePico('serra_alvo'), isNull);
        expect(
          loggerLocal.recordedErrors.any(
            (e) => e['contextMessage']
                .toString()
                .contains('Falha ao decodificar comunidade local'),
          ),
          isTrue,
        );
      },
    );

    test(
      'aplica cooldown diferenciado pós-falha (30s conectividade, 5min erro servidor), respeita forcar=true e envia fingerprint estável',
      () async {
        var agora = DateTime.utc(2026, 12, 25, 10, 0);
        var chamadasIndice = 0;
        var modo = 'offline';

        final cliente = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((req) async {
            chamadasIndice++;
            if (modo == 'offline') {
              throw const SocketException('Sem sinal');
            }
            if (modo == 'http500') {
              return http.Response('erro', HttpStatus.internalServerError);
            }
            if (modo == 'corrompido') {
              return http.Response.bytes(
                const <int>[0xFF, 0xFF, 0xFF],
                HttpStatus.ok,
                headers: const {'etag': '"bad"'},
              );
            }
            return http.Response.bytes(
              _criarIndiceBytes(),
              HttpStatus.ok,
              headers: const {'etag': '"ok-v1"'},
            );
          }),
        );

        const storage = SyncStorage();
        final servico = SyncDinamicoService(
          uriBase: Uri.parse('https://dinamico.arestaclimb.com'),
          buscadorIndice: BuscadorIndiceEtag(
            client: cliente,
            retryDelay: Duration.zero,
          ),
          armazemArtefato: ArmazemArtefatoSha256(
            storage: storage,
            network: SyncNetwork(cliente, Duration.zero),
          ),
          storage: storage,
          obterDiretorioDocumentos: () async => dirDocs,
          obterDiretorioTemporario: () async => dirTemp,
          relogio: () => agora,
        );
        addTearDown(servico.dispose);

        final rOff1 = await servico.sincronizar();
        expect(rOff1.sucesso, isFalse);
        expect(rOff1.teveFalhaConectividade, isTrue);
        final chamadasPosOff1 = chamadasIndice;

        agora = agora.add(const Duration(seconds: 29));
        final rOffCooldown = await servico.sincronizar();
        expect(rOffCooldown.sucesso, isFalse);
        expect(rOffCooldown.ignoradoPorTtl, isTrue);
        expect(rOffCooldown.teveFalhaConectividade, isTrue);
        expect(chamadasIndice, equals(chamadasPosOff1));

        agora = agora.add(const Duration(seconds: 1));
        modo = 'http500';
        final r500 = await servico.sincronizar();
        expect(r500.sucesso, isFalse);
        expect(r500.teveFalhaConectividade, isFalse);
        final chamadasPos500 = chamadasIndice;
        expect(chamadasPos500, greaterThan(chamadasPosOff1));

        agora = agora.add(const Duration(minutes: 4, seconds: 59));
        final r500Cooldown = await servico.sincronizar();
        expect(r500Cooldown.sucesso, isFalse);
        expect(r500Cooldown.ignoradoPorTtl, isTrue);
        expect(r500Cooldown.teveFalhaConectividade, isFalse);
        expect(chamadasIndice, equals(chamadasPos500));

        final loggerLocal = AppLogger.instance as AppLoggerFake;
        loggerLocal.recordedErrors.clear();
        modo = 'corrompido';
        final rCorrompido = await servico.sincronizar(forcar: true);
        expect(rCorrompido.sucesso, isFalse);
        expect(
          loggerLocal.recordedErrors.last['fingerprint'],
          equals([
            'sync-dinamico',
            'InvalidProtocolBufferException',
            'dinamico.arestaclimb.com/v1/indice.binarypb',
            'sem-status',
          ]),
        );

        agora = agora.add(const Duration(minutes: 5));
        modo = 'ok';
        final rOk = await servico.sincronizar();
        expect(rOk.sucesso, isTrue);
        expect(servico.indiceAtual, isNotNull);
      },
    );
  });
}
