# Spec Delta — discord-feedback-security

## REMOVED Requirements

### Requirement: Tratamento Terminal e Sem Retentativa Infinita para Falhas Permanentes de Atestação
**Reason**: A política anterior descartava silenciosamente feedbacks já aceitos pelo usuário em falhas de atestação em segundo plano (`naoAtestado`), `HTTP 401`/`403` e `HTTP 400`/`422`, causando perda silenciosa de relatos em produção.
**Migration**: Substituído pelo requisito `Política de Zero Perda Silenciosa e Controle de Retentativas da Fila de Feedback`, que preserva os arquivos em disco até confirmação `HTTP 2xx` (ou expiração no GC de 90 dias) sem gerar loops infinitos no `WorkManager`.

## MODIFIED Requirements

### Requirement: Geração e Envio do Token do App Check
O aplicativo móvel DEVE (MUST) avaliar a atestação do dispositivo via Firebase App Check antes de despachar qualquer feedback, classificando o resultado via allowlist estrita em `obtido`, `falhaRede`, `naoAtestado` ou `erroInesperado`, e anexar o token válido no cabeçalho HTTP `X-Firebase-AppCheck`.

#### Scenario: Anexo do token do App Check em compilações de release
- **WHEN** o aplicativo processa o envio de um feedback pendente em modo de release e a avaliação de integridade resulta em `obtido`
- **THEN** o aplicativo solicita o token do App Check via Play Integrity (Android) ou App Attest (iOS) e o inclui no cabeçalho `X-Firebase-AppCheck` da requisição multipart POST para a rota `app-feedback`.

#### Scenario: Transmissão sem chaves estáticas de API
- **WHEN** o serviço de rede de feedback executa a requisição HTTP POST
- **THEN** a requisição NÃO DEVE incluir o cabeçalho `x-api-key` ou qualquer segredo estático injetado em tempo de compilação.

#### Scenario: Classificação de falha transitória de rede na atestação
- **WHEN** a obtenção do token do App Check falha por indisponibilidade de rede, timeout ou erro transitório explicitamente listado na allowlist (`NETWORK_ERROR`, `GOOGLE_SERVER_UNAVAILABLE`, `CANNOT_BIND_TO_SERVICE`, `TOO_MANY_REQUESTS`, `Too many attempts`)
- **THEN** o serviço retorna o estado `falhaRede` e registra apenas aviso contextual estruturado (`logAviso`).

#### Scenario: Classificação de recusa de integridade ou ausência de Play Services
- **WHEN** a obtenção do token do App Check falha por erro explicitamente listado na allowlist de incompatibilidade/recusa de integridade (ausência ou desatualização de Google Play Services/Play Store, `App attestation failed` ou plataforma sem suporte a App Attest, excluindo erros HTTP `403` genéricos)
- **THEN** o serviço retorna o estado `naoAtestado` e registra apenas aviso contextual estruturado (`logAviso`), sem reportar falso positivo no Sentry ou Crashlytics.

#### Scenario: Erro inesperado ou token vazio fora da allowlist do App Check
- **WHEN** a obtenção do token do App Check retorna token nulo/vazio ou lança qualquer exceção que NÃO pertença às allowlists de `falhaRede` ou `naoAtestado`
- **THEN** o serviço DEVE classificar o resultado como `erroInesperado` e registrar erro estruturado com `StackTrace` completo (`logError`) no Sentry e no Crashlytics.

### Requirement: Comunicação Transparente ao Usuário em Sistemas Sem Suporte a Atestação
Quando o usuário submeter um feedback em compilação oficial de release, o aplicativo DEVE (MUST) verificar previamente o estado de atestação do dispositivo, bloqueando o enfileiramento com aviso vermelho apenas quando a allowlist confirmar `naoAtestado`, e preservando o enfileiramento tanto offline (`falhaRede`) quanto em falhas inesperadas (`erroInesperado`).

#### Scenario: Submissão online em sistema modificado sem suporte a atestação
- **WHEN** o usuário confirma o envio de feedback em modo de release oficial e o serviço de integridade retorna deterministicamente `naoAtestado` pela allowlist
- **THEN** o aplicativo NÃO DEVE enfileirar a tarefa no disco local
- **AND** DEVE exibir um `SnackBar` vermelho traduzido no idioma ativo informando que a verificação automática de segurança não está disponível naquele sistema e orientando o envio pelos canais da comunidade, registrando telemetria com ação `bloqueado_atestacao`.

#### Scenario: Submissão sem sinal de internet (escalador offline na rocha)
- **WHEN** o usuário confirma o envio de feedback em modo de release oficial enquanto está sem conexão de rede (`falhaRede`)
- **THEN** o aplicativo DEVE persistir normalmente o feedback e a captura de tela na fila local e exibir o `SnackBar` padrão de recebimento para despacho posterior quando houver conectividade.

#### Scenario: Submissão com erro inesperado do App Check fora da allowlist
- **WHEN** o usuário confirma o envio de feedback em modo de release oficial e o serviço de integridade retorna `erroInesperado` (já reportado ao Sentry)
- **THEN** o aplicativo DEVE persistir normalmente o feedback e a captura de tela na fila local e exibir o `SnackBar` padrão de recebimento para tentativa posterior sem perder o relato digitado.

## ADDED Requirements

### Requirement: Política de Zero Perda Silenciosa e Controle de Retentativas da Fila de Feedback
Em compilações oficiais de release, após um feedback ser aceito e persistido na fila local, o orquestrador NÃO DEVE (MUST NOT) descartar silenciosamente o arquivo em falhas de atestação, autorização (`HTTP 401`/`403`) ou contrato (`HTTP 400`/`422`), preservando-o em disco até confirmação `HTTP 2xx` ou expiração no Garbage Collection após 90 dias, sem gerar loops infinitos no `WorkManager`.

