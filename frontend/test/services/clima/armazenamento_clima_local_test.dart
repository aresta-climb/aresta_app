// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/armazenamento_clima_local.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _PathProviderDocumentosFake extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  final String caminho;
  _PathProviderDocumentosFake(this.caminho);

  @override
  Future<String?> getApplicationDocumentsPath() async => caminho;
}

void main() {
  late Directory dirTemp;
  late PathProviderPlatform plataformaOriginal;

  SnapshotClimaAltimetria criarSnapshot(DateTime instante, int altitude) {
    return SnapshotClimaAltimetria(
      geradoEm: instante,
      bolhasChuva: const [],
      altimetriaPorPico: {
        'pico_teste': CotaAltimetricaPico(
          altitudeBaseMetros: 800,
          altitudePicoMetros: altitude,
        ),
      },
    );
  }

  setUp(() async {
    plataformaOriginal = PathProviderPlatform.instance;
    dirTemp = await Directory.systemTemp.createTemp('arm_clima_local_test_');
    AppLogger.resetForTesting();
  });

  tearDown(() async {
    AppLogger.resetForTesting();
    PathProviderPlatform.instance = plataformaOriginal;
    if (dirTemp.existsSync()) {
      dirTemp.deleteSync(recursive: true);
    }
  });

  group('ArmazenamentoClimaLocal', () {
    test(
      'deve usar diretorio padrao de documentos, criar subpasta ausente e manter estritamente atual + copia_seguranca',
      () async {
        final subDir = '${dirTemp.path}/aninhado';
        PathProviderPlatform.instance = _PathProviderDocumentosFake(subDir);
        final armazenamento = ArmazenamentoClimaLocal();

        expect(await armazenamento.lerSnapshot(), isNull);

        await armazenamento.salvarSnapshot(
          criarSnapshot(DateTime.utc(2026, 11, 23), 1100),
        );
        await armazenamento.salvarSnapshot(
          criarSnapshot(DateTime.utc(2026, 11, 24), 1200),
        );
        await armazenamento.salvarSnapshot(
          criarSnapshot(DateTime.utc(2026, 11, 25), 1300),
        );

        final lidoAtual = await armazenamento.lerSnapshot();
        final lidoSeguranca = await armazenamento.lerCopiaSeguranca();

        expect(
          lidoAtual!.altimetriaPorPico['pico_teste']!.altitudePicoMetros,
          equals(1300),
        );
        expect(
          lidoSeguranca!.altimetriaPorPico['pico_teste']!.altitudePicoMetros,
          equals(1200),
        );
        expect(Directory(subDir).listSync().whereType<File>().length, equals(2));
      },
    );

    test(
      'deve restaurar da copia_seguranca se atual for truncado ou nao-objeto e retornar nulo se ambos invalidos',
      () async {
        final armazenamento = ArmazenamentoClimaLocal(
          provedorDiretorioBase: () async => dirTemp.path,
        );

        await armazenamento.salvarSnapshot(
          criarSnapshot(DateTime.utc(2026, 11, 24), 1430),
        );
        await armazenamento.salvarSnapshot(
          criarSnapshot(DateTime.utc(2026, 11, 25), 1435),
        );

        File('${dirTemp.path}/clima_altimetria_atual.json')
            .writeAsStringSync('[]');

        final recuperado = await armazenamento.lerSnapshot();
        expect(
          recuperado!.altimetriaPorPico['pico_teste']!.altitudePicoMetros,
          equals(1430),
        );

        File('${dirTemp.path}/clima_altimetria_atual.json')
            .writeAsStringSync('{invalido');
        File('${dirTemp.path}/clima_altimetria_seguranca.json')
            .writeAsStringSync('{invalido');
        expect(await armazenamento.lerSnapshot(), isNull);
      },
    );

    test(
      'salva e lê histórico de chuva observada atomicamente e reporta arquivo corrompido ao AppLogger sem inventar dados',
      () async {
        final subDir = '${dirTemp.path}/historico_novo';
        final armazenamento = ArmazenamentoClimaLocal(
          provedorDiretorioBase: () async => subDir,
        );
        expect(await armazenamento.lerHistoricoChuva(), isNull);

        final original = HistoricoChuvaSincronizado(
          registros: [
            RegistroHistoricoChuvaPico(
              picoId: 'serra_cipo',
              data: DateTime.utc(2026, 12, 14),
              status: StatusMedicaoChuva.medido,
              milimetros: 9.8,
              estacaoNome: 'Santana do Riacho',
              distanciaKm: 7.1,
            ),
          ],
          atualizadoEm: DateTime.utc(2026, 12, 15, 12),
        );

        await armazenamento.salvarHistoricoChuva(original);
        final lido = await armazenamento.lerHistoricoChuva();
        expect(lido, isNotNull);
        expect(lido!.registros.single.milimetros, closeTo(9.8, 1e-6));
        expect(lido.atualizadoEm, equals(DateTime.utc(2026, 12, 15, 12)));

        Object? erroCapturado;
        AppLogger.instance.aoRegistrarErroOuCrash = (erro, st, msg, {required fatal}) {
          erroCapturado = erro;
        };

        File('$subDir/${ArmazenamentoClimaLocal.nomeArquivoHistoricoChuva}')
            .writeAsStringSync('{json_truncado');
        expect(await armazenamento.lerHistoricoChuva(), isNull);
        expect(erroCapturado, isNotNull);
      },
    );
  });
}
