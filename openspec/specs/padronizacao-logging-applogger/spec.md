# padronizacao-logging-applogger Specification

## Purpose
Padronizar todas as emissões de logs e capturas de erro no aplicativo através do serviço `AppLogger`, garantindo rastreamento obrigatório de pilha (`stackTrace`) para o Firebase Crashlytics e Sentry, emissão de breadcrumbs em produção e fiscalização por teste arquitetural automatizado que impede chamadas diretas a `print` e `debugPrint`.

## Requirements

### Requirement: Rastreamento Obrigatório de Pilha (StackTrace) no Registro de Erros
O `AppLogger` SHALL exigir obrigatoriamente um parâmetro de rastreamento de pilha (`required StackTrace stackTrace`) nos métodos de registro de falhas `logError`, `logCrash` e `logFalhaSyncOuDownload`, garantindo que nenhuma falha seja registrada no Firebase Crashlytics ou no Sentry sem as informações de rastreamento da linha e arquivo de origem.

#### Scenario: Registro de erro não-fatal com rastreamento de pilha obrigatório
- **WHEN** o método `AppLogger.instance.logError` for invocado com uma mensagem de contexto, um objeto de erro e o respectivo `stackTrace` obrigatório
- **THEN** o sistema DEVE repassar o erro e o `stackTrace` tanto ao Firebase Crashlytics quanto ao Sentry (`Sentry.captureException`) e, em modo debug, imprimir a pilha de execução formatada no console.

#### Scenario: Registro de falha crítica ou de sincronização com rastreamento de pilha
- **WHEN** `logCrash` ou `logFalhaSyncOuDownload` (para erro que não seja falha de conexão/timeout) for invocado com erro e `stackTrace` obrigatório
- **THEN** o sistema DEVE encaminhar o `stackTrace` intacto para a chamada subjacente do Crashlytics e do Sentry (marcando o nível como `SentryLevel.fatal` quando `fatal == true`).

### Requirement: Suporte a Mensagens Informativas e Breadcrumbs
O `AppLogger` SHALL fornecer `logInfo` e `logAviso` em português brasileiro, exigindo em `logAviso` os parâmetros nomeados `origem` e `acao` em `snake_case`. Em debug imprimem no console; em release registram breadcrumbs no Crashlytics e no Sentry sem abrir issues de erro.

#### Scenario: Registro de log informativo em modo debug
- **WHEN** `AppLogger.instance.logInfo("Mensagem informativa")` for chamado em ambiente com debug ativado
- **THEN** o sistema DEVE emitir a mensagem formatada para o console local utilizando o prefixo informativo.

#### Scenario: Registro de breadcrumbs em modo release
- **WHEN** `AppLogger.instance.logInfo("Sincronização iniciada")` ou `AppLogger.instance.logAviso("Cache expirado", origem: "cache", acao: "cache_expirado")` for chamado em ambiente de produção (release)
- **THEN** o sistema DEVE registrar a mensagem no Firebase Crashlytics através de `FirebaseCrashlytics.instance.log` e adicionar um `Breadcrumb` correspondente no Sentry (`SentryLevel.info` para `logInfo` e `SentryLevel.warning` para `logAviso`).

### Requirement: Isolamento Arquitetural contra Chamadas Diretas a Print e DebugPrint
O repositório SHALL possuir um teste arquitetural automatizado na pasta `test/architecture/isolamento_logs_arquitetura_test.dart` que analisa recursivamente todos os arquivos Dart em `lib/` e falha se qualquer arquivo que não seja `lib/services/firebase/app_logger.dart` invocar diretamente `print(` ou `debugPrint(`.

#### Scenario: Execução da suíte de testes arquiteturais em conformidade
- **WHEN** o teste `flutter test test/architecture/isolamento_logs_arquitetura_test.dart` for executado e nenhum arquivo em `lib/` além de `app_logger.dart` contiver `print` ou `debugPrint`
- **THEN** o teste DEVE passar com sucesso.

#### Scenario: Violação arquitetural detectada por novo código
- **WHEN** um arquivo sob `lib/` que não seja `app_logger.dart` contiver uma instrução `debugPrint(...)` ou `print(...)`
- **THEN** o teste DEVE falhar indicando o caminho do arquivo, a linha exata da infração e a instrução para utilizar `AppLogger.instance`.

### Requirement: Propagação Completa de Exceções e StackTrace em Blocos de Captura
Todos os blocos de captura de exceções (`catch`) da aplicação sob `lib/` que tratam falhas operacionais, de autenticação, de sincronização de perfil remoto, de renderização de marcadores de mapa ou de abertura de links externos SHALL capturar explicitamente a exceção e o rastreamento de pilha `catch (e, stackTrace)` e encaminhá-los ao `AppLogger` (respeitando o rebaixamento para `logAviso` apenas em desconexões transitórias e ignorando cancelamentos voluntários ou erros de validação de entrada do usuário).

