# Tasks

## 1. Robô Caótico Contínuo e Flush Determinístico do Sentry

- [x] 1.1 Atualizar `MotorRoboCaotico` e `RelatorioCampanhaRobo` para aguardar `aguardarEnviosSentryPendentes()` com Fail-Fast no Sentry e expor `deveFalharCi(modoCampanhaContinua:)`, validado em `frontend/test/caos/motor_robo_caotico_test.dart`
- [x] 1.2 Atualizar `frontend/test/caos/robo_caotico_exploratorio_test.dart` para suportar `MODO_CAMPANHA_CONTINUA_CAOS` (além de `GIT_SHA`/`GIT_COMMIT_DATA`) e criar `.github/workflows/robo-caotico-diario.yml` (15 min diário)

## 2. Smoke Pós-Build Recorrente Condicional

- [x] 2.1 Adicionar input `salvar_artefatos_staging` (padrão `true`) em `build_android.yml` e `build_ios.yml` e criar `.github/workflows/smoke-pos-build-recorrente.yml` (diário se commit novo na `main`, sem re-rodar no mesmo SHA, piso 7 dias)

## 3. Auditoria de Mutation Testing Incremental em Dart

- [x] 3.1 Criar `frontend/tool/auditor_mutacao.dart` e `frontend/test/tool/auditor_mutacao_test.dart` em TDD (6 módulos críticos + `--base-sha` / `--arquivos-modificados`, limiar >= 80%) e criar `.github/workflows/auditoria-mutacao-recorrente.yml`

## 4. Verificação Integral de Arquitetura, Lint e Cobertura

- [x] 4.1 Estender `frontend/test/architecture/pipeline_release_arquitetura_test.dart` para cobrir os 3 workflows recorrentes e executar `flutter analyze --fatal-infos --fatal-warnings`, `flutter test --coverage` e `dart run tool/coverage_report.dart --minimo=100`
