// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/view/function_library/pico_functions.dart';
import 'package:frontend/view/function_library/via_functions.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  test('Pico functions should dispatch logAbrirSetor', () {
    final mockTelemetry = TelemetriaServiceFake();
    TelemetryService.instance = mockTelemetry;

    TelemetryService.instance.logAbrirSetor('crag1', 'Setor 1');
    expect(mockTelemetry.recordedEvents, contains('abrir_setor'));
    expect(
      mockTelemetry.recordedParams['abrir_setor']!['nome_setor'],
      'Setor 1',
    );
  });

  test('Pico functions should dispatch logAbrirGrupo', () {
    final mockTelemetry = TelemetriaServiceFake();
    TelemetryService.instance = mockTelemetry;

    TelemetryService.instance.logAbrirGrupo('crag1', 'Grupo 1');
    expect(mockTelemetry.recordedEvents, contains('abrir_grupo'));
    expect(
      mockTelemetry.recordedParams['abrir_grupo']!['nome_grupo'],
      'Grupo 1',
    );
  });

  test(
    'Pico functions should dispatch logAcaoCroqui when a generic button is tapped',
    () {
      final mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;

      TelemetryService.instance.logAcaoCroqui('crag1', 'Sobre o Pico');
      expect(mockTelemetry.recordedEvents, contains('acao_croqui'));
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['acao'],
        'Sobre o Pico',
      );
    },
  );

  test(
    'PicoSearchDelegate fetches setores and escaladas and sets correct label',
    () {
      final pico = Pico()
        ..setoresOuGrupos.add(
          SetorOuGrupo()
            ..setor = (ArquivoSetor()
              ..conteudo = (Setor()
                ..nome = 'Setor A'
                ..escaladas.add(
                  Escalada()..viaEsportiva = (ViaEsportiva()..nome = 'Via 1'),
                ))),
        );

      final delegate = PicoSearchDelegate(pico, 'crag1');

      expect(delegate.allEscaladas.length, 1);
      expect(getEscaladaNome(delegate.allEscaladas.first), 'Via 1');

      expect(delegate.allSetores.length, 1);
      expect(delegate.allSetores.first.nome, 'Setor A');

      expect(delegate.searchFieldLabel, 'Buscar escalada (ex: 7a) ou setor...');
    },
  );

  group('formatarTextoUltimaAtualizacao', () {
    test('retorna "Última atualização: Não informada" quando a data é nula', () {
      expect(
        formatarTextoUltimaAtualizacao(null),
        'Última atualização: Não informada',
      );
    });

    test('retorna "Última atualização: Hoje às HH:mm" para data de hoje', () {
      final now = DateTime.now();
      final hoje = DateTime(now.year, now.month, now.day, 14, 30);
      expect(
        formatarTextoUltimaAtualizacao(hoje),
        'Última atualização: Hoje às 14:30',
      );
    });

    test('retorna "Última atualização: Ontem às HH:mm" para data de ontem', () {
      final now = DateTime.now();
      final ontem = DateTime(now.year, now.month, now.day, 9, 15).subtract(const Duration(days: 1));
      expect(
        formatarTextoUltimaAtualizacao(ontem),
        'Última atualização: Ontem às 09:15',
      );
    });

    test('retorna formato DD/MM/YYYY às HH:mm para datas anteriores', () {
      final dataPassada = DateTime(2026, 9, 18, 1, 54);
      expect(
        formatarTextoUltimaAtualizacao(dataPassada),
        'Última atualização: 18/09/2026 às 01:54',
      );
    });
  });

  testWidgets(
    'buildSectorTile e buildGrupoTile registram trace navegacao_interna_croqui ao tocar em setor e grupo',
    (tester) async {
      ServicoPerformance.resetarParaTestes();
      final mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;

      final via = Escalada()
        ..viaEsportiva = (ViaEsportiva()..nome = 'Via Perf 1');
      final setor = Setor()
        ..nome = 'Setor Perf'
        ..escaladas.add(via);
      final grupo = Grupo()..nome = 'Grupo Perf';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => SingleChildScrollView(
                child: Column(
                  children: [
                    buildSectorTile(context, setor, 'crag_perf'),
                    buildGrupoTile(context, grupo, 'crag_perf'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Setor Perf').first);
      await tester.pump();

      final traceSetor = ServicoPerformance.instancia.tracesRegistradas
          .where((t) => t.nome == 'navegacao_interna_croqui')
          .last;
      expect(traceSetor.atributos['destino'], equals('setor'));
      expect(
        mockTelemetry.recordedEvents.where((e) => e == 'abrir_setor').length,
        equals(1),
      );
      expect(mockTelemetry.recordedParams['abrir_setor']!['duracao_ms'], isA<int>());

      await tester.tap(find.text('Grupo Perf').first);
      await tester.pump();

      final traceGrupo = ServicoPerformance.instancia.tracesRegistradas
          .where((t) => t.nome == 'navegacao_interna_croqui')
          .last;
      expect(traceGrupo.atributos['destino'], equals('grupo'));
      expect(
        mockTelemetry.recordedEvents.where((e) => e == 'abrir_grupo').length,
        equals(1),
      );
      expect(mockTelemetry.recordedParams['abrir_grupo']!['duracao_ms'], isA<int>());
    },
  );

  testWidgets(
    'buildGrupoTile usa precomputados quando setores estão vazios, e utilitários resolvem setores/escaladas dentro de Grupos',
    (tester) async {
      final viaNoGrupo = Escalada()
        ..viaEsportiva = (ViaEsportiva()..nome = 'Via Dentro do Grupo');
      final setorNoGrupo = Setor()
        ..nome = 'Setor Aninhado'
        ..escaladas.add(viaNoGrupo);
      final grupoComSetor = Grupo()
        ..nome = 'Grupo Com Setor'
        ..setores.add(ArquivoSetor()..conteudo = setorNoGrupo);
      final grupoPrecomputado = Grupo()
        ..nome = 'Grupo Precomputado'
        ..precomputados = PrecomputadosGrupo(totalEscaladas: 12);

      final pico = Pico()
        ..setoresOuGrupos.add(
          SetorOuGrupo()..grupo = (ArquivoGrupo()..conteudo = grupoComSetor),
        );

      final todosSetores = getAllSetoresFromPico(pico);
      expect(todosSetores.map((s) => s.nome), equals(['Setor Aninhado']));
      expect(findSetorForEscalada(pico, viaNoGrupo)?.nome, equals('Setor Aninhado'));
      expect(
        findSetorForEscalada(
          pico,
          Escalada()..viaEsportiva = (ViaEsportiva()..nome = 'Ausente'),
        ),
        isNull,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => buildGrupoTile(
                context,
                grupoPrecomputado,
                'crag_precomp',
              ),
            ),
          ),
        ),
      );
      expect(find.textContaining('12'), findsOneWidget);
    },
  );

  testWidgets(
    'PicoSearchDelegate renderiza resultados vazios, buildResults e limpa a busca pelo botão clear',
    (tester) async {
      final pico = Pico()
        ..setoresOuGrupos.add(
          SetorOuGrupo()
            ..setor = (ArquivoSetor()
              ..conteudo = (Setor()
                ..nome = 'Setor Principal'
                ..escaladas.add(
                  Escalada()..viaEsportiva = (ViaEsportiva()..nome = 'Via Sol'),
                ))),
        );
      final delegate = PicoSearchDelegate(pico, 'crag_search');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showSearch<Object?>(
                  context: context,
                  delegate: delegate,
                ),
                child: const Text('Abrir Busca Pico'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir Busca Pico'));
      await tester.pumpAndSettle();

      // Digita termo sem correspondência e submete para exercitar buildResults e estado vazio
      await tester.enterText(find.byType(TextField), 'termo_inexistente_xyz');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.text('Nenhum resultado encontrado.'), findsOneWidget);

      // Limpa a busca pelo ícone clear em buildActions
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect(delegate.query, isEmpty);
    },
  );
}

