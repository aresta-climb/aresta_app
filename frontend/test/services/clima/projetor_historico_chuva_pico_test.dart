// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/projetor_historico_chuva_pico.dart';

void main() {
  group('ProjetorHistoricoChuvaPico', () {
    final hoje = DateTime(2026, 12, 16, 14, 30);

    test(
      'projeta janela fixa de 14 dias [hoje-14, hoje-1] preservando dias sem registro como semMedicao (nunca 0 mm)',
      () {
        final atualizado = DateTime.utc(2026, 12, 16, 12, 0);
        final resumo = ProjetorHistoricoChuvaPico.projetar(
          registros: [
            // Fora da janela (anterior a hoje-14 = 02/12 e no próprio hoje = 16/12)
            RegistroHistoricoChuvaPico(
              picoId: 'serra_cipo',
              data: DateTime.utc(2026, 12, 1),
              status: StatusMedicaoChuva.medido,
              milimetros: 50.0,
            ),
            RegistroHistoricoChuvaPico(
              picoId: 'serra_cipo',
              data: DateTime.utc(2026, 12, 16),
              status: StatusMedicaoChuva.medido,
              milimetros: 99.0,
            ),
            // Dentro da janela
            RegistroHistoricoChuvaPico(
              picoId: 'serra_cipo',
              data: DateTime.utc(2026, 12, 2),
              status: StatusMedicaoChuva.medido,
              milimetros: 0.0,
              estacaoNome: 'Jaboticatubas Centro',
              distanciaKm: 11.4,
            ),
            RegistroHistoricoChuvaPico(
              picoId: 'serra_cipo',
              data: DateTime.utc(2026, 12, 10),
              status: StatusMedicaoChuva.medido,
              milimetros: 18.6,
              estacaoNome: 'Santana do Riacho',
              distanciaKm: 8.2,
            ),
            RegistroHistoricoChuvaPico(
              picoId: 'serra_cipo',
              data: DateTime.utc(2026, 12, 15),
              status: StatusMedicaoChuva.medido,
              milimetros: 4.4,
              estacaoNome: 'Santana do Riacho',
              distanciaKm: 8.2,
            ),
          ],
          chuva24h: const Chuva24hPico(
            status: StatusMedicaoChuva.medido,
            milimetros: 2.5,
          ),
          hoje: hoje,
          atualizadoEm: atualizado,
        );

        expect(resumo.barras.length, equals(14));
        expect(resumo.barras.first.data, equals(DateTime.utc(2026, 12, 2)));
        expect(resumo.barras.last.data, equals(DateTime.utc(2026, 12, 15)));
        expect(resumo.barras.first.medido, isTrue);
        expect(resumo.barras.first.milimetros, equals(0.0));
        // Dia 03/12 não tinha linha: deve ficar semMedicao com milimetros nulo
        expect(resumo.barras[1].medido, isFalse);
        expect(resumo.barras[1].status, equals(StatusMedicaoChuva.semMedicao));
        expect(resumo.barras[1].milimetros, isNull);

        expect(resumo.diasMedidos, equals(3));
        expect(resumo.totalMm, closeTo(23.0, 1e-6));
        expect(resumo.maiorDia?.data, equals(DateTime.utc(2026, 12, 10)));
        expect(resumo.maiorDia?.milimetros, equals(18.6));
        expect(resumo.estacaoNome, equals('Santana do Riacho'));
        expect(resumo.distanciaKm, equals(8.2));
        expect(resumo.semPluviometro, isFalse);
        expect(resumo.emFormacaoDesde, isNull);
        expect(resumo.possuiRegistros, isTrue);
        expect(resumo.chuva24h?.milimetros, equals(2.5));
        expect(resumo.atualizadoEm, equals(atualizado));
      },
    );

    test(
      'sinaliza histórico em formação quando o primeiro registro é posterior ao início da janela e omite maiorDia quando só há 0 mm',
      () {
        final resumo = ProjetorHistoricoChuvaPico.projetar(
          registros: [
            RegistroHistoricoChuvaPico(
              picoId: 'igarape',
              data: DateTime.utc(2026, 12, 14),
              status: StatusMedicaoChuva.medido,
              milimetros: 0.0,
            ),
          ],
          chuva24h: const Chuva24hPico(
            status: StatusMedicaoChuva.medido,
            milimetros: 0.0,
            estacaoNome: 'Igarapé Sede',
            distanciaKm: 4.5,
          ),
          hoje: hoje,
        );

        expect(resumo.possuiRegistros, isTrue);
        expect(resumo.emFormacaoDesde, equals(DateTime.utc(2026, 12, 14)));
        expect(resumo.maiorDia, isNull);
        expect(resumo.estacaoNome, equals('Igarapé Sede'));
        expect(resumo.distanciaKm, equals(4.5));
      },
    );

    test(
      'sinaliza semPluviometro tanto pelo registro diário mais recente quanto por chuva24h quando ainda não há fechamento diário',
      () {
        final porRegistro = ProjetorHistoricoChuvaPico.projetar(
          registros: [
            RegistroHistoricoChuvaPico(
              picoId: 'pico_isolado',
              data: DateTime.utc(2026, 12, 15),
              status: StatusMedicaoChuva.semPluviometro,
            ),
          ],
          hoje: hoje,
        );
        expect(porRegistro.semPluviometro, isTrue);
        expect(porRegistro.emFormacaoDesde, isNull);

        final porChuva24h = ProjetorHistoricoChuvaPico.projetar(
          registros: const [],
          chuva24h: const Chuva24hPico(
            status: StatusMedicaoChuva.semPluviometro,
          ),
          hoje: hoje,
        );
        expect(porChuva24h.semPluviometro, isTrue);
        expect(porChuva24h.possuiRegistros, isFalse);
      },
    );
  });
}
