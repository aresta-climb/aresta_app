## MODIFIED Requirements

### Requirement: Validação Multiplataforma de Autenticação Sem Senha em Loopback
O servidor local e a jornada pós-build SHALL validar em loopback todos os fluxos de autenticação sem senha e preferências pré-login (atalho para `SettingsPage` com idiomas, Magic Code OTP, Apple ID com `nonce` no iOS Simulator e Google `id_token` com `nonce` no Android e no iOS Simulator), além de logout, upload de foto para `/storage/v1/object/avatars/...`, edição de nome, `refresh_token` e exclusão de conta com confirmação reforçada via *Dados e Privacidade*.

#### Scenario: Ciclo de Magic Code OTP, logout e login social específico por plataforma
- **WHEN** a jornada pós-build executa a sequência de autenticação pela `LoginPage` real
- **THEN** o app abre as configurações sem conta pelo botão dedicado trocando o idioma e retornando ao login, conclui login via Magic Code OTP de 6 dígitos e faz logout pelo diálogo real de confirmação, valida ausência ou presença do botão da Apple conforme a plataforma (concluindo login Apple OIDC com `nonce` e logout no iOS Simulator) e conclui o login Google nativo via `grant_type=id_token` com validação de `nonce` (tanto no Android quanto no iOS Simulator) seguido de seleção/upload de avatar e edição de nome pelo `DialogoEditarPerfil`.

#### Scenario: Renovação de token e exclusão definitiva de conta pela interface
- **WHEN** a jornada conclui as verificações de caderneta, executa a renovação de sessão no `HubPerfilCadernetaPage`, abre **Dados e Privacidade**, aciona a tela dedicada de exclusão de conta, marca o checkbox de ciência, digita o nome do perfil no campo de confirmação e aciona o botão destrutivo
- **THEN** o servidor local valida `POST /auth/v1/token?grant_type=refresh_token` e `POST /rest/v1/rpc/excluir_minha_conta` limpando dados e avatar remotos, e o aplicativo encerra a sessão local zerando a caderneta do dispositivo.
