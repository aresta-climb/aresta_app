## ADDED Requirements

### Requirement: Ordem Canônica e Visibilidade Condicional das Seções no Hub do Pico
O Hub do Pico DEVE (MUST) renderizar os cards de navegação na ordem fixa: **Regras e recomendações** (antes da navegação do pico), **Setores & Escaladas**, **Explorar Local** e **Comunidade**, ocultando automaticamente qualquer seção informativa (`Regras`, `Explorar Local` ou `Comunidade`) cujo conteúdo esteja vazio e sem renderizar cards avulsos de créditos fora de `Comunidade`.

#### Scenario: Pico completo exibe cards na ordem canônica com Regras primeiro
- **WHEN** o usuário abre o Hub de um pico que possui páginas em `paginas.regras`, `paginas.explorar` e `paginas.comunidade`
- **THEN** o sistema renderiza os cards verticalmente na ordem `Regras e recomendações`, `Setores & Escaladas`, `Explorar Local` e `Comunidade`
- **AND** nenhum card avulso de créditos é renderizado separadamente no Hub.

#### Scenario: Pico sem páginas de regras oculta o card Regras e recomendações
- **WHEN** o usuário abre o Hub de um pico cujo `paginas.regras` está vazio
- **THEN** o card `Regras e recomendações` não é renderizado no Hub do Pico
- **AND** `Setores & Escaladas` aparece como o primeiro card do Hub.

### Requirement: Abertura Direta ou Submenu para Seção Regras
Ao tocar no card `Regras e recomendações`, o sistema DEVE (MUST) abrir diretamente o modal textual da página única quando `paginas.regras` possuir exatamente um item, ou navegar para a subpágina de listagem de regras exibindo um card clicável por `PaginaTexto` na exata ordem do Protobuf quando houver dois ou mais itens.

#### Scenario: Regras com exatamente uma página abre diretamente o texto
- **WHEN** o usuário toca em `Regras e recomendações` em um pico com exatamente uma `PaginaTexto` em `paginas.regras`
- **THEN** o sistema abre diretamente o modal textual dessa única página com seu título e conteúdo Markdown, sem abrir submenu intermediário.

#### Scenario: Regras com múltiplas páginas abre submenu ordenado
- **WHEN** o usuário toca em `Regras e recomendações` em um pico com duas ou mais páginas em `paginas.regras`
- **THEN** o sistema navega para a subpágina de regras listando um card clicável para cada `PaginaTexto` na exata ordem do Protobuf
- **AND** tocar em qualquer card abre o modal textual daquela única página.

### Requirement: Abertura Direta ou Submenu para Seção Comunidade
Ao tocar no card `Comunidade`, o sistema DEVE (MUST) abrir diretamente o modal textual da página única quando `paginas.comunidade` possuir exatamente um item e não houver associação local estruturada configurada; caso contrário, DEVE navegar para a subpágina `Comunidade` listando um card clicável por `PaginaTexto` na ordem exata do Protobuf e o card de associação local quando presente.

#### Scenario: Comunidade com uma única página e sem associação abre diretamente o texto
- **WHEN** o usuário toca em `Comunidade` em um pico com exatamente uma `PaginaTexto` em `paginas.comunidade` e sem `nome_associacao`/`url_filiacao_associacao`
- **THEN** o sistema abre diretamente o modal textual dessa única página sem exibir submenu intermediário.

#### Scenario: Comunidade com múltiplas páginas ou associação exibe submenu na ordem do Protobuf
- **WHEN** o usuário toca em `Comunidade` em um pico com duas ou mais páginas em `paginas.comunidade` (ou com associação local configurada)
- **THEN** o sistema navega para a subpágina `Comunidade` renderizando um card clicável para cada página na exata ordem de `paginas.comunidade`, seguido pelo card da associação local quando configurada
- **AND** tocar em qualquer card de página abre o modal textual daquela única página.

### Requirement: Página Única por Card sem Carrossel Lateral de Textos
O aplicativo DEVE (MUST) renderizar exatamente uma página Markdown por card clicável em todas as subpáginas informativas do pico, sem agrupar páginas por heurística textual nem abrir modais de carrossel lateral multi-página.

#### Scenario: Múltiplas páginas em Explorar geram cards independentes
- **WHEN** o usuário abre `Explorar Local` em um pico que possui múltiplas páginas em `paginas.explorar` (por exemplo, "Como chegar", "Sobre o local" e "Estacionamento")
- **THEN** cada `PaginaTexto` é renderizada como seu próprio card clicável na ordem declarada no Protobuf
- **AND** tocar em qualquer card abre exclusivamente o conteúdo daquela única página em um modal de documento único.

## MODIFIED Requirements

