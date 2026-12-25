# Tasks

## 1. Suporte a `fingerprint` no `AppLogger`

- [x] 1.1 Escrever testes em TDD (Red) em `frontend/test/services/firebase/app_logger_test.dart` cobrindo `AppLogger.gerarFingerprintFalhaSync` (normalização sem query string, status HTTP explícito/por exceção/por texto e omissão segura) e propagação de `fingerprint` em `configurarEscopoSentry`, `logError`, `logCrash` e `logFalhaSyncOuDownload`; implementar em `frontend/lib/services/firebase/app_logger.dart` e atualizar `frontend/test/mocks/mock_app_logger.dart` + `frontend/lib/services/firebase/README.md`, verificando `flutter test test/services/firebase/app_logger_test.dart` (Green).

## 2. Cooldown diferenciado pós-falha (`30 s` / `5 min`) e `fingerprint` na camada de sincronização

- [x] 2.1 Escrever testes em TDD (Red) em `frontend/test/services/http/buscador_indice_etag_test.dart` e `frontend/test/services/http/sync_dinamico_service_test.dart` cobrindo: (a) envio de `fingerprint` estável em erros HTTP definitivos e validações Fail-Fast; e (b) cooldown diferenciado em `SyncDinamicoService` (`30 s` para conectividade preservando `teveFalhaConectividade == true`, `5 min` para erro definitivo do servidor, bypass com `forcar: true` ou timer periódico, e reset em sucesso); implementar em `frontend/lib/services/http/buscador_indice_etag.dart` e `frontend/lib/services/http/sync_dinamico_service.dart`, verificando ambos os testes (Green).
- [x] 2.2 Escrever testes em TDD (Red) em `frontend/test/services/clima/servico_clima_altimetria_test.dart` cobrindo cooldown diferenciado (`30 s` conectividade / `5 min` erro definitivo, bypass com `forcar: true`) tanto no ciclo principal (acoplado e desacoplado) quanto em `_sincronizarHistoricoSeNecessario`, além do envio de `fingerprint` determinístico independente do chamador; implementar em `frontend/lib/services/clima/servico_clima_altimetria.dart` e atualizar `frontend/lib/services/README.md`, verificando `flutter test test/services/clima/servico_clima_altimetria_test.dart` (Green).

## 3. Rastreabilidade de commit (`git_sha` e `git_commit_data`) no Sentry e pipelines de build

- [x] 3.1 Escrever testes em TDD (Red) em `frontend/test/services/inicializacao_app_test.dart` e `frontend/test/architecture/pipeline_release_arquitetura_test.dart` cobrindo: (a) `resolverMetadadosCommitBuild` priorizando `--dart-define` sobre o canal nativo `obterMetadadosBuild` e tolerando ausência de handler; (b) `configurarOpcoesInicializacaoSentry` / `configurarOpcoesSentrySegundoPlano` injetando tags `git_sha` e `git_commit_data` sem alterar `options.release`; e (c) presença de `--dart-define=GIT_SHA` / `GIT_COMMIT_DATA` em `build_android.yml` e `build_ios.yml` e `ARESTA_GIT_SHA`/`ARESTA_GIT_DATA` em `build.gradle.kts`; implementar em `frontend/lib/services/inicializacao_app.dart`, `frontend/lib/main.dart`, `frontend/android/app/build.gradle.kts`, `frontend/android/app/src/main/kotlin/com/example/frontend/MainActivity.kt`, `.github/workflows/build_android.yml` e `.github/workflows/build_ios.yml`, verificando os testes (Green).

## 4. Verificação integrada

- [x] 4.1 Executar a suíte de testes unitários/arquiteturais relevantes com cobertura (`flutter test --coverage`) nos arquivos alterados, `flutter analyze`, e validar `openspec validate --strict`.

## Workflow follow-up

- Sincronizar delta specs e arquivar a mudança `resiliencia-sync-clima-fingerprint-git-sha`.
- Abrir Pull Request com DCO (`Signed-off-by`) e `Fixes #99, Fixes #100, Fixes #101`, aguardar CI verde e realizar merge na `main`.
