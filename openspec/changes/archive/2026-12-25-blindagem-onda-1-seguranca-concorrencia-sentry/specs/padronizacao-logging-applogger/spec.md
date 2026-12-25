# padronizacao-logging-applogger Specification

## ADDED Requirements

### Requirement: Inicialização Antecipada do Sentry no Cold Start com Redação de Dados Sensíveis
`SentryFlutter.init` MUST envolver todo o cold start logo após `WidgetsFlutterBinding.ensureInitialized()` com `sendDefaultPii = false`, `attachViewHierarchy = false` e filtro `beforeSend`/`beforeBreadcrumb` (aplicado também ao isolate do WorkManager em `configurarOpcoesSentrySegundoPlano`) que mascara JWTs, `refresh_token`, e-mails e códigos de prévia, restringindo telemetria de deep link a `utm_*`.

#### Scenario: Exceção durante inicialização de armazenamento no cold start é capturada pelo Sentry
- **WHEN** ocorre um erro inesperado durante a inicialização dos repositórios locais ou migração na partida a frio antes de `runApp`
- **THEN** o Sentry já inicializado MUST receber o evento com `StackTrace` completo

#### Scenario: Evento de erro contendo token Bearer, e-mail ou código de prévia é higienizado antes do envio
- **WHEN** uma exceção contendo `Bearer eyJ...`, `refresh_token=...`, e-mail de usuário ou URL `previa.arestaclimb.com/K9X2-P83A` é capturada
- **THEN** o callback `beforeSend` MUST mascarar os segredos e dados pessoais antes da transmissão do evento ao servidor do Sentry

## MODIFIED Requirements

### Requirement: Inspeção de Códigos de Status HTTP na Classificação de Desconexão
`AppLogger.isFalhaConexaoOuTimeout` MUST remover hashes hexadecimais (32–64 chars) antes da análise textual e retornar `true` apenas para transporte puro ou códigos HTTP transitórios (`408`, `429`, `502`, `503`, `504`) em contexto explícito de status HTTP, retornando `false` para `400`/`401`/`403`/`404`/`422`/`500` e erros de domínio.

#### Scenario: HttpException contendo erro HTTP 400 ou 500 não é rebaixada para aviso offline
- **WHEN** `AppLogger.isFalhaConexaoOuTimeout` recebe uma `HttpException` ou exceção de serviço contendo status HTTP `400`, `401`, `403`, `404`, `422` ou `500` (ex.: `HttpException: Falha ao autenticar no Supabase (400): provider_disabled`)
- **THEN** o método MUST retornar `false`, garantindo que a falha seja enviada como erro real com `StackTrace` ao Sentry e ao Crashlytics

#### Scenario: HttpException pura de transporte ou com código HTTP transitório retorna verdadeiro
- **WHEN** `AppLogger.isFalhaConexaoOuTimeout` recebe uma `HttpException('Connection closed before full header was received')` sem código HTTP ou com status HTTP transitório explícito (`HTTP 502`, `status 503`, `erro 504`, `429 Too Many Requests`)
- **THEN** o método MUST retornar `true`, permitindo o rebaixamento para `logAviso`

#### Scenario: Falha de checksum ou HTTP 404 com URL contendo dígitos 502/503/504/429 dentro de hash SHA-256 não é suprimida
- **WHEN** `AppLogger.isFalhaConexaoOuTimeout` recebe uma falha de verificação SHA-256 ou erro `HTTP 404`/`500` cuja URL contém `?v=a1b2504c9d...` ou `?v=f0429e502a...`
- **THEN** o método MUST ignorar os dígitos contidos no hash hexadecimal e retornar `false`, reportando o erro real ao Sentry
