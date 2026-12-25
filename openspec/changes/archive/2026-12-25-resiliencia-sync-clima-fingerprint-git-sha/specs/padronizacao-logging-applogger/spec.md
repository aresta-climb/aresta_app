# Spec Delta

## ADDED Requirements

### Requirement: Agrupamento Estável por Fingerprint no `AppLogger` e no Escopo do Sentry
O `AppLogger` SHALL aceitar um parâmetro opcional `List<String>? fingerprint` em `logError`, `logCrash`, `logFalhaSyncOuDownload` e `configurarEscopoSentry` (aplicando `scope.fingerprint` quando não vazio) e SHALL prover o gerador puro `AppLogger.gerarFingerprintFalhaSync` baseado em serviço, tipo da exceção, `host + path` sem query string e status HTTP.

#### Scenario: Mesmo erro HTTP disparado por ViewModels distintos produz o mesmo fingerprint no Sentry
- **WHEN** `AppLogger.instance.logFalhaSyncOuDownload` é invocado com `fingerprint: AppLogger.gerarFingerprintFalhaSync(servico: 'servico-clima-altimetria', error: HttpException('Erro HTTP 404', uri: Uri.parse('https://api.exemplo/rest/v1/recurso?slot=eq.atual')))` a partir de diferentes pilhas de chamada
- **THEN** `AppLogger.configurarEscopoSentry` DEVE configurar `scope.fingerprint` com `['servico-clima-altimetria', 'HttpException', 'api.exemplo/rest/v1/recurso', 'http-404']` (ignorando a query string), garantindo agrupamento único no Sentry.

#### Scenario: Omissão de fingerprint preserva agrupamento padrão do Sentry
- **WHEN** `AppLogger.configurarEscopoSentry` é invocado sem `fingerprint` ou com lista vazia
- **THEN** o escopo do Sentry NÃO DEVE sobrescrever `scope.fingerprint`.

### Requirement: Rastreabilidade de Commit (`git_sha` e `git_commit_data`) nos Eventos do Sentry
A inicialização do Sentry (`inicializacao_app.dart`) SHALL resolver `git_sha` e `git_commit_data` priorizando `--dart-define=GIT_SHA` / `--dart-define=GIT_COMMIT_DATA` (injetados pelos workflows de release Android e iOS) com fallback automático para metadados de build nativos no Android (`obterMetadadosBuild` via `BuildConfig`, incluindo `-dirty` em working tree local sujo), anexando-os como tags em `beforeSend` sem alterar `options.release`.

#### Scenario: `--dart-define` prevalece sobre canal nativo e injeta tags `git_sha` e `git_commit_data` no Sentry
- **WHEN** `resolverMetadadosCommitBuild` recebe `shaDefinido` não vazio (ex.: `636793c9`) e `dataDefinida` (`2026-12-24`) e esses valores são passados para `configurarOpcoesInicializacaoSentry`
- **THEN** o canal nativo NÃO DEVE ser consultado, `options.release` permanece inalterado e `options.beforeSend` DEVE anexar as tags `git_sha: '636793c9'` e `git_commit_data: '2026-12-24'` ao evento Sentry.

#### Scenario: Build local Android sem `--dart-define` resolve `git_sha` e `git_commit_data` pelo canal nativo
- **WHEN** `resolverMetadadosCommitBuild` executa sem `--dart-define` e o canal `app.escalada.croquis/ciclo_vida` responde `obterMetadadosBuild` com `{'gitSha': '636793c9-dirty', 'gitCommitData': '2026-12-25'}`
- **THEN** os valores retornados DEVEM ser propagados para as tags `git_sha` e `git_commit_data` do Sentry, tolerando ausência do plugin nativo em plataformas sem handler.
