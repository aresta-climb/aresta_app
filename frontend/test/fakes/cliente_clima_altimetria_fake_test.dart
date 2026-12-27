// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';

import 'cliente_clima_altimetria_fake.dart';

void main() {
  group('ClienteClimaAltimetriaFake', () {
    test(
      'retorna ResultadoSnapshotRemoto com ETag, valida HTTP 304 condicional e filtra histórico contabilizando chamadas',
      () async {
        var ultimoTotalCallback = 0;
        final fakePadrao = ClienteClimaAltimetriaFake(
          aoBuscarSnapshot: (total) => ultimoTotalCallback = total,
        );
        final vazio = await fakePadrao.buscarSnapshotRemoto();
        expect(vazio.naoModificado, isFalse);
        expect(vazio.snapshot!.bolhasChuva, isEmpty);
        expect(fakePadrao.totalChamadas, equals(1));
        expect(ultimoTotalCallback, equals(1));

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
          etagIndiceDinamico: '"etag-v1"',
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
        expect(apenasClima.naoModificado, isFalse);
        expect(apenasClima.etag, equals('"etag-v1"'));
        expect(apenasClima.snapshot!.altimetriaPorPico, isEmpty);
        expect(
          apenasClima.snapshot!.chuva24hPorPico['urca']?.milimetros,
          equals(1.5),
        );
        expect(apenasClima.snapshot!.picosSobRadar, contains('urca'));

        // Mesmo ETag -> HTTP 304 sem altimetria
        final naoModificado = await fake.buscarSnapshotRemoto(
          etagAnterior: '"etag-v1"',
        );
        expect(naoModificado.naoModificado, isTrue);
        expect(naoModificado.snapshot, isNull);
        expect(naoModificado.etag, equals('"etag-v1"'));
        expect(naoModificado.altimetriaAtualizada, isEmpty);
        expect(fake.ultimoEtagRecebido, equals('"etag-v1"'));
        expect(fake.totalRespostasNaoModificadas, equals(1));

        // Mesmo ETag + incluirAltimetria -> HTTP 304 devolvendo apenas altimetria
        final naoModificadoComAlt = await fake.buscarSnapshotRemoto(
          incluirAltimetria: true,
          etagAnterior: '"etag-v1"',
        );
        expect(naoModificadoComAlt.naoModificado, isTrue);
        expect(
          naoModificadoComAlt.altimetriaAtualizada['urca']!.altitudePicoMetros,
          equals(396),
        );
        expect(fake.totalChamadasComAltimetria, equals(1));

        // Substituir snapshotAtual sem ETag nunca gera falso 304
        fake.snapshotAtual = SnapshotClimaAltimetria(
          geradoEm: DateTime.utc(2026, 11, 25, 13),
          bolhasChuva: const [],
          altimetriaPorPico: esperado.altimetriaPorPico,
        );
        final recebido = await fake.buscarSnapshotRemoto(
          incluirAltimetria: true,
          etagAnterior: '"etag-v1"',
        );
        expect(recebido.naoModificado, isFalse);
        expect(
          recebido.snapshot!.altimetriaPorPico['urca']!.altitudePicoMetros,
          equals(396),
        );

        final altimetriaDireta = await fake.buscarAltimetriaRemota();
        expect(altimetriaDireta['urca']!.altitudePicoMetros, equals(396));
        expect(fake.totalChamadasComAltimetria, equals(3));

        final historico = await fake.buscarHistoricoChuva(
          dataMinima: DateTime.utc(2026, 11, 20),
        );
        expect(fake.totalChamadasHistorico, equals(1));
        expect(historico.single.milimetros, equals(12.0));
      },
    );

    test(
      'deve lançar erro configurado e suportar simulação de 304 anômalo de forma determinística',
      () async {
        final fake = ClienteClimaAltimetriaFake(
          erroSimulado: StateError('R2/Supabase indisponivel'),
        );

        await expectLater(fake.buscarSnapshotRemoto(), throwsStateError);
        await expectLater(fake.buscarAltimetriaRemota(), throwsStateError);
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

        final fake304Anomalo = ClienteClimaAltimetriaFake(
          forcarNaoModificado: true,
        );
        final anomalo = await fake304Anomalo.buscarSnapshotRemoto();
        expect(anomalo.naoModificado, isTrue);
      },
    );
  });

  group('ArmazenamentoClimaMemoriaFake', () {
    test(
      'persiste snapshot e histórico em memória mantendo rotação da cópia de segurança e contagem de salvamentos sem I/O de disco',
      () async {
        final arm = ArmazenamentoClimaMemoriaFake();
        expect(await arm.lerSnapshot(), isNull);
        expect(await arm.lerCopiaSeguranca(), isNull);
        expect(await arm.lerHistoricoChuva(), isNull);
        expect(arm.totalSalvamentosSnapshot, equals(0));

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
        expect(arm.totalSalvamentosSnapshot, equals(1));
        expect((await arm.lerSnapshot())!.geradoEm, equals(s1.geradoEm));
        expect((await arm.lerCopiaSeguranca())!.geradoEm, equals(s1.geradoEm));

        await arm.salvarSnapshot(s2);
        expect(arm.totalSalvamentosSnapshot, equals(2));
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
        expect(arm.totalSalvamentosHistorico, equals(1));
        expect(arm.totalLeiturasSnapshot, equals(3));
        expect((await arm.lerHistoricoChuva())!.registros.single.milimetros, 8.4);

        arm.erroAoLer = StateError('falha leitura');
        await expectLater(arm.lerSnapshot(), throwsStateError);
        arm.erroAoSalvar = StateError('falha escrita');
        await expectLater(arm.salvarSnapshot(s1), throwsStateError);
      },
    );
  });
}
