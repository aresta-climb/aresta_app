// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/data/modelos/modelos_rede_viaria_aresta.dart';
import 'package:frontend/data/modelos/modelos_relevo_topografico.dart';
import 'package:frontend/services/clima/servico_elevacao_offline.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/view/view_models/cache_curvas_nivel_globo.dart';
import 'package:frontend/widgets/explorar/controlador_camera_globo.dart';

import '../../mocks/mock_app_logger.dart';

class _PicoFalhaEmIsolate extends PicoRelevoReferencia {
  const _PicoFalhaEmIsolate()
      : super(
          id: 'falha_isolate',
          latitude: -20.07,
          longitude: -44.32,
          altitudeBaseMetros: 900,
          altitudePicoMetros: 1400,
        );

  @override
  bool get temGradeDemReal =>
      throw StateError('Falha simulada na extração de curvas em Isolate');
}

SnapshotElevacaoOffline _criarSnapshotMontanha() {
  const linhas = 24;
  const colunas = 24;
  final cotas = Int16List(linhas * colunas);
  for (var r = 0; r < linhas; r++) {
    for (var c = 0; c < colunas; c++) {
      final dr = r - 12;
      final dc = c - 12;
      final dist2 = dr * dr + dc * dc;
      final elev = (1480 - dist2 * 18).clamp(420, 1480);
      cotas[r * colunas + c] = elev;
    }
  }
  return SnapshotElevacaoOffline(
    gradeRegional: GradeElevacaoRegionalOffline(
      latMin: -20.60,
      lonMin: -44.80,
      passoGraus: 0.05,
      linhas: linhas,
      colunas: colunas,
      cotasMetros: cotas,
    ),
    malhasLocais: [
      (
        lat: -20.07,
        lon: -44.32,
        cota: const CotaAltimetricaPico(
          altitudeBaseMetros: 980,
          altitudePicoMetros: 1450,
          altitudePontoMetros: 1430,
          dimensaoGradeDem: 3,
          raioGradeDemGraus: 0.024,
          gradeDemMetros: [
            980, 1120, 1180,
            1140, 1450, 1320,
            1060, 1260, 1150,
          ],
        ),
      ),
    ],
  );
}

