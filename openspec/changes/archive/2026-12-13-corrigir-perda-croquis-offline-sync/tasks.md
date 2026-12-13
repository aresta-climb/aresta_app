# Tasks

## 1. Blindagem Atômica e Verificação Somente-Leitura em `SyncStorage`

- [x] 1.1 Migrar `frontend/test/services/sync_armazenamento_test.dart` para o espelho 1:1 `frontend/test/services/http/sync_armazenamento_test.dart` e escrever testes TDD (*Red*) para `verificarIntegridadeArquivoExistente` (sem deletar arquivo em divergência) e para `applyAtomicFileUpdates` (*Fail-Fast* com `AppLogger.logError` preservando `compilado.binarypb` quando `.tmp` faltar, substituição direta sem deleção prévia, promoção de mídias antes de `compilado.binarypb` e proteção contra deleção de destinos recém-promovidos); confirmar falha nos testes novos antes de alterar produção.
- [x] 1.2 Implementar `verificarIntegridadeArquivoExistente` e a nova lógica *Fail-Fast* e atômica de `applyAtomicFileUpdates` em `frontend/lib/services/http/sync_armazenamento.dart` com docstrings em PT-BR e verificar que `flutter test test/services/http/sync_armazenamento_test.dart` passa integralmente com 100% de cobertura do arquivo.

## 2. Proteção de Mídias Reais em `downloadIsolateMain` (`sync_isolate.dart`)

- [x] 2.1 Escrever teste TDD (*Red*) em `frontend/test/services/http/sync_isolate_test.dart` comprovando que falha de rede durante atualização de croqui já baixado (quando `oldPicoData` não referencia a mídia ou não existe e o hash da mídia em disco difere) preserva intactos tanto a mídia anterior quanto `compilado.binarypb`; confirmar falha antes da correção.
- [x] 2.2 Substituir o uso de `validateExistingTmpFile` sobre mídias reais por `verificarIntegridadeArquivoExistente` em `frontend/lib/services/http/sync_isolate.dart` e verificar que `flutter test test/services/http/sync_isolate_test.dart` passa integralmente.

## 3. Exclusão Mútua do Ciclo Completo e Serialização Bidirecional por `picoId` em `SyncService`

- [x] 3.1 Escrever testes comportamentais TDD (*Red*) em `frontend/test/services/http/sync_service_test.dart` cobrindo: (a) múltiplas chamadas concorrentes de `syncIndex` durante Fase 2 ativa (regressão direta da perda de `compilado.binarypb` e da issue `ARESTA-APP-R`, validando recarga do disco em `DatasetRepository.init()` e promoção de `lastSyncWasAuto = false`); (b) `syncIndex(forceBypassCache: true)` aguardando Fase 2 ativa e coalescendo múltiplos pedidos em 1 rodada subsequente; (c) retentativa interna por divergência de integridade sem deadlock; (d) serialização bidirecional Fase 2 ➔ `downloadCrag` no mesmo `picoId` (incluindo sucesso, falha da Fase 2 e retentativa de integridade sem deadlock); (e) captura de exceção inesperada na Fase 2 com log no `AppLogger`, `SyncStatus.error` e liberação da trava; confirmar falha antes da implementação.
- [x] 3.2 Implementar o controle *single-flight* do ciclo completo (Fase 1 + Fase 2 + slot único de bypass + retentativa interna no mesmo ciclo + `try/catch/finally` na Fase 2) e a serialização bidirecional por `picoId` em `frontend/lib/services/http/sync_service.dart` com docstrings em PT-BR, atualizar `frontend/lib/services/http/README.md` e verificar que `flutter test test/services/http/sync_service_test.dart test/services/sync_service_test.dart` passa integralmente.

## 4. Verificação Integrada, Análise Estática e Cobertura

- [x] 4.1 Executar `flutter analyze`, suíte completa de testes (`flutter test`) e checagem de cobertura dos arquivos modificados (`sync_armazenamento.dart`, `sync_isolate.dart`, `sync_service.dart`), garantindo zero erros, zero regressões e cobertura integral dos novos comportamentos.

## Workflow follow-up

- Sincronizar delta specs (`sincronizacao-cache-croquis` e `data-sync-feedback`) para `openspec/specs/` e arquivar a change `corrigir-perda-croquis-offline-sync`.
- Realizar commit, push da branch `fix/preservar-croquis-offline-sync`, abertura de Pull Request (referenciando `Fixes ARESTA-APP-R`) e merge na `main`.
