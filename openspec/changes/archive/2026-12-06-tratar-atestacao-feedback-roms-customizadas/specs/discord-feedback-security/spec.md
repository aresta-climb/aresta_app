# Spec Delta

## ADDED Requirements

### Requirement: Tratamento Terminal e Sem Retentativa Infinita para Falhas Permanentes de Atestação
Em compilações oficiais de release, o orquestrador de envio de feedback DEVE (MUST) distinguir falhas permanentes de integridade/autorização de indisponibilidades transitórias de rede ou servidor, eliminando uploads desnecessários sem token e impedindo loops infinitos de retentativa em segundo plano.

#### Scenario: Curtocircuito de despacho em dispositivo não atestado em modo release
- **WHEN** o orquestrador de feedback processa a fila local em modo de release oficial e a consulta ao serviço de integridade retorna estado `naoAtestado`
- **THEN** o sistema NÃO DEVE realizar a requisição HTTP multipart para a Edge Function `app-feedback`
- **AND** DEVE remover a tarefa da fila local, registrar aviso contextual (`logAviso`) e emitir evento de telemetria com status `bloqueado_atestacao` sem acionar retentativa no `Workmanager`.

#### Scenario: Rejeição permanente de autorização HTTP 401 ou 403 pela Edge Function
- **WHEN** a Edge Function `app-feedback` responde com status `HTTP 401` ou `HTTP 403` durante o despacho de uma tarefa da fila
- **THEN** o orquestrador DEVE tratar a resposta como rejeição terminal de atestação, remover os arquivos da tarefa da fila local, registrar `logAviso` e encerrar a execução sem reagendar backoff no `Workmanager` e sem emitir erro no Sentry.

#### Scenario: Falha permanente de contrato HTTP 400 ou 422
- **WHEN** a Edge Function `app-feedback` responde com status `HTTP 400` ou `HTTP 422`
- **THEN** o orquestrador DEVE remover a tarefa malformada da fila local para impedir loop infinito e registrar erro estruturado (`logError`) no Sentry/Crashlytics indicando violação de contrato.

#### Scenario: Preservação na fila local em falhas transitórias de conectividade ou servidor
- **WHEN** a consulta de token retorna `falhaRede` ou o despacho HTTP falha por timeout, falha de socket ou status transitório (`HTTP 408`, `429` ou `5xx`)
- **THEN** o orquestrador DEVE destravar a tarefa na fila local para retentativa posterior com backoff exponencial, registrando apenas `logAviso` para códigos transitórios e falhas de rede.

### Requirement: Comunicação Transparente ao Usuário em Sistemas Sem Suporte a Atestação
Quando o usuário submeter um feedback em compilação oficial de release, o aplicativo DEVE (MUST) verificar previamente o estado de atestação do dispositivo para evitar confirmações enganosas em sistemas Android modificados sem suporte ao Play Integrity, preservando integralmente o enfileiramento offline em áreas sem sinal.

#### Scenario: Submissão online em sistema modificado sem suporte a atestação
- **WHEN** o usuário confirma o envio de feedback em modo de release oficial e o serviço de integridade retorna deterministicamente `naoAtestado`
- **THEN** o aplicativo NÃO DEVE enfileirar a tarefa no disco local
- **AND** DEVE exibir um `SnackBar` traduzido no idioma ativo informando que a verificação automática de segurança não está disponível naquele sistema e orientando o envio pelos canais da comunidade, registrando telemetria com ação `bloqueado_atestacao`.

#### Scenario: Submissão sem sinal de internet (escalador offline na rocha)
- **WHEN** o usuário confirma o envio de feedback em modo de release oficial enquanto está sem conexão de rede (consulta de token retornando `falhaRede`)
- **THEN** o aplicativo DEVE persistir normalmente o feedback e a captura de tela na fila local e exibir o `SnackBar` padrão de recebimento para despacho posterior quando houver conectividade.

## MODIFIED Requirements

### Requirement: Geração e Envio do Token do App Check
O aplicativo móvel DEVE (MUST) avaliar a atestação do dispositivo via Firebase App Check antes de despachar qualquer feedback, classificando o resultado em `obtido`, `falhaRede` ou `naoAtestado`, e anexar o token válido no cabeçalho HTTP `X-Firebase-AppCheck`.

#### Scenario: Anexo do token do App Check em compilações de release
- **WHEN** o aplicativo processa o envio de um feedback pendente em modo de release e a avaliação de integridade resulta em `obtido`
- **THEN** o aplicativo solicita o token do App Check via Play Integrity (Android) ou App Attest (iOS) e o inclui no cabeçalho `X-Firebase-AppCheck` da requisição multipart POST para a rota `app-feedback`.

#### Scenario: Transmissão sem chaves estáticas de API
- **WHEN** o serviço de rede de feedback executa a requisição HTTP POST
- **THEN** a requisição NÃO DEVE incluir o cabeçalho `x-api-key` ou qualquer segredo estático injetado em tempo de compilação.

#### Scenario: Classificação de falha transitória de rede na atestação
- **WHEN** a obtenção do token do App Check falha por indisponibilidade de rede, timeout ou erro transitório dos servidores de integridade (`NETWORK_ERROR`, `GOOGLE_SERVER_UNAVAILABLE`, `TOO_MANY_REQUESTS`)
- **THEN** o serviço retorna o estado `falhaRede` e registra apenas aviso contextual (`logAviso`).

#### Scenario: Classificação de recusa de integridade ou ausência de Play Services
- **WHEN** a obtenção do token do App Check falha por reprovação de integridade (`App attestation failed` / `403`) ou ausência/incompatibilidade do Google Play Services em ROMs customizadas
- **THEN** o serviço retorna o estado `naoAtestado` e registra apenas aviso contextual (`logAviso`), sem reportar falso positivo de erro no Sentry ou Crashlytics.
