# Proposal

## Why

Atualmente o Robô Caótico e os Smoke Tests Pós-Build (Android KVM e iOS Simulator) do `aresta_app` executam apenas no momento do corte de release (`release_new_app_version.yml`), concentrando descobertas de regressões justamente na hora de publicar. Além disso, o envio assíncrono ao Sentry durante o Robô Caótico dependia de uma espera fixa de `500ms` sem flush determinístico, e o repositório ainda não possuía auditoria recorrente de Mutation Testing sobre seus módulos críticos e arquivos alterados.

## Governança PEA

- [x] **Dispensa PEA** — Melhoria interna de CI/CD, robustez do harness de testes e auditoria de qualidade, sem introdução de funcionalidade de produto voltada ao usuário final nem alteração de contratos em `aresta_api`.

## What Changes

- **Flush determinístico do Sentry e modo de campanha contínua no Robô Caótico**: aguardar `AppLogger.aguardarEnviosSentryPendentes()` e validar `Sentry.isEnabled` em modo Fail-Fast durante a campanha, propagar `GIT_SHA`/`GIT_COMMIT_DATA` e adicionar `MODO_CAMPANHA_CONTINUA_CAOS` para separar crashes intencionalmente reportados ao Sentry (não falham o CI diário) de falhas de infraestrutura/cobertura/Sentry (que falham o CI).
- **Workflow diário do Robô Caótico (15 min)**: executar campanha contínua diária de 900s em `ubuntu-latest` (mantendo 5 min estritos no release).
- **Workflow recorrente de Smoke Pós-Build (Android + iOS)**: executar sob cadência condicional (diária se houver commit novo na `main`, sem re-executar no mesmo SHA mesmo se falhou, com piso mínimo de 7 dias), reutilizando integralmente `build_android.yml` e `build_ios.yml` (`etapa: build_e_smoke`, com `salvar_artefatos_staging: false`).
- **Auditor de Mutation Testing em Dart + workflow condicional**: criar `frontend/tool/auditor_mutacao.dart` (com teste espelhado) avaliando 6 módulos críticos de lógica/protocolo acrescidos dos arquivos modificados desde a última execução concluída (`--base-sha`), sob a mesma cadência condicional com limiar mínimo de 80%.

## Capabilities

### New Capabilities
- `auditoria-mutacao-app`: auditoria de Mutation Testing em Dart sobre módulos críticos e arquivos modificados desde a última execução concluída sob cadência condicional diária com piso semanal.

### Modified Capabilities
- `robo-caotico-testes-exploratorios`: garantir flush determinístico do Sentry em campanhas exploratórias e suportar modo contínuo diário de 15 minutos separando crashes reportados de falhas de infraestrutura/cobertura.
- `smoke-test-pos-build`: permitir execução recorrente sob cadência condicional (commit novo ou piso de 7 dias) reutilizando o estágio `build_e_smoke` oficial sem retenção de tarballs de staging de 90 dias.

## Impact

- `frontend/test/caos/motor_robo_caotico.dart`, `frontend/test/caos/motor_robo_caotico_test.dart`, `frontend/test/caos/robo_caotico_exploratorio_test.dart`
- `frontend/tool/auditor_mutacao.dart`, `frontend/test/tool/auditor_mutacao_test.dart`
- `.github/workflows/build_android.yml`, `.github/workflows/build_ios.yml`, `.github/workflows/robo-caotico-diario.yml`, `.github/workflows/smoke-pos-build-recorrente.yml`, `.github/workflows/auditoria-mutacao-recorrente.yml`
- `frontend/test/architecture/pipeline_release_arquitetura_test.dart`
