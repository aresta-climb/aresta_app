# Discord Feedback Security Specification

## Purpose
Define os padrões de segurança, integridade criptográfica e transporte de diagnósticos para submissão de feedback do usuário a partir do aplicativo para o backend e criação de issues no repositório GitHub `aresta_db`.

## Requirements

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

### Requirement: Resolução Dinâmica de Endpoint com Fallback Offline
O aplicativo DEVE resolver a URL da Edge Function `app-feedback` do Supabase e a URL base do servidor de dados (`serving_base_url`) através do Firebase Remote Config, mantendo constantes compiladas locais como fallback seguro.

#### Scenario: Remote Config disponível e atualizado
- **QUANDO** o aplicativo obtém as configurações remotas do Firebase
- **ENTÃO** o orquestrador de feedback DEVE utilizar a URL definida em `feedback_edge_function_url` e a camada de rede de dados DEVE utilizar a URL definida em `serving_base_url`.

#### Scenario: Remote Config inacessível ou em modo offline
- **QUANDO** o aplicativo estiver sem conexão de rede ou a busca do Remote Config ainda não tiver concluído
- **ENTÃO** o sistema DEVE utilizar os valores padrão seguros configurados em `RemoteConfigService`.

### Requirement: Execução Graciosa de Mock em Ambiente de Desenvolvimento
Em compilações de depuração (`kDebugMode`), caso a geração do token do App Check falhe ou não haja token de depuração cadastrado no Firebase Console, o sistema de feedback DEVE registrar o payload no console sem lançar exceções impeditivas para a interface.

#### Scenario: Ambiente de depuração não registrado no console
- **QUANDO** um desenvolvedor executa o aplicativo em modo de depuração sem um token de depuração cadastrado no Firebase Console e submete um feedback
- **ENTÃO** o aplicativo exibe a descrição e os metadados do feedback no console de depuração e conclui a tarefa local sem travar a interface do usuário.

#### Scenario: Ambiente de depuração com token cadastrado
- **QUANDO** um mantenedor executa o aplicativo em modo de depuração com o UUID devidamente registrado no Firebase Console
- **ENTÃO** o aplicativo obtém um token JWT válido de depuração do Firebase e envia o feedback para a Edge Function normalmente.

### Requirement: Validação Criptográfica de JWT do App Check no Servidor
A Edge Function `app-feedback` do Supabase DEVE validar criptograficamente o JWT recebido no cabeçalho `X-Firebase-AppCheck` contra as chaves públicas (JWKS) do Google/Firebase antes de autorizar o processamento do feedback.

#### Scenario: Token do App Check válido
- **QUANDO** a requisição chega à Edge Function `app-feedback` com um JWT válido e não expirado correspondente ao pacote oficial do aplicativo
- **ENTÃO** a Edge Function valida o token com sucesso e prossegue para a verificação de taxa de envio e despacho ao webhook.

#### Scenario: Token do App Check ausente ou adulterado
- **QUANDO** a requisição chega sem o cabeçalho `X-Firebase-AppCheck` ou com um token inválido/forjado
- **ENTÃO** a Edge Function rejeita a requisição imediatamente com status `HTTP 403 Forbidden`.

### Requirement: Limitação de Taxa de Requisições por Endereço IP no Servidor
A Edge Function `app-feedback` do Supabase DEVE aplicar um limite de no máximo 5 requisições de feedback por minuto para cada endereço IP de origem.

#### Scenario: Requisições dentro do limite permitido
- **QUANDO** um endereço IP realiza 5 ou menos requisições dentro de uma janela de 60 segundos
- **ENTÃO** a Edge Function processa cada uma das requisições normalmente.

#### Scenario: Requisições excedendo o limite de taxa
- **QUANDO** um endereço IP tenta realizar a 6ª requisição dentro da mesma janela de 60 segundos
- **ENTÃO** a Edge Function rejeita a requisição com `HTTP 429 Too Many Requests` e inclui o cabeçalho `Retry-After`.

### Requirement: Resiliência e Retentativa no Webhook de Destino
A Edge Function `app-feedback` do Supabase DEVE (MUST) tratar respostas de limitação de taxa e indisponibilidade temporária da API do GitHub ao criar a issue no repositório `aresta_db`, realizando retentativas automáticas antes de propagar falhas para a fila do aplicativo.

#### Scenario: Resposta HTTP 429 do webhook do Discord
- **QUANDO** a API do GitHub responder com `HTTP 429` ou indicar limitação de taxa no cabeçalho `Retry-After`
- **ENTÃO** a Edge Function aguarda o período indicado (limitado a 3 segundos) e repete a chamada uma única vez.

#### Scenario: Propagação de falha do webhook do Discord para a fila local
- **QUANDO** a API do GitHub permanecer indisponível ou rejeitar a requisição após a retentativa
- **ENTÃO** a Edge Function responde com `HTTP 503 Service Unavailable`, permitindo que a fila persistente local do aplicativo execute retentativas posteriores com backoff exponencial.

