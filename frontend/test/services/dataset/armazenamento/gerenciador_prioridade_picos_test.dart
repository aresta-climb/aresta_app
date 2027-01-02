// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/dataset/armazenamento/gerenciador_prioridade_picos.dart';
import 'package:frontend/services/dataset/modelos/resumo_pico.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import '../../../fakes/app_logger_fake.dart';
import '../../../fakes/sistema_arquivos_io_overrides_fake.dart';

void main() {
  late Directory tempDir;
  late GerenciadorPrioridadePicos gerenciador;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('prioridade_test_');
    gerenciador = GerenciadorPrioridadePicos();
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('GerenciadorPrioridadePicos', () {
    test('retorna lista vazia quando o arquivo não existe', () async {
      final lista = await gerenciador.obterListaPrioridade(tempDir.path);
      expect(lista, isEmpty);
    });

    test('atualiza e persiste a prioridade no arquivo YAML', () async {
      await gerenciador.atualizarPrioridade(tempDir.path, 'pico_1');
      await gerenciador.atualizarPrioridade(tempDir.path, 'pico_2');

      final lista = await gerenciador.obterListaPrioridade(tempDir.path);
      expect(lista, equals(['pico_2', 'pico_1']));
    });

    test('reordena item existente para o topo', () async {
      await gerenciador.atualizarPrioridade(tempDir.path, 'pico_1');
      await gerenciador.atualizarPrioridade(tempDir.path, 'pico_2');
      await gerenciador.atualizarPrioridade(tempDir.path, 'pico_1');

      final lista = await gerenciador.obterListaPrioridade(tempDir.path);
      expect(lista, equals(['pico_1', 'pico_2']));
    });

    test('migra arquivo JSON legado para YAML e remove o JSON', () async {
      final jsonFile = File('${tempDir.path}/recent_picos.json');
      await jsonFile.writeAsString('["pico_a", "pico_b"]');

      final lista = await gerenciador.obterListaPrioridade(tempDir.path);
      expect(lista, equals(['pico_a', 'pico_b']));
      expect(await jsonFile.exists(), isFalse);

      final yamlFile = File('${tempDir.path}/recent_picos.yaml');
      expect(await yamlFile.exists(), isTrue);
    });

    test('ordena lista de ResumoPico com base na lista de prioridade colocando picos não listados ao final', () {
      final picos = [
        const ResumoPico(id: 'pico_3', nome: 'Pico 3', local: 'L3'),
        const ResumoPico(id: 'pico_1', nome: 'Pico 1', local: 'L1'),
        const ResumoPico(id: 'pico_2', nome: 'Pico 2', local: 'L2'),
        const ResumoPico(id: 'pico_invalido', nome: 'Pico Inválido', local: 'LI'),
      ];

      final ordenados = gerenciador.ordenarPorPrioridade(
        picos,
        ['pico_1', 'pico_2', 'pico_3'],
      );

      expect(ordenados.map((p) => p.id).toList(), [
        'pico_1',
        'pico_2',
        'pico_3',
        'pico_invalido',
      ]);
    });

    test('remove JSON obsoleto quando YAML já existe, aceita aspas simples, trata JSON não-lista e registra erro de leitura', () async {
      // 1. YAML com aspas simples + JSON residual simultâneo
      final yamlFile = File('${tempDir.path}/recent_picos.yaml');
      final jsonFile = File('${tempDir.path}/recent_picos.json');
      await yamlFile.writeAsString(
        "- 'pico_aspas_simples'\n"
        '- "pico_aspas_duplas"\n'
        '- "aspas_abertas\n'
        "- 'aspas_simples_abertas\n",
      );
      await jsonFile.writeAsString('["obsoleto"]');

      final lidosYaml = await gerenciador.obterListaPrioridade(tempDir.path);
      expect(
        lidosYaml,
        equals([
          'pico_aspas_simples',
          'pico_aspas_duplas',
          '"aspas_abertas',
          "'aspas_simples_abertas",
        ]),
      );
      expect(await jsonFile.exists(), isFalse);

      // 2. JSON legado com conteúdo não-lista (mapa) -> lista vazia migrada
      await yamlFile.delete();
      await jsonFile.writeAsString('{"nao": "lista"}');
      final lidosObjeto = await gerenciador.obterListaPrioridade(tempDir.path);
      expect(lidosObjeto, isEmpty);

      // 3. JSON corrompido -> logError e retorna lista vazia sem propagar
      await yamlFile.delete();
      await jsonFile.writeAsString('{json_invalido');
      final lidosErro = await gerenciador.obterListaPrioridade(tempDir.path);
      expect(lidosErro, isEmpty);
    });

    test('registra logError quando a escrita de recent_picos.yaml falha em atualizarPrioridade', () async {
      final loggerFake = AppLoggerFake();
      AppLogger.instance = loggerFake;
      await Directory('${tempDir.path}/recent_picos.yaml').create();

      await gerenciador.atualizarPrioridade(tempDir.path, 'pico_falha_io');

      expect(loggerFake.recordedErrors, isNotEmpty);
      expect(
        loggerFake.recordedErrors.last['contextMessage'],
        contains('Erro ao atualizar prioridade do pico pico_falha_io'),
      );
      AppLogger.resetForTesting();
    });

    test('ordenarPorPrioridade desempata picos nunca abertos em ordem alfabética sem diacríticos e por id em homônimos', () {
      const picos = [
        ResumoPico(id: 'br_mg_zebra', nome: 'Zebra', local: 'MG'),
        ResumoPico(id: 'br_sp_cipo', nome: 'Serra do Cipó', local: 'MG'),
        ResumoPico(id: 'br_rj_aguas_2', nome: 'Águas Claras', local: 'RJ'),
        ResumoPico(id: 'br_rj_aguas_1', nome: 'aguas claras', local: 'RJ'),
        ResumoPico(id: 'br_mg_visitado', nome: 'Visitado Recente', local: 'MG'),
      ];

      final ordenados = gerenciador.ordenarPorPrioridade(
        picos,
        const ['br_mg_visitado'],
      );

      expect(
        ordenados.map((p) => p.id).toList(),
        equals([
          'br_mg_visitado',
          'br_rj_aguas_1',
          'br_rj_aguas_2',
          'br_sp_cipo',
          'br_mg_zebra',
        ]),
      );
    });

    test('removerPicosDaPrioridade remove lote em única escrita, ignora conjunto vazio ou ausente e loga falha de I/O', () async {
      // Sem arquivo existente ou conjunto vazio -> sem erro
      await gerenciador.removerPicosDaPrioridade(tempDir.path, const <String>{});
      await gerenciador.removerPicosDaPrioridade(
        tempDir.path,
        const {'inexistente'},
      );
      expect(
        await File('${tempDir.path}/recent_picos.yaml').exists(),
        isFalse,
      );

      await gerenciador.atualizarPrioridade(tempDir.path, 'pico_1');
      await gerenciador.atualizarPrioridade(tempDir.path, 'pico_2');
      await gerenciador.atualizarPrioridade(tempDir.path, 'pico_3');

      await gerenciador.removerPicosDaPrioridade(
        tempDir.path,
        const {'pico_1', 'pico_3'},
      );
      expect(
        await gerenciador.obterListaPrioridade(tempDir.path),
        equals(['pico_2']),
      );

      // Remoção do último item limpa o YAML
      await gerenciador.removerPicosDaPrioridade(
        tempDir.path,
        const {'pico_2'},
      );
      expect(await gerenciador.obterListaPrioridade(tempDir.path), isEmpty);

      // Erro de I/O determinístico ao gravar recent_picos.yaml reporta ao AppLogger com StackTrace
      await gerenciador.atualizarPrioridade(tempDir.path, 'pico_x');
      final loggerFake = AppLoggerFake();
      AppLogger.instance = loggerFake;
      addTearDown(AppLogger.resetForTesting);

      final ioFake = SistemaArquivosIoOverridesFake(
        caminhosFalhaEscritaArquivo: const {'recent_picos.yaml'},
      );
      await ioFake.executar(
        () => gerenciador.removerPicosDaPrioridade(
          tempDir.path,
          const {'pico_x'},
        ),
      );
      expect(loggerFake.recordedErrors, isNotEmpty);
      expect(loggerFake.recordedErrors.single['stackTrace'], isNotNull);
    });
  });
}
