// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';

import 'cliente_clima_altimetria_fake.dart';

void main() {
  group('ClienteClimaAltimetriaFake', () {
    test(
      'deve inicializar com snapshot vazio padrão ou retornar snapshot e histórico filtrados contabilizando chamadas',
      () async {
        final fakePadrao = ClienteClimaAltimetriaFake();
        final vazio = await fakePadrao.buscarSnapshotRemoto();
        expect(vazio.bolhasChuva, isEmpty);
        expect(fakePadrao.totalChamadas, equals(1));

        final esperado = SnapshotClimaAltimetria(
          geradoEm: DateTime.utc(2026, 11, 25, 12),
          bolhasChuva: const [],
          chuva24hPorPico: const {
            'urca': Chuva24hPico(
              status: StatusMedicaoChuva.medido,
              milimetros: 1.5,
            ),
          },
          picosSobRadar: const {'urca'},
          altimetriaPorPico: const {
            'urca': CotaAltimetricaPico(
              altitudeBaseMetros: 12,
              altitudePicoMetros: 396,
            ),
          },
        );
        final fake = ClienteClimaAltimetriaFake(
          snapshotInicial: esperado,
          historicoInicial: [
            RegistroHistoricoChuvaPico(
              picoId: 'urca',
              data: DateTime.utc(2026, 11, 10),
              status: StatusMedicaoChuva.medido,
              milimetros: 5.0,
            ),
            RegistroHistoricoChuvaPico(
              picoId: 'urca',
              data: DateTime.utc(2026, 11, 24),
              status: StatusMedicaoChuva.medido,
              milimetros: 12.0,
            ),
          ],
        );

        final apenasClima = await fake.buscarSnapshotRemoto();
        expect(fake.totalChamadas, equals(1));
        expect(fake.totalChamadasComAltimetria, equals(0));
        expect(apenasClima.altimetriaPorPico, isEmpty);
        expect(apenasClima.chuva24hPorPico['urca']?.milimetros, equals(1.5));
        expect(apenasClima.picosSobRadar, contains('urca'));

        final recebido = await fake.buscarSnapshotRemoto(
          incluirAltimetria: true,
        );
        expect(fake.totalChamadas, equals(2));
        expect(fake.totalChamadasComAltimetria, equals(1));
        expect(
          recebido.altimetriaPorPico['urca']!.altitudePicoMetros,
          equals(396),
        );

        final historico = await fake.buscarHistoricoChuva(
          dataMinima: DateTime.utc(2026, 11, 20),
        );
        expect(fake.totalChamadasHistorico, equals(1));
        expect(historico.single.milimetros, equals(12.0));
      },
    );

    test(
      'deve lançar erro configurado para simular indisponibilidade externa de forma determinística',
      () async {
        final fake = ClienteClimaAltimetriaFake(
          erroSimulado: StateError('Supabase/NASA indisponivel'),
        );

        await expectLater(fake.buscarSnapshotRemoto(), throwsStateError);
        await expectLater(
          fake.buscarHistoricoChuva(dataMinima: DateTime.utc(2026, 11, 20)),
          throwsStateError,
        );
        expect(fake.totalChamadas, equals(1));
        expect(fake.totalChamadasHistorico, equals(1));

        final fakeErroApenasHistorico = ClienteClimaAltimetriaFake(
          erroHistoricoSimulado: StateError('Historico indisponivel'),
        );
        expect(await fakeErroApenasHistorico.buscarSnapshotRemoto(), isNotNull);
        await expectLater(
          fakeErroApenasHistorico.buscarHistoricoChuva(
            dataMinima: DateTime.utc(2026, 11, 20),
          ),
          throwsStateError,
        );
      },
    );
  });

  group('ArmazenamentoClimaMemoriaFake', () {
    test(
      'persiste snapshot e histórico em memória mantendo rotação da cópia de segurança sem I/O de disco',
      () async {
        final arm = ArmazenamentoClimaMemoriaFake();
        expect(await arm.lerSnapshot(), isNull);
        expect(await arm.lerCopiaSeguranca(), isNull);
        expect(await arm.lerHistoricoChuva(), isNull);

        final s1 = SnapshotClimaAltimetria(
          geradoEm: DateTime.utc(2026, 11, 25, 10),
          bolhasChuva: const [],
          altimetriaPorPico: const {},
        );
        final s2 = SnapshotClimaAltimetria(
          geradoEm: DateTime.utc(2026, 11, 25, 14),
          bolhasChuva: const [],
          altimetriaPorPico: const {},
        );

        await arm.salvarSnapshot(s1);
        expect((await arm.lerSnapshot())!.geradoEm, equals(s1.geradoEm));
        expect((await arm.lerCopiaSeguranca())!.geradoEm, equals(s1.geradoEm));

        await arm.salvarSnapshot(s2);
        expect((await arm.lerSnapshot())!.geradoEm, equals(s2.geradoEm));
        expect((await arm.lerCopiaSeguranca())!.geradoEm, equals(s1.geradoEm));

        final hist = HistoricoChuvaSincronizado(
          registros: [
            RegistroHistoricoChuvaPico(
              picoId: 'cipo',
              data: DateTime.utc(2026, 11, 24),
              status: StatusMedicaoChuva.medido,
              milimetros: 8.4,
            ),
          ],
          atualizadoEm: DateTime.utc(2026, 11, 25, 12),
        );
        await arm.salvarHistoricoChuva(hist);
        expect((await arm.lerHistoricoChuva())!.registros.single.milimetros, 8.4);
      },
    );
  });
}
