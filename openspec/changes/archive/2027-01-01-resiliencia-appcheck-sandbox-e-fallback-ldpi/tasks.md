# Tasks

## 1. Detecção Nativa da Sandbox Google Play no Android

- [x] 1.1 Escrever testes JUnit (`Red`) em `frontend/android/app/src/test/kotlin/app/escalada/croquis/DetectorAmbienteAutomacaoLojaTest.kt` cobrindo `firebase.test.lab == "true"`, sandbox Google Play (kernel `android-build@*.mtv.corp.google.com` + ABI `x86_64`/`x86`), smartphone físico ARM64 e Chromebook `x86_64` comercial, e implementar `DetectorAmbienteAutomacaoLoja.kt` em `frontend/android/app/src/main/kotlin/app/escalada/croquis/` (`Green`) verificando `./gradlew testDebugUnitTest` verde em `frontend/android/`.
- [x] 1.2 Integrar `DetectorAmbienteAutomacaoLoja` no handler `estaEmFirebaseTestLab` de `frontend/android/app/src/main/kotlin/app/escalada/croquis/MainActivity.kt` (lendo `/proc/version` com `runCatching` e fallback para `System.getProperty("os.version")` + `Build.SUPPORTED_ABIS`), atualizar a docstring de `detectarExecucaoFirebaseTestLab` em `frontend/lib/services/inicializacao_app.dart` e verificar `flutter test test/services/inicializacao_app_test.dart` e `./gradlew testDebugUnitTest`.

## 2. Reclassificação de `App attestation failed.` para `naoAtestado` e Documentação GA4

- [x] 2.1 Atualizar e expandir testes comportamentais (`Red`) em `frontend/test/services/firebase/validador_app_test.dart` verificando que `App attestation failed`, `attestation_failed` e `app_not_installed` retornam `StatusTokenAppCheck.naoAtestado`, persistem `app_check_ultima_execucao_falhou = true` e emitem `logAviso` (`origem: 'app_check'`, `acao: 'atestacao_recusada'`) sem chamar `logError`, enquanto `403 Permission denied on the service`, `TimeoutException`, `Too many attempts`, `5xx` e token vazio continuam chamando `logError`.
- [x] 2.2 Refatorar `AppCheckService._executarObtencaoToken` em `frontend/lib/services/firebase/validador_app.dart` (`Green`) para tratar `_ehRecusaExplicitaAtestacao` retornando `ResultadoTokenAppCheck.naoAtestado(motivo: 'atestacao_recusada')` com `logAviso`, verificando 100% de cobertura em `validador_app.dart` e conformidade nos testes `flutter test test/services/firebase/validador_app_test.dart test/architecture/padrao_log_aviso_arquitetura_test.dart`.
- [x] 2.3 Documentar a consulta de eventos `aviso_operacional` no Google Analytics 4 (dimensões `origem`, `acao`, `detalhe` e pares de `app_check`, incluindo `atestacao_recusada`, `dispositivo_sem_suporte` e `dispositivo_offline`) em `docs/guia_configuracao_observabilidade_e_alertas.md`, verificando consistência das chaves com `validador_app.dart` e `telemetria.dart`.

## 3. Fallbacks Base em `res/drawable/` para Split APKs e Densidade `ldpi`

- [x] 3.1 Adicionar teste arquitetural (`Red`) em `frontend/test/architecture/android_manifest_test.dart` inspecionando todas as referências `@drawable/<nome>` nos XMLs de `mipmap-anydpi-v26/`, `drawable/`, `drawable-v21/` e `values*/styles.xml` e exigindo fallback correspondente em `frontend/android/app/src/main/res/drawable/`.
- [x] 3.2 Copiar os fallbacks base (`ic_launcher_background.png`, `ic_launcher_foreground.png`, `splash.png` e `android12splash.png`) de `drawable-mdpi/` para `frontend/android/app/src/main/res/drawable/` (`Green`) mantendo `isShrinkResources = true`, e verificar `flutter test test/architecture/android_manifest_test.dart test/architecture/build_android_gradle_arquitetura_test.dart`.

## 4. Verificação Integrada e Governança

- [x] 4.1 Executar `flutter analyze --fatal-infos --fatal-warnings`, suíte completa com cobertura `flutter test --coverage` + `dart run tool/coverage_report.dart --minimo=100` em `frontend/`, `./gradlew testDebugUnitTest` em `frontend/android/` e `openspec validate "resiliencia-appcheck-sandbox-e-fallback-ldpi" --strict`, confirmando zero erros, 100% de cobertura e specs válidas.

## Workflow follow-up

- Sincronizar/arquivar a mudança OpenSpec `resiliencia-appcheck-sandbox-e-fallback-ldpi` após concluir e validar a implementação.
- Abrir Pull Request em `aresta-climb/aresta_app` com commits assinados (`git commit -s`), declaração explícita de Dispensa de PMA e referência `Fixes #156` e `Fixes #20`.
