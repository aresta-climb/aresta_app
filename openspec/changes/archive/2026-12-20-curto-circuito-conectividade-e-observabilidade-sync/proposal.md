# Proposal

> **Dispensa de PEA (Princípio XII):** Esta mudança compreende exclusivamente otimizações internas de resiliência de rede, padronização de logs em português e observabilidade no Sentry nos fluxos de sincronização estática e dinâmica já existentes, sem introduzir funcionalidades de produto nem alterar contratos externos de `aresta_api`.

## Why

A investigação de falhas reais de conectividade durante a sincronização revelou lacunas remanescentes tanto no sincronizador estático (`SyncService`) quanto no novo sincronizador dinâmico (`SyncDinamicoService` + `ServicoClimaAltimetria`):
- Quando a rede cai durante o download de miniaturas na Fase 2 do `SyncService`, o serviço ainda avança para `_checkForUpdates` (e, dentro dele, continua iterando por todos os picos offline restantes em vez de interromper o laço), gastando bateria, sockets e spawns de `Isolate` sem possibilidade de concluir o commit.
- No fluxo dinâmico (`PEA-0017`), `SyncDinamicoService.garantirArtefatosOfflinePico` não interrompe o laço de múltiplos artefatos em falha de conectividade; `ResultadoSyncDinamico` não distingue falha de conectividade de erro HTTP do servidor R2 (fazendo `ServicoClimaAltimetria` disparar consultas inúteis ao Supabase quando o aparelho está offline); e uma divergência de SHA-256 que persiste mesmo após a retentativa forçada (`bypassSemEtag: true`) nunca é reportada com `logError` ao Sentry/Crashlytics.
- Na biblioteca compartilhada `ArmazemArtefatoSha256.baixarParaTmpValidado` e em `SyncNetwork.baixarArquivoComDiagnostico`, restam mensagens de log legadas em inglês (inclusive o texto obsoleto `(null returned)`), em desacordo com o Princípio I e com o diagnóstico tipado `ResultadoDownloadArquivo`.

## What Changes

- **Curto-circuito integral de conectividade na Fase 2 do `SyncService`:**
  - Pular `_checkForUpdates` quando `_syncThumbnails` encerrar com `teveFalhaConectividade == true`.
  - Encerrar o laço de picos em `_checkForUpdates` (`break`) assim que qualquer pico falhar por conectividade (`teveFalhaConectividade == true`), tanto em `_downloadOrUpdatePico` quanto ao aguardar um `downloadManualAtivo`.
- **Curto-circuito de conectividade no `SyncDinamicoService` e acoplamento R2 → Supabase em `ServicoClimaAltimetria`:**
  - Interromper (`break`) o laço de `garantirArtefatosOfflinePico` ao detectar `falhaConectividade == true`.
  - Expor `teveFalhaConectividade` em `ResultadoSyncDinamico` (`true` em `IndiceEtagOffline` ou falha de conectividade na Fase 2; `false` em `IndiceEtagErroServidor`, como HTTP `500` do R2).
  - Em `ServicoClimaAltimetria._executarSincronizacaoAcoplada`, pular as consultas ao Supabase (`buscarAltimetriaRemota` e `_sincronizarHistoricoSeNecessario`) exclusivamente quando `teveFalhaConectividade == true`, preservando a consulta independente ao Supabase quando o R2 responder erro HTTP do servidor (ex.: `500`).
- **Observabilidade no Sentry para divergência persistente de SHA-256 no Sync Dinâmico:**
  - Preservar `logAviso` na primeira tentativa (cache stale recuperável) e emitir `AppLogger.instance.logError` com `StackTrace` quando a divergência de integridade persistir após a retentativa forçada (`bypassSemEtag: true`) em `SyncDinamicoService._executarCicloCompleto`.
- **Padronização de mensagens de log em português e diagnóstico real:**
  - Atualizar os logs em inglês e `(null returned)` de `ArmazemArtefatoSha256.baixarParaTmpValidado` e `SyncNetwork.baixarArquivoComDiagnostico` para português brasileiro refletindo o diagnóstico tipado (`DownloadArquivoFalhaConectividade` vs. `DownloadArquivoFalhaServidor(statusCode)`).

## Capabilities

### New Capabilities

### Modified Capabilities
- `sincronizacao-cache-croquis`: Estender o requisito de controle de concorrência e curto-circuito de rede para cobrir também a transição entre miniaturas e atualização de croquis na Fase 2 e o laço entre múltiplos picos offline em `_checkForUpdates`.
- `transporte-indice-dinamico-r2`: Especificar o curto-circuito de conectividade em `garantirArtefatosOfflinePico`, a propagação de `teveFalhaConectividade` em `ResultadoSyncDinamico` para curto-circuitar chamadas ao Supabase apenas em ausência de rede (mantendo independência em erro HTTP do R2 como `500`) e o reporte via `AppLogger.logError` ao Sentry quando divergência de SHA-256 persistir após o bypass de cache.
- `padronizacao-logging-applogger`: Atualizar o requisito de resumos agregados e tratadores de download para refletir `ArmazemArtefatoSha256.baixarParaTmpValidado`, mensagens em português brasileiro distinguindo conectividade de status HTTP e reporte definitivo em divergência persistente de integridade.

## Impact

- **Código de produção (`frontend/lib/`):**
  - `frontend/lib/services/http/sync_service.dart`
  - `frontend/lib/services/http/sync_dinamico_service.dart`
  - `frontend/lib/services/http/armazem_artefato_sha256.dart`
  - `frontend/lib/services/http/sync_rede.dart`
  - `frontend/lib/services/clima/servico_clima_altimetria.dart`
  - `frontend/lib/services/http/README.md` e `frontend/lib/services/clima/README.md`
- **Testes automatizados (`frontend/test/`):**
  - `frontend/test/services/http/sync_service_test.dart`
  - `frontend/test/services/http/sync_dinamico_service_test.dart`
  - `frontend/test/services/http/armazem_artefato_sha256_test.dart`
  - `frontend/test/services/http/sync_rede_test.dart`
  - `frontend/test/services/clima/servico_clima_altimetria_test.dart`
- **Sem impacto em `aresta_api`, `aresta_backend` ou `aresta_db`.**
