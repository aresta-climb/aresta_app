# smoke-test-pos-build — Delta PEA-0037

## MODIFIED Requirements

### Requirement: Jornada Ponta a Ponta Pós-Build com Login OIDC e Abertura de Croqui
Antes da aprovação de um lançamento, o pacote descartável compilado com minificação/ofuscação no Android e para o iOS Simulator DEVE (MUST) concluir com sucesso a jornada principal do escalador envolvendo o escopo global de idiomas, clima e comunidade em borda, sem mockar SQLite, Protobuf, caderneta, interações, armazenamento de avatares, modais ou canais nativos.

#### Scenario: Execução completa da jornada de smoke em Android e iOS
- **WHEN** o orquestrador inicia o servidor local de smoke e lança o aplicativo no emulador Android ou no iOS Simulator
- **THEN** o aplicativo inicializa o banco local e os croquis pré-carregados, aceita os Termos de Uso, sincroniza catálogo Protobuf com mapa topográfico e snapshots locais de clima e comunidade (`previsao.binarypb` e `comunidade.binarypb`), valida o atalho de configurações e troca de idioma na tela de login, executa os fluxos reais de UI de autenticação sem senha (OTP, Apple OIDC com `nonce` no iOS e Google OIDC `id_token` com `nonce` em Android e iOS), seleciona e faz upload de foto de perfil `256x256` WebP além de editar o nome no `DialogoEditarPerfil`, registra cadena com voto de grau e beta público pelo `ModalRegistroCadena` (confirmando cartão de consenso estático sem pílulas diretas), edita e exclui comentário, exercita alertas Waze (na `ViaPage`, nas bolhas do `MapaInterativoPage` e na `CadernetaPage`, cobrindo retenção offline `503`, confirmação `+1`, edição, resolução com *"Desfazer"* e exclusão pelo autor), renova token, agenda e cancela a exclusão da conta validando o portão bloqueante offline e a ocultação/restauração em `comunidade.binarypb`, e reporta sucesso sem erros não tratados ao orquestrador

#### Scenario: Falha imediata ao capturar erro de framework ou plataforma durante o smoke
- **WHEN** ocorre qualquer exceção não tratada no framework ou na plataforma nativa, ou alguma etapa falha durante a jornada de smoke
- **THEN** o aplicativo reporta a falha detalhada ao orquestrador local e o pipeline encerra com erro antes do corte de versão

### Requirement: Validação Multiplataforma de Autenticação Sem Senha em Loopback
O servidor local e a jornada pós-build SHALL validar em loopback os fluxos de autenticação sem senha e preferências pré-login (OTP, Apple/Google OIDC com `nonce`, logout, avatar R2, edição de nome, `refresh_token`), além do ciclo completo de agendamento de exclusão (7 dias), ocultação em `comunidade.binarypb`, persistência offline em disco do portão bloqueante e cancelamento.

#### Scenario: Ciclo de Magic Code OTP, logout e login social específico por plataforma
- **WHEN** a jornada pós-build executa a sequência de autenticação pela `LoginPage` real
- **THEN** o app abre as configurações sem conta pelo botão dedicado trocando o idioma e retornando ao login, conclui login via Magic Code OTP de 6 dígitos e faz logout pelo diálogo real de confirmação, valida ausência ou presença do botão da Apple conforme a plataforma (concluindo login Apple OIDC com `nonce` e logout no iOS Simulator) e conclui o login Google nativo via `grant_type=id_token` com validação de `nonce` (tanto no Android quanto no iOS Simulator) seguido de seleção/upload de avatar e edição de nome pelo `DialogoEditarPerfil`.

#### Scenario: Renovação de token e exclusão definitiva de conta pela interface
- **WHEN** a jornada conclui as verificações de caderneta, executa a renovação de sessão no `HubPerfilCadernetaPage`, abre **Dados e Privacidade**, aciona `PaginaExcluirConta`, marca o checkbox de ciência, digita o nome do perfil e confirma o agendamento
- **THEN** o servidor local valida `POST /auth/v1/token?grant_type=refresh_token`, `POST /rest/v1/rpc/agendar_exclusao_minha_conta` e `POST /auth/v1/logout?scope=global`, retorna `HTTP 401` em `GET /rest/v1/interacoes_comunidade` sem Bearer e oculta as interações do autor no pacote `comunidade.binarypb` servido em borda, o aplicativo limpa sessão/caderneta/outbox/overlay otimista locais preservando o croqui offline baixado, um novo login exibe imediatamente `PaginaContaExclusaoAgendada` com a data prevista, alternar o servidor para modo offline + reler do disco (`inicializar()`) + remontar a árvore raiz mantém o portão bloqueante ativo sem consultar o servidor (com zero escritas em `cadenas`/`perfis`/`interacoes_comunidade`), e reativar o servidor e tocar em **Cancelar exclusão** envia `POST /rest/v1/rpc/cancelar_exclusao_minha_conta` restaurando o acesso normal ao app, à caderneta e às contribuições em `comunidade.binarypb`.

### Requirement: Ciclo Ponta a Ponta de Interações Comunitárias, Alertas Waze e Outbox Offline
O servidor local (`ServidorSmokeCi`) e a jornada pós-build (`ExecutorJornadaSmoke`) SHALL prover `/rest/v1/interacoes_comunidade` autenticado (exigindo `pico_id` e rejeitando `status`) e `v1/picos/serra_smoke_ci/comunidade.binarypb` em `v1/indice.binarypb` (com `ETag` e `geradoEm` estáveis para `HTTP 304` e avanço determinístico a cada mutação/transição de carência), exercitando cadeia completa de votos, comentários, alertas Waze, falha `503` offline e ocultação em carência.

#### Scenario: Registro e edição de interação comunitária mais ciclo offline/online de alerta Waze
- **WHEN** a jornada navega até a `ViaPage` e o `MapaInterativoPage` contendo um alerta inicial de outro escalador servido via `comunidade.binarypb` e dispara uma falha `503` controlada na fila remota
- **THEN** o app registra cadena, voto de grau e beta com avatar pelo `ModalRegistroCadena`, edita e depois exclui o comentário público do autor, reporta um novo alerta retendo-o localmente na fila offline e drenando-o após restabelecimento, confirma (`+1`) o alerta de terceiro tocando na bolha flutuante sobre o `MapaInterativoPage`, edita o próprio alerta, aciona resolução seguida de *"Desfazer"* e finalmente exclui o alerta próprio pela `CadernetaPage`.

#### Scenario: Leitura comunitária em borda, escrita com `pico_id`, estabilidade `HTTP 304` e validação de ocultação no pacote comunitário
- **WHEN** a jornada pós-build executa contra `ServidorSmokeCi`
- **THEN** a revalidação sem mutações de `/v1/indice.binarypb` continua retornando `HTTP 304`, `downloadCrag` persiste `previsao.binarypb` e `comunidade.binarypb` (e `deleteCrag` remove ambos), toda escrita em `/rest/v1/interacoes_comunidade` inclui `pico_id = 'serra_smoke_ci'` sem `status`, `GET /rest/v1/interacoes_comunidade` sem `Authorization` recebe `HTTP 401`, e após agendar/cancelar exclusão de conta o `ETag`/`geradoEm` avança deterministicamente e `syncDinamicoService.sincronizar(forcar: true)` + `obterComunidadePico(idCroquiSmoke)` confirma a ocultação e posterior restauração das contribuições do autor.