#### Scenario: Tratamento de exceção em serviço de background ou sincronização
- **WHEN** uma exceção não esperada for interceptada em um bloco `catch` de um serviço
- **THEN** o bloco DEVE capturar o `stackTrace` do evento e invocar `AppLogger.instance.logError` passando o `error: e` e `stackTrace: stackTrace`.

#### Scenario: Falha operacional ou de configuração em autenticação e sincronização de perfil
- **WHEN** uma falha inesperada ou erro HTTP definitivo (`400`, `401`, `403`, `500`) ocorrer durante o login no `LoginViewModel` ou durante a sincronização de perfil/avatar no `SincronizadorPerfilSupabase`
- **THEN** o sistema MUST registrar a falha com seu `StackTrace` no `AppLogger.instance.logError` (ou `logAviso` caso seja falha transitória de conexão) em vez de descartá-la silenciosamente em `catch (_) {}`

### Requirement: Cobertura de Testes e Prática Estrita de TDD
Todas as alterações no serviço de log e no teste arquitetural SHALL seguir o ciclo Red-Green-Refactor, com testes criados antes da implementação e atingindo 100% de cobertura de código no `AppLogger` e `MockAppLogger`.

#### Scenario: Execução dos testes unitários do logger
- **WHEN** a suíte de testes do `AppLogger` for executada via `flutter test test/services/firebase/app_logger_test.dart`
- **THEN** todos os cenários de `logError`, `logCrash`, `logFalhaSyncOuDownload`, `logInfo` e `logAviso` DEVEM passar com 100% de cobertura.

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

### Requirement: Prevenção de Falsos Crashes Fatais por Omissão da Exceção de Rede Original
Os serviços e orquestradores de UI (`handlePicoSelection`, `SyncService.downloadCrag`, `ServicoDownloadSegundoPlano.executarDownload` e `ServicoCroquiOnline.recarregarCroquiOnline`) SHALL preservar a classificação de falhas de conectividade realizada pela camada de transporte inferior, sendo proibido invocar `AppLogger.instance.logFalhaSyncOuDownload` ou `AppLogger.instance.logCrash` sem o objeto de erro original (`error: null`) ou com exceções sintéticas genéricas quando uma operação retornar `null` ou `false` em decorrência de falha de rede já registrada.

#### Scenario: Falha de download de croqui por ausência de conexão no SyncService
- **WHEN** `SyncService.downloadCrag` falha após as tentativas porque o isolate de download encontrou `SocketException`, `ClientException` ou `TimeoutException` (já registrado via `tratarErroDownloadIsolate`)
- **THEN** o encerramento de `downloadCrag` DEVE registrar o resumo de falha via `AppLogger.instance.logAviso`
- **AND** NÃO DEVE invocar `logFalhaSyncOuDownload` sem o erro original, evitando o disparo de `logCrash(fatal: true)`.

#### Scenario: Falha de download em segundo plano por ausência de conexão
- **WHEN** `ServicoDownloadSegundoPlano.executarDownload` recebe `sucesso == false` de `syncService.downloadCrag`
- **THEN** o serviço DEVE registrar o encerramento sem sucesso via `AppLogger.instance.logAviso` e exibir a notificação de falha ao usuário
- **AND** NÃO DEVE invocar `logFalhaSyncOuDownload` sem objeto `error`, evitando duplicação de crash fatal no Crashlytics.

### Requirement: Acoplamento de Contextos Estruturados Extras no Escopo do Sentry
Os métodos `AppLogger.instance.logError`, `AppLogger.instance.logCrash` e `AppLogger.configurarEscopoSentry` SHALL aceitar um parâmetro opcional `Map<String, Map<String, dynamic>>? contextosExtras` para anexar objetos de diagnóstico estruturados (como `receita_robo_caotico` contendo a receita JSON de reprodução, `seed`, `dataset` e instruções de regressão) diretamente no `Scope` do evento enviado ao Sentry (`scope.setContexts(chave, valor)`), mantendo os breadcrumbs normais do aplicativo (`Sentry.addBreadcrumb`) estritamente restritos aos eventos reais de telemetria e ciclo de vida do app.

#### Scenario: Envio de crash fatal do robô caótico com receita acoplada no Sentry
- **WHEN** `AppLogger.instance.logCrash` é invocado pelo motor do robô caótico passando `contextosExtras: {'receita_robo_caotico': receita.toJson()}`
- **THEN** o `AppLogger` DEVE configurar o `Scope` do Sentry com `SentryLevel.fatal`, registrar o contexto padrão `contexto_erro` e registrar adicionalmente `scope.setContexts('receita_robo_caotico', ...)` sem poluir a trilha de breadcrumbs normais do aplicativo.

### Requirement: Resumos Agregados de Sincronização Não Devem Gerar Falsos Erros de Rede
Os logs agregados da Fase 2 (`_executarAtualizacaoMidiasEmSegundoPlano`) e os tratadores de falha de `ArmazemArtefatoSha256.baixarParaTmpValidado` MUST utilizar `logAviso` em português refletindo o diagnóstico tipado (conectividade ou status HTTP) e `logFalhaSyncOuDownload` em exceções, delegando `logError`/`logCrash` aos pontos de falha individual ou definitiva (`tratarErroDownloadIsolate`, `SyncNetwork.baixarArquivoComDiagnostico`, SHA-256 em `baixarParaTmpValidado` e divergência persistente pós-bypass em `SyncDinamicoService`).

