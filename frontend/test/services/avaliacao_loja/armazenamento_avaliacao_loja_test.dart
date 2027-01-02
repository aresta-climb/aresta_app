// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import '../../fakes/app_logger_fake.dart';
import '../../fakes/shared_preferences_platform_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLoggerFake loggerFake;
  late SharedPreferencesPlatformFake prefsFake;

  setUp(() {
    loggerFake = AppLoggerFake();
    AppLogger.instance = loggerFake;
    prefsFake = SharedPreferencesPlatformFake();
    SharedPreferencesStorePlatform.instance = prefsFake;
  });

  tearDown(() {
    AppLogger.resetForTesting();
  });

  group('ArmazenamentoAvaliacaoLoja', () {
    test('estado inicial vazio retorna contadores zerados e metadados nulos', () async {
      final prefs = await SharedPreferences.getInstance();
      final armazenamento = ArmazenamentoAvaliacaoLoja(preferencias: prefs);

      final estado = await armazenamento.carregarEstado();
      expect(estado.diasUsoApp, isEmpty);
      expect(estado.diasUsoCroqui, isEmpty);
      expect(estado.totalCadenas, 0);
      expect(estado.ultimoPedidoMs, isNull);
      expect(estado.ultimaVersaoPedida, isNull);
      expect(estado.ultimoAtritoMs, isNull);
      expect(estado.ultimoCliqueManualMs, isNull);
    });

    test('deduplica datas locais no mesmo dia, incrementa em dias distintos e poda acima de 30 dias', () async {
      var agora = DateTime(2026, 12, 1, 9, 30);
      final armazenamento = ArmazenamentoAvaliacaoLoja(
        relogioLocal: () => agora,
      );

      // Múltiplos acessos no mesmo dia contam como 1 único dia local
      await armazenamento.registrarDiaUsoApp();
      agora = DateTime(2026, 12, 1, 22, 15);
      await armazenamento.registrarDiaUsoApp();
      await armazenamento.registrarDiaUsoCroqui();
      await armazenamento.registrarDiaUsoCroqui();

      var estado = await armazenamento.carregarEstado();
      expect(estado.diasUsoApp, ['2026-12-01']);
      expect(estado.diasUsoCroqui, ['2026-12-01']);

      // Avança 35 dias consecutivos (mantendo mesma instância, simulando moveTaskToBack)
      for (var i = 1; i <= 35; i++) {
        agora = DateTime(2026, 12, 1).add(Duration(days: i));
        await armazenamento.registrarDiaUsoApp();
        await armazenamento.registrarDiaUsoCroqui();
      }

      estado = await armazenamento.carregarEstado();
      expect(estado.diasUsoApp.length, ArmazenamentoAvaliacaoLoja.limiteDiasRetidos);
      expect(estado.diasUsoApp.first, '2026-12-07');
      expect(estado.diasUsoApp.last, '2027-01-05');
      expect(estado.diasUsoCroqui.length, ArmazenamentoAvaliacaoLoja.limiteDiasRetidos);
      expect(estado.diasUsoCroqui.first, '2026-12-07');
      expect(estado.diasUsoCroqui.last, '2027-01-05');
    });

    test('persiste cadenas, último pedido/versão, atrito e clique manual nas 7 chaves oficiais', () async {
      final armazenamento = ArmazenamentoAvaliacaoLoja();

      expect(await armazenamento.incrementarCadenasConcluidas(), 1);
      expect(await armazenamento.incrementarCadenasConcluidas(), 2);

      final tPedido = DateTime.utc(2026, 12, 20, 14, 0);
      final tAtrito = DateTime.utc(2026, 12, 21, 15, 0);
      final tManual = DateTime.utc(2026, 12, 22, 16, 0);

      await armazenamento.registrarPedidoNativo(
        instanteUtc: tPedido,
        versaoApp: '0.7.5',
      );
      await armazenamento.registrarAtrito(instanteUtc: tAtrito);
      await armazenamento.registrarCliqueManual(instanteUtc: tManual);

      final estado = await armazenamento.carregarEstado();
      expect(estado.totalCadenas, 2);
      expect(estado.ultimoPedidoMs, tPedido.millisecondsSinceEpoch);
      expect(estado.ultimaVersaoPedida, '0.7.5');
      expect(estado.ultimoAtritoMs, tAtrito.millisecondsSinceEpoch);
      expect(estado.ultimoCliqueManualMs, tManual.millisecondsSinceEpoch);

      final bruto = await prefsFake.getAll();
      expect(bruto['flutter.${ArmazenamentoAvaliacaoLoja.chaveTotalCadenas}'], 2);
      expect(
        bruto['flutter.${ArmazenamentoAvaliacaoLoja.chaveUltimoPedidoMs}'],
        tPedido.millisecondsSinceEpoch,
      );
      expect(
        bruto['flutter.${ArmazenamentoAvaliacaoLoja.chaveUltimaVersaoPedida}'],
        '0.7.5',
      );
      expect(
        bruto['flutter.${ArmazenamentoAvaliacaoLoja.chaveUltimoAtritoMs}'],
        tAtrito.millisecondsSinceEpoch,
      );
      expect(
        bruto['flutter.${ArmazenamentoAvaliacaoLoja.chaveUltimoCliqueManualMs}'],
        tManual.millisecondsSinceEpoch,
      );
    });

    test('ignora entradas vazias ou corrompidas na lista de datas e versão vazia persistida', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        ArmazenamentoAvaliacaoLoja.chaveDiasApp,
        ['2026-12-03', '', '2026-12-01', '2026-12-03'],
      );
      await prefs.setString(ArmazenamentoAvaliacaoLoja.chaveUltimaVersaoPedida, '   ');
      await prefs.setInt(ArmazenamentoAvaliacaoLoja.chaveTotalCadenas, -4);

      final armazenamento = ArmazenamentoAvaliacaoLoja(preferencias: prefs);
      final estado = await armazenamento.carregarEstado();

      expect(estado.diasUsoApp, ['2026-12-01', '2026-12-03']);
      expect(estado.ultimaVersaoPedida, isNull);
      expect(estado.totalCadenas, 0);
    });

    test('reporta erro ao Sentry via AppLogger.logError em falha de leitura ou escrita', () async {
      final armazenamento = ArmazenamentoAvaliacaoLoja(
        obterPreferencias: () async => throw Exception('disco_cheio'),
      );

      final estado = await armazenamento.carregarEstado();
      expect(estado.totalCadenas, 0);
      await armazenamento.registrarDiaUsoApp();
      await armazenamento.registrarDiaUsoCroqui();
      expect(await armazenamento.incrementarCadenasConcluidas(), 0);
      await armazenamento.registrarPedidoNativo(
        instanteUtc: DateTime.utc(2026, 12, 25),
        versaoApp: '0.7.5',
      );
      await armazenamento.registrarAtrito(instanteUtc: DateTime.utc(2026, 12, 25));
      await armazenamento.registrarCliqueManual(
        instanteUtc: DateTime.utc(2026, 12, 25),
      );

      expect(loggerFake.recordedErrors.length, 7);
      for (final erro in loggerFake.recordedErrors) {
        expect(erro['stackTrace'], isNotNull);
      }
    });
  });
}
