# Design

## Context

Veja `proposal.md`. O `aresta_app` já possui `MotorRoboCaotico`, `build_android.yml` e `build_ios.yml` com estágio `build_e_smoke` desacoplado de `publicar`, e espelhamento 1:1 de testes com 100% de cobertura em `lib/`.

## Goals / Non-Goals

**Goals:**
- Garantir flush determinístico dos envios ao Sentry no Robô Caótico (eliminando a espera frágil de `500ms`) e separar crashes reportados ao Sentry de falhas de infraestrutura/cobertura no modo diário contínuo de 15 minutos.
- Reutilizar exatamente `build_android.yml` e `build_ios.yml` no smoke recorrente condicional (commit novo ou piso 7 dias, sem re-rodar no mesmo SHA).
- Introduzir auditor de Mutation Testing leve em Dart (`tool/auditor_mutacao.dart`) sem dependências externas, focado nos 6 módulos críticos + arquivos modificados desde a última execução concluída.

**Non-Goals:**
- Não alterar o comportamento estrito de bloqueio do `release_new_app_version.yml` (que continua em 5 min e bloqueia o corte em qualquer crash).
- Não adicionar pacotes de terceiros no `pubspec.yaml`.

## Decisions

1. **Flush determinístico e modo contínuo no `MotorRoboCaotico`**:
   - Chamar `await logger.aguardarEnviosSentryPendentes()` dentro da zona `HttpOverrides.runWithHttpOverrides` após cada `logCrash`, validar `Sentry.isEnabled` em modo Fail-Fast e expor `RelatorioCampanhaRobo.deveFalharCi({required bool modoCampanhaContinua})`.
2. **Reutilização total dos sub-workflows mobile no Smoke Recorrente**:
   - Adicionar apenas `salvar_artefatos_staging` (padrão `true`) em `build_android.yml` e `build_ios.yml`, evitando duplicação de YAML e garantindo paridade 100% com a pipeline de release.
3. **Auditor de Mutation Testing em `frontend/tool/auditor_mutacao.dart`**:
   - Usa mutações determinísticas em linhas executáveis Dart, executa `flutter test --no-pub <arquivoTeste>` com restauração garantida em `try/finally` e aceita executor/leitor injetáveis para 100% de cobertura em `frontend/test/tool/auditor_mutacao_test.dart`.

## Risks / Trade-offs

- [Restauração de arquivo em disco durante mutação] → Sempre protegido em `try/finally` e restrito ao runner efêmero de CI (ou diretório temporário nos testes unitários).
- [Tempo de execução de mutação em commits muito extensos] → Limite de mutantes por arquivo (`30` padrão no Dart) mantém a execução confortável dentro do timeout de 30 minutos em `ubuntu-latest`.
