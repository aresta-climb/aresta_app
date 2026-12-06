# Design

## Context

Conforme detalhado em `proposal.md`, `SyncService._syncThumbnails` e `downloadIsolateMain` (`sync_isolate.dart`) hoje disparam todas as transferências de um lote de uma só vez via `Future.wait`, validam SHA-256 relendo do disco o `.tmp` que acabaram de gravar e tratam qualquer falha booleana (`hasErrors` / `null`) como possível cache obsoleto da CDN, disparando uma segunda rodada completa com `forceBypassCache: true`.

Restrições arquiteturais do projeto (`AGENTS.md`):
- Reutilização obrigatória do pool Keep-Alive centralizado em `ClienteHttpAresta` (nenhum import direto de `package:http` fora de `cliente_http_aresta.dart`).
- Simplicidade e anti-abstração: evitar pacotes externos de fila/pool ou classes puramente organizacionais.
- Preservar compatibilidade total da injeção de `ClienteHttpAresta` em `SyncService` e do isolamento de memória em `SyncIsolate`.

## Goals / Non-Goals

**Goals:**
- Limitar a pressão simultânea de sockets TCP/TLS e buffers `Uint8List` em RAM a no máximo 4 downloads em paralelo por lote, com aborto imediato da fila restante ao detectar queda de conectividade.
- Eliminar I/O redundante de releitura pós-escrita validando SHA-256 em memória antes de salvar `.tmp`.
- Garantir que `forceBypassCache: true` só seja acionado quando houver sintoma real de índice local obsoleto (divergência de SHA-256 ou HTTP `4xx` como `404`).

**Non-Goals:**
- Alterar o formato dos manifestos `indice.binarypb` ou `compilado.binarypb`.
- Introduzir agendamento nativo de SO (`WorkManager` / `BGTaskScheduler`) para a sincronização leve do índice.

## Decisions

### 1. Resultado tipado `ResultadoDownloadArquivo` em `SyncNetwork`
- **Escolha:** Criar uma `sealed class ResultadoDownloadArquivo` em `sync_rede.dart` com três variantes explícitas em português:
  - `DownloadArquivoSucesso(Uint8List bytes)`
  - `DownloadArquivoFalhaConectividade()` (quando `_executeWithRetries` retorna `null` por exceção de socket/timeout ou quando o servidor retorna status transitório `502`/`503`/`504`/`429`)
  - `DownloadArquivoFalhaServidor(int statusCode)` (quando o servidor responde status definitivo não-200, como `404`)
  O método `baixarArquivoComDiagnostico(String url, {int retries = 3})` passa a ser usado por `SyncService`, mantendo `downloadFile` delegando para ele a fim de preservar consumidores que só precisam de `Uint8List?` (como download completo de `catalogo.db`).
- **Alternativa descartada:** Lançar exceções customizadas em `downloadFile`. Descartada porque `SyncService` trata quedas de rede como fluxo esperado de controle (não excepcional) e `sealed class` força exaustividade em tempo de compilação (`switch`).

### 2. Executor enxuto de concorrência limitada (`limiteConcorrencia = 4`) com curto-circuito
- **Escolha:** Implementar uma função utilitária enxuta compartilhável entre `sync_service.dart` e `sync_isolate.dart` (ex.: em `sync_rede.dart` ou função pura reutilizada sem dependências de UI) que consome um índice compartilhado `proximoIndice` com até `4` workers assíncronos concorrentes e interrompe a retirada de novos itens assim que um predicado `deveAbortarFila` sinalizar falha de conectividade.
- **Por que `4`?** Em redes móveis (`4G`/`5G` com latência alta) e aparelhos `device.class: low` (~3–4 GB RAM), 4 fluxos sobre o mesmo pool Keep-Alive saturam a banda disponível sem multiplicar handshakes TLS nem alocar dezenas de buffers simultâneos.
- **Alternativa descartada:** Adicionar dependência externa (`pool`). Descartada pelo Princípio VI (*Simplicidade e Anti-Abstração*): o laço com `4` workers em Dart puro tem menos de 25 linhas e zero dependências.

### 3. Validação SHA-256 em memória pré-escrita
- **Escolha:** Em `_downloadFileAtomic` (`sync_service.dart`) e `downloadAtomic` (`sync_isolate.dart`), calcular `sha256.convert(bytes).toString()` sobre o buffer já presente em RAM imediatamente após o HTTP `200`. Se divergir de `expectedHash`, registrar o diagnóstico de integridade (`teveDivergenciaIntegridade = true`) e retornar falha **sem tocar no disco**. Só gravar `saveTmpFile` após a aprovação do hash. `SyncStorage.validateExistingTmpFile` permanece dedicado exclusivamente à verificação inicial de arquivos `.tmp` remanescentes em disco.

### 4. Propagação de `teveDivergenciaIntegridade` e `teveFalhaConectividade` até `SyncService`
- **Escolha:**
  ```mermaid
  flowchart TD
      A["Download de miniatura ou croqui falha"] --> B{"Causa da falha"}
      B -->|"SHA-256 divergente ou HTTP 4xx (ex: 404)"| C["teveDivergenciaIntegridade = true"]
      B -->|"SocketException, ClientException, Timeout ou HTTP 5xx/429"| D["teveFalhaConectividade = true"]
      C --> E{"forceBypassCache já ativo?"}
      E -->|"Não"| F["Executa 1 retry syncIndex(forceBypassCache: true)"]
      E -->|"Sim"| G["syncStatus = SyncStatus.error"]
      D --> H["Suprime forceBypassCache<br/>Preserva índice local e .tmp válidos<br/>syncStatus = SyncStatus.offline"]
  ```
  - Em `DownloadIsolateResult`, adicionar `final bool teveDivergenciaIntegridade` e `final bool teveFalhaConectividade` (com padrão `false`).
  - Em `_SyncUpdates`, propagar `teveDivergenciaIntegridade` e `teveFalhaConectividade` via `merge`.
  - Em `_executarAtualizacaoMidiasEmSegundoPlano` e `_executarDownloadCrag`: acionar `syncIndex(..., forceBypassCache: true)` somente quando `!forceBypassCache && globalUpdates.teveDivergenciaIntegridade` (ou `updates.teveDivergenciaIntegridade` em `downloadCrag`). Se houve apenas `teveFalhaConectividade`, encerrar sem rebuscar o índice e definir `syncStatus.value = SyncStatus.offline` na Fase 2.

## Risks / Trade-offs

- **[Curto-circuito em falha isolada de socket]** → Como cada arquivo individual já executa até 3 tentativas locais antes de reportar `DownloadArquivoFalhaConectividade`, uma oscilação pontual de pacote é absorvida pelo retry individual; o curto-circuito da fila só dispara quando a rede está efetivamente indisponível por vários segundos consecutivos.
- **[Preservação de `.tmp` parciais do lote]** → Caso o lote aborte na metade por queda de rede, os arquivos `.tmp` das primeiras miniaturas ficam gravados em disco sem `rename` (mantendo atomicidade com o índice antigo), mas na próxima sincronização `validateExistingTmpFile` os valida instantaneamente sem novo tráfego HTTP.
