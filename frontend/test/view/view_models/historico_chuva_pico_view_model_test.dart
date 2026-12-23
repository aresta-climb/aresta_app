// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/clima/projetor_historico_chuva_pico.dart';
import 'package:frontend/view/view_models/historico_chuva_pico_view_model.dart';

void main() {
  setUp(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  group('HistoricoChuvaPicoViewModel', () {
    final hoje = DateTime(2026, 12, 16, 10, 0);

    test(
      'formata 14 barras proporcionais, totais, maior dia, 24 h, estação, legenda hachurada e data de atualização',
      () {
        final resumo = ProjetorHistoricoChuvaPico.projetar(
          registros: [
            RegistroHistoricoChuvaPico(
              picoId: 'cipo',
              data: DateTime.utc(2026, 12, 12),
              status: StatusMedicaoChuva.medido,
              milimetros: 0.0,
              estacaoNome: 'Santana do Riacho',
              distanciaKm: 7.3,
            ),
            RegistroHistoricoChuvaPico(
              picoId: 'cipo',
              data: DateTime.utc(2026, 12, 14),
              status: StatusMedicaoChuva.medido,
              milimetros: 20.0,
              estacaoNome: 'Santana do Riacho',
              distanciaKm: 7.3,
            ),
            RegistroHistoricoChuvaPico(
              picoId: 'cipo',
              data: DateTime.utc(2026, 12, 15),
              status: StatusMedicaoChuva.medido,
              milimetros: 5.0,
              estacaoNome: 'Santana do Riacho',
              distanciaKm: 7.3,
            ),
          ],
          chuva24h: const Chuva24hPico(
            status: StatusMedicaoChuva.medido,
            milimetros: 3.2,
          ),
          hoje: hoje,
          atualizadoEm: DateTime.utc(2026, 12, 16, 9, 0),
        );

        final vm = HistoricoChuvaPicoViewModel.deResumo(resumo);

        expect(vm.estado, equals(EstadoGraficoHistoricoChuva.comBarras));
        expect(vm.titulo, contains('14 dias'));
        expect(vm.barras.length, equals(14));
        expect(vm.rotuloInicioJanela, equals('02/12'));
        expect(vm.rotuloFimJanela, equals('15/12'));
        // Dia 02/12 sem medição -> hachurado (medido=false, altura=1.0)
        expect(vm.barras.first.medido, isFalse);
        expect(vm.barras.first.fracaoAltura, equals(1.0));
        expect(vm.barras.first.rotuloAcessibilidade, contains('Sem medição'));
        // Dia 12/12 (índice 10) com 0.0 mm medido -> altura 0.0
        expect(vm.barras[10].medido, isTrue);
        expect(vm.barras[10].fracaoAltura, equals(0.0));
        expect(vm.barras[10].rotuloAcessibilidade, equals('12/12: 0.0 mm'));
        // Dia 14/12 (índice 12) com 20.0 mm -> topo da escala (1.0)
        expect(vm.barras[12].fracaoAltura, equals(1.0));
        // Dia 15/12 (índice 13) com 5.0 mm -> proporcional (5/20 = 0.25)
        expect(vm.barras[13].fracaoAltura, closeTo(0.25, 1e-6));

        expect(vm.textoTotalPeriodo, equals('25.0 mm em 3 de 14 dias medidos'));
        expect(vm.textoMaiorDia, equals('Maior dia: 20.0 mm (14/12)'));
        expect(vm.textoChuva24h, equals('Últimas 24 h: 3.2 mm'));
        expect(
          vm.textoFonteEstacao,
          equals('Pluviômetro CEMADEN • Santana do Riacho • 7.3 km'),
        );
        expect(vm.textoEmFormacao, equals('Histórico em formação desde 12/12'));
        expect(vm.textoLegendaSemMedicao, equals('Dias hachurados: sem medição'));
        expect(vm.textoAtualizadoEm, equals('Atualizado em 16/12'));
        expect(vm.textoAvisoPrincipal, isNull);
        expect(
          HistoricoChuvaPicoViewModel.formatarResumoCompacto(resumo),
          equals('25.0 mm medidos em 14 dias'),
        );
      },
    );

    test(
      'omite legenda hachurada e aviso em formação quando todos os 14 dias foram medidos',
      () {
        final registros = List<RegistroHistoricoChuvaPico>.generate(
          14,
          (i) => RegistroHistoricoChuvaPico(
            picoId: 'completo',
            data: DateTime.utc(2026, 12, 2 + i),
            status: StatusMedicaoChuva.medido,
            milimetros: 0.5,
          ),
        );
        final resumo = ProjetorHistoricoChuvaPico.projetar(
          registros: registros,
          hoje: hoje,
        );
        final vm = HistoricoChuvaPicoViewModel.deResumo(resumo);

        expect(vm.textoLegendaSemMedicao, isNull);
        expect(vm.textoEmFormacao, isNull);
        // Com teto mínimo de 10 mm, 0.5 mm usa piso mínimo visível de 0.10
        expect(vm.barras.first.fracaoAltura, closeTo(0.10, 1e-6));
      },
    );

    test(
      'exibe aviso de sem pluviômetro e oculta resumo compacto quando não há estação próxima',
      () {
        final resumo = ProjetorHistoricoChuvaPico.projetar(
          registros: [
            RegistroHistoricoChuvaPico(
              picoId: 'remoto',
              data: DateTime.utc(2026, 12, 15),
              status: StatusMedicaoChuva.semPluviometro,
            ),
          ],
          hoje: hoje,
        );
        final vm = HistoricoChuvaPicoViewModel.deResumo(resumo);

        expect(vm.estado, equals(EstadoGraficoHistoricoChuva.semPluviometro));
        expect(vm.barras, isEmpty);
        expect(vm.textoAvisoPrincipal, contains('Sem pluviômetro próximo'));
        expect(vm.textoTotalPeriodo, isNull);
        expect(HistoricoChuvaPicoViewModel.formatarResumoCompacto(resumo), isNull);
      },
    );

    test(
      'exibe estado ainda indisponível quando não há registros e oculta resumo compacto se nenhum dia foi medido',
      () {
        final vazio = ProjetorHistoricoChuvaPico.projetar(
          registros: const [],
          hoje: hoje,
        );
        final vm = HistoricoChuvaPicoViewModel.deResumo(vazio);

        expect(vm.estado, equals(EstadoGraficoHistoricoChuva.aindaIndisponivel));
        expect(vm.barras, isEmpty);
        expect(vm.textoAvisoPrincipal, contains('ainda não está disponível'));
        expect(HistoricoChuvaPicoViewModel.formatarResumoCompacto(vazio), isNull);

        final apenasSemMedicao = ProjetorHistoricoChuvaPico.projetar(
          registros: [
            RegistroHistoricoChuvaPico(
              picoId: 'falha_pcds',
              data: DateTime.utc(2026, 12, 15),
              status: StatusMedicaoChuva.semMedicao,
            ),
          ],
          hoje: hoje,
        );
        expect(
          HistoricoChuvaPicoViewModel.formatarResumoCompacto(apenasSemMedicao),
          isNull,
        );
      },
    );
  });
}