void main() {
  group('CacheCurvasNivelGlobo', () {
    const picosComDem = <PicoRelevoReferencia>[
      PicoRelevoReferencia(
        id: 'igarape',
        latitude: -20.07,
        longitude: -44.32,
        altitudeBaseMetros: 980,
        altitudePicoMetros: 1450,
        dimensaoGradeDem: 2,
        raioGradeDemGraus: 0.024,
        gradeDemMetros: [980, 1150, 1280, 1450],
      ),
    ];

    test(
      'retorna null abaixo do LOD mínimo ou tela vazia, entrega placeholder imediato em cache miss e notifica após Isolate.run concluir',
      () async {
        final snapshot = _criarSnapshotMontanha();
        final concluido = Completer<void>();
        var notificacoes = 0;

        final cache = CacheCurvasNivelGlobo(
          limiteCacheTiles: 64,
          aoConcluirExtracao: () {
            notificacoes++;
            if (!concluido.isCompleted) concluido.complete();
          },
        );
        addTearDown(cache.descartar);

        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -20.07,
          longitudeInicial: -44.32,
          lodInicial: 1.50,
        );
        addTearDown(ctrl.dispose);

        expect(
          cache.obterCurvasVisiveis(
            controlador: ctrl,
            tamanhoTela: const ui.Size(400, 800),
            picosReferencia: picosComDem,
            snapshotElevacao: snapshot,
            versaoDadosElevacao: 1,
          ),
          isNull,
        );

        ctrl.definirLod(3.65);
        expect(
          cache.obterCurvasVisiveis(
            controlador: ctrl,
            tamanhoTela: ui.Size.zero,
            picosReferencia: picosComDem,
            snapshotElevacao: snapshot,
            versaoDadosElevacao: 1,
          ),
          isNull,
        );

        // Cache miss: retorna conjunto não nulo imediatamente (evitando fallback síncrono em paint)
        // e preserva a mesma instância em chamadas repetidas enquanto o Isolate está em voo
        final imediato1 = cache.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: picosComDem,
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 1,
        );
        final imediato2 = cache.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: picosComDem,
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 1,
        );
        expect(imediato1, isNotNull);
        expect(imediato1!.curvas, isEmpty);
        expect(imediato2, same(imediato1));
        expect(notificacoes, equals(0));

        await concluido.future.timeout(const Duration(seconds: 5));
        expect(notificacoes, equals(1));

        final pronto = cache.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: picosComDem,
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 1,
        );
        expect(pronto, isNotNull);
        expect(pronto!.curvas, isNotEmpty);

        // Hit memoizado O(1) na mesma janela
        final memoizado = cache.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: picosComDem,
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 1,
        );
        expect(memoizado, same(pronto));

        // Reduzir para LOD 3.40 extrai eventual borda macro extra e, ao retornar para LOD 3.65,
        // todos os tiles macro+finos já estão em _cacheTilesCurvas (montagem síncrona O(1) sem Isolate)
        ctrl.definirLod(3.40);
        cache.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: picosComDem,
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 1,
        );
        for (var i = 0; i < 40 && cache.temExtracaoEmVoo; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 30));
        }
        final notificacoesAposMacro = notificacoes;
        ctrl.definirLod(3.65);
        final reutilizadoDoCache = cache.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: picosComDem,
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 1,
        );
        expect(reutilizadoDoCache, isNotNull);
        expect(reutilizadoDoCache!.curvas, isNotEmpty);
        expect(cache.temExtracaoEmVoo, isFalse);
        expect(notificacoes, equals(notificacoesAposMacro));
      },
    );

    test(
      'coalesce múltiplas mudanças rápidas de câmera durante voo do Isolate, aplica evicção LRU e ignora retorno pós-descarte',
      () async {
        final snapshot = _criarSnapshotMontanha();
        var notificacoes = 0;

        final cache = CacheCurvasNivelGlobo(
          limiteCacheTiles: 4,
          aoConcluirExtracao: () => notificacoes++,
        );
        addTearDown(cache.descartar);

        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -20.07,
          longitudeInicial: -44.32,
          lodInicial: 3.65,
          modo3DInicial: false,
        );
        addTearDown(ctrl.dispose);

        // Dispara extração inicial e em seguida move a câmera diversas vezes no mesmo frame loop
        for (var i = 0; i < 6; i++) {
          ctrl.aplicarArrasto(
            dxPx: -120.0,
            dyPx: 90.0,
            tamanhoTela: const ui.Size(400, 800),
          );
          final atual = cache.obterCurvasVisiveis(
            controlador: ctrl,
            tamanhoTela: const ui.Size(400, 800),
            picosReferencia: picosComDem,
            snapshotElevacao: snapshot,
            versaoDadosElevacao: 1,
          );
          expect(atual, isNotNull);
        }

        for (var tentativa = 0;
            tentativa < 40 && cache.temExtracaoEmVoo;
            tentativa++) {
          await Future<void>.delayed(const Duration(milliseconds: 40));
        }
        expect(cache.temExtracaoEmVoo, isFalse);
        expect(notificacoes, greaterThanOrEqualTo(1));
        expect(cache.totalTilesCacheados, lessThanOrEqualTo(4));

        // Cobre o ramo onde requisição pendente durante voo passa a ter todos os tiles satisfeitos pelo lote recém-extraído
        final cacheCoalescidoMacro = CacheCurvasNivelGlobo(
          limiteCacheTiles: 32,
          aoConcluirExtracao: () => notificacoes++,
        );
        addTearDown(cacheCoalescidoMacro.descartar);
        ctrl.definirLod(3.65);
        cacheCoalescidoMacro.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(240, 320),
          picosReferencia: picosComDem,
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 3,
        );
        // Enquanto o lote fino+macro está em voo, reduz para LOD 3.10 (apenas macro dos mesmos tiles)
        ctrl.definirLod(3.10);
        cacheCoalescidoMacro.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(240, 320),
          picosReferencia: picosComDem,
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 3,
        );
        for (var tentativa = 0;
            tentativa < 40 && cacheCoalescidoMacro.temExtracaoEmVoo;
            tentativa++) {
          await Future<void>.delayed(const Duration(milliseconds: 40));
        }
        expect(cacheCoalescidoMacro.temExtracaoEmVoo, isFalse);
        expect(
          cacheCoalescidoMacro
              .obterCurvasVisiveis(
                controlador: ctrl,
                tamanhoTela: const ui.Size(240, 320),
                picosReferencia: picosComDem,
                snapshotElevacao: snapshot,
                versaoDadosElevacao: 3,
              )
              ?.curvas,
          isNotEmpty,
        );

        // Pós-descarte: retorno tardio de Isolate não invoca callback
        var notificouPosDescarte = false;
        final cacheDescartado = CacheCurvasNivelGlobo(
          aoConcluirExtracao: () => notificouPosDescarte = true,
        );
        cacheDescartado.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: picosComDem,
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 2,
        );
        cacheDescartado.descartar();
        await Future<void>.delayed(const Duration(milliseconds: 180));
        expect(notificouPosDescarte, isFalse);
      },
    );

    test(
      'reporta falha de Isolate ao AppLogger, destrava fila e permite recuperação na chamada seguinte',
      () async {
        final mockLogger = MockAppLogger();
        AppLogger.instance = mockLogger;
        addTearDown(AppLogger.resetForTesting);

        final snapshot = _criarSnapshotMontanha();
        final concluidoRecuperacao = Completer<void>();
        final cache = CacheCurvasNivelGlobo(
          aoConcluirExtracao: () {
            if (!concluidoRecuperacao.isCompleted) {
              concluidoRecuperacao.complete();
            }
          },
        );
        addTearDown(cache.descartar);

        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -20.07,
          longitudeInicial: -44.32,
          lodInicial: 3.15,
        );
        addTearDown(ctrl.dispose);

        cache.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: const [_PicoFalhaEmIsolate()],
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 1,
        );

        for (var i = 0; i < 40 && cache.temExtracaoEmVoo; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 40));
        }
        expect(cache.temExtracaoEmVoo, isFalse);
        expect(mockLogger.recordedErrors, isNotEmpty);

        // Após destravar, nova consulta válida conclui normalmente
        cache.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: picosComDem,
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 1,
        );
        await concluidoRecuperacao.future.timeout(const Duration(seconds: 5));
        final curvas = cache.obterCurvasVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: picosComDem,
          snapshotElevacao: snapshot,
          versaoDadosElevacao: 1,
        );
        expect(curvas?.curvas, isNotEmpty);
      },
    );
  });
}