### Requirement: Auditoria Criptográfica de Integridade nos Metadados de Feedback
Ao coletar os metadados de contexto para envio de feedback, o sistema DEVE (MUST) calcular e incluir os hashes SHA-256 do arquivo `indice.binarypb` local, do `compilado.binarypb` e da miniatura local (`$downloadsRoot/thumbnails/<croquiId>.webp` ou cache volátil correspondente) referentes ao croqui ativo no momento da submissão. Os metadados DEVEM indicar se cada item está `INTEGRO`, `DIVERGENTE` ou `NAO_BAIXADO` quando comparados com os valores oficiais do índice mestre.

#### Scenario: Coleta de hashes com croqui ativo íntegro
- **WHEN** o usuário aciona o envio de feedback enquanto visualiza um croqui com arquivos consistentes em `$downloadsRoot`
- **THEN** o JSON de metadados inclui os campos `indice_sha256`, `croqui_sha256_esperado`, `croqui_sha256_real`, `croqui_status: "INTEGRO"`, `thumbnail_sha256_esperado`, `thumbnail_sha256_real` e `thumbnail_status: "INTEGRO"`.

#### Scenario: Coleta de hashes com thumbnail divergente
- **WHEN** a miniatura presente em `$downloadsRoot/thumbnails/<croquiId>.webp` difere do hash apontado pelo índice mestre
- **THEN** o campo `thumbnail_status` é preenchido como `"DIVERGENTE"` nos metadados enviados.

### Requirement: Anexação de Captura de Tela e Repasse de Binários de Diagnóstico para Download na Issue do GitHub
O aplicativo DEVE (MUST) anexar ao formulário multipart do feedback a captura de tela `screenshot` (PNG), os arquivos binários locais `indice.binarypb` e o `compilado.binarypb` do pico em visualização (quando disponível). A Edge Function `app-feedback` do Supabase DEVE (MUST) aceitar esses arquivos multipart adicionais, realizar o upload seguro para o bucket público `feedback_anexos` no Supabase Storage e disponibilizá-los diretamente como imagem embutida e links de download direto no corpo da issue do GitHub criada no repositório `aresta_db`.

#### Scenario: Anexo e transmissão da captura e dos binários pelo aplicativo
- **WHEN** o formulário de feedback é despachado pelo aplicativo com um croqui aberto
- **THEN** a requisição multipart inclui os campos de arquivo `screenshot` (contendo a captura anotada), `indice_file` (contendo o `indice.binarypb`) e `croqui_file` (contendo o `compilado.binarypb`).

#### Scenario: Disponibilização da imagem e dos binários na Issue do GitHub
- **WHEN** a Edge Function `app-feedback` processa a requisição contendo os arquivos adicionais
- **THEN** realiza o upload dos binários para o bucket `feedback_anexos` no Supabase Storage e anexa a imagem da captura de tela e os links de download direto no corpo da issue do GitHub criada no repositório `aresta_db`.

### Requirement: Segregação e Proteção de Dados Sensíveis com Link Restrito do Supabase Dashboard
A Edge Function `app-feedback` DEVE (MUST) persistir a totalidade dos metadados recebidos (incluindo identificadores de instância `app_instance_id`, modelo de dispositivo `device_model`, versão detalhada do SO, resolução de tela, IP de origem e conectividade) exclusivamente na tabela restrita `feedback_diagnosticos` do banco de dados PostgreSQL do Supabase, protegida por Row Level Security (RLS). A issue pública criada no GitHub DEVE (MUST) conter exclusivamente dados não sensíveis e exibir um link direto restrito para o Supabase Dashboard acessível apenas por membros autorizados da equipe que assinaram acordo de confidencialidade (NDA).

#### Scenario: Persistência isolada de dados sensíveis e geração de link restrito
- **WHEN** uma requisição válida de feedback é processada pela Edge Function `app-feedback`
- **THEN** os metadados completos de diagnóstico do aparelho são salvos na tabela privada `feedback_diagnosticos`
- **AND** a issue pública no GitHub não inclui identificadores do dispositivo nem IP
- **AND** o corpo da issue no GitHub inclui o link formatado: `https://supabase.com/dashboard/project/{project_ref}/editor/{table_id}?filter=id%3Deq%3D{feedback_id}`.

### Requirement: Etiquetagem Automática por Labels no Repositório aresta_db
Ao criar uma issue no repositório `aresta_db`, a Edge Function `app-feedback` DEVE (MUST) associar automaticamente labels de categorização conforme o tipo de relato, o sistema operacional e o pico ativo.

#### Scenario: Criação de issue para relato de croqui com pico ativo
- **WHEN** o feedback recebido possui categoria `tipoFeedback: "croqui"` e `croquiId: "br_mg_igarape_pedra_grande"` a partir de um aparelho Android
- **THEN** a issue no repositório `aresta_db` é criada com as labels `feedback:croqui`, `so:android` e `pico:br_mg_igarape_pedra_grande`.

#### Scenario: Criação de issue para relato do aplicativo em tela neutra
- **WHEN** o feedback recebido possui categoria `tipoFeedback: "app"` sem croqui ativo a partir de um aparelho iOS
- **THEN** a issue no repositório `aresta_db` é criada com as labels `feedback:app` e `so:ios`.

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
