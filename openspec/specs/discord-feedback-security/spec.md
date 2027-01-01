# Discord Feedback Security Specification

## Purpose
Define os padrões de segurança, integridade criptográfica e transporte de diagnósticos para submissão de feedback do usuário a partir do aplicativo para o backend e criação de issues no repositório GitHub `aresta_db`.

## Requirements

### Requirement: Geração e Envio do Token do App Check
O aplicativo móvel DEVE (MUST) obter o token de atestação do dispositivo via Firebase App Check exclusivamente na etapa de despacho em segundo plano/orquestrador (nunca bloqueando o empacotamento local nem o `SnackBar` de confirmação), aplicando cache em memória pelo TTL do JWT, single-flight para chamadas concorrentes e timeout explícito (`15s`), classificando o resultado via allowlist cirúrgica em `obtido`, `falhaRede`, `naoAtestado` ou `erroInesperado`, e anexar o token válido no cabeçalho HTTP `X-Firebase-AppCheck`.

#### Scenario: Anexo do token do App Check em compilações de release com cache em memória e single-flight
- **WHEN** o aplicativo processa o envio de um feedback pendente em modo de release e a avaliação de integridade resulta em `obtido`
- **THEN** o aplicativo reutiliza o token JWT válido em cache de memória enquanto não atingir a margem de expiração (evitando chamadas repetidas ao Play Integrity/App Attest durante a vida da instância), unifica chamadas concorrentes via single-flight e inclui o token no cabeçalho `X-Firebase-AppCheck` da requisição multipart POST para a rota `app-feedback`.

#### Scenario: Transmissão sem chaves estáticas de API
- **WHEN** o serviço de rede de feedback executa a requisição HTTP POST
- **THEN** a requisição NÃO DEVE incluir o cabeçalho `x-api-key` ou qualquer segredo estático injetado em tempo de compilação.

#### Scenario: Classificação de aparelho comprovadamente offline na atestação
- **WHEN** a obtenção do token do App Check falha por ausência confirmada de rede/DNS no aparelho (`SocketException`, `Unable to resolve host`, `Network is unreachable`, `NETWORK_ERROR`)
- **THEN** o serviço retorna o estado `falhaRede` e registra aviso contextual curto (`logAviso`) preservando o erro no início da mensagem para visibilidade no GA4.

#### Scenario: Classificação de ausência explícita de Google Play Services ou App Attest
- **WHEN** a obtenção do token do App Check falha por incompatibilidade explícita de plataforma (`PLAY_SERVICES_NOT_FOUND`, `PLAY_STORE_NOT_FOUND`, `PLAY_SERVICES_VERSION_OUTDATED`, `PLAY_STORE_VERSION_OUTDATED`, `PLAY_STORE_ACCOUNT_NOT_FOUND`, `API_NOT_AVAILABLE`, `Integrity API is not available`, `APP_ATTEST_NOT_SUPPORTED`, `DEVICE_NOT_SUPPORTED`)
- **THEN** o serviço retorna o estado `naoAtestado`, grava `app_check_ultima_execucao_falhou = true` e registra aviso contextual curto (`logAviso` com `origem: 'app_check'`, `acao: 'dispositivo_sem_suporte'`), sem reportar falso positivo no Sentry ou Crashlytics.

#### Scenario: Classificação de recusa explícita de atestação do dispositivo como naoAtestado com aviso no GA4
- **WHEN** a obtenção do token do App Check retorna recusa explícita de atestação do dispositivo (`App attestation failed`, `attestation_failed` ou `app_not_installed`)
- **THEN** o serviço DEVE classificar o resultado como `naoAtestado`, gravar `app_check_ultima_execucao_falhou = true` e registrar aviso estruturado (`logAviso` com `origem: 'app_check'`, `acao: 'atestacao_recusada'`) encaminhado ao GA4, sem enviar `logError` ao Sentry ou Crashlytics.

#### Scenario: Erro real, timeout ou falha fora da allowlist cirúrgica do App Check
- **WHEN** a obtenção do token do App Check excede o timeout (`15s`), retorna token nulo/vazio ou lança qualquer exceção de serviço/configuração fora das allowlists cirúrgicas de offline, ausência de GMS ou recusa explícita de atestação (incluindo `Permission denied on the service`, `Too many attempts`, `TOO_MANY_REQUESTS`, `Error while calling the backend`, `GOOGLE_SERVER_UNAVAILABLE`, `CANNOT_BIND_TO_SERVICE` ou erros HTTP `400`/`403`/`5xx` distintos de `App attestation failed`)
- **THEN** o serviço DEVE classificar o resultado como `erroInesperado` e registrar erro estruturado com `StackTrace` completo (`logError`) no Sentry e no Crashlytics.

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

