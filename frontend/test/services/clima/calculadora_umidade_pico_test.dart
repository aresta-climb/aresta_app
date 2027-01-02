// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/calculadora_umidade_pico.dart';

void main() {
  const contornoPadrao = <PontoContornoGeo>[
    PontoContornoGeo(longitude: -44.5, latitude: -20.5),
    PontoContornoGeo(longitude: -43.5, latitude: -20.5),
    PontoContornoGeo(longitude: -44.0, latitude: -19.5),
  ];

  group('CalculadoraUmidadePico', () {
    test(
      'aplica janela conservadora de 4 dias para qualquer chuva na região (>= 0.2 mm): 4d -> 3d -> 2d -> 1d -> Seco',
      () {
        final diaChuva = DateTime.utc(2026, 11, 25);

        final d0 = CalculadoraUmidadePico.avaliarEventoUnico(
          milimetros: 0.4,
          dataChuva: diaChuva,
          dataReferencia: DateTime.utc(2026, 11, 25),
          bolhaId: 'b1',
        );
        expect(d0.nivel, equals(NivelUmidadePico.possivelmenteUmido));
        expect(d0.diasParaSecar, equals(4));
        expect(d0.diasDesdeChuva, equals(0));
        expect(d0.bolhaIdAssociada, equals('b1'));

        final d1 = CalculadoraUmidadePico.avaliarEventoUnico(
          milimetros: 0.4,
          dataChuva: diaChuva,
          dataReferencia: DateTime.utc(2026, 11, 26),
        );
        expect(d1.nivel, equals(NivelUmidadePico.possivelmenteUmido));
        expect(d1.diasParaSecar, equals(3));
        expect(d1.diasDesdeChuva, equals(1));

        final d2 = CalculadoraUmidadePico.avaliarEventoUnico(
          milimetros: 0.4,
          dataChuva: diaChuva,
          dataReferencia: DateTime.utc(2026, 11, 27),
        );
        expect(d2.nivel, equals(NivelUmidadePico.possivelmenteUmido));
        expect(d2.diasParaSecar, equals(2));
        expect(d2.diasDesdeChuva, equals(2));

        final d3 = CalculadoraUmidadePico.avaliarEventoUnico(
          milimetros: 0.4,
          dataChuva: diaChuva,
          dataReferencia: DateTime.utc(2026, 11, 28),
        );
        expect(d3.nivel, equals(NivelUmidadePico.possivelmenteUmido));
        expect(d3.diasParaSecar, equals(1));
        expect(d3.diasDesdeChuva, equals(3));

        final d4 = CalculadoraUmidadePico.avaliarEventoUnico(
          milimetros: 0.4,
          dataChuva: diaChuva,
          dataReferencia: DateTime.utc(2026, 11, 29),
        );
        expect(d4.nivel, equals(NivelUmidadePico.seco));
        expect(d4.diasParaSecar, equals(0));
      },
    );

    test(
      'ignora traços abaixo do limiar regional (< 0.2 mm) e datas futuras',
      () {
        final diaChuva = DateTime.utc(2026, 11, 25);

        expect(
          CalculadoraUmidadePico.avaliarEventoUnico(
            milimetros: 0.1,
            dataChuva: diaChuva,
            dataReferencia: DateTime.utc(2026, 11, 25),
          ).nivel,
          equals(NivelUmidadePico.seco),
        );
        expect(
          CalculadoraUmidadePico.avaliarEventoUnico(
            milimetros: 25.0,
            dataChuva: DateTime.utc(2026, 11, 27),
            dataReferencia: DateTime.utc(2026, 11, 25),
          ).nivel,
          equals(NivelUmidadePico.seco),
        );
      },
    );

    test(
      'avaliarUmidadeObservada deriva selo somente de dados medidos e radar, retornando semMedicao na ausência total de observações',
      () {
        final ref = DateTime.utc(2026, 11, 25);

        // 1. Sem medição nenhuma -> semMedicao (nunca seco presumido)
        expect(
          CalculadoraUmidadePico.avaliarUmidadeObservada(
            registros: [
              RegistroHistoricoChuvaPico(
                picoId: 'p',
                data: DateTime.utc(2026, 11, 24),
                status: StatusMedicaoChuva.semMedicao,
              ),
            ],
            chuva24h: const Chuva24hPico(
              status: StatusMedicaoChuva.semPluviometro,
            ),
            sobRadar: false,
            dataReferencia: ref,
          ).nivel,
          equals(NivelUmidadePico.semMedicao),
        );

        // 2. Registro medido exatamente na fronteira fora da janela (4 dias atrás) não conta como medição vigente
        expect(
          CalculadoraUmidadePico.avaliarUmidadeObservada(
            registros: [
              RegistroHistoricoChuvaPico(
                picoId: 'p',
                data: DateTime.utc(2026, 11, 21),
                status: StatusMedicaoChuva.medido,
                milimetros: 0.0,
              ),
            ],
            sobRadar: false,
            dataReferencia: ref,
          ).nivel,
          equals(NivelUmidadePico.semMedicao),
        );

        // 2b. Com medição real de 0.0 mm dentro da janela (3 dias atrás) e sem radar -> seco
        expect(
          CalculadoraUmidadePico.avaliarUmidadeObservada(
            registros: [
              RegistroHistoricoChuvaPico(
                picoId: 'p',
                data: DateTime.utc(2026, 11, 22),
                status: StatusMedicaoChuva.medido,
                milimetros: 0.0,
              ),
            ],
            sobRadar: false,
            dataReferencia: ref,
          ).nivel,
          equals(NivelUmidadePico.seco),
        );

        // 3. Sob célula de chuva do radar -> janela completa de 4 dias (com e sem acumulado 24h)
        final sobRadar = CalculadoraUmidadePico.avaliarUmidadeObservada(
          registros: const [],
          sobRadar: true,
          dataReferencia: ref,
        );
        expect(sobRadar.nivel, equals(NivelUmidadePico.possivelmenteUmido));
        expect(sobRadar.diasParaSecar, equals(4));
        expect(sobRadar.milimetrosEvento, equals(0.0));

        final sobRadarCom24h = CalculadoraUmidadePico.avaliarUmidadeObservada(
          registros: const [],
          chuva24h: const Chuva24hPico(
            status: StatusMedicaoChuva.medido,
            milimetros: 5.5,
          ),
          sobRadar: true,
          dataReferencia: ref,
        );
        expect(sobRadarCom24h.milimetrosEvento, closeTo(5.5, 1e-6));

        // 4. Chuva forte há 2 dias (restariam 2d) seguida de acumulado 24h leve medido hoje -> reinicia para 4 dias
        final reiniciado = CalculadoraUmidadePico.avaliarUmidadeObservada(
          registros: [
            RegistroHistoricoChuvaPico(
              picoId: 'p',
              data: DateTime.utc(2026, 11, 23),
              status: StatusMedicaoChuva.medido,
              milimetros: 32.0,
            ),
            RegistroHistoricoChuvaPico(
              picoId: 'p',
              data: DateTime.utc(2026, 11, 25),
              status: StatusMedicaoChuva.medido,
              milimetros: 0.6,
            ),
          ],
          chuva24h: const Chuva24hPico(
            status: StatusMedicaoChuva.medido,
            milimetros: 1.4,
          ),
          sobRadar: false,
          dataReferencia: ref,
        );
        expect(reiniciado.nivel, equals(NivelUmidadePico.possivelmenteUmido));
        expect(reiniciado.diasParaSecar, equals(4));
        expect(reiniciado.milimetrosEvento, closeTo(1.4, 1e-6));
        expect(reiniciado.dataChuvaFormatadaCurta, equals('25/11'));
      },
    );

    test(
      'filtra bolhas de chuva e incêndios vigentes dentro da validade temporal de radar e satélite',
      () {
        final geradoEm = DateTime.utc(2026, 11, 25, 18, 0);
        const listaBolhas = <BolhaChuvaRegional>[
          BolhaChuvaRegional(
            id: 'extrema',
            latitude: -20.4,
            longitude: -44.2,
            intensidadeMmHora: 8.6,
            deslocamentoRumoGraus: 40.0,
            deslocamentoKmh: 34.0,
            deslocamentoMedido: true,
            contornoExterno: contornoPadrao,
          ),
          BolhaChuvaRegional(
            id: 'forte',
            latitude: -20.0,
            longitude: -44.0,
            intensidadeMmHora: 5.2,
            deslocamentoRumoGraus: 45.0,
            deslocamentoKmh: 28.0,
            deslocamentoMedido: true,
            contornoExterno: contornoPadrao,
          ),
          BolhaChuvaRegional(
            id: 'moderada',
            latitude: -21.0,
            longitude: -43.0,
            intensidadeMmHora: 2.4,
            contornoExterno: contornoPadrao,
          ),
          BolhaChuvaRegional(
            id: 'leve_valida',
            latitude: -19.2,
            longitude: -43.6,
            intensidadeMmHora: 0.72,
            contornoExterno: contornoPadrao,
          ),
          BolhaChuvaRegional(
            id: 'garoa_descartada',
            latitude: -19.5,
            longitude: -43.8,
            intensidadeMmHora: 0.42,
            contornoExterno: contornoPadrao,
          ),
          BolhaChuvaRegional(
            id: 'sem_chuva_agora',
            latitude: -18.5,
            longitude: -42.0,
            intensidadeMmHora: 0.05,
            contornoExterno: contornoPadrao,
          ),
        ];

        final bolhasAtivas = CalculadoraUmidadePico.filtrarBolhasAtivas(
          bolhas: listaBolhas,
          geradoEm: geradoEm,
          dataReferencia: DateTime.utc(2026, 11, 25, 19, 30),
        );

        expect(
          bolhasAtivas.map((b) => b.bolha.id),
          ['extrema', 'forte', 'moderada', 'leve_valida'],
        );
        expect(
          bolhasAtivas[0].nivelIntensidade,
          equals(NivelIntensidadeChuva.extrema),
        );
        expect(
          bolhasAtivas[1].nivelIntensidade,
          equals(NivelIntensidadeChuva.forte),
        );
        expect(
          bolhasAtivas[2].nivelIntensidade,
          equals(NivelIntensidadeChuva.moderada),
        );
        expect(
          bolhasAtivas[3].nivelIntensidade,
          equals(NivelIntensidadeChuva.fraca),
        );

        final expiradasApos2h = CalculadoraUmidadePico.filtrarBolhasAtivas(
          bolhas: listaBolhas,
          geradoEm: geradoEm,
          dataReferencia: DateTime.utc(2026, 11, 25, 20, 15),
        );
        expect(expiradasApos2h, isEmpty);

        const incendio = BolhaIncendioRegional(
          id: 'fogo_1',
          latitude: -19.3,
          longitude: -43.6,
          potenciaFrpMw: 28.0,
          totalFocos: 5,
          contornoExterno: contornoPadrao,
        );
        expect(
          CalculadoraUmidadePico.filtrarIncendiosAtivos(
            incendios: const [incendio],
            geradoEm: geradoEm,
            dataReferencia: DateTime.utc(2026, 11, 26, 12, 0),
          ),
          hasLength(1),
        );
        expect(
          CalculadoraUmidadePico.filtrarIncendiosAtivos(
            incendios: const [incendio],
            geradoEm: geradoEm,
            dataReferencia: DateTime.utc(2026, 11, 26, 20, 0),
          ),
          isEmpty,
        );
      },
    );
  });
}
