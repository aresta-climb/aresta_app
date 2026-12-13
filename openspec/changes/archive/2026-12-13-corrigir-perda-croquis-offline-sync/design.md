# Design

## Context

Veja `proposal.md` para a motivação completa e a evidência de produção (`ARESTA-APP-R`).

No estado atual de `frontend/lib/services/http/`:
- `SyncService.syncIndex()` divide a sincronização em Fase 1 (download de `indice.binarypb` + sync de `catalogo.db`) e Fase 2 (`_executarAtualizacaoMidiasEmSegundoPlano`, que atualiza thumbnails, baixa deltas de croquis offline em `Isolate`, aplica `applyAtomicFileUpdates`, atualiza metadados e só então grava `indice.binarypb` e `.etag`).
- `_activeSyncFuture` é limpo ao fim da Fase 1, deixando a janela inteira da Fase 2 desprotegida contra chamadas concorrentes de `syncIndex()`.
- `SyncStorage.applyAtomicFileUpdates()` chama `finalFile.delete()` antes de `tmpFile.exists()` e `tmpFile.rename(finalFile.path)`, destruindo silenciosamente o destino se `.tmp` já tiver sido consumido por outra execução ou se o processo for encerrado no meio.
- `downloadIsolateMain()` reutiliza `SyncStorage.validateExistingTmpFile()` sobre mídias já commitadas em `/downloads/<picoId>/`, removendo o arquivo real quando o hash difere antes de o download novo concluir.

## Goals / Non-Goals

**Goals:**
- Garantir o invariante de que **nenhuma atualização de dados ou sincronização concorrente pode deletar ou corromper um croqui offline já baixado**.
- Assegurar **no máximo um ciclo completo de `syncIndex` (Fase 1 + Fase 2)** ativo por vez (*single-flight*), preservando o retorno rápido da Fase 1 para fluxos não-bloqueantes (`downloadCrag`, `getCroqui`, `LocalizadorDestinoUid`).
- Garantir serialização estrita e bidirecional por `picoId` entre Fase 2 e `downloadCrag`, livre de deadlocks.
- Tornar `SyncStorage.applyAtomicFileUpdates` genuinamente atômico, ordenado (mídias antes de `compilado.binarypb`) e *Fail-Fast* com reporte ao Sentry via `AppLogger`.
- Eliminar qualquer deleção destrutiva de arquivos reais antes do commit em `downloadIsolateMain`.

**Non-Goals:**
- Alterar o protocolo HTTP, schemas Protobuf em `aresta_api`, estrutura de diretórios `/downloads/<picoId>/` ou comportamento visual de botões na UI.
- Implementar migração automática de pastas caso o `id` (slug) de um croqui venha a ser renomeado no servidor (fora do escopo deste bugfix).

## Decisions

### 1. Ciclo *Single-Flight* em `SyncService` com 1 Slot Enfileirado para `forceBypassCache`

```mermaid
stateDiagram-v2
    [*] --> Ocioso
    Ocioso --> Fase1: syncIndex()
    Fase1 --> Ocioso: 304 / Offline / Erro
    Fase1 --> Fase2: 200 OK (dispara background e libera Fase 1)
    Fase2 --> Fase2: syncIndex(bypass=false) retorna imediato e compartilha Fase 2
    Fase2 --> Fase2: retry interno de integridade (mesmo ciclo)
    Fase2 --> AguardandoBypass: chegou syncIndex(bypass=true)
    AguardandoBypass --> Fase1: Fase 2 anterior terminou (1 rodada coalescida)
    Fase2 --> Ocioso: Fase 2 terminou sem bypass pendente
```

- **Escolha:** Introduzir controle explícito `_fase2EmAndamento` aliado a `_activeSyncFuture` e a um único futuro coalescido `_syncBypassPendenteFuture` para pedidos com `forceBypassCache: true`.
  - Chamadas com `forceBypassCache: false`:
    - Se `_activeSyncFuture != null`: acoplam-se a `_activeSyncFuture` (e promovem `lastSyncWasAuto = false` se `auto == false`).
    - Se `_fase2EmAndamento == true`: promovem `lastSyncWasAuto = false` se `auto == false` e retornam `Future.value(<String>[])` imediatamente, mantendo `tarefaMidiasEmSegundoPlano` apontando para a Fase 2 em curso.
  - Chamadas com `forceBypassCache: true`:
    - Se houver Fase 1 ou Fase 2 em curso, aguardam sua conclusão em `_syncBypassPendenteFuture` (múltiplos pedidos concorrentes de bypass compartilham esse único slot) e só então iniciam um novo ciclo limpo.
  - Retentativa interna da Fase 2 por divergência de integridade:
    - Invoca `_executarSyncIndex(..., retentativaInterna: true)` diretamente dentro da própria Fase 2 (que executa a nova Fase 1 + Fase 2 de forma sequencial dentro do mesmo ciclo), mantendo `_fase2EmAndamento = true` sem reentrar no lock público e eliminando qualquer possibilidade de deadlock.
- **Alternativa rejeitada:** Fazer `syncIndex()` bloquear até Fase 1 + Fase 2 terminarem. Rejeitada porque quebraria o requisito de retorno rápido (`downloadCrag` e deep links ficariam travados por vários segundos durante updates de outros picos) e exigiria alterar todos os chamadores.

### 2. Serialização Bidirecional por `picoId` Livre de Deadlocks

