// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/armazenamento_clima_local.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_rede.dart';

import '../../fakes/cliente_clima_altimetria_fake.dart';

class _ArmazenamentoContado extends ArmazenamentoClimaMemoriaFake {
  int totalGravacoesSnapshot = 0;

  @override
  Future<void> salvarSnapshot(SnapshotClimaAltimetria snapshot) async {
    totalGravacoesSnapshot++;
    await super.salvarSnapshot(snapshot);
  }
}

class _AssetBundleFalho extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => Future.error(StateError('Asset ausente'));

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      Future.error(StateError('Asset corrompido'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  late Directory dirTemp;
  late ArmazenamentoClimaLocal armazenamento;

  setUp(() async {
    AppLogger.resetForTesting();
    dirTemp = await Directory.systemTemp.createTemp('srv_clima_alt_test_');
    armazenamento = ArmazenamentoClimaLocal(
      provedorDiretorioBase: () async => dirTemp.path,
    );
  });

  tearDown(() async {
    AppLogger.resetForTesting();
    if (dirTemp.existsSync()) {
      dirTemp.deleteSync(recursive: true);
    }
  });

  group('ServicoClimaAltimetria', () {
    test(
      'hidrata cache e histórico em disco, sincroniza snapshot (TTL 10min) e histórico (TTL 6h) e avalia umidade observada',
      () async {
        await armazenamento.salvarSnapshot(
          SnapshotClimaAltimetria(
            geradoEm: DateTime.utc(2026, 11, 24),
            bolhasChuva: const [],
            altimetriaPorPico: const {
              'pico_cache_previo': CotaAltimetricaPico(
                altitudeBaseMetros: 500,
                altitudePicoMetros: 910,
              ),
            },
          ),
        );
        await armazenamento.salvarHistoricoChuva(
          HistoricoChuvaSincronizado(
            registros: [
              RegistroHistoricoChuvaPico(
                picoId: 'pico_seco_medido',
                data: DateTime.utc(2026, 11, 24),
                status: StatusMedicaoChuva.medido,
                milimetros: 0.0,
              ),
            ],
            atualizadoEm: DateTime.utc(2026, 11, 25, 1, 0),
          ),
        );

        var relogio = DateTime.utc(2026, 11, 25, 14, 0);
        final fake = ClienteClimaAltimetriaFake(
          snapshotInicial: SnapshotClimaAltimetria(
            geradoEm: DateTime.utc(2026, 11, 25, 13, 30),
            bolhasChuva: const [
              BolhaChuvaRegional(
                id: 'frente_mg',
                latitude: -20.04,
                longitude: -44.24,
                intensidadeMmHora: 5.8,
                deslocamentoRumoGraus: 52.0,
                deslocamentoKmh: 24.0,
                deslocamentoMedido: true,
                contornoExterno: [
                  PontoContornoGeo(longitude: -45.0, latitude: -21.0),
                  PontoContornoGeo(longitude: -43.2, latitude: -20.8),
                  PontoContornoGeo(longitude: -43.6, latitude: -19.2),
                ],
              ),
            ],
            bolhasIncendio: const [
              BolhaIncendioRegional(
                id: 'fogo_cipo',
                latitude: -19.34,
                longitude: -43.62,
                potenciaFrpMw: 38.0,
                totalFocos: 4,
                contornoExterno: [
                  PontoContornoGeo(longitude: -43.70, latitude: -19.40),
                  PontoContornoGeo(longitude: -43.54, latitude: -19.39),
                  PontoContornoGeo(longitude: -43.58, latitude: -19.28),
                ],
              ),
            ],
            chuva24hPorPico: const {
              'br_mg_igarape_pedra_grande': Chuva24hPico(
                status: StatusMedicaoChuva.medido,
                milimetros: 22.0,
                estacaoNome: 'Igarapé Centro',
                distanciaKm: 4.2,
              ),
            },
            picosSobRadar: const {'pico_sob_radar'},
            altimetriaPorPico: const {
              'br_mg_igarape_pedra_grande': CotaAltimetricaPico(
                altitudeBaseMetros: 982,
                altitudePicoMetros: 1432,
              ),
              'br_es_pancao_pico_novo': CotaAltimetricaPico(
                altitudeBaseMetros: 220,
                altitudePicoMetros: 680,
              ),
            },
          ),
          historicoInicial: [
            RegistroHistoricoChuvaPico(
              picoId: 'br_mg_igarape_pedra_grande',
              data: DateTime.utc(2026, 11, 24),
              status: StatusMedicaoChuva.medido,
              milimetros: 15.0,
              estacaoNome: 'Igarapé Centro',
              distanciaKm: 4.2,
            ),
            RegistroHistoricoChuvaPico(
              picoId: 'pico_seco_medido',
              data: DateTime.utc(2026, 11, 24),
              status: StatusMedicaoChuva.medido,
              milimetros: 0.0,
            ),
          ],
        );

        final servico = ServicoClimaAltimetria(
          armazenamento: armazenamento,
          fonteRemota: fake,
          relogioUtc: () => relogio,
        );

        expect(servico.inicializado, isFalse);
        expect(servico.temSnapshotClima, isFalse);
        expect(servico.temHistoricoChuva, isFalse);
        await servico.inicializar();
        expect(servico.inicializado, isTrue);
        expect(servico.temSnapshotClima, isTrue);
        expect(servico.temHistoricoChuva, isTrue);
        await servico.inicializar(); // idempotente
        expect(servico.obterAltitudePico('pico_cache_previo'), equals(910));

        // 14:00 - 01:00 = 13h >= TTL 6h -> sincroniza snapshot E histórico
        expect(
          await servico.sincronizarSeNecessario(
            idsPicosCatalogo: const ['br_mg_igarape_pedra_grande'],
          ),
          isTrue,
        );
        expect(fake.totalChamadas, equals(1));
        expect(fake.totalChamadasComAltimetria, equals(0));
        expect(fake.totalChamadasHistorico, equals(1));
        expect(
          servico.obterUmidadePico('br_mg_igarape_pedra_grande').nivel,
          equals(NivelUmidadePico.possivelmenteUmido),
        );
        expect(
          servico.obterUmidadePico('pico_sob_radar').nivel,
          equals(NivelUmidadePico.possivelmenteUmido),
        );
        expect(
          servico.obterUmidadePico('pico_seco_medido').nivel,
          equals(NivelUmidadePico.seco),
        );
        expect(
          servico.obterUmidadePico('pico_sem_nenhuma_medicao').nivel,
          equals(NivelUmidadePico.semMedicao),
        );
        final resumoIgarape =
            servico.obterResumoHistoricoChuva('br_mg_igarape_pedra_grande');
        expect(resumoIgarape.totalMm, closeTo(15.0, 1e-6));
        expect(resumoIgarape.chuva24h?.milimetros, closeTo(22.0, 1e-6));

        expect(servico.bolhasAtivas.single.bolha.id, equals('frente_mg'));
        expect(servico.bolhasIncendioAtivas.single.incendio.id, equals('fogo_cipo'));

        // Dentro de 10min -> não refaz requisição
        relogio = relogio.add(const Duration(minutes: 5));
        expect(
          await servico.sincronizarSeNecessario(
            idsPicosCatalogo: const ['br_mg_igarape_pedra_grande'],
          ),
          isFalse,
        );

        // Após 10min (mas < 6h) -> atualiza snapshot, porém preserva histórico sem nova chamada
        relogio = relogio.add(const Duration(minutes: 5));
        expect(
          await servico.sincronizarSeNecessario(
            idsPicosCatalogo: const ['br_mg_igarape_pedra_grande'],
          ),
          isTrue,
        );
        expect(fake.totalChamadasHistorico, equals(1));

        // Após 6h -> renova histórico também; se falhar com erro definitivo, reporta ao AppLogger mantendo cache
        relogio = relogio.add(const Duration(hours: 6));
        Object? erroHistoricoReportado;
        AppLogger.instance.aoRegistrarErroOuCrash = (erro, st, msg, {required fatal}) {
          erroHistoricoReportado = erro;
        };
        fake.erroHistoricoSimulado = const FormatException('Contrato violado');
        expect(await servico.sincronizarSeNecessario(), isTrue);
        expect(fake.totalChamadasHistorico, equals(2));
        expect(erroHistoricoReportado, isA<FormatException>());
        expect(
          servico.obterResumoHistoricoChuva('br_mg_igarape_pedra_grande').totalMm,
          closeTo(15.0, 1e-6),
        );
        fake.erroHistoricoSimulado = null;

        // Se surgir pico novo ausente da altimetria local, sincroniza imediatamente incluindo altimetria
        expect(
          await servico.sincronizarSeNecessario(
            idsPicosCatalogo: const [
              'br_mg_igarape_pedra_grande',
              'br_es_pancao_pico_novo',
            ],
          ),
          isTrue,
        );
        expect(fake.totalChamadasComAltimetria, equals(1));
        expect(
          servico.obterAltitudePico('br_es_pancao_pico_novo'),
          equals(680),
        );

        relogio = relogio.add(const Duration(hours: 2));
        fake.erroSimulado = const SocketException('Sem rede na rocha');
        expect(await servico.sincronizarSeNecessario(), isFalse);

        servico.dispose();

        final servicoAssetFalho = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaMemoriaFake(),
          fonteRemota: fake,
          assetBundle: _AssetBundleFalho(),
        );
        await servicoAssetFalho.inicializar();
        expect(
          servicoAssetFalho.obterUmidadePico('inexistente').nivel,
          NivelUmidadePico.semMedicao,
        );
        servicoAssetFalho.dispose();
        final servicoPadrao = ServicoClimaAltimetria();
        expect(servicoPadrao.bolhasAtivas, isEmpty);
        servicoPadrao.dispose();
      },
    );

    test(
      'obterUmidadePico respeita a data civil local do dispositivo sem adiantar para o dia seguinte após 21h BRT (00h UTC)',
      () async {
        final fake = ClienteClimaAltimetriaFake(
          snapshotInicial: SnapshotClimaAltimetria(
            geradoEm: DateTime.utc(2026, 11, 26, 1, 15),
            bolhasChuva: const [],
            altimetriaPorPico: const {
              'pico_com_evento_utc_adiantado': CotaAltimetricaPico(
                altitudeBaseMetros: 800,
                altitudePicoMetros: 1100,
              ),
              'pico_chuva_hoje_25': CotaAltimetricaPico(
                altitudeBaseMetros: 800,
                altitudePicoMetros: 1100,
              ),
            },
          ),
          historicoInicial: [
            RegistroHistoricoChuvaPico(
              picoId: 'pico_com_evento_utc_adiantado',
              data: DateTime.utc(2026, 11, 24),
              status: StatusMedicaoChuva.medido,
              milimetros: 0.0,
            ),
            RegistroHistoricoChuvaPico(
              picoId: 'pico_com_evento_utc_adiantado',
              data: DateTime.utc(2026, 11, 26),
              status: StatusMedicaoChuva.medido,
              milimetros: 18.0,
            ),
            RegistroHistoricoChuvaPico(
              picoId: 'pico_chuva_hoje_25',
              data: DateTime.utc(2026, 11, 25),
              status: StatusMedicaoChuva.medido,
              milimetros: 12.0,
            ),
          ],
        );

        final servico = ServicoClimaAltimetria(
          armazenamento: armazenamento,
          fonteRemota: fake,
          relogioUtc: () => DateTime.utc(2026, 11, 26, 1, 30),
          relogioLocal: () => DateTime(2026, 11, 25, 22, 30),
        );
        addTearDown(servico.dispose);

        await servico.inicializar();
        await servico.sincronizarSeNecessario(forcar: true);

        expect(
          servico.obterUmidadePico('pico_com_evento_utc_adiantado').nivel,
          equals(NivelUmidadePico.seco),
        );

        final estado25 = servico.obterUmidadePico('pico_chuva_hoje_25');
        expect(estado25.nivel, equals(NivelUmidadePico.possivelmenteUmido));
        expect(estado25.dataChuvaFormatadaCurta, equals('25/11'));
        expect(estado25.diasParaSecar, equals(4));
        expect(
          servico.obterCotaAltimetrica('pico_chuva_hoje_25')?.altitudeBaseMetros,
          equals(800),
        );

        expect(ServicoClimaAltimetria.instancia, isNotNull);
        final servicoRelogiosPadrao = ServicoClimaAltimetria(
          armazenamento: armazenamento,
          fonteRemota: fake,
        );
        ServicoClimaAltimetria.instancia = servicoRelogiosPadrao;
        expect(identical(ServicoClimaAltimetria.instancia, servicoRelogiosPadrao), isTrue);
        addTearDown(ServicoClimaAltimetria.redefinirParaTestes);
        expect(servicoRelogiosPadrao.observabilidadeMapa, isNull);
        await servicoRelogiosPadrao.sincronizarSeNecessario(forcar: true);
        expect(servicoRelogiosPadrao.temSnapshotClima, isTrue);
        expect(servicoRelogiosPadrao.observabilidadeMapa, isNotNull);
      },
    );

    test(
      'hidrata ETag do disco, evita regravação em HTTP 304 (inclusive sem cabeçalho ETag), mescla nova altimetria em 304 e reporta anomalias ao AppLogger',
      () async {
        final armMem = ArmazenamentoClimaMemoriaFake(
          snapshotInicial: SnapshotClimaAltimetria(
            geradoEm: DateTime.utc(2026, 12, 19, 10, 0),
            bolhasChuva: const [],
            chuva24hPorPico: const {
              'cipo': Chuva24hPico(
                status: StatusMedicaoChuva.medido,
                milimetros: 5.0,
              ),
            },
            altimetriaPorPico: const {
              'cipo': CotaAltimetricaPico(
                altitudeBaseMetros: 800,
                altitudePicoMetros: 1200,
              ),
            },
            etagIndiceDinamico: '"etag-disco-1"',
          ),
        );

        var relogio = DateTime.utc(2026, 12, 19, 10, 15);
        final fake = ClienteClimaAltimetriaFake(
          snapshotInicial: SnapshotClimaAltimetria(
            geradoEm: DateTime.utc(2026, 12, 19, 10, 0),
            bolhasChuva: const [],
            altimetriaPorPico: const {
              'cipo': CotaAltimetricaPico(
                altitudeBaseMetros: 800,
                altitudePicoMetros: 1200,
              ),
              'pico_novo_catalogo': CotaAltimetricaPico(
                altitudeBaseMetros: 500,
                altitudePicoMetros: 980,
              ),
            },
            etagIndiceDinamico: '"etag-disco-1"',
          ),
          historicoInicial: [
            RegistroHistoricoChuvaPico(
              picoId: 'cipo',
              data: DateTime.utc(2026, 12, 18),
              status: StatusMedicaoChuva.medido,
              milimetros: 7.5,
            ),
          ],
        );

        final servico = ServicoClimaAltimetria(
          armazenamento: armMem,
          fonteRemota: fake,
          relogioUtc: () => relogio,
        );
        addTearDown(servico.dispose);

        await servico.inicializar();
        expect(armMem.totalSalvamentosSnapshot, equals(0));

        // 1. Primeira sincronização envia ETag hidratado do disco; resposta 304 sem cabeçalho ETag
        //    preserva ETag vigente, não regrava snapshot em disco, mas sincroniza histórico (TTL 6h)
        fake.omitirEtagEm304 = true;
        var notificacoes = 0;
        servico.addListener(() => notificacoes++);

        expect(
          await servico.sincronizarSeNecessario(idsPicosCatalogo: const ['cipo']),
          isTrue,
        );
        expect(fake.ultimoEtagRecebido, equals('"etag-disco-1"'));
        expect(fake.totalRespostasNaoModificadas, equals(1));
        expect(armMem.totalSalvamentosSnapshot, equals(0));
        expect(fake.totalChamadasHistorico, equals(1));
        expect(notificacoes, equals(1));
        expect(
          servico.obterResumoHistoricoChuva('cipo').chuva24h?.milimetros,
          closeTo(5.0, 1e-6),
        );

        // 2. Surge pico novo ausente da altimetria local: mesmo com 304 no índice,
        //    mescla altimetria mantendo clima + ETag intactos e persiste uma única vez
        expect(
          await servico.sincronizarSeNecessario(
            idsPicosCatalogo: const ['cipo', 'pico_novo_catalogo'],
          ),
          isTrue,
        );
        expect(fake.ultimoEtagRecebido, equals('"etag-disco-1"'));
        expect(fake.totalRespostasNaoModificadas, equals(2));
        expect(armMem.totalSalvamentosSnapshot, equals(1));
        expect(servico.obterAltitudePico('pico_novo_catalogo'), equals(980));
        expect((await armMem.lerSnapshot())!.etagIndiceDinamico, equals('"etag-disco-1"'));

        // 3. Resposta HTTP 404 definitiva reporta ao AppLogger mantendo cache anterior
        relogio = relogio.add(const Duration(minutes: 15));
        Object? erroCapturado;
        AppLogger.instance.aoRegistrarErroOuCrash = (erro, st, msg, {required fatal}) {
          erroCapturado = erro;
        };
        fake.erroSimulado = const HttpException(
          'Erro HTTP 404 ao consultar /v1/indice.binarypb.',
        );
        expect(await servico.sincronizarSeNecessario(), isFalse);
        expect(erroCapturado, isA<HttpException>());
        expect(
          servico.obterResumoHistoricoChuva('cipo').chuva24h?.milimetros,
          closeTo(5.0, 1e-6),
        );

        // 4. Resposta naoModificado anômala sem cache prévio em memória -> Fail-Fast reportado ao AppLogger
        erroCapturado = null;
        final servicoSemCache = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaMemoriaFake(),
          fonteRemota: ClienteClimaAltimetriaFake(forcarNaoModificado: true),
          relogioUtc: () => relogio,
        );
        addTearDown(servicoSemCache.dispose);
        expect(await servicoSemCache.sincronizarSeNecessario(), isFalse);
        expect(erroCapturado, isA<StateError>());
      },
    );

    test(
      'quando acoplado ao SyncDinamicoService, hidrata altimetria antes de absorver boot sync e delega R2 sem duplo GET',
      () async {
        final dirDocs = await Directory.systemTemp.createTemp('clima_dyn_docs_');
        final dirCache = await Directory.systemTemp.createTemp('clima_dyn_tmp_');
        addTearDown(() async {
          if (await dirDocs.exists()) await dirDocs.delete(recursive: true);
          if (await dirCache.exists()) await dirCache.delete(recursive: true);
        });

        // Cache prévio em disco contendo altimetria que NÃO pode ser apagada por notificação no boot
        await armazenamento.salvarSnapshot(
          SnapshotClimaAltimetria(
            geradoEm: DateTime.utc(2026, 12, 18, 12, 0),
            bolhasChuva: const [],
            altimetriaPorPico: const {
              'pico_altimetria_preservada': CotaAltimetricaPico(
                altitudeBaseMetros: 600,
                altitudePicoMetros: 1250,
              ),
            },
          ),
        );

        final indiceBytes = Uint8List.fromList(
          IndiceDinamico(
            geradoEm: '2026-12-19T14:30:00Z',
            chuva24hPorPico: [
              Chuva24hPicoDinamico(
                picoId: 'cipo',
                status: StatusMedicaoChuvaDinamico_Enum.MEDIDO,
                mm: 14.0,
                estacaoNome: 'Santana',
                distanciaKm: 5.0,
              ),
            ],
            saudeFontes: [
              SaudeFonteDinamica(
                fonteId: 'rainviewer',
                status: StatusSaudeFonteDinamica_Enum.OK,
                verificadoEm: '2026-12-19T14:29:00Z',
              ),
            ],
          ).writeToBuffer(),
        );

        var requisicoesIndiceR2 = 0;
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            requisicoesIndiceR2++;
            if (req.headers.value('if-none-match') == '"etag-boot-1"') {
              req.response
                ..statusCode = HttpStatus.notModified
                ..headers.set('etag', '"etag-boot-1"');
              await req.response.close();
              return;
            }
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"etag-boot-1"')
              ..add(indiceBytes);
            await req.response.close();
          }
        });

        var relogio = DateTime.utc(2026, 12, 19, 14, 30);
        const storage = SyncStorage();
        final syncDinamico = SyncDinamicoService(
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
          obterDiretorioTemporario: () async => dirCache,
          relogio: () => relogio,
        );
        addTearDown(syncDinamico.dispose);

        final fakeSupabase = ClienteClimaAltimetriaFake(
          snapshotInicial: SnapshotClimaAltimetria(
            geradoEm: DateTime.utc(2026, 12, 19, 14, 30),
            bolhasChuva: const [],
            altimetriaPorPico: const {
              'pico_novo_supabase': CotaAltimetricaPico(
                altitudeBaseMetros: 300,
                altitudePicoMetros: 880,
              ),
            },
          ),
          historicoInicial: [
            RegistroHistoricoChuvaPico(
              picoId: 'cipo',
              data: DateTime.utc(2026, 12, 18),
              status: StatusMedicaoChuva.medido,
              milimetros: 9.0,
            ),
          ],
        );

        // Cria ServicoClimaAltimetria acoplado SEM chamar inicializar() ainda (cenário de boot!)
        final servico = ServicoClimaAltimetria(
          armazenamento: armazenamento,
          fonteRemota: fakeSupabase,
          relogioUtc: () => relogio,
          syncDinamicoService: syncDinamico,
        );
        addTearDown(servico.dispose);
        expect(servico.gerenciadoPorSyncDinamico, isTrue);

        // 1. SyncDinamicoService sincroniza no boot e notifica ServicoClimaAltimetria
        //    sincronamente em memória (sem duplicar clima em JSON no disco!)
        await syncDinamico.sincronizar();

        expect(requisicoesIndiceR2, equals(1));
        expect(fakeSupabase.totalChamadas, equals(0));
        expect(servico.temSnapshotClima, isTrue);
        // Inicializar depois do boot sync hidrata a altimetria do disco sem sobrescrever
        // o clima ao vivo mais recente já recebido do IndiceDinamico Protobuf!
        await servico.inicializar();
        expect(servico.inicializado, isTrue);
        expect(
          servico.obterAltitudePico('pico_altimetria_preservada'),
          equals(1250),
        );
        expect(
          servico.obterUmidadePico('cipo').nivel,
          equals(NivelUmidadePico.possivelmenteUmido),
        );
        final persistido = await armazenamento.lerSnapshot();
        expect(
          persistido!.altimetriaPorPico['pico_altimetria_preservada']
              ?.altitudePicoMetros,
          equals(1250),
        );

        // 2. Chamar sincronizarSeNecessario() com pico novo delega R2 ao SyncDinamicoService
        //    (sem chamar fakeSupabase.buscarSnapshotRemoto), busca apenas altimetria + histórico!
        relogio = relogio.add(const Duration(minutes: 12));
        final ok = await servico.sincronizarSeNecessario(
          idsPicosCatalogo: const [
            'pico_altimetria_preservada',
            'pico_novo_supabase',
          ],
        );
        expect(ok, isTrue);
        // SyncDinamicoService fez o 2º GET condicional (304); fakeSupabase NÃO bateu em /v1/indice.binarypb
        expect(requisicoesIndiceR2, equals(2));
        expect(fakeSupabase.totalChamadas, equals(0));
        expect(fakeSupabase.totalChamadasComAltimetria, equals(1));
        expect(fakeSupabase.totalChamadasHistorico, equals(1));
        expect(servico.obterAltitudePico('pico_novo_supabase'), equals(880));
        expect(
          servico.obterResumoHistoricoChuva('cipo').totalMm,
          closeTo(9.0, 1e-6),
        );

        // 3. Erro na consulta de altimetria em modo acoplado retorna false mantendo cache local
        fakeSupabase.erroSimulado = const SocketException('Supabase indisponivel');
        expect(await servico.sincronizarSeNecessario(forcar: true), isFalse);
        expect(servico.obterAltitudePico('pico_novo_supabase'), equals(880));
        fakeSupabase.erroSimulado = null;

        // 4. Novo ServicoClimaAltimetria vinculado depois de SyncDinamicoService já ter IndiceDinamico
        //    projeta sincronamente em memória com ZERO gravações redundantes em JSON!
        final armContado = _ArmazenamentoContado();
        final servicoTardio = ServicoClimaAltimetria(
          armazenamento: armContado,
          fonteRemota: fakeSupabase,
          relogioUtc: () => relogio,
          syncDinamicoService: syncDinamico,
        );
        addTearDown(servicoTardio.dispose);
        expect(servicoTardio.temSnapshotClima, isTrue);
        expect(armContado.totalGravacoesSnapshot, equals(0));

        // Re-vincular novamente continua sem regravar JSON em disco
        servicoTardio
          ..vincularSyncDinamico(null)
          ..vincularSyncDinamico(syncDinamico);
        expect(armContado.totalGravacoesSnapshot, equals(0));

        // 5. sincronizarIndiceDinamico: false evita segundo GET R2 mantendo altimetria + histórico
        final reqsAntesSkip = requisicoesIndiceR2;
        final altAntesSkip = fakeSupabase.totalChamadasComAltimetria;
        expect(
          await servico.sincronizarSeNecessario(
            forcar: true,
            sincronizarIndiceDinamico: false,
          ),
          isTrue,
        );
        expect(requisicoesIndiceR2, equals(reqsAntesSkip));
        expect(fakeSupabase.totalChamadasComAltimetria, equals(altAntesSkip + 1));

        // 8. Com rede desabilitada (softMinVersion), faz curto-circuito sem consultar Supabase
        //    tanto com sincronizarIndiceDinamico: true quanto com false!
        final syncBloqueado = SyncDinamicoService(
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
          obterDiretorioTemporario: () async => dirCache,
          relogio: () => relogio,
          redeDesabilitada: () async => true,
        );
        addTearDown(syncBloqueado.dispose);
        final servicoBloqueado = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaMemoriaFake(),
          fonteRemota: fakeSupabase,
          relogioUtc: () => relogio,
          syncDinamicoService: syncBloqueado,
        );
        addTearDown(servicoBloqueado.dispose);
        final altAntesBloq = fakeSupabase.totalChamadasComAltimetria;
        final histAntesBloq = fakeSupabase.totalChamadasHistorico;
        expect(
          await servicoBloqueado.sincronizarSeNecessario(forcar: true),
          isFalse,
        );
        expect(
          await servicoBloqueado.sincronizarSeNecessario(
            forcar: true,
            sincronizarIndiceDinamico: false,
          ),
          isFalse,
        );
        expect(fakeSupabase.totalChamadasComAltimetria, equals(altAntesBloq));
        expect(fakeSupabase.totalChamadasHistorico, equals(histAntesBloq));
      },
    );

    test(
      'modo acoplado curto-circuita Supabase quando R2 falha por conectividade, mas mantém Supabase independente em HTTP 500 do R2',
      () async {
        final dirDocs = Directory('${dirTemp.path}/docs_sc_supa')
          ..createSync(recursive: true);
        final dirCache = Directory('${dirTemp.path}/cache_sc_supa')
          ..createSync(recursive: true);
        final relogio = DateTime.utc(2026, 12, 20, 15, 0);
        const storage = SyncStorage();

        final fakeSupabase = ClienteClimaAltimetriaFake(
          snapshotInicial: SnapshotClimaAltimetria(
            geradoEm: relogio,
            bolhasChuva: const [],
            altimetriaPorPico: const {
              'pico_supa_ok': CotaAltimetricaPico(
                altitudeBaseMetros: 400,
                altitudePicoMetros: 950,
              ),
            },
          ),
          historicoInicial: [
            RegistroHistoricoChuvaPico(
              picoId: 'pico_supa_ok',
              data: DateTime.utc(2026, 12, 19),
              status: StatusMedicaoChuva.medido,
              milimetros: 12.5,
            ),
          ],
        );

        // Cenário A: R2 falha por ausência de rede (SocketException) -> curto-circuita Supabase!
        final clienteOffline = ClienteHttpAresta.paraTestes(
          MockClient((_) async => throw const SocketException('Sem sinal')),
        );
        final syncOffline = SyncDinamicoService(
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
          obterDiretorioTemporario: () async => dirCache,
          relogio: () => relogio,
        );
        addTearDown(syncOffline.dispose);

        final servicoOffline = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaMemoriaFake(),
          fonteRemota: fakeSupabase,
          relogioUtc: () => relogio,
          syncDinamicoService: syncOffline,
        );
        addTearDown(servicoOffline.dispose);

        final okOffline = await servicoOffline.sincronizarSeNecessario(
          forcar: true,
          idsPicosCatalogo: const ['pico_supa_ok'],
        );
        expect(okOffline, isFalse);
        expect(
          fakeSupabase.totalChamadasComAltimetria,
          equals(0),
          reason:
              'Sem conectividade no R2, não deve consultar altimetria no Supabase',
        );
        expect(
          fakeSupabase.totalChamadasHistorico,
          equals(0),
          reason:
              'Sem conectividade no R2, não deve consultar histórico no Supabase',
        );

        // Cenário B: R2 responde HTTP 500 (incidente do servidor R2, aparelho online) -> mantém Supabase!
        final server500 = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server500.close(force: true));
        server500.listen((req) async {
          req.response.statusCode = HttpStatus.internalServerError;
          await req.response.close();
        });

        final sync500 = SyncDinamicoService(
          uriBase: Uri.parse('http://127.0.0.1:${server500.port}'),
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
          obterDiretorioTemporario: () async => dirCache,
          relogio: () => relogio,
        );
        addTearDown(sync500.dispose);

        final servicoR2Erro500 = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaMemoriaFake(),
          fonteRemota: fakeSupabase,
          relogioUtc: () => relogio,
          syncDinamicoService: sync500,
        );
        addTearDown(servicoR2Erro500.dispose);

        final ok500 = await servicoR2Erro500.sincronizarSeNecessario(
          forcar: true,
          idsPicosCatalogo: const ['pico_supa_ok'],
        );
        expect(ok500, isFalse);
        expect(
          fakeSupabase.totalChamadasComAltimetria,
          equals(1),
          reason:
              'HTTP 500 específico do R2 deve preservar consulta independente de altimetria no Supabase',
        );
        expect(
          fakeSupabase.totalChamadasHistorico,
          equals(1),
          reason:
              'HTTP 500 específico do R2 deve preservar consulta independente de histórico no Supabase',
        );
        expect(servicoR2Erro500.obterAltitudePico('pico_supa_ok'), equals(950));
        expect(
          servicoR2Erro500.obterResumoHistoricoChuva('pico_supa_ok').totalMm,
          closeTo(12.5, 1e-6),
        );
      },
    );

    test(
      'aplica cooldown diferenciado pós-falha (30s conectividade / 5min erro HTTP definitivo), envia fingerprint estável e permite bypass com forcar=true',
      () async {
        var agora = DateTime.utc(2026, 12, 25, 11, 0);
        final errosCapturados = <Map<String, dynamic>>[];
        AppLogger.instance.sentryCaptureOverride = (
          excecao, {
          stackTrace,
          reason,
          fatal = false,
          contextosExtras,
          fingerprint,
        }) async {
          errosCapturados.add({
            'excecao': excecao,
            'reason': reason,
            'fatal': fatal,
            'fingerprint': fingerprint,
          });
        };

        final fakeRemoto = ClienteClimaAltimetriaFake(
          snapshotInicial: SnapshotClimaAltimetria(
            geradoEm: agora,
            bolhasChuva: const [],
            altimetriaPorPico: const {
              'pico_a': CotaAltimetricaPico(
                altitudeBaseMetros: 300,
                altitudePicoMetros: 800,
              ),
            },
          ),
        );

        final servico = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaMemoriaFake(),
          fonteRemota: fakeRemoto,
          relogioUtc: () => agora,
        );
        addTearDown(servico.dispose);
        await servico.inicializar();

        // 1. Falha de conectividade -> cooldown de 30s
        fakeRemoto.erroSimulado = const SocketException('Sem rede');
        expect(await servico.sincronizarSeNecessario(), isFalse);
        expect(fakeRemoto.totalChamadas, equals(1));

        agora = agora.add(const Duration(seconds: 29));
        expect(await servico.sincronizarSeNecessario(), isFalse);
        expect(fakeRemoto.totalChamadas, equals(1));

        // Após 30s tenta novamente -> agora encontra HTTP 404 definitivo -> cooldown de 5 min + fingerprint estável
        agora = agora.add(const Duration(seconds: 1));
        fakeRemoto.erroSimulado = HttpException(
          'Erro HTTP 404 ao consultar /rest/v1/snapshots_altimetria_picos (atual).',
          uri: Uri.parse(
            'https://yzkhiaoqtxvvcyyuwmqg.supabase.co/rest/v1/snapshots_altimetria_picos?slot=eq.atual&limit=1',
          ),
        );
        expect(await servico.sincronizarSeNecessario(), isFalse);
        expect(fakeRemoto.totalChamadas, equals(2));
        expect(errosCapturados, hasLength(1));
        expect(
          errosCapturados.last['fingerprint'],
          equals([
            'servico-clima-altimetria',
            'HttpException',
            'yzkhiaoqtxvvcyyuwmqg.supabase.co/rest/v1/snapshots_altimetria_picos',
            'http-404',
          ]),
        );

        // Dentro dos 5 min, chamadas automáticas são suprimidas sem repetir requisição nem evento Sentry
        agora = agora.add(const Duration(minutes: 4, seconds: 59));
        expect(await servico.sincronizarSeNecessario(), isFalse);
        expect(fakeRemoto.totalChamadas, equals(2));
        expect(errosCapturados, hasLength(1));

        // forcar: true fura o cooldown imediatamente
        expect(await servico.sincronizarSeNecessario(forcar: true), isFalse);
        expect(fakeRemoto.totalChamadas, equals(3));

        // Após 5 min do erro, volta a tentar e sucesso limpa o cooldown (também testa histórico falhando com cooldown de 5 min)
        agora = agora.add(const Duration(minutes: 5));
        fakeRemoto.erroSimulado = null;
        fakeRemoto.erroHistoricoSimulado = HttpException(
          'Erro HTTP 500 ao consultar /rest/v1/historico_chuva_picos.',
          uri: Uri.parse(
            'https://yzkhiaoqtxvvcyyuwmqg.supabase.co/rest/v1/historico_chuva_picos?data=gte.2026-12-11',
          ),
        );
        expect(await servico.sincronizarSeNecessario(), isTrue);
        expect(fakeRemoto.totalChamadas, equals(4));
        expect(fakeRemoto.totalChamadasHistorico, equals(1));
        expect(
          errosCapturados.last['fingerprint'],
          equals([
            'servico-clima-historico',
            'HttpException',
            'yzkhiaoqtxvvcyyuwmqg.supabase.co/rest/v1/historico_chuva_picos',
            'http-500',
          ]),
        );

        // Nova sincronização após 2 min (forçando só altimetria via novo pico) não repete histórico dentro do cooldown de 5 min
        agora = agora.add(const Duration(minutes: 2));
        expect(
          await servico.sincronizarSeNecessario(
            idsPicosCatalogo: const ['pico_novo_sem_alt'],
          ),
          isTrue,
        );
        expect(fakeRemoto.totalChamadasHistorico, equals(1));

        // Após 5 min da falha do histórico, retoma a consulta de histórico e grava com sucesso
        agora = agora.add(const Duration(minutes: 3));
        fakeRemoto.erroHistoricoSimulado = null;
        expect(
          await servico.sincronizarSeNecessario(
            idsPicosCatalogo: const ['pico_novo_sem_alt'],
          ),
          isTrue,
        );
        expect(fakeRemoto.totalChamadasHistorico, equals(2));
      },
    );
  });
}
