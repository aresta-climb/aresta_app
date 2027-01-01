# Spec Delta — discord-feedback-security

## MODIFIED Requirements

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

## ADDED Requirements

### Requirement: Supressão de Pré-Aquecimento do App Check em Ambientes Automatizados de Loja
O aplicativo SHALL pular a chamada remota de pré-aquecimento do App Check na abertura quando executar em ambiente automatizado de loja (`emRoboLoja == true`, incluindo Firebase Test Lab, Smoke CI e sandbox virtualizada da Google Play), preservando apenas a leitura local do indicador persistido.

#### Scenario: Abertura em robô de loja ou sandbox virtualizada pula o pré-aquecimento do App Check
- **WHEN** o aplicativo inicia em compilação de release oficial dentro de um ambiente automatizado de loja (`emRoboLoja == true`)
- **THEN** o aplicativo carrega o indicador local persistido em `SharedPreferences` e NÃO dispara chamada remota de pré-aquecimento do App Check na abertura.
