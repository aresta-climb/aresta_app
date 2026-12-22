## MODIFIED Requirements

### Requirement: Resumos Agregados de Sincronização Não Devem Gerar Falsos Erros de Rede
Os logs agregados da Fase 2 (`_executarAtualizacaoMidiasEmSegundoPlano`) e os tratadores de falha de `ArmazemArtefatoSha256.baixarParaTmpValidado` MUST utilizar `logAviso` em português refletindo o diagnóstico tipado (conectividade ou status HTTP) e `logFalhaSyncOuDownload` em exceções, delegando `logError`/`logCrash` aos pontos de falha individual ou definitiva (`tratarErroDownloadIsolate`, `SyncNetwork.baixarArquivoComDiagnostico`, SHA-256 em `baixarParaTmpValidado` e divergência persistente pós-bypass em `SyncDinamicoService`).

#### Scenario: Queda de conexão durante a Fase 2 de atualização em segundo plano
- **WHEN** um ou mais picos ou miniaturas falharem durante `_executarAtualizacaoMidiasEmSegundoPlano` devido a queda de conexão ou bloqueio de rede em segundo plano pelo sistema operacional
- **THEN** os resumos `[SyncService] Falha na atualização de ...`, `[SyncService] Falha definitiva na sincronização...` e os avisos de `ArmazemArtefatoSha256.baixarParaTmpValidado` são registrados em português via `AppLogger.instance.logAviso`, sem gerar eventos `level: error` ou `level: fatal` no Sentry.

#### Scenario: Erro HTTP definitivo do servidor em `baixarParaTmpValidado` registra aviso contextual com status HTTP em português
- **WHEN** `ArmazemArtefatoSha256.baixarParaTmpValidado` recebe `DownloadArquivoFalhaServidor(statusCode)` após `SyncNetwork.baixarArquivoComDiagnostico` registrar o erro HTTP
- **THEN** `baixarParaTmpValidado` registra breadcrumb contextual via `AppLogger.instance.logAviso` em português informando o código HTTP real (sem o texto legado em inglês `(null returned)`).
