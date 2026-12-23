// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/view/view_models/mapas_carrossel_view_model.dart';
import '../../mocks/mock_app_logger.dart';

void main() {
  group('MapasCarrosselViewModel', () {
    late MockAppLogger mockLogger;

    setUp(() {
      mockLogger = MockAppLogger();
      AppLogger.instance = mockLogger;
    });

    tearDown(() {
      AppLogger.resetForTesting();
    });

    Pico criarPicoComGrupoESetor() {
      final mapaAvulso = Mapa()..caminhoImagemMapa = 'avulso.webp';
      final setorAvulso = Setor()
        ..nome = 'Setor Avulso'
        ..mapas.add(mapaAvulso);

      final mapaGrupo = Mapa()..caminhoImagemMapa = 'grupo_setor.webp';
      final setorEmGrupo = Setor()
        ..nome = 'Setor do Grupo'
        ..mapas.add(mapaGrupo);
      final grupo = Grupo()
        ..nome = 'Grupo Principal'
        ..setores.add(ArquivoSetor()..conteudo = setorEmGrupo);

      return Pico()
        ..nome = 'Serra Teste'
        ..setoresOuGrupos.addAll([
          SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setorAvulso),
          SetorOuGrupo()..grupo = (ArquivoGrupo()..conteudo = grupo),
        ]);
    }

    test('controla paginação, limites anterior/próximo, sincronização de índice e alvo de fling', () {
      final vm = MapasCarrosselViewModel(
        pico: criarPicoComGrupoESetor(),
        cragId: 'serra_teste',
        mapas: const [
          CarrosselItemData(mapaCaminhoImagem: 'avulso.webp'),
          CarrosselItemData(mapaCaminhoImagem: 'grupo_setor.webp'),
          CarrosselItemData(mapaCaminhoImagem: 'extra.webp'),
        ],
        indiceInicial: 0,
      );

      expect(vm.pico.nome, equals('Serra Teste'));
      expect(vm.cragId, equals('serra_teste'));
      expect(vm.possuiMultiplosMapas, isTrue);
      expect(vm.indiceAtual, equals(0));
      expect(vm.podeIrAnterior, isFalse);
      expect(vm.podeIrProximo, isTrue);
      expect(vm.parametrosPaginacao, equals({'atual': '01', 'total': '03'}));

      var notificacoes = 0;
      vm.addListener(() => notificacoes++);

      vm.definirIndiceAtual(1);
      expect(vm.indiceAtual, equals(1));
      expect(vm.podeIrAnterior, isTrue);
      expect(vm.podeIrProximo, isTrue);
      expect(vm.parametrosPaginacao, equals({'atual': '02', 'total': '03'}));
      expect(notificacoes, equals(1));

      // Mesmo índice não dispara rebuild redundante
      vm.definirIndiceAtual(1);
      expect(notificacoes, equals(1));

      expect(vm.sincronizarIndiceInicial(2), isTrue);
      expect(vm.indiceAtual, equals(2));
      expect(vm.podeIrProximo, isFalse);
      expect(vm.sincronizarIndiceInicial(2), isFalse);

      // Cálculo determinístico de fling horizontal e arredondamento por posição
      expect(
        vm.calcularPaginaAlvoFling(
          indiceInicio: 1,
          velocidadePixelsPorSegundoDx: -450.0,
          paginaAtualControlador: 1.1,
        ),
        equals(2),
      );
      expect(
        vm.calcularPaginaAlvoFling(
          indiceInicio: 1,
          velocidadePixelsPorSegundoDx: 450.0,
          paginaAtualControlador: 0.9,
        ),
        equals(0),
      );
      expect(
        vm.calcularPaginaAlvoFling(
          indiceInicio: 1,
          velocidadePixelsPorSegundoDx: 0.0,
          paginaAtualControlador: null,
        ),
        equals(1),
      );

      vm.dispose();
    });

    test('resolve contexto de Mapa, Setor avulso e Setor dentro de Grupo', () {
      final vm = MapasCarrosselViewModel(
        pico: criarPicoComGrupoESetor(),
        cragId: 'serra_teste',
        mapas: const [
          CarrosselItemData(
            mapaCaminhoImagem: 'avulso.webp',
            setorContextNome: 'Setor Avulso',
          ),
          CarrosselItemData(
            mapaCaminhoImagem: 'grupo_setor.webp',
            setorContextNome: 'Setor do Grupo',
            grupoContextNome: 'Grupo Principal',
          ),
        ],
      );

      final ctxAvulso = vm.resolverContextoItem(vm.mapas[0]);
      expect(ctxAvulso.mapa.caminhoImagemMapa, equals('avulso.webp'));
      expect(ctxAvulso.setor?.nome, equals('Setor Avulso'));
      expect(ctxAvulso.grupo, isNull);

      final ctxGrupo = vm.resolverContextoItem(vm.mapas[1]);
      expect(ctxGrupo.mapa.caminhoImagemMapa, equals('grupo_setor.webp'));
      expect(ctxGrupo.setor?.nome, equals('Setor do Grupo'));
      expect(ctxGrupo.grupo?.nome, equals('Grupo Principal'));

      vm.dispose();
    });

    test('pré-carrega mapas não vazios no disco e reporta falhas inesperadas ao AppLogger (Sentry) diferenciando offline', () async {
      final preCarregados = <String>[];
      final vm = MapasCarrosselViewModel(
        pico: Pico()..nome = 'Pico',
        cragId: 'pico_1',
        mapas: const [
          CarrosselItemData(mapaCaminhoImagem: ''),
          CarrosselItemData(mapaCaminhoImagem: 'ok.webp'),
          CarrosselItemData(mapaCaminhoImagem: 'offline.webp'),
          CarrosselItemData(mapaCaminhoImagem: 'corrompido.webp'),
        ],
        preCarregadorDisco: ({required picoId, required caminho}) async {
          preCarregados.add('$picoId:$caminho');
          if (caminho == 'offline.webp') {
            throw const SocketException('Sem rede');
          }
          if (caminho == 'corrompido.webp') {
            throw StateError('Falha inesperada de decodificação em cache');
          }
          return null;
        },
      );

      await vm.preCarregarMapasNoDisco();

      expect(
        preCarregados,
        equals(['pico_1:ok.webp', 'pico_1:offline.webp', 'pico_1:corrompido.webp']),
      );
      expect(mockLogger.recordedWarnings.length, equals(1));
      expect(mockLogger.recordedErrors.length, equals(1));
      expect(mockLogger.recordedErrors.first['stackTrace'], isNotNull);

      vm.dispose();
    });

    test(
      'calcularPaginaAlvoFling é resiliente a lista vazia de mapas e valores NaN/Infinity',
      () {
        final vmVazio = MapasCarrosselViewModel(
          pico: Pico()..nome = 'Sem Mapas',
          cragId: 'vazio',
          mapas: const [],
        );
        addTearDown(vmVazio.dispose);

        expect(
          vmVazio.calcularPaginaAlvoFling(
            indiceInicio: 0,
            velocidadePixelsPorSegundoDx: -600.0,
            paginaAtualControlador: 0.0,
          ),
          equals(0),
        );
        expect(
          vmVazio.calcularPaginaAlvoFling(
            indiceInicio: 0,
            velocidadePixelsPorSegundoDx: 600.0,
            paginaAtualControlador: null,
          ),
          equals(0),
        );

        final vmNaoVazio = MapasCarrosselViewModel(
          pico: Pico()..nome = 'Com Mapas',
          cragId: 'com_mapas',
          mapas: const [
            CarrosselItemData(mapaCaminhoImagem: 'a.webp'),
            CarrosselItemData(mapaCaminhoImagem: 'b.webp'),
          ],
        );
        addTearDown(vmNaoVazio.dispose);

        expect(
          vmNaoVazio.calcularPaginaAlvoFling(
            indiceInicio: 1,
            velocidadePixelsPorSegundoDx: double.nan,
            paginaAtualControlador: double.nan,
          ),
          equals(1),
        );
      },
    );
  });
}
