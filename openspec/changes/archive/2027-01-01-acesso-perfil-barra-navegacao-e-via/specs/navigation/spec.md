# Spec Delta

## ADDED Requirements

### Requirement: Quinta Aba de Perfil na Barra de Navegação Inferior Principal
A barra de navegação inferior principal (`buildPrimaryBottomNav` em `TreeNavigationWrapper`) DEVE (MUST) apresentar cinco destinos fixos (`Início`, `Explorar`, `Croquis`, `Comunidade` e `Perfil`), omitindo qualquer botão redundante de perfil na barra superior da tela inicial (`ArestaHomeAppBar`).

#### Scenario: Escalador desautenticado toca na aba Perfil
- **WHEN** o escalador sem sessão autenticada toca na 5ª aba (`Perfil` / `btn_nav_perfil`) a partir de qualquer aba principal
- **THEN** o sistema DEVE empilhar a tela de autenticação (`LoginNode`) preservando a aba base ativa como ancestral de retorno e mantendo disponível o atalho direto para `Configurações` na tela de login.

#### Scenario: Escalador autenticado alterna para a aba Perfil
- **WHEN** o escalador autenticado toca na 5ª aba (`Perfil` / `btn_nav_perfil`)
- **THEN** o sistema DEVE exibir `HubPerfilCadernetaPage` (`PerfilNode`) no `IndexedStack` principal com o item `Perfil` destacado na barra inferior e renderizar a miniatura circular da foto de perfil quando disponível.

#### Scenario: Toque longo na aba Perfil abre Configurações diretamente
- **WHEN** o escalador realiza um toque longo (`onLongPress`) sobre o ícone da aba `Perfil` (`btn_nav_perfil`)
- **THEN** o sistema DEVE navegar diretamente para `SettingsNode` (`Configurações`), independentemente de o escalador estar autenticado ou não.

### Requirement: Atalho Contextual para a Caderneta na Página da Via
Quando o escalador possuir uma cadena ou tentativa registrada na escalada exibida na `ViaPage`, a seção de resumo pessoal da via DEVE (MUST) disponibilizar um atalho direto (`btn_ver_caderneta_via`) para abrir a `CadernetaPage` (`CadernetaNode`) sobre a rota atual.

#### Scenario: Escalador acessa a Caderneta a partir de uma via registrada
- **WHEN** o escalador visualiza uma `ViaPage` na qual possui ascensão ou tentativa salva e toca em `"Ver na caderneta"` (`btn_ver_caderneta_via`)
- **THEN** o sistema DEVE empilhar `CadernetaNode` na árvore declarativa, permitindo retornar diretamente à mesma `ViaPage` ao acionar Voltar.