### Requirement: Empacotamento Local Imediato e Confirmação Instantânea na Interface com Estado Persistido do App Check
O aplicativo DEVE (MUST) persistir em `SharedPreferences` (`app_check_ultima_execucao_falhou`) se a última execução conclusiva do App Check falhou por ausência de suporte (`naoAtestado`) ou recusa explícita de atestação (`App attestation failed`), limpando o indicador para `false` sempre que uma atestação voltar a ter sucesso e preservando o último valor em falhas offline ou timeouts. Na abertura do aplicativo em release oficial, o aplicativo DEVE (MUST) pré-aquecer assincronamente o token do App Check em segundo plano. Ao submeter um feedback, o aplicativo DEVE (MUST) consultar exclusivamente esse indicador local (zero RPC na UI): se o indicador estiver `true` em release, DEVE exibir imediatamente o `SnackBar` vermelho orientativo e disparar re-verificação silenciosa em segundo plano; caso contrário, DEVE empacotar na fila local, exibir imediatamente o `SnackBar` de confirmação e disparar o envio imediato em primeiro plano (`foreground_imediato`).

#### Scenario: Submissão sem bloqueio de rede na interface quando última atestação foi válida ou desconhecida
- **WHEN** o usuário confirma o envio de feedback e o indicador local `app_check_ultima_execucao_falhou` é `false` (ou ausente)
- **THEN** o aplicativo empacota e persiste o relato na fila local em disco sem aguardar chamadas de rede, exibe imediatamente o `SnackBar` padrão de recebimento e dispara o despacho imediato de forma assíncrona em segundo plano (`foreground_imediato`).

#### Scenario: Submissão em aparelho previamente marcado com falha de atestação
- **WHEN** o usuário confirma o envio de feedback em release oficial e o indicador local `app_check_ultima_execucao_falhou` é `true`
- **THEN** o aplicativo exibe imediatamente (sem aguardar RPC) o `SnackBar` vermelho orientando os canais da comunidade, registra `bloqueado_atestacao` e dispara uma re-verificação assíncrona do App Check em segundo plano para reabilitar o envio caso o problema seja corrigido.

### Requirement: Envio Imediato em Primeiro Plano com Contingência em Segundo Plano, Re-drenagem e Retomada de Ciclo de Vida
Após persistir um feedback aceito na fila local, o aplicativo DEVE (MUST) agendar a tarefa única de contingência no `WorkManager`, disparar imediatamente o envio em primeiro plano sem bloquear a interface, re-drenar automaticamente a fila caso novo disparo chegue durante um processamento em andamento, cancelar o agendamento pendente quando a fila esvaziar e drenar a fila ao retornar ao primeiro plano (`resumed`).

#### Scenario: Envio imediato bem-sucedido cancela tarefa redundante do WorkManager
- **WHEN** o usuário submete um feedback aceito com conectividade ativa e o despacho imediato em primeiro plano (`foreground_imediato`) entrega com `HTTP 2xx` deixando a fila local vazia
- **THEN** o aplicativo DEVE remover os arquivos entregues e cancelar a tarefa única pendente do `WorkManager` para evitar inicialização redundante em segundo plano.

#### Scenario: Novo disparo durante processamento em andamento re-drena a fila automaticamente
- **WHEN** um novo feedback é submetido enquanto outro ciclo do orquestrador ainda está em execução
- **THEN** o orquestrador DEVE registrar a pendência de re-execução e varrer novamente a fila ao concluir o ciclo atual sem descartar o novo disparo.

#### Scenario: Retentativa nativa do WorkManager por retorno booleano em falha transitória ou timeout
- **WHEN** a execução em segundo plano da fila falha por desconexão real de rede, status transitório (`HTTP 408`/`429`/`5xx`) ou `TimeoutException`
- **THEN** o despachante de segundo plano DEVE retornar `false` (sem lançar exceção não capturada) para que o `WorkManager` agende `Result.retry()` com backoff exponencial, registrando `logError` no Sentry para `TimeoutException` e `HTTP 500`, e `logAviso` apenas para desconexões reais ou `HTTP 408`/`429`/`502`/`503`/`504`.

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

### Requirement: Supressão de Pré-Aquecimento do App Check em Ambientes Automatizados de Loja
O aplicativo SHALL pular a chamada remota de pré-aquecimento do App Check na abertura quando executar em ambiente automatizado de loja (`emRoboLoja == true`, incluindo Firebase Test Lab, Smoke CI e sandbox virtualizada da Google Play), preservando apenas a leitura local do indicador persistido.

#### Scenario: Abertura em robô de loja ou sandbox virtualizada pula o pré-aquecimento do App Check
- **WHEN** o aplicativo inicia em compilação de release oficial dentro de um ambiente automatizado de loja (`emRoboLoja == true`)
- **THEN** o aplicativo carrega o indicador local persistido em `SharedPreferences` e NÃO dispara chamada remota de pré-aquecimento do App Check na abertura.
