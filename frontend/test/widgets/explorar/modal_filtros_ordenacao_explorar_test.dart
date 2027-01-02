// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/services/clima/armazenamento_clima_local.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/utils/filtro_grau_escalada.dart';
import 'package:frontend/view/view_models/explorar_view_model.dart';
import 'package:frontend/widgets/explorar/modal_filtros_ordenacao_explorar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../fakes/cliente_clima_altimetria_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  sqfliteFfiInit();

  group('ModalFiltrosOrdenacaoExplorar', () {
    test('resolve índices e resumos de faixas de graduação para valores explícitos e nulos', () {
      final grausVia = OpcoesGrau.grausVia;
      expect(
        indiceParaValorGrauExplorar(grausVia, null, padrao: 0),
        equals(0),
      );
      final indiceQuinto = indiceParaValorGrauExplorar(
        grausVia,
        grausVia[4].valor,
        padrao: 0,
      );
      expect(indiceQuinto, equals(4));

      final resumoTotal = formatarResumoGrauExplorar(grausVia, null, null);
      expect(resumoTotal, contains('–'));
    });

    testWidgets('abre modal completo, altera ordenação, modalidades, sliders de grau, alcance e limpa filtros', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      TelemetryService.instance = TelemetriaServiceFake();
      late Directory dirTemp;
      late RepositorioCatalogo catalogo;
      late ServicoClimaAltimetria servicoClima;
      late ExplorarViewModel vm;

      await tester.runAsync(() async {
        dirTemp = await Directory.systemTemp.createTemp('modal_filtros_test_');
        catalogo = RepositorioCatalogo(
          fabricaBanco: databaseFactoryFfi,
          provedorCaminhoBanco: () async => '${dirTemp.path}/catalogo.db',
        );
        final repo = DatasetRepository(
          editorDeCroqui: EditorDeCroqui(),
          repositorioCatalogo: catalogo,
        );
        repo.activeDataset.value = ConjuntoDadosCroqui(
          metadadosDisponiveis: [
            ResumoCroqui(
              id: 'p1',
              nome: 'Pico Alfa',
              localizacao: Coordenada(
                latitude: (-20.0 * 1e7).round(),
                longitude: (-44.0 * 1e7).round(),
              ),
              precomputados: PrecomputadosResumoCroqui(
                totalEscaladas: 15,
                totalEsportivas: 15,
              ),
            ),
          ],
          croquisBaixados: [Croqui(id: 'p1', nome: 'Pico Alfa')],
        );
        final sync = SyncService(datasetRepository: repo);
        servicoClima = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaLocal(
            provedorDiretorioBase: () async => dirTemp.path,
          ),
          fonteRemota: ClienteClimaAltimetriaFake(
            snapshotInicial: SnapshotClimaAltimetria(
              geradoEm: DateTime.utc(2026, 11, 26),
              bolhasChuva: const [],
              altimetriaPorPico: const {},
            ),
          ),
        );
        await servicoClima.inicializar();
        vm = ExplorarViewModel(
          repositorioDataset: repo,
          servicoSincronizacao: sync,
          servicoClima: servicoClima,
        );
      });

      addTearDown(() async {
        vm.dispose();
        servicoClima.dispose();
        await tester.runAsync(() async {
          await catalogo.fechar();
          if (await dirTemp.exists()) {
            await dirTemp.delete(recursive: true);
          }
        });
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                key: const Key('abrir_modal'),
                onPressed: () => exibirModalFiltrosOrdenacaoExplorar(
                  context: ctx,
                  viewModel: vm,
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('abrir_modal')));
      await tester.pumpAndSettle();

      await tester.tap(find.text(t.explorar.alfabeticoAZ));
      await tester.pump();
      expect(vm.ordem, equals(OrdemOrdenacaoPico.alfabetico));
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      final textoAz = tester.widget<Text>(find.text(t.explorar.alfabeticoAZ));
      expect(textoAz.style?.color, isNotNull);

      await tester.tap(find.widgetWithText(FilterChip, t.modalidades.boulder));
      await tester.pump();
      expect(vm.modalidadesAtivas, contains(ModalidadeExploracaoPico.boulder));

      final sliders = find.byType(RangeSlider);
      expect(sliders, findsNWidgets(2));
      final sliderVia = tester.widget<RangeSlider>(sliders.at(0));
      sliderVia.onChanged!(const RangeValues(2, 6));
      expect(vm.minGrauVia, equals(OpcoesGrau.grausVia[2].valor));
      expect(vm.maxGrauVia, equals(OpcoesGrau.grausVia[6].valor));
      sliderVia.onChanged!(RangeValues(0, sliderVia.max));
      expect(vm.minGrauVia, isNull);
      expect(vm.maxGrauVia, isNull);

      final sliderBld = tester.widget<RangeSlider>(sliders.at(1));
      sliderBld.onChanged!(const RangeValues(1, 5));
      expect(vm.minGrauBoulder, equals(OpcoesGrau.grausBoulder[1].valor));
      expect(vm.maxGrauBoulder, equals(OpcoesGrau.grausBoulder[5].valor));
      sliderBld.onChanged!(RangeValues(0, sliderBld.max));
      expect(vm.minGrauBoulder, isNull);
      expect(vm.maxGrauBoulder, isNull);
      await tester.pump();

      final finderRaio = find.byKey(const Key('filtro_raio_150km'));
      await tester.ensureVisible(finderRaio);
      final chipRaioDesmarcado = tester.widget<FilterChip>(finderRaio);
      expect(chipRaioDesmarcado.side?.color, equals(Colors.white12));
      expect(
        chipRaioDesmarcado.labelStyle?.color,
        equals(AppColors.dark.ashGrey),
      );
      await tester.tap(finderRaio);
      await tester.pump();
      expect(vm.raioMaximoKm, equals(150.0));
      final chipRaioMarcado = tester.widget<FilterChip>(finderRaio);
      expect(chipRaioMarcado.side?.color, equals(AppColors.dark.rustIron));
      expect(
        chipRaioMarcado.labelStyle?.color,
        equals(AppColors.dark.chalkWhite),
      );
      await tester.tap(finderRaio);
      await tester.pump();
      expect(vm.raioMaximoKm, isNull);

      await tester.tap(find.byKey(const Key('filtro_salvos_offline')));
      await tester.pump();
      expect(vm.apenasSalvosOffline, isTrue);

      await tester.tap(find.byKey(const Key('botao_limpar_todos_filtros')));
      await tester.pump();
      expect(vm.totalFiltrosAtivos, equals(0));

      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      final btnFechar = find.byKey(const Key('btn_fechar_filtros_explorar'));
      expect(btnFechar, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: btnFechar,
        ),
        findsNothing,
      );
      final tamFechar = tester.getSize(btnFechar);
      expect(tamFechar.width, greaterThanOrEqualTo(48.0));
      expect(tamFechar.height, greaterThanOrEqualTo(48.0));
      await tester.tap(btnFechar);
      await tester.pumpAndSettle();
      expect(find.byType(ModalFiltrosOrdenacaoExplorar), findsNothing);

      await tester.tap(find.byKey(const Key('abrir_modal')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('botao_aplicar_filtros_explorar')));
      await tester.pumpAndSettle();
      expect(find.byType(ModalFiltrosOrdenacaoExplorar), findsNothing);
    });
  });
}