### Requirement: Visibilidade Condicional do Card Explorar Local
O sistema DEVE (MUST) exibir o card "Explorar Local" no Hub do Pico somente quando houver capa textual (`paginas.capa`), ao menos uma página em `paginas.explorar`, `descricao` estruturada do pico, ou link/coordenadas geográficas válidas para o Google Maps.

#### Scenario: Pico sem textos de exploração e sem localização oculta Explorar Local
- **WHEN** o usuário abre o Hub de um pico que não possui `paginas.capa`, nem itens em `paginas.explorar`, nem `descricao` do pico, nem `url_google_maps`, nem coordenadas `localizacao`
- **THEN** o card "Explorar Local" não é renderizado na página do pico.

#### Scenario: Pico apenas com coordenadas exibe Explorar Local
- **WHEN** o usuário abre o Hub de um pico sem páginas de exploração, mas com coordenadas `localizacao` válidas
- **THEN** o card "Explorar Local" é exibido normalmente no Hub do pico.

#### Scenario: Pico apenas com capa exibe Explorar Local
- **WHEN** o usuário abre o Hub de um pico sem páginas em `paginas.explorar` nem coordenadas, mas com `paginas.capa` preenchida
- **THEN** o card "Explorar Local" é exibido normalmente no Hub do pico.

### Requirement: Visibilidade Condicional do Card Comunidade
O sistema DEVE (MUST) exibir o card "Comunidade" no Hub do Pico somente quando o croqui possuir ao menos uma página em `paginas.comunidade` ou dados completos de associação local (`nome_associacao` e `url_filiacao_associacao` preenchidos).

#### Scenario: Pico sem dados de comunidade oculta card Comunidade
- **WHEN** o usuário abre o Hub de um pico cujo `paginas.comunidade` está vazio e sem associação local configurada
- **THEN** o card "Comunidade" não é renderizado na página do pico.

#### Scenario: Pico com parceiros ou associação exibe card Comunidade
- **WHEN** o usuário abre o Hub de um pico que possui itens em `paginas.comunidade` (como parceiros, créditos ou informações locais) ou associação local configurada
- **THEN** o card "Comunidade" é exibido no Hub do pico.

### Requirement: Botão Único do Google Maps em Explorar Local com Fallback de Coordenadas
Na subpágina "Explorar Local", o sistema DEVE (MUST) sempre exibir o submenu contendo a capa opcional (`paginas.capa`) inline no topo, seguida pelo card único "Abrir no Google Maps" como primeiro item clicável (priorizando `url_google_maps` e usando coordenadas `localizacao` E7 como fallback), seguido pelas páginas de `paginas.explorar` na exata ordem do Protobuf.

#### Scenario: Prioridade para url_google_maps quando ambos estão presentes
- **WHEN** o usuário acessa "Explorar Local" em um pico que possui `url_google_maps`, `localizacao` e páginas em `paginas.explorar`
- **THEN** o sistema renderiza o card "Abrir no Google Maps" antes de todos os cards de `paginas.explorar`
- **AND** tocar nesse card abre a URL definida em `url_google_maps`.

#### Scenario: Fallback automático para coordenadas quando url_google_maps está vazio
- **WHEN** o usuário acessa "Explorar Local" em um pico sem `url_google_maps`, mas com coordenadas `localizacao` válidas em formato E7
- **THEN** o sistema renderiza o card "Abrir no Google Maps" antes dos cards de `paginas.explorar`
- **AND** tocar nesse card abre a URL universal do Google Maps com a latitude e longitude convertidas para graus decimais.

#### Scenario: Capa inline renderizada antes do card do Google Maps e das páginas de explorar
- **WHEN** o usuário acessa "Explorar Local" em um pico que possui `paginas.capa` preenchida, link do Google Maps e páginas em `paginas.explorar`
- **THEN** o conteúdo Markdown de `paginas.capa` é renderizado inline no topo, seguido pelo card "Abrir no Google Maps" e depois pelos cards de `paginas.explorar` na ordem do Protobuf.

#### Scenario: Omissão do botão do Google Maps quando não há link nem coordenadas
- **WHEN** o usuário acessa "Explorar Local" em um pico que possui `paginas.explorar`, mas não possui `url_google_maps` nem coordenadas `localizacao` válidas
- **THEN** nenhum botão do Google Maps é exibido e os cards de `paginas.explorar` aparecem na ordem declarada no Protobuf.

## REMOVED Requirements

### Requirement: Visibilidade Permanente de Regras e Recomendações com Mensagem Padrão
**Reason**: Com a adoção de `Croqui.paginas`, seções vazias (incluindo `paginas.regras`) são ocultadas no Hub do Pico e cada regra é renderizada diretamente como página única ou em submenu ordenado, eliminando o bottom sheet fixo com mensagem padrão.
**Migration**: Croquis que desejam exibir regras aos escaladores devem declarar uma ou mais entradas em `Croqui.paginas.regras`.
