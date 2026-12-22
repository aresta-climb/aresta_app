# Tasks

## 1. Padronização de logs em português em `ArmazemArtefatoSha256` e `SyncNetwork`

- [x] 1.1 Em TDD (Red-Green-Refactor), adicionar/atualizar testes comportamentais em `frontend/test/services/http/armazem_artefato_sha256_test.dart` e `frontend/test/services/http/sync_rede_test.dart` verificando que `ArmazemArtefatoSha256.baixarParaTmpValidado` emite `logAviso` em português com causa real (conectividade vs. status HTTP, sem `(null returned)`), `logError` em português em divergência de SHA-256 e `SyncNetwork.baixarArquivoComDiagnostico` emite `logError` em português em falha definitiva do servidor; aplicar a implementação correspondente em `frontend/lib/services/http/armazem_artefato_sha256.dart` e `frontend/lib/services/http/sync_rede.dart` e validar passando os testes.

## 2. Curto-circuito de conectividade na Fase 2 do `SyncService`

- [x] 2.1 Em TDD (Red-Green-Refactor), atualizar o teste de fallback de reserva em erro de outra miniatura em `frontend/test/services/http/sync_service_test.dart` (usando HTTP `500` na miniatura em vez de `503`) e adicionar testes comportamentais cobrindo: (a) falha de conectividade em `_syncThumbnails` pulando `_checkForUpdates` sem spawnar isolate e terminando em `SyncStatus.offline`; e (b) falha de conectividade no primeiro croqui offline em `_checkForUpdates` (tanto via `_downloadOrUpdatePico` quanto via `downloadManualAtivo`) interrompendo o laço sem iniciar download dos demais croquis; implementar os dois curto-circuitos em `frontend/lib/services/http/sync_service.dart` e validar com `flutter test`.

## 3. Curto-circuito e observabilidade Sentry no `SyncDinamicoService` e `ServicoClimaAltimetria`

- [x] 3.1 Em TDD (Red-Green-Refactor), adicionar testes comportamentais em `frontend/test/services/http/sync_dinamico_service_test.dart` cobrindo: (a) propagação de `ResultadoSyncDinamico.teveFalhaConectividade` (`true` em `IndiceEtagOffline` e em queda de rede na Fase 2; `false` em `IndiceEtagErroServidor` como HTTP `500`); (b) curto-circuito em `garantirArtefatosOfflinePico` em falha de conectividade; e (c) divergência de SHA-256 registrando apenas `logAviso` quando recuperada no bypass, mas emitindo `AppLogger.instance.logError` com `StackTrace` quando persistir após a retentativa forçada (`bypassSemEtag: true`); implementar as alterações em `frontend/lib/services/http/sync_dinamico_service.dart` e validar com `flutter test`.
- [x] 3.2 Em TDD (Red-Green-Refactor), adicionar testes comportamentais em `frontend/test/services/clima/servico_clima_altimetria_test.dart` cobrindo: (a) curto-circuito das chamadas ao Supabase (`buscarAltimetriaRemota` e `buscarHistoricoChuva`) quando `SyncDinamicoService.sincronizar` retornar `teveFalhaConectividade == true`; e (b) manutenção das chamadas independentes ao Supabase quando o R2 responder erro HTTP do servidor (ex.: HTTP `500`, `teveFalhaConectividade == false`); implementar a guarda em `frontend/lib/services/clima/servico_clima_altimetria.dart` e validar com `flutter test`.
- [x] 3.3 Atualizar a documentação em `frontend/lib/services/http/README.md` e `frontend/lib/services/README.md` refletindo os novos curto-circuitos de conectividade e o reporte definitivo de divergência de SHA-256 ao Sentry.

## 4. Verificação Integrada, Análise Estática e Cobertura

- [x] 4.1 Executar `flutter analyze`, a suíte completa de testes modificados e de arquitetura/fronteiras (`flutter test --coverage`) e verificar 100% de cobertura nas linhas alteradas e conformidade com `openspec validate`.

## Workflow follow-up

- Sincronizar delta specs para as specs principais e arquivar a change `curto-circuito-conectividade-e-observabilidade-sync` via `/openspec-archive-change`.
- Realizar commit, push na branch dedicada, abertura de Pull Request e merge na `main` após aprovação do CI.
