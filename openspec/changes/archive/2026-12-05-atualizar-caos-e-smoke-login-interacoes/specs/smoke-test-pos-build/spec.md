# Spec Delta

## MODIFIED Requirements

### Requirement: Restrição Dupla de Hardware Virtual e Loopback no Binário de Smoke
O binário descartável de smoke test DEVE (MUST) restringir sua ativação simultaneamente à flag explícita de compilação de CI, à detecção de execução em emulador Android ou iOS Simulator e a endereços exclusivos de loopback local (`127.0.0.1`, `localhost` ou `10.0.2.2`), silenciando o Sentry e mantendo desvios OIDC e de foto sintética restritos a esse ambiente virtualizado.

#### Scenario: Rejeição de endereço externo fora de loopback
- **WHEN** o binário de smoke recebe um endereço de servidor cujo host não pertence ao conjunto de loopback local permitido
- **THEN** a inicialização de smoke recusa o servidor com erro explícito sem executar desvios de autenticação ou seleção sintética de mídia

#### Scenario: Bloqueio físico fora de emulador ou simulador
- **WHEN** o canal nativo de smoke é consultado fora de um emulador Android QEMU ou fora do ambiente iOS Simulator
- **THEN** a camada nativa não expõe nem executa o desvio local de emissão de token OIDC nem o retorno sintético de foto de perfil

### Requirement: Jornada Ponta a Ponta Pós-Build com Login OIDC e Abertura de Croqui
Antes da aprovação de um lançamento, o pacote descartável compilado com minificação/ofuscação no Android e para o iOS Simulator DEVE (MUST) concluir com sucesso a jornada principal do escalador envolvendo o escopo global de idiomas e clima local, sem mockar SQLite, Protobuf, caderneta, interações, armazenamento de avatares, modais ou canais nativos.

#### Scenario: Execução completa da jornada de smoke em Android e iOS
- **WHEN** o orquestrador inicia o servidor local de smoke e lança o aplicativo no emulador Android ou no iOS Simulator
- **THEN** o aplicativo inicializa o banco local e os croquis pré-carregados, aceita os Termos de Uso, sincroniza catálogo Protobuf com mapa topográfico e snapshots locais de clima, valida o atalho de configurações e troca de idioma na tela de login, executa os fluxos reais de UI de autenticação sem senha (OTP, Apple no iOS e Google OIDC/PKCE), seleciona e faz upload de foto de perfil `256x256` WebP além de editar o nome no `DialogoEditarPerfil`, registra cadena com voto de grau e beta público, vota diretamente nas pílulas de grau, edita e exclui comentário, exercita alertas Waze (na `ViaPage`, nas bolhas do `MapaInterativoPage` e na `CadernetaPage`, cobrindo retenção offline `503`, confirmação `+1`, edição, resolução com *"Desfazer"* e exclusão pelo autor), renova token, exclui a conta e reporta sucesso sem erros não tratados ao orquestrador

#### Scenario: Falha imediata ao capturar erro de framework ou plataforma durante o smoke
- **WHEN** ocorre qualquer exceção não tratada no framework ou na plataforma nativa, ou alguma etapa falha durante a jornada de smoke
- **THEN** o aplicativo reporta a falha detalhada ao orquestrador local e o pipeline encerra com erro antes do corte de versão

### Requirement: Validação Multiplataforma de Autenticação Sem Senha em Loopback
O servidor local e a jornada pós-build SHALL validar em loopback todos os fluxos de autenticação sem senha e preferências pré-login (atalho para `SettingsPage` com idiomas, Magic Code OTP, Apple ID no iOS Simulator, Google `id_token` no Android e Google PKCE no iOS Simulator), além de logout, upload de foto para `/storage/v1/object/avatars/...`, edição de nome, `refresh_token` e exclusão de conta.

#### Scenario: Ciclo de Magic Code OTP, logout e login social específico por plataforma
- **WHEN** a jornada pós-build executa a sequência de autenticação pela `LoginPage` real
- **THEN** o app abre as configurações sem conta pelo botão dedicado trocando o idioma e retornando ao login, conclui login via Magic Code OTP de 6 dígitos e faz logout pelo diálogo real de confirmação, valida ausência ou presença do botão da Apple conforme a plataforma (concluindo login Apple OIDC com `nonce` e logout no iOS Simulator) e conclui o login Google nativo (`id_token` no Android e PKCE `callbackUrl` no iOS Simulator) seguido de seleção/upload de avatar e edição de nome pelo `DialogoEditarPerfil`.

#### Scenario: Renovação de token e exclusão definitiva de conta pela interface
- **WHEN** a jornada conclui as verificações de caderneta e aciona a renovação de sessão e a exclusão de conta no `HubPerfilCadernetaPage`
- **THEN** o servidor local valida `POST /auth/v1/token?grant_type=refresh_token` e `POST /rest/v1/rpc/excluir_minha_conta` limpando dados e avatar remotos, e o aplicativo encerra a sessão local zerando a caderneta do dispositivo.

### Requirement: Ciclo Ponta a Ponta de Interações Comunitárias, Alertas Waze e Outbox Offline
O servidor local e a jornada pós-build SHALL prover persistência para `/rest/v1/fila_interacoes` (`POST`, `PATCH` e `DELETE`) com falha transitória (`503`) e croqui topográfico com POIs, exercitando cadena/voto/beta, pílula direta de grau, edição/exclusão de comentário e alertas Waze (na `ViaPage`, no `MapaInterativoPage` e na `CadernetaPage`, cobrindo offline, `+1`, edição, *"Desfazer"* e exclusão).

#### Scenario: Registro e edição de interação comunitária mais ciclo offline/online de alerta Waze
- **WHEN** a jornada navega até a `ViaPage` e o `MapaInterativoPage` contendo um alerta inicial de outro escalador e dispara uma falha `503` controlada na fila remota
- **THEN** o app registra cadena, voto de grau e beta com avatar pelo `ModalRegistroCadena`, altera o voto tocando diretamente na pílula de consenso, edita e depois exclui o comentário público do autor, reporta um novo alerta retendo-o localmente na fila offline e drenando-o após restabelecimento, confirma (`+1`) o alerta de terceiro tocando na bolha flutuante sobre o `MapaInterativoPage`, edita o próprio alerta, aciona resolução seguida de *"Desfazer"* e finalmente exclui o alerta próprio pela `CadernetaPage`.
