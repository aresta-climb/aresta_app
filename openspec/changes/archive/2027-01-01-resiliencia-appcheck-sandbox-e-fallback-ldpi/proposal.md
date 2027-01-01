# Proposal

## Why

A sandbox automatizada de revisão dinâmica da Google Play (ambiente virtualizado `OnePlus8Pro` `QKR1.191246.002` com Android 11, tela `288x448` / `106 dpi` `ldpi` e kernel `android-build@*.mtv.corp.google.com`) não ativa `Settings.System("firebase.test.lab")`, fazendo com que seus eventos entrem no Sentry como `production` e disparem falsas issues de erro/emergência (`#156` e `#20`). Paralelamente, `AppCheckService` ainda encaminha `403 App attestation failed.` como `logError` ao Sentry (em vez de `naoAtestado` com `logAviso` estruturado no GA4), gerando ruído tanto nessa sandbox quanto em aparelhos reais com ROMs customizadas/bootloader desbloqueado, enquanto os drawables referenciados em `mipmap-anydpi-v26/ic_launcher.xml`, `launch_background.xml` e `styles.xml` não possuem fallback base em `res/drawable/` para densidade `ldpi` em Split APKs.

**Governança de PMA:** **Dispensa explícita de PMA** — correção de bugs de telemetria, resiliência de ambiente automatizado de loja e higiene preventiva de recursos Android (`#156` e `#20`), sem criação de funcionalidade de produto nem alteração de contratos canônicos em `aresta_api`.

## What Changes

- **Detecção ampliada de ambiente automatizado de loja no Android (`MainActivity.kt`):** além de `Settings.System("firebase.test.lab") == "true"`, identificar a assinatura da sandbox virtual da Google Play (kernel interno `android-build@*.mtv.corp.google.com` aliado a emulação/ABI `x86_64`), retornando `true` em `estaEmFirebaseTestLab` (`emRoboLoja = true`). Isso classifica eventos Sentry dessa VM em `environment: pre_launch_report` com tag `robo_loja: "true"` e evita o pré-aquecimento do App Check na abertura.
- **Reclassificação de `403 App attestation failed.` para `naoAtestado` com `logAviso` no GA4 (`validador_app.dart`):** mover falhas explícitas de recusa de integridade (`app attestation failed`, `attestation_failed`, `app_not_installed`) para `StatusTokenAppCheck.naoAtestado`, mantendo a gravação de `app_check_ultima_execucao_falhou = true` (para bloqueio instantâneo com `SnackBar` orientativo no envio de feedback) e registrando `AppLogger.instance.logAviso(..., origem: 'app_check', acao: 'atestacao_recusada')` sem disparar `logError` ao Sentry. Erros reais de serviço/configuração (`403 Permission denied on the service`, `400`, `5xx`, `TimeoutException`, `Too many attempts`, token vazio e `HTTP 401`/`403` da Edge Function `app-feedback`) continuam reportados via `logError` no Sentry.
- **Documentação operacional de consulta ao GA4 (`docs/`):** documentar em `docs/guia_configuracao_observabilidade_e_alertas.md` (ou guia dedicado referenciado) como inspecionar o evento `aviso_operacional` no Google Analytics 4 filtrando por `origem` e `acao` (incluindo `app_check/atestacao_recusada` e `app_check/dispositivo_sem_suporte`).
- **Fallbacks base de drawables Android para `ldpi` e Split APKs (`res/drawable/` + teste arquitetural):** adicionar os arquivos base (`ic_launcher_background.png`, `ic_launcher_foreground.png`, `splash.png` e `android12splash.png`, derivados de `drawable-mdpi/`) em `frontend/android/app/src/main/res/drawable/` preservando `isShrinkResources = true`, acompanhados de teste arquitetural garantindo que todo `@drawable/...` referenciado em XMLs nativos de ícone, splash e temas possua fallback base em `res/drawable/`.

## Capabilities

### New Capabilities

_(Nenhuma nova capacidade de produto; apenas refinamento de capacidades existentes.)_

### Modified Capabilities

- `discord-feedback-security`: reclassificar recusas explícitas de atestação (`App attestation failed`, `attestation_failed`, `app_not_installed`) de `erroInesperado`/`logError` para `naoAtestado`/`logAviso` (`origem: 'app_check'`, `acao: 'atestacao_recusada'`), preservando `logError` para erros de serviço/configuração/timeout e evitando pré-aquecimento em robôs/sandboxes de loja (`emRoboLoja`).
- `padronizacao-logging-applogger`: formalizar a detecção de ambientes automatizados de loja no Android (incluindo `firebase.test.lab` e a sandbox virtualizada da Google Play) para classificação `environment: pre_launch_report` + tag `robo_loja: "true"` no Sentry e documentar a inspeção de `aviso_operacional` no GA4.
- `otimizacao-compilacao-build`: exigir fallback base em `res/drawable/` (com validação arquitetural automatizada) para drawables de ícone adaptativo e splash referenciados em XMLs Android, evitando falhas de resolução em dispositivos/emuladores `ldpi` sob Split APKs com `isShrinkResources = true`.

## Impact

- **Android nativo:** `frontend/android/app/src/main/kotlin/app/escalada/croquis/MainActivity.kt` (extração de helper puro testável em JUnit para detecção da sandbox) e `frontend/android/app/src/main/res/drawable/` (`+4` PNGs `mdpi`, ~139 KB totais).
- **Flutter / Dart:** `frontend/lib/services/firebase/validador_app.dart` e `frontend/lib/services/inicializacao_app.dart` (docstrings/contrato de `detectarExecucaoFirebaseTestLab`).
- **Testes:** `frontend/test/services/firebase/validador_app_test.dart`, `frontend/test/architecture/android_manifest_test.dart` (ou teste arquitetural de recursos Android) e teste unitário JUnit nativo em `frontend/android/app/src/test/kotlin/...` mantendo 100% de cobertura comportamental em Dart.
- **Documentação:** `docs/guia_configuracao_observabilidade_e_alertas.md`.
- **Issues vinculadas:** resolve `#156` e endereça definitivamente `#20`.
