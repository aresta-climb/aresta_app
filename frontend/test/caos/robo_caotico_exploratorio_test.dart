// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fabrica_dataset_caos.dart';
import 'motor_robo_caotico.dart';

/// Duração da campanha exploratória em segundos.
///
/// Por padrão é `0` para que o `flutter test` do dia a dia faça skip automático
/// (executando apenas os caminhos já salvos em `regressao_caminhos_test.dart`).
/// Para rodar sob demanda ou no workflow de pré-release (`release_new_app_version.yml`),
/// passe `--dart-define=DURACAO_CAMPANHA_CAOS_SEGUNDOS=15` (ou `300` para 5 minutos).
const int kDuracaoCampanhaCaosSegundos = int.fromEnvironment(
  'DURACAO_CAMPANHA_CAOS_SEGUNDOS',
  defaultValue: 0,
);

/// Define se o Sentry deve permanecer liberado e receber falhas e receitas geradas (`AppLogger.logCrash`).
///
/// Habilitado por padrão (`true`) nas campanhas exploratórias usando o `kSentryDsn` já configurado no app.
const bool kReportarSentryCaos = bool.fromEnvironment(
  'REPORTAR_SENTRY_CAOS',
  defaultValue: true,
);

/// Define se a campanha roda em modo contínuo diário (`--dart-define=MODO_CAMPANHA_CONTINUA_CAOS=true`).
///
/// Quando `true`, crashes encontrados e enviados ao Sentry com sucesso não falham o job de CI
/// (pois já geram Issues 1:1 em `bugs_pre_prod` via Sentry); o CI falha apenas em problemas
/// de infraestrutura, falha no envio ao Sentry ou descumprimento das metas de cobertura.
const bool kModoCampanhaContinuaCaos = bool.fromEnvironment(
  'MODO_CAMPANHA_CONTINUA_CAOS',
  defaultValue: false,
);

/// Semente inicial opcional (`--dart-define=SEED_INICIAL_CAOS=...`).
///
/// Quando não informada (`0`), gera uma semente aleatória via `Random.secure()` (`/dev/urandom` / CSPRNG do SO)
/// para que cada execução explore caminhos inéditos. Caso falhe, a semente exata de
/// cada sessão fica registrada na receita `.json` e no relatório para reprodução 100% determinística.
const int kSeedInicialCaosConfigurada = int.fromEnvironment(
  'SEED_INICIAL_CAOS',
  defaultValue: 0,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Robô Caótico - Campanha Exploratória Determinística', () {
    late AmbienteAppCaos ambiente;

    setUp(() async {
      ambiente = await AmbienteAppCaos.inicializar();
    });

    tearDown(() async {
      await ambiente.limpar();
    });

    testWidgets(
      'Explora a árvore de navegação com datasets normal e tóxico sem crashes (${kDuracaoCampanhaCaosSegundos}s)',
      (tester) async {
        final diretorioSaida = Directory('test/caos/caminhos_regressao');
        final motor = ambiente.criarMotor(
          tester: tester,
          diretorioSaidaReceitas: diretorioSaida,
          reportarAoSentry: kReportarSentryCaos,
        );

        final seedInicialEfetiva = resolverSeedInicialCampanha(
          kSeedInicialCaosConfigurada,
        );
        debugPrint(
          '🎲 [Robô Caótico] Iniciando campanha exploratória com seedInicial=$seedInicialEfetiva...',
        );

        if (kModoCampanhaContinuaCaos && !kReportarSentryCaos) {
          fail(
            'MODO_CAMPANHA_CONTINUA_CAOS exige REPORTAR_SENTRY_CAOS=true para não descartar crashes.',
          );
        }

        final relatorio = await motor.executarCampanhaPorTempo(
          duracaoMaxima: const Duration(seconds: kDuracaoCampanhaCaosSegundos),
          maxPassosPorSessao: 45,
          seedInicial: seedInicialEfetiva,
        );

        debugPrint(relatorio.formatarResumoConsolidado());
        expect(relatorio.totalSessoesExecutadas, greaterThanOrEqualTo(2));

        if (relatorio.deveFalharCi(
          modoCampanhaContinua: kModoCampanhaContinuaCaos,
        )) {
          fail(relatorio.formatarResumoConsolidado());
        }
      },
      skip: kDuracaoCampanhaCaosSegundos <= 0,
      timeout: const Timeout(Duration(minutes: 25)),
    );
  });
}