#### Scenario: Preservação na fila quando atestação falha em segundo plano ou erro inesperado
- **WHEN** o orquestrador processa a fila local em modo de release oficial e a consulta ao serviço de integridade retorna `naoAtestado` ou `erroInesperado`
- **THEN** o sistema NÃO DEVE realizar a requisição HTTP multipart nem remover os arquivos da fila local
- **AND** DEVE destravar as tarefas preservando-as em disco, registrar telemetria correspondente e encerrar o ciclo do `WorkManager` sem reagendar backoff frenético.

#### Scenario: Renovação forçada de token e preservação em HTTP 401 ou 403
- **WHEN** a Edge Function `app-feedback` responde com status `HTTP 401` ou `HTTP 403` durante o despacho de uma tarefa da fila
- **THEN** o orquestrador DEVE tentar uma única renovação forçada do token do App Check (`forcarAtualizacao: true`) e repetir o envio
- **AND** caso a resposta `HTTP 401`/`403` persista (ou a renovação não gere token válido fora de falha de rede), o orquestrador DEVE destravar e preservar o arquivo na fila local, registrar erro estruturado (`logError`) no Sentry/Crashlytics e encerrar o ciclo sem loop frenético no `WorkManager`.

#### Scenario: Preservação em disco e alerta no Sentry em HTTP 400 ou 422
- **WHEN** a Edge Function `app-feedback` responde com status `HTTP 400` ou `HTTP 422`
- **THEN** o orquestrador DEVE destravar e preservar a tarefa na fila local (permitindo recuperação após correção no servidor ou atualização do aplicativo), registrar erro estruturado (`logError`) no Sentry/Crashlytics e não acionar backoff frenético no `WorkManager`.

#### Scenario: Preservação na fila e agendamento de retry em falhas transitórias de conectividade ou servidor
- **WHEN** a consulta de token retorna `falhaRede` ou o despacho HTTP falha por timeout, falha de socket ou status transitório (`HTTP 408`, `429` ou `5xx`)
- **THEN** o orquestrador DEVE destravar a tarefa na fila local e sinalizar falha transitória para que o `WorkManager` retorne `false` (`Result.retry()` nativo com backoff exponencial), registrando apenas `logAviso` estruturado para falhas de conectividade ou códigos transitórios.

#### Scenario: Expiração de segurança no Garbage Collection após 90 dias
- **WHEN** o Garbage Collection da fila local encontra arquivos de feedback pendentes com idade igual ou superior a 90 dias
- **THEN** o repositório local DEVE remover os arquivos expirados para evitar crescimento ilimitado em disco e registrar `logAviso` estruturado indicando a expiração.

### Requirement: Envio Imediato em Primeiro Plano com Contingência em Segundo Plano e Retomada de Ciclo de Vida
Após persistir um feedback aceito na fila local, o aplicativo DEVE (MUST) agendar a tarefa única de contingência no `WorkManager`, disparar imediatamente o envio em primeiro plano sem bloquear a interface, cancelar o agendamento pendente quando a fila esvaziar e drenar a fila ao retornar ao primeiro plano (`resumed`).

#### Scenario: Envio imediato bem-sucedido cancela tarefa redundante do WorkManager
- **WHEN** o usuário submete um feedback aceito com conectividade ativa e o despacho imediato em primeiro plano (`foreground_imediato`) entrega com `HTTP 2xx` deixando a fila local vazia
- **THEN** o aplicativo DEVE remover os arquivos entregues e cancelar a tarefa única pendente do `WorkManager` para evitar inicialização redundante em segundo plano.

#### Scenario: Retentativa nativa do WorkManager por retorno booleano em falha transitória
- **WHEN** a execução em segundo plano da fila falha por erro transitório de rede ou servidor (`SocketException`, timeout, `HTTP 408`/`429`/`5xx`)
- **THEN** o despachante de segundo plano DEVE retornar `false` (sem lançar exceção não capturada) para que o `WorkManager` agende `Result.retry()` com backoff exponencial.

#### Scenario: Drenagem automática da fila ao retornar o aplicativo para o primeiro plano
- **WHEN** o aplicativo transita para o estado de ciclo de vida `AppLifecycleState.resumed`
- **THEN** o aplicativo DEVE disparar o processamento seguro da fila de feedbacks com identificador de despachante `app_resumed`.

### Requirement: Telemetria de Fila de Feedback Retida e Motivo de Erro Unificado
O sistema DEVE (MUST) registrar telemetria de erros de feedback sob o parâmetro padronizado `motivo_erro` (higienizado e limitado a 100 caracteres) e emitir métrica de retenção da fila somente quando restarem 1 ou mais feedbacks pendentes após uma tentativa de envio.

#### Scenario: Emissão de métrica de fila pendente retida apenas quando houver pendências
- **WHEN** uma execução do orquestrador de feedback encerra deixando 1 ou mais feedbacks pendentes no disco sem entrega confirmada
- **THEN** o sistema DEVE emitir evento `acao_feedback` com `acao: 'fila_pendente_retida'`, o `dispatcher`, o `status` da retenção e a quantidade de feedbacks pendentes nos parâmetros `detalhe` e `qtd_pendentes`.

#### Scenario: Ausência de emissão de retenção quando a fila está vazia
- **WHEN** uma execução do orquestrador de feedback encerra com zero feedbacks pendentes em disco
- **THEN** o sistema NÃO DEVE emitir o evento `fila_pendente_retida`.