- **Escolha:** Manter `_downloadsPorPicoAtivos` (para coalescer múltiplos `downloadCrag` e permitir que a Fase 2 aguarde um `downloadCrag` que já começou) e adicionar `_atualizacoesFase2PorPico` (`Map<String, Future<bool>>` controlado por `Completer<bool>` por pico da Fase 2, liberado apenas no `finally` após o commit em disco da Fase 2).
  - Quando `downloadCrag(id)` chega após a Fase 2 já ter iniciado a atualização de `id`, ele aguarda `_atualizacoesFase2PorPico[id]`: se a Fase 2 concluir o commit com sucesso (`true`), reutiliza o resultado e atualiza o dataset/telemetria sem disparar um segundo `Isolate`; se a Fase 2 falhar (`false`), `downloadCrag` prossegue isoladamente após a Fase 2 já ter liberado o pico.
  - Quando `downloadCrag(id)` começou primeiro (podendo estar sendo aguardado pela Fase 2) e precisa refazer o índice por divergência de integridade (`teveDivergenciaIntegridade`), se `_fase2EmAndamento == true` ele consulta apenas a busca fresca do índice (`_recarregarIndiceBypassEmMemoria()`) em vez de aguardar a Fase 2 via `syncIndex(forceBypassCache: true)` — quebrando o único ciclo possível de espera circular (`Fase 2 → downloadCrag → syncIndex(bypass) → Fase 2`).
- **Alternativa rejeitada:** Rejeitar `downloadCrag` com erro enquanto a Fase 2 roda. Rejeitada porque degrada a UX quando o usuário pede download de um pico manualmente.

### 3. Commit Atômico Direto e *Fail-Fast* em `SyncStorage.applyAtomicFileUpdates`

- **Escolha:**
  1. **Pré-validação *Fail-Fast***: verificar `await File(tmpPath).exists()` para todas as chaves de `filesToRename` **antes** de executar qualquer `rename` ou `delete`. Se algum `.tmp` estiver ausente, registrar via `AppLogger.instance.logError` com `StackTrace.current` e lançar `FileSystemException`, preservando 100% dos arquivos finais existentes.
  2. **Ordenação segura**: promover primeiro todos os arquivos que não sejam `compilado.binarypb` (miniaturas e mídias do croqui) e promover `compilado.binarypb` por último, garantindo que o marcador de croqui baixado nunca aponte para mídias ainda ausentes.
  3. **Substituição atômica sem `delete()` prévio**: chamar `await tmpFile.rename(finalFile.path)` diretamente (substituição atômica em POSIX/Android/iOS e `MoveFileExW(..., MOVEFILE_REPLACE_EXISTING)` na VM Dart no Windows), criando diretório pai apenas se necessário.
  4. **Limpeza protegida**: executar `filesToDelete` somente após todas as renomeações, ignorando qualquer caminho que pertença ao conjunto de destinos recém-promovidos.
- **Alternativa rejeitada:** Manter `if (finalFile.exists()) delete()` apenas invertendo a ordem do `if (tmpFile.exists())`. Rejeitada porque ainda deixaria janela não-atômica em caso de encerramento abrupto pelo SO entre `delete()` e `rename()`.

### 4. Verificação Somente-Leitura de Hash em `SyncStorage` e `sync_isolate.dart`

- **Escolha:** Adicionar `SyncStorage.verificarIntegridadeArquivoExistente(String caminhoArquivo, String expectedSha256Hash)` que apenas compara o SHA-256 sem jamais deletar o arquivo, e utilizá-lo em `downloadIsolateMain` ao checar `$picoDirPath/$localPath`. `validateExistingTmpFile` permanece dedicado a arquivos `.tmp` retomáveis.

### 5. Observabilidade e Espelhamento 1:1 de Testes

- Envolver `_executarAtualizacaoMidiasEmSegundoPlano` em `try/catch/finally` para que qualquer falha inesperada (ex.: erro de I/O no commit) seja reportada via `AppLogger.instance.logError`, ajuste `syncStatus.value = SyncStatus.error` e **sempre** libere `_fase2EmAndamento` e `_atualizacoesFase2PorPico`.
- Migrar `frontend/test/services/sync_armazenamento_test.dart` para o caminho espelhado 1:1 `frontend/test/services/http/sync_armazenamento_test.dart`, atualizando o teste legado que aceitava `.tmp` ausente silenciosamente para validar o novo contrato *Fail-Fast* (Princípios III, VII e VIII).

## Risks / Trade-offs

- **Teste legado em `sync_armazenamento_test.dart` passava um `.tmp` inexistente esperando no-op** → Mitigação: o comportamento anterior era exatamente o bug de engolimento silencioso; o teste será atualizado para exigir `FileSystemException` e preservação do arquivo de destino (Princípio VII — Regra do Escoteiro).
- **Chamadores que confiam em `syncIndex(auto: false)` retornar apenas após a Fase 2** → Mitigação: o contrato de duas fases (`await syncIndex()` + `await tarefaMidiasEmSegundoPlano`) é mantido 100% compatível com todos os chamadores atuais (`handleManualSync`, `handleSyncServing`, `executarMigracao`, `conectarEditor`, `DeepLinkNavigatorService`).
- **Erro de I/O no meio de múltiplos `rename` em lote** → Mitigação: pré-validação de todos os `.tmp` antes do primeiro `rename` + promoção de `compilado.binarypb` por último reduzem drasticamente qualquer chance de estado parcial; caso ocorra falha de disco inesperada, `indice.binarypb` e `.etag` não são persistidos e o erro vai ao Sentry, garantindo nova tentativa na próxima sincronização.
