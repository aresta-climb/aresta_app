## ADDED Requirements

### Requirement: Telemetria das Três Abas Principais e Origens de Abertura de Croquis Offline
O sistema DEVE (MUST) registrar o evento analítico `navegar_aba` com os identificadores `inicio`, `explorar` e `perfil` ao selecionar cada uma das três abas da barra inferior principal, e DEVE (MUST) distinguir a origem de abertura de croquis offline no evento de abertura de croqui entre `home_salvos_offline` (carrossel da tela inicial), `perfil_meus_croquis` (página aberta pelo atalho da aba `Perfil`) e `login_offline` (página aberta pelo atalho da tela de login).

#### Scenario: Seleção das três abas principais registra identificadores canônicos
- **WHEN** o usuário toca nas abas `Início`, `Explorar` ou `Perfil` na barra inferior principal
- **THEN** o sistema registra o evento `navegar_aba` com `acao` igual a `inicio`, `explorar` ou `perfil`, respectivamente

#### Scenario: Abertura de croqui salvo distingue ponto de entrada entre Início, Perfil e Login
- **WHEN** o usuário abre um croqui baixado offline pelo carrossel da tela `Início`, pela lista aberta a partir da aba `Perfil` ou pela lista aberta a partir da tela de `Login`
- **THEN** o evento de abertura do croqui registra `origem` igual a `home_salvos_offline`, `perfil_meus_croquis` ou `login_offline`, respectivamente

## MODIFIED Requirements

### Requirement: Telemetria de Links Externos de Comunidade e Time
O sistema DEVE (MUST) registrar evento de telemetria com a URL e canal correspondente sempre que o usuário acionar um link externo na seção `Aplicativo e Comunidade` da aba `Perfil` ou na tela "Sobre o Time" (WhatsApp, Instagram, LinkedIn, Discord, GitHub). Adicionalmente, o sistema DEVE validar o retorno de sucesso do mecanismo de abertura nativo e registrar falha no log de auditoria sempre que a abertura não for concluída com sucesso pelo sistema operacional.

#### Scenario: Acesso ao grupo de WhatsApp ou Discord a partir da Comunidade
- **WHEN** o usuário toca no card "Grupo do WhatsApp" ou "Discord dos Desenvolvedores" na seção `Aplicativo e Comunidade` da aba `Perfil`
- **THEN** o sistema registra evento de link externo com a URL no parâmetro `detalhe` e `origem: 'comunidade'` ou `origem: 'sobre_time'` antes de abrir o link externo

#### Scenario: Falha no lançamento de aplicativo ou navegador nativo
- **WHEN** o sistema operacional retornar `false` ou lançar exceção ao tentar abrir um link externo
- **THEN** o sistema registra a ocorrência no log operacional contextualizando o nome do serviço e a URL que falhou

### Requirement: Telemetria de Navegação Interna e Termos na Comunidade
O sistema DEVE (MUST) registrar eventos analíticos ao acionar a navegação para telas institucionais e ao abrir os modais de termos de uso e privacidade a partir da seção `Aplicativo e Comunidade` na aba `Perfil`.

#### Scenario: Toque no card Sobre o Time na Comunidade
- **WHEN** o usuário toca no card "SOBRE O TIME" na seção `Aplicativo e Comunidade` da aba `Perfil`
- **THEN** o sistema despacha evento de telemetria com `acao: 'navegar_sobre_time'` e `origem: 'comunidade'` antes de transicionar a navegação

#### Scenario: Abertura do modal de Termos de Uso e Privacidade
- **WHEN** o usuário toca no card de Termos de Uso e Privacidade na seção `Aplicativo e Comunidade` da aba `Perfil`
- **THEN** o sistema despacha evento de telemetria de abertura de termos com `origem: 'comunidade'`
