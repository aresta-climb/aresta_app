# Proposal

## Why

Atualmente, a etapa em segundo plano de sincronização (`_syncThumbnails` em `SyncService` e `downloadIsolateMain` em `SyncIsolate`) dispara todas as requisições de download simultaneamente via `Future.wait` irrestrito, relê do disco os arquivos `.tmp` recém-gravados para validar SHA-256 e força uma segunda execução completa com `forceBypassCache: true` em qualquer falha — mesmo quando a causa foi puramente queda de conectividade ou suspensão de rede pelo sistema operacional em segundo plano (`paused`), gerando tempestades de sockets, retentativas inúteis e pressão de memória (`LOW_MEMORY`) em aparelhos de entrada.

## What Changes

- Introduzir resultado tipado de download em `SyncNetwork` (`ResultadoDownloadArquivo`) para distinguir explicitamente sucesso (`bytes`), falha de conectividade/transiente (`SocketException`, `ClientException`, timeout, HTTP `5xx`/`429`) e falha de servidor/integridade (HTTP `4xx` como `404`).
- Limitar a concorrência de downloads de mídias e miniaturas (`_syncThumbnails` e `SyncIsolate`) a no máximo **4 transferências simultâneas** com **curto-circuito imediato de lote**: ao detectar falha definitiva de conectividade em um item, interromper a abertura de novos sockets para os itens restantes da fila e preservar os arquivos `.tmp` já validados em disco para retomada futura.
- Validar o checksum SHA-256 diretamente em memória (`sha256.convert(bytes)`) antes de gravar o arquivo `.tmp` em `_downloadFileAtomic` e `SyncIsolate`, eliminando a releitura redundante de disco pós-escrita e impedindo gravação de arquivos corrompidos.
- Restringir o acionamento automático de `syncIndex(..., forceBypassCache: true)` (tanto na Fase 2 de `syncIndex` quanto em `downloadCrag`) exclusivamente aos casos em que houver **divergência real de integridade ou ausência do artefato na origem** (SHA-256 divergente ou HTTP `404`/`4xx`), suprimindo a segunda rodada de sincronização em falhas de conectividade e atualizando `syncStatus` para `SyncStatus.offline` quando aplicável.

## Capabilities

### New Capabilities

### Modified Capabilities
- `sincronizacao-cache-croquis`: Adicionar requisitos de controle de concorrência com curto-circuito em queda de conectividade, validação SHA-256 em memória pré-escrita de `.tmp` e restrição de retentativa com `forceBypassCache` apenas para divergências reais de integridade/cache obsoleto.

## Impact

- Código afetado: `frontend/lib/services/http/sync_rede.dart`, `frontend/lib/services/http/sync_service.dart`, `frontend/lib/services/http/sync_isolate.dart` e documentação `frontend/lib/services/http/README.md`.
- Testes espelhados afetados: `frontend/test/services/http/sync_rede_test.dart`, `frontend/test/services/http/sync_isolate_test.dart`, `frontend/test/services/http/sync_service_test.dart` e `frontend/test/services/sync_service_test.dart`.
- Sem novas dependências externas e sem mudanças de schema Protobuf ou banco SQLite.