#### Scenario: Queda de conexão durante a Fase 2 de atualização em segundo plano
- **WHEN** um ou mais picos ou miniaturas falharem durante `_executarAtualizacaoMidiasEmSegundoPlano` devido a queda de conexão ou bloqueio de rede em segundo plano pelo sistema operacional
- **THEN** os resumos `[SyncService] Falha na atualização de ...`, `[SyncService] Falha definitiva na sincronização...` e os avisos de `ArmazemArtefatoSha256.baixarParaTmpValidado` são registrados em português via `AppLogger.instance.logAviso`, sem gerar eventos `level: error` ou `level: fatal` no Sentry.

#### Scenario: Erro HTTP definitivo do servidor em `baixarParaTmpValidado` registra aviso contextual com status HTTP em português
- **WHEN** `ArmazemArtefatoSha256.baixarParaTmpValidado` recebe `DownloadArquivoFalhaServidor(statusCode)` após `SyncNetwork.baixarArquivoComDiagnostico` registrar o erro HTTP
- **THEN** `baixarParaTmpValidado` registra breadcrumb contextual via `AppLogger.instance.logAviso` em português informando o código HTTP real (sem o texto legado em inglês `(null returned)`).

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

### Requirement: Inicialização Antecipada do Sentry no Cold Start com Redação de Dados Sensíveis
`SentryFlutter.init` MUST envolver todo o cold start logo após `WidgetsFlutterBinding.ensureInitialized()` com `sendDefaultPii = false`, `attachViewHierarchy = false` e filtro `beforeSend`/`beforeBreadcrumb` (aplicado também ao isolate do WorkManager em `configurarOpcoesSentrySegundoPlano`) que mascara JWTs, `refresh_token`, e-mails e códigos de prévia, restringindo telemetria de deep link a `utm_*`.

#### Scenario: Exceção durante inicialização de armazenamento no cold start é capturada pelo Sentry
- **WHEN** ocorre um erro inesperado durante a inicialização dos repositórios locais ou migração na partida a frio antes de `runApp`
- **THEN** o Sentry já inicializado MUST receber o evento com `StackTrace` completo

#### Scenario: Evento de erro contendo token Bearer, e-mail ou código de prévia é higienizado antes do envio
- **WHEN** uma exceção contendo `Bearer eyJ...`, `refresh_token=...`, e-mail de usuário ou URL `previa.arestaclimb.com/K9X2-P83A` é capturada
- **THEN** o callback `beforeSend` MUST mascarar os segredos e dados pessoais antes da transmissão do evento ao servidor do Sentry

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

### Requirement: Detecção de Ambientes Automatizados de Loja no Android para Classificação no Sentry
O aplicativo Android SHALL identificar execuções automatizadas de loja tanto pela propriedade de sistema `firebase.test.lab == "true"` quanto pela assinatura da sandbox virtualizada de análise dinâmica da Google Play (kernel interno Google `android-build@*.mtv.corp.google.com` combinado com ABI `x86_64`), classificando eventos do Sentry em `environment: pre_launch_report` com tag `robo_loja: "true"` sem gerar falsos positivos em dispositivos físicos reais.

#### Scenario: Execução em Firebase Test Lab ou Smoke CI marca ambiente como pre_launch_report
- **WHEN** o sistema Android reporta `Settings.System("firebase.test.lab")` igual a `"true"`
- **THEN** a detecção nativa retorna `true` (`emRoboLoja == true`) e o Sentry configura `environment: 'pre_launch_report'` com tag `robo_loja: 'true'`.

#### Scenario: Execução na sandbox virtualizada de revisão da Google Play marca ambiente como pre_launch_report
- **WHEN** `Settings.System("firebase.test.lab")` não é `"true"`, mas o ambiente Android apresenta kernel compilado na infraestrutura interna do Google (`android-build@` e `.mtv.corp.google.com`) aliado a ABI `x86_64`
- **THEN** a detecção nativa retorna `true` (`emRoboLoja == true`), classificando o Sentry como `pre_launch_report` com tag `robo_loja: 'true'` e impedindo que falhas exclusivas dessa VM disparem alertas de produção.

#### Scenario: Dispositivo físico real ou Chromebook comercial não é classificado como robô de loja
- **WHEN** o aplicativo executa em um aparelho Android físico (ARM64 com kernel de fabricante) ou ambiente x86_64 comercial sem assinatura de kernel interno do Google (`android-build@*.mtv.corp.google.com`) e sem `firebase.test.lab == "true"`
- **THEN** a detecção nativa retorna `false` (`emRoboLoja == false`), mantendo `environment: 'production'` em compilações de release oficial.
