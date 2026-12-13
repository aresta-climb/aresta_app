# Proposal

## Why

Durante atualizações de dados do catálogo (`HTTP 200` em `indice.binarypb`), croquis já baixados offline podem ser apagados silenciosamente do disco (ou falhar com `PathNotFoundException` / `errno = 2`, como registrado em produção na issue `ARESTA-APP-R` do Sentry). Isso ocorre por três defeitos combinados no módulo `lib/services/http/`:

1. **`SyncService.syncIndex()` coalescia apenas a Fase 1**: assim que a Fase 1 retorna e dispara a Fase 2 em segundo plano (`_executarAtualizacaoMidiasEmSegundoPlano`), o `.etag` local ainda é o antigo e `_activeSyncFuture` já foi limpo. Qualquer chamada concorrente (toques repetidos em "Sincronizar", abertura de croqui online em `getCroqui`, `downloadCrag`, deep link ou `forceBypassCache: true`) dispara uma **segunda Fase 2 em paralelo** sobre os mesmos arquivos `.tmp` e finais.
2. **`SyncStorage.applyAtomicFileUpdates()` deleta o arquivo final antes de verificar se o `.tmp` existe e antes de renomear**: quando duas Fases 2 executam em paralelo, a primeira move `compilado.binarypb.tmp -> compilado.binarypb`; milissegundos depois, a segunda encontra `compilado.binarypb` existente, **apaga-o**, constata que o `.tmp` não existe mais e segue sem lançar erro — removendo o croqui offline sem qualquer alerta (ou falhando no meio do `rename`, deixando o arquivo apagado da mesma forma). Mesmo sem corrida, o par `delete + rename` cria uma janela não-atômica suscetível a encerramento do app pelo sistema operacional.
3. **Verificação destrutiva pré-commit e falta de serialização bidirecional por `picoId`**: `downloadIsolateMain` chama `validateExistingTmpFile` (que deleta o arquivo em divergência de SHA-256) diretamente sobre mídias já commitadas em `downloads/<picoId>/`, e a Fase 2 não registra os picos em atualização para coordenar com `downloadCrag` quando a Fase 2 começa primeiro.

> **Governança PEA (Princípio XII):** Dispensa explícita de PEA — trata-se de correção de defeito técnico crítico (*bugfix* / issue `ARESTA-APP-R` do Sentry) que preserva integralmente o produto atual e os contratos de `aresta_api`, sem introduzir nova funcionalidade de usuário nem alterar rotas/DTOs/Protobufs.

## What Changes

- **Serialização de ciclo completo do `syncIndex` (Fase 1 + Fase 2) em `SyncService`**:
  - Garantir que exista no máximo **um ciclo de sincronização (Fase 1 + Fase 2)** ativo por vez (*single-flight*).
  - Chamadas comuns (`forceBypassCache: false`) que chegarem enquanto a Fase 1 já terminou e a Fase 2 ainda está rodando retornam imediatamente (mantendo o retorno rápido para `downloadCrag`, deep links e `getCroqui`) e compartilham a mesma `tarefaMidiasEmSegundoPlano` em voo, promovendo `lastSyncWasAuto = false` quando acionadas manualmente.
  - Chamadas com `forceBypassCache: true` (Live Reload, "Sincronizar Serving", troca de modo) durante um ciclo ativo são serializadas em **uma única rodada pendente coalescida**, iniciando somente após a conclusão da Fase 2 corrente.
  - A retentativa interna da Fase 2 por divergência de integridade passa a executar dentro do mesmo ciclo serializado, evitando deadlock e garantindo continuidade da trava até o término efetivo.
- **Serialização bidirecional estrita por `picoId` entre Fase 2 e `downloadCrag`**:
  - Registrar os picos atualmente sob atualização/commit na Fase 2 para que `downloadCrag` aguarde e reutilize a atualização em voo daquele pico (e evitar deadlock quando `downloadCrag` precisa de `forceBypassCache` durante uma Fase 2 ativa).
- **Commit verdadeiramente atômico e *Fail-Fast* em `SyncStorage.applyAtomicFileUpdates`**:
  - Validar previamente a existência de todos os arquivos `.tmp` antes de alterar qualquer destino; se algum `.tmp` estiver ausente, reportar ao Sentry via `AppLogger.instance.logError` e lançar `FileSystemException` preservando integralmente todos os arquivos finais existentes.
  - Remover o `finalFile.delete()` prévio e utilizar substituição direta por `tmpFile.rename(finalFile.path)`.
  - Promover mídias e arquivos auxiliares antes de `compilado.binarypb`, deixando `compilado.binarypb` por último em cada lote de commit e impedindo que um destino recém-promovido seja excluído na etapa de limpeza.
- **Verificação somente-leitura de integridade em `SyncStorage` e `sync_isolate.dart`**:
  - Adicionar método `verificarIntegridadeArquivoExistente` (somente leitura, nunca deleta o arquivo) em `SyncStorage` e utilizá-lo em `downloadIsolateMain` ao inspecionar mídias já commitadas em `downloads/<picoId>/`, reservando `validateExistingTmpFile` exclusivamente para arquivos `.tmp`.
- **Observabilidade e cobertura de testes 100% em TDD**:
  - Proteger a Fase 2 com tratamento explícito de exceções inesperadas reportando ao Sentry via `AppLogger.instance.logError` (sem falhas silenciosas).
  - Migrar/espelhar `sync_armazenamento_test.dart` em `frontend/test/services/http/sync_armazenamento_test.dart` e adicionar testes comportamentais de regressão em `sync_armazenamento_test.dart`, `sync_service_test.dart` e `sync_isolate_test.dart`, além de atualizar `frontend/lib/services/http/README.md`.

## Capabilities

### New Capabilities

<!-- Nenhuma nova capacidade de produto; todos os requisitos pertencem a capacidades existentes. -->

### Modified Capabilities

- `sincronizacao-cache-croquis`: Adicionar requisitos de serialização do ciclo completo de `syncIndex` (Fase 1 + Fase 2), commit atômico *Fail-Fast* sem deleção prévia de destino (promovendo `compilado.binarypb` por último), verificação somente-leitura de mídias já persistidas em `downloadIsolateMain` e coordenação bidirecional por `picoId` entre Fase 2 e `downloadCrag`.
- `data-sync-feedback`: Refinar o requisito de `Feedback Contextual de Sincronização` para garantir promoção coerente de `lastSyncWasAuto` quando uma sincronização manual se acopla a uma Fase 2 automática já em andamento (evitando feedback duplicado ou divergente).

## Impact

- **Código de produção**:
  - `frontend/lib/services/http/sync_armazenamento.dart`
  - `frontend/lib/services/http/sync_isolate.dart`
  - `frontend/lib/services/http/sync_service.dart`
  - `frontend/lib/services/http/README.md`
- **Testes**:
  - `frontend/test/services/http/sync_armazenamento_test.dart` (espelho 1:1 migrado de `frontend/test/services/sync_armazenamento_test.dart`)
  - `frontend/test/services/http/sync_service_test.dart`
  - `frontend/test/services/http/sync_isolate_test.dart`
- **Observabilidade / Issues**:
  - Corrige a causa raiz da issue `ARESTA-APP-R` no Sentry (`SyncStorage.applyAtomicFileUpdates` — `PathNotFoundException` / `errno = 2`) e da perda silenciosa de `compilado.binarypb` em updates concorrentes.
- **Contratos / APIs**:
  - Nenhuma alteração em `aresta_api`, `aresta_backend`, schemas Protobuf ou rotas HTTP.
