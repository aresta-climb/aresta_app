# Spec Delta — padronizacao-logging-applogger

## MODIFIED Requirements

### Requirement: Suporte a Mensagens Informativas e Breadcrumbs
O `AppLogger` SHALL fornecer `logInfo` e `logAviso` em português brasileiro, exigindo em `logAviso` os parâmetros nomeados `origem` e `acao` em `snake_case`. Em debug imprimem no console; em release registram breadcrumbs no Crashlytics e no Sentry sem abrir issues de erro.

#### Scenario: Registro de log informativo em modo debug
- **WHEN** `AppLogger.instance.logInfo("Mensagem informativa")` for chamado em ambiente com debug ativado
- **THEN** o sistema DEVE emitir a mensagem formatada para o console local utilizando o prefixo informativo.

#### Scenario: Registro de breadcrumbs em modo release
- **WHEN** `AppLogger.instance.logInfo("Sincronização iniciada")` ou `AppLogger.instance.logAviso("Cache expirado", origem: "cache", acao: "cache_expirado")` for chamado em ambiente de produção (release)
- **THEN** o sistema DEVE registrar a mensagem no Firebase Crashlytics através de `FirebaseCrashlytics.instance.log` e adicionar um `Breadcrumb` correspondente no Sentry (`SentryLevel.info` para `logInfo` e `SentryLevel.warning` para `logAviso`).

### Requirement: Reconhecimento de Falhas de Rede Nativas de SDKs do Firebase e NSURLErrorDomain (iOS/Android)
O método `AppLogger.isFalhaConexaoOuTimeout` SHALL reconhecer exceções e mensagens de erro originadas nos SDKs nativos do Firebase (`FirebaseException`, Firebase Installations, Firebase Remote Config e Firebase App Check) e na pilha de transporte nativa `NSURLErrorDomain` / `CFNetwork` do iOS/macOS quando decorrentes de indisponibilidade de rede, falha ao obter token de instalação para busca ou falha de comunicação do cliente com o backend.

#### Scenario: Falha ao obter token do Firebase Installations durante fetch do Remote Config (Android e iOS)
- **WHEN** `AppLogger.isFalhaConexaoOuTimeout` for invocado com uma exceção contendo `[firebase_remote_config/internal] Firebase Installations failed to get installation auth token for fetch.` (Android) ou `[firebase_remote_config/network-error] Failed to get installations token.` com `NSURLErrorDomain Code=-1009 "The Internet connection appears to be offline."` (iOS)
- **THEN** o método DEVE retornar `true`.

#### Scenario: Falha de comunicação do cliente nativo do Firebase ou NSURLErrorDomain com o backend
- **WHEN** `AppLogger.isFalhaConexaoOuTimeout` for invocado com uma `FirebaseException` de código `unavailable`, `network-request-failed`, `network_error` ou `network-error`, ou mensagem contendo `the client had an error while calling the backend`, `unable to connect to the server`, `fetch failed`, `the internet connection appears to be offline`, `the network connection was lost`, `could not connect to the server`, `specified hostname could not be found`, `cannot find host` ou `data connection is not currently allowed`
- **THEN** o método DEVE retornar `true`.

#### Scenario: Falha de rede ou recusa de integridade ao obter token do App Check
- **WHEN** `AppCheckService.instance.obterResultadoToken()` capturar uma exceção presente na allowlist de indisponibilidade transitória de rede ou na allowlist de recusa comprovada de integridade/ausência de Play Services
- **THEN** o serviço DEVE registrar a ocorrência via `AppLogger.instance.logAviso` estruturado (`origem: 'app_check'`) em vez de `logError`, retornando `falhaRede` ou `naoAtestado` sem abrir issue no Sentry ou Crashlytics
- **AND** para qualquer exceção fora dessas allowlists (ou token nulo/vazio), DEVE registrar via `AppLogger.instance.logError` com `StackTrace` completo retornando `erroInesperado`.

## ADDED Requirements

### Requirement: Encaminhamento Estruturado de Avisos Operacionais ao Google Analytics 4
O `AppLogger` SHALL disponibilizar um gancho desacoplado (`aoRegistrarAviso`) com trava anti-reentrância para encaminhar avisos operacionais registrados via `logAviso` ao `TelemetryService`, higienizando segredos/PII, respeitando o teto de 100 caracteres do GA4 e aplicando limitação de frequência (*throttle*) por par `(origem, acao)`.

#### Scenario: Encaminhamento de aviso operacional com higienização e truncamento em produção
- **WHEN** `AppLogger.instance.logAviso` é invocado em modo de release oficial com coleta analítica ativa contendo um token Bearer ou e-mail na mensagem longa
- **THEN** o sistema DEVE higienizar os dados sensíveis, truncar `detalhe` em no máximo 100 caracteres e enviar o evento `aviso_operacional` ao Firebase Analytics com `origem`, `acao` e `detalhe`.

#### Scenario: Prevenção de flood por throttle e proteção contra reentrância
- **WHEN** múltiplos avisos com a mesma combinação `(origem, acao)` são emitidos dentro da janela de *throttle* ou quando o próprio manipulador dispara outro aviso
- **THEN** o sistema DEVE suprimir emissões duplicadas ao Analytics dentro da janela configurada e impedir chamadas recursivas infinitas, mantendo os breadcrumbs locais intactos.

### Requirement: Fiscalização Arquitetural da Padronização de logAviso
O repositório SHALL manter um teste arquitetural automatizado na pasta `test/architecture/` que verifica todas as chamadas a `logAviso(` em `frontend/lib/`, garantindo uso exclusivo de constantes literais em `snake_case` (sem interpolação dinâmica) para `origem` e `acao` e proibindo interpolação de `stackTrace` na mensagem de aviso.

#### Scenario: Chamada em conformidade com o padrão estruturado de logAviso
- **WHEN** o teste arquitetural analisa `frontend/lib/` e todas as chamadas `logAviso` passam `origem` e `acao` literais em `snake_case` (2 a 40 caracteres) sem interpolação `$` e sem `$stackTrace` na mensagem
- **THEN** o teste arquitetural DEVE passar com sucesso.

#### Scenario: Violação por interpolação dinâmica em origem/acao ou stackTrace em logAviso
- **WHEN** um arquivo em `frontend/lib/` invoca `logAviso` usando interpolação dinâmica em `origem` ou `acao`, formato fora de `snake_case` ou interpolando `stackTrace` na mensagem
- **THEN** o teste arquitetural DEVE falhar apontando arquivo, linha e correção necessária.
