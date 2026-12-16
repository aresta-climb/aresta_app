# Spec Delta

## ADDED Requirements

### Requirement: Atalho Direto para Croquis Salvos Offline na Tela de Login Sem Conta
A tela de login sem senha DEVE (MUST) disponibilizar, em todas as plataformas, um botão de acesso direto aos croquis salvos offline ao lado do atalho de configurações do aplicativo, permitindo consultar guias baixados sem exigir autenticação ou conexão de rede e saltando a tela de perfil intermediária ao voltar.

#### Scenario: Escalador sem conta abre croquis salvos a partir da tela de login offline
- **WHEN** o escalador desautenticado acessa a tela de login (inclusive sem sinal de internet) e aciona o botão de croquis salvos offline
- **THEN** o sistema DEVE abrir imediatamente a página de croquis salvos offline sem exigir login e sem disparar requisições obrigatórias de autenticação.

#### Scenario: Retorno da página de croquis salvos aberta via tela de login
- **WHEN** o escalador desautenticado abriu a página de croquis salvos offline a partir da tela de login e aciona o comando voltar
- **THEN** o sistema DEVE retornar à tela anterior na árvore de navegação saltando qualquer tela de perfil autenticado intermediária.
