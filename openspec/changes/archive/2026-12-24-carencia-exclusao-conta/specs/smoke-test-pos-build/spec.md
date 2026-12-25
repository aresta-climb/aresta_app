# smoke-test-pos-build Specification (Delta PEA-0036)

## MODIFIED Requirements

### Requirement: Validação Multiplataforma de Autenticação Sem Senha em Loopback
O servidor local e a jornada pós-build SHALL validar em loopback os fluxos de autenticação sem senha e preferências pré-login (OTP, Apple/Google OIDC com `nonce`, logout, avatar R2, edição de nome, `refresh_token`), além do ciclo completo de agendamento de exclusão (7 dias), persistência offline em disco do portão bloqueante e cancelamento.

#### Scenario: Ciclo de Magic Code OTP, logout e login social específico por plataforma
- **WHEN** a jornada pós-build executa a sequência de autenticação pela `LoginPage` real
- **THEN** o app abre as configurações sem conta pelo botão dedicado trocando o idioma e retornando ao login, conclui login via Magic Code OTP de 6 dígitos e faz logout pelo diálogo real de confirmação, valida ausência ou presença do botão da Apple conforme a plataforma (concluindo login Apple OIDC com `nonce` e logout no iOS Simulator) e conclui o login Google nativo via `grant_type=id_token` com validação de `nonce` (tanto no Android quanto no iOS Simulator) seguido de seleção/upload de avatar e edição de nome pelo `DialogoEditarPerfil`.

#### Scenario: Renovação de token e exclusão definitiva de conta pela interface
- **WHEN** a jornada conclui as verificações de caderneta, executa a renovação de sessão no `HubPerfilCadernetaPage`, abre **Dados e Privacidade**, aciona `PaginaExcluirConta`, marca o checkbox de ciência, digita o nome do perfil e confirma o agendamento
- **THEN** o servidor local valida `POST /auth/v1/token?grant_type=refresh_token`, `POST /rest/v1/rpc/agendar_exclusao_minha_conta` e `POST /auth/v1/logout?scope=global`, oculta as interações do autor em `GET /rest/v1/fila_interacoes`, o aplicativo limpa sessão/caderneta/outbox locais preservando o croqui offline baixado, um novo login exibe imediatamente `PaginaContaExclusaoAgendada` com a data prevista, alternar o servidor para modo offline + reler do disco (`inicializar()`) + remontar a árvore raiz mantém o portão bloqueante ativo sem consultar o servidor (com zero escritas em `cadenas`/`perfis`/`fila_interacoes`), e reativar o servidor e tocar em **Cancelar exclusão** envia `POST /rest/v1/rpc/cancelar_exclusao_minha_conta` restaurando o acesso normal ao app e à caderneta.
