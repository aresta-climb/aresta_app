# Tasks

## 1. Diagnóstico Tipado e Executor de Concorrência Limitada em `SyncNetwork`

- [x] 1.1 Escrever testes comportamentais em `frontend/test/services/http/sync_rede_test.dart` cobrindo `baixarArquivoComDiagnostico` (`DownloadArquivoSucesso`, `DownloadArquivoFalhaConectividade` para erros de socket/timeout/`5xx`/`429` e `DownloadArquivoFalhaServidor` para `404`/`4xx`) e o executor de concorrência limitada (`limite = 4`) com curto-circuito de fila, verificando a falha inicial (*Red*) via `flutter test test/services/http/sync_rede_test.dart`.
- [x] 1.2 Implementar `ResultadoDownloadArquivo`, `baixarArquivoComDiagnostico` e `executarLoteComConcorrenciaLimitada` em `frontend/lib/services/http/sync_rede.dart` e validar aprovação integral (*Green*) via `flutter test test/services/http/sync_rede_test.dart`.

## 2. Concorrência, Validação em Memória e Classificação de Falhas no `SyncIsolate`

- [x] 2.1 Escrever testes comportamentais com micro-servidor HTTP local em `frontend/test/services/http/sync_isolate_test.dart` validando limite máximo de 4 conexões simultâneas, rejeição SHA-256 em memória sem deixar `.tmp` inválido em disco, curto-circuito da fila em queda de conectividade preservando `.tmp` válidos e preenchimento de `teveDivergenciaIntegridade`/`teveFalhaConectividade` em `DownloadIsolateResult`, verificando a falha inicial (*Red*) via `flutter test test/services/http/sync_isolate_test.dart`.
- [x] 2.2 Atualizar `frontend/lib/services/http/sync_isolate.dart` para validar SHA-256 em memória antes de `saveTmpFile`, usar concorrência limitada a 4 com curto-circuito de rede e propagar `teveDivergenciaIntegridade` e `teveFalhaConectividade`, validando aprovação (*Green*) via `flutter test test/services/http/sync_isolate_test.dart`.

## 3. Otimização de `_syncThumbnails` e Retentativa Seletiva de `forceBypassCache` em `SyncService`

- [x] 3.1 Escrever testes comportamentais em `frontend/test/services/http/sync_service_test.dart` validando: (a) teto de 4 downloads concorrentes e curto-circuito em queda de rede em `_syncThumbnails` preservando `.tmp` já baixados; (b) validação SHA-256 em memória sem gravar `.tmp` corrompido; (c) supressão de `syncIndex(forceBypassCache: true)` e transição para `SyncStatus.offline` quando a falha for de conectividade; e (d) acionamento de `forceBypassCache: true` apenas quando houver divergência SHA-256 ou HTTP `404`, verificando a falha inicial (*Red*) via `flutter test test/services/http/sync_service_test.dart`.
- [x] 3.2 Atualizar `frontend/lib/services/http/sync_service.dart` e `frontend/lib/services/http/README.md` com o novo fluxo de concorrência, validação em memória e retentativa seletiva de bypass de cache, validando aprovação (*Green*) em `flutter test test/services/http/sync_service_test.dart` e `flutter test test/services/sync_service_test.dart`.

## 4. Verificação de Integração e Qualidade Estática

- [x] 4.1 Executar `flutter analyze --fatal-infos --fatal-warnings` e a suíte completa de serviços HTTP e arquitetura (`flutter test test/services/http/ test/services/sync_service_test.dart test/arquitetura/`) confirmando zero avisos e 100% de aprovação comportamental.

## Workflow follow-up

- Sincronizar a delta spec `sincronizacao-cache-croquis` na especificação principal e arquivar a change `otimizar-concorrencia-e-retentativas-sync`.
- Realizar commit em português brasileiro e push para a branch remota.
