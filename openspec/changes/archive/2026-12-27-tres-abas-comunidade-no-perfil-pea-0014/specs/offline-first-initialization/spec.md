## MODIFIED Requirements

### Requirement: Montagem Sob Demanda de Abas Secundárias na Navegação Principal
O sistema DEVE (MUST) construir no primeiro frame da aplicação apenas a aba inicialmente ativa da navegação principal (`HomePage`), postergando a instanciação dos widgets das demais abas do `IndexedStack` (`ExplorarPage` e `HubPerfilCadernetaPage`) até que o usuário selecione a respectiva aba pela primeira vez.

#### Scenario: Primeiro frame no Cold Start direcionado à Home
- **WHEN** o aplicativo conclui o bootstrap e monta o `TreeNavigationWrapper` na aba inicial (`HomeNode`)
- **THEN** apenas a `HomePage` é construída no primeiro frame, mantendo placeholders leves nas abas secundárias (`Explorar` e `Perfil`) ainda não visitadas
- **AND** quando o usuário toca em uma aba secundária pela primeira vez (autenticado ou desautenticado), seu widget é construído e passa a ser preservado no `IndexedStack`
