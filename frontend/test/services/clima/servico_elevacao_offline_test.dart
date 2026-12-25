// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/armazenamento_clima_local.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/clima/servico_elevacao_offline.dart';

import '../../fakes/cliente_clima_altimetria_fake.dart';

class _AssetBundleCorrompido extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) {
    final corrompido = Uint8List.fromList([1, 2, 3, 4]);
    return Future.value(ByteData.sublistView(corrompido));
  }
}

class _AssetBundleTotalmenteFalho extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => Future.error(StateError('Ausente'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(ServicoElevacaoOffline.redefinirParaTestes);

  group('ServicoElevacaoOffline (100% offline + Supabase, zero AWS no cliente)', () {
    test(
      'decodifica grade regional em Isolate.run, combina malhas locais 30m dos picos e incorpora picos novos sincronizados pelo Supabase',
      () async {
        final dirTemp = await Directory.systemTemp.createTemp('elev_offline_');
        addTearDown(() => dirTemp.delete(recursive: true));

        final fakeRemoto = ClienteClimaAltimetriaFake(
          snapshotInicial: SnapshotClimaAltimetria(
            geradoEm: DateTime.utc(2026, 11, 28, 18, 0),
            bolhasChuva: const [],
            altimetriaPorPico: {
              'pico_novo_supabase': CotaAltimetricaPico(
                altitudeBaseMetros: 1100,
                altitudePicoMetros: 1580,
                altitudePontoMetros: 1560,
                dimensaoGradeDem: 3,
                raioGradeDemGraus: 0.024,
                gradeDemMetros: List<int>.filled(9, 1560),
              ),
            },
          ),
        );
        final servicoClima = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaLocal(
            provedorDiretorioBase: () async => dirTemp.path,
          ),
          fonteRemota: fakeRemoto,
        );
        addTearDown(servicoClima.dispose);

        final servico = ServicoElevacaoOffline(servicoClima: servicoClima);
        addTearDown(servico.dispose);

        expect(servico.inicializado, isFalse);
        await servico.inicializar();
        await servico.inicializar(); // idempotente
        expect(servico.inicializado, isTrue);
        expect(servico.gradeRegionalOffline, isNotNull);
        expect(servico.gradeRegionalOffline!.linhas, greaterThanOrEqualTo(300));

        // Cota regional contínua em Minas Gerais sem nenhuma chamada HTTP externa
        final cotaUberlandia = servico.amostrarElevacaoReal(
          latitude: -18.9186,
          longitude: -48.2772,
        );
        expect(cotaUberlandia, isNotNull);
        expect(cotaUberlandia, inInclusiveRange(720.0, 960.0));

        // Fora da caixa regional retorna null sem erro
        expect(
          servico.amostrarElevacaoReal(latitude: 40.0, longitude: -3.7),
          isNull,
        );

        // Registra coordenada do catálogo antes da sincronização (fluxo real do Explorar) e idempotência de registro
        servico.registrarCoordenadaPicoReferencia(
          id: '',
          latitude: -17.50,
          longitude: -42.50,
        );
        servico.registrarCoordenadaPicoReferencia(
          id: 'pico_sem_dem_ainda',
          latitude: -18.10,
          longitude: -43.20,
        );
        expect(
          servico.amostrarElevacaoReal(latitude: -18.10, longitude: -43.20),
          isNotNull,
        );
        servico.registrarCoordenadaPicoReferencia(
          id: 'pico_novo_supabase',
          latitude: -17.50,
          longitude: -42.50,
        );
        servico.registrarCoordenadaPicoReferencia(
          id: 'pico_novo_supabase',
          latitude: -17.50,
          longitude: -42.50,
        );

        // Quando um pico novo com grade DEM sincroniza pelo Supabase, refina a elevação local e incrementa versaoDados
        var notificouListener = 0;
        servico.addListener(() => notificouListener++);
        final versaoAntes = servico.versaoDados;
        await servicoClima.sincronizarSeNecessario(
          forcar: true,
          idsPicosCatalogo: const ['pico_novo_supabase'],
        );
        expect(servico.versaoDados, greaterThan(versaoAntes));
        expect(notificouListener, greaterThan(0));
        final cotaPicoNovo = servico.amostrarElevacaoReal(
          latitude: -17.50,
          longitude: -42.50,
        );
        expect(cotaPicoNovo, closeTo(1560.0, 5.0));

        // Registro posterior quando o snapshot do Supabase já possui outro pico em memória
        fakeRemoto.snapshotAtual = SnapshotClimaAltimetria(
          geradoEm: DateTime.utc(2026, 11, 28, 18, 30),
          bolhasChuva: const [],
          altimetriaPorPico: {
            ...fakeRemoto.snapshotAtual.altimetriaPorPico,
            'pico_registrado_depois': CotaAltimetricaPico(
              altitudeBaseMetros: 900,
              altitudePicoMetros: 1320,
              altitudePontoMetros: 1300,
              dimensaoGradeDem: 3,
              raioGradeDemGraus: 0.024,
              gradeDemMetros: List<int>.filled(9, 1300),
            ),
          },
        );
        await servicoClima.sincronizarSeNecessario(
          forcar: true,
          idsPicosCatalogo: const ['pico_registrado_depois'],
        );
        servico.registrarCoordenadaPicoReferencia(
          id: 'pico_registrado_depois',
          latitude: -16.80,
          longitude: -41.90,
        );
        expect(
          servico.amostrarElevacaoReal(latitude: -16.80, longitude: -41.90),
          closeTo(1300.0, 5.0),
        );

        expect(ServicoElevacaoOffline.instancia, isNotNull);
      },
    );

    test(
      'degrada de forma controlada quando o binário de altimetria está corrompido ou ausente',
      () async {
        final srvCorrompido = ServicoElevacaoOffline(
          assetBundle: _AssetBundleCorrompido(),
        );
        addTearDown(srvCorrompido.dispose);
        await srvCorrompido.inicializar();
        expect(srvCorrompido.inicializado, isTrue);
        expect(srvCorrompido.gradeRegionalOffline, isNull);

        final srvAmbosFalhos = ServicoElevacaoOffline(
          assetBundle: _AssetBundleTotalmenteFalho(),
        );
        addTearDown(srvAmbosFalhos.dispose);
        await srvAmbosFalhos.inicializar();
        expect(srvAmbosFalhos.gradeRegionalOffline, isNull);
        expect(
          srvAmbosFalhos.amostrarElevacaoReal(
            latitude: -19.92,
            longitude: -43.94,
          ),
          isNull,
        );
      },
    );

    test(
      'sincroniza lote de coordenadas silenciosamente quando notificar=false e coalescia notificacao unica quando notificar=true',
      () async {
        final dirTemp = await Directory.systemTemp.createTemp('elev_lote_');
        addTearDown(() => dirTemp.delete(recursive: true));

        final fakeRemoto = ClienteClimaAltimetriaFake(
          snapshotInicial: SnapshotClimaAltimetria(
            geradoEm: DateTime.utc(2026, 12, 1, 12, 0),
            bolhasChuva: const [],
            altimetriaPorPico: {
              'p1': CotaAltimetricaPico(
                altitudeBaseMetros: 900,
                altitudePicoMetros: 1400,
                altitudePontoMetros: 1380,
                dimensaoGradeDem: 3,
                raioGradeDemGraus: 0.024,
                gradeDemMetros: List<int>.filled(9, 1380),
              ),
              'p2': CotaAltimetricaPico(
                altitudeBaseMetros: 850,
                altitudePicoMetros: 1250,
                altitudePontoMetros: 1240,
                dimensaoGradeDem: 3,
                raioGradeDemGraus: 0.024,
                gradeDemMetros: List<int>.filled(9, 1240),
              ),
              'p3': CotaAltimetricaPico(
                altitudeBaseMetros: 800,
                altitudePicoMetros: 1180,
                altitudePontoMetros: 1170,
                dimensaoGradeDem: 3,
                raioGradeDemGraus: 0.024,
                gradeDemMetros: List<int>.filled(9, 1170),
              ),
            },
          ),
        );
        final servicoClima = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaLocal(
            provedorDiretorioBase: () async => dirTemp.path,
          ),
          fonteRemota: fakeRemoto,
        );
        addTearDown(servicoClima.dispose);
        await servicoClima.sincronizarSeNecessario(
          forcar: true,
          idsPicosCatalogo: const ['p1', 'p2', 'p3'],
        );

        final servico = ServicoElevacaoOffline(
          assetBundle: _AssetBundleTotalmenteFalho(),
          servicoClima: servicoClima,
        );
        addTearDown(servico.dispose);

        var notificacoes = 0;
        servico.addListener(() => notificacoes++);

        final versaoInicial = servico.versaoDados;
        servico.sincronizarCoordenadasPicosReferencia(
          const [
            (id: 'p1', latitude: -20.10, longitude: -44.10),
          ],
          notificar: false,
        );
        expect(notificacoes, equals(0));
        expect(servico.versaoDados, equals(versaoInicial + 1));
        expect(
          servico.amostrarElevacaoReal(latitude: -20.10, longitude: -44.10),
          closeTo(1380.0, 1.0),
        );

        // Quando notificar=true com múltiplos picos inéditos, coalescia em 1 única notificação
        servico.sincronizarCoordenadasPicosReferencia(
          const [
            (id: 'p2', latitude: -20.40, longitude: -43.50),
            (id: 'p3', latitude: -19.30, longitude: -43.60),
          ],
        );
        expect(notificacoes, equals(1));
        expect(servico.versaoDados, equals(versaoInicial + 2));

        final snap1 = servico.obterSnapshotEnviavel();
        final snap2 = servico.obterSnapshotEnviavel();
        expect(snap2, same(snap1));
        expect(
          snap1.amostrarElevacaoReal(latitude: -20.40, longitude: -43.50),
          closeTo(1240.0, 1.0),
        );
      },
    );
  });
}
