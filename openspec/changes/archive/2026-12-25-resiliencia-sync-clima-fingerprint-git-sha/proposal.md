# Proposal

## Why

A investigação das issues `#99`, `#100`, `#101` e `#102` do `aresta_app` demonstrou três lacunas de resiliência e observabilidade no cliente Flutter: (1) quando uma sincronização climática ou dinâmica falha, o carimbo de TTL não é atualizado, fazendo cada atualização de dataset e cada abertura de pico disparar novas tentativas imediatas em rajada; (2) o `AppLogger` não configura `scope.fingerprint` no Sentry, permitindo que o mesmo erro HTTP no mesmo endpoint seja dividido em múltiplas issues diferentes dependendo do ViewModel chamador; e (3) builds de desenvolvimento compartilham a mesma string de `release` (`0.7.4-dev+115`) sem carregar o commit Git (`git_sha` / `git_commit_data`), dificultando distinguir um APK debug desatualizado da `main` atual.

> **Dispensa técnica de PEA (`AGENTS.md` Princípio XII):** esta mudança trata de correção de bugs e endurecimento interno de observabilidade/resiliência de rede (referenciando `#99`, `#100` e `#101`), sem introduzir novas funcionalidades de produto nem alterar contratos canônicos em `aresta_api`.

## What Changes

- **Cooldown diferenciado após falha na sincronização climática e dinâmica:**
  - Aplicar cooldown de `30 segundos` após falha transitória de conectividade/transporte e `5 minutos` após erro definitivo do servidor (`4xx`/`5xx`/validação) em `ServicoClimaAltimetria` (modo acoplado, desacoplado e histórico de chuva) e em `SyncDinamicoService`.
  - Chamadas explícitas com `forcar: true` (como pull-to-refresh) e o ciclo periódico de 10 minutos (`respeitarTtl: false`) sempre ignoram o cooldown de falha.
- **Agrupamento estável (`fingerprint`) no `AppLogger` e na camada de sincronização:**
  - Adicionar suporte opcional a `List<String>? fingerprint` em `AppLogger` (`configurarEscopoSentry`, `logError`, `logCrash`, `logFalhaSyncOuDownload` e overrides/fakes) propagando para `scope.fingerprint` no Sentry.
  - Extrair função pura de geração de fingerprint determinístico para falhas de sincronização/rede (baseada em serviço + tipo da exceção + origem/rota sem query string + status HTTP) e aplicá-la em `ServicoClimaAltimetria`, `BuscadorIndiceEtag` e `SyncDinamicoService`.
- **Rastreabilidade de commit (`git_sha` e `git_commit_data`) no Sentry:**
  - Capturar `GIT_SHA` e `GIT_COMMIT_DATA` prioritariamente via `--dart-define` (injetados nos workflows de release Android e iOS), com fallback automático em builds locais Android via Gradle (`BuildConfig.ARESTA_GIT_SHA` / `BuildConfig.ARESTA_GIT_DATA`, incluindo sufixo `-dirty` em árvore local modificada) exposto pelo canal nativo `app.escalada.croquis/ciclo_vida`.
  - Anexar `git_sha` e `git_commit_data` como tags em todos os eventos do Sentry (sem alterar `options.release` para preservar símbolos/source maps e verificação de lojas).

## Capabilities

### New Capabilities

*(Nenhuma nova capacidade — evolui os requisitos das capacidades existentes.)*

### Modified Capabilities

- `padronizacao-logging-applogger`: adicionar suporte a `fingerprint` no `AppLogger`/`Scope` do Sentry e injeção das tags `git_sha` e `git_commit_data` na inicialização do Sentry.
- `transporte-indice-dinamico-r2`: adicionar cooldown diferenciado pós-falha (`30 s` conectividade / `5 min` erro definitivo, ignorado por `forcar: true`) e agrupamento por `fingerprint` estável nas falhas de `ServicoClimaAltimetria`, `BuscadorIndiceEtag` e `SyncDinamicoService`.

## Impact

- `frontend/lib/services/firebase/app_logger.dart` e `frontend/test/services/firebase/app_logger_test.dart`
- `frontend/lib/services/inicializacao_app.dart`, `frontend/lib/main.dart` e `frontend/test/services/inicializacao_app_test.dart`
- `frontend/lib/services/clima/servico_clima_altimetria.dart` e `frontend/test/services/clima/servico_clima_altimetria_test.dart`
- `frontend/lib/services/http/buscador_indice_etag.dart`, `frontend/lib/services/http/sync_dinamico_service.dart` e testes espelhados
- `frontend/android/app/build.gradle.kts` e `frontend/android/app/src/main/kotlin/com/example/frontend/MainActivity.kt`
- `.github/workflows/build_android.yml` e `.github/workflows/build_ios.yml`
- `frontend/test/mocks/mock_app_logger.dart` e READMEs pertinentes
- `openspec/specs/padronizacao-logging-applogger/spec.md` e `openspec/specs/transporte-indice-dinamico-r2/spec.md`
