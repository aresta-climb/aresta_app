# subpaginas-hub-pico Specification

## Purpose
Controla a visibilidade condicional dos cards de subpáginas no Hub do Pico e fornece o atalho de localização para o Google Maps dentro da subpágina Explorar Local.

## Requirements

### Requirement: Ordem Canônica e Visibilidade Condicional das Seções no Hub do Pico
O Hub do Pico DEVE (MUST) renderizar os cards na ordem fixa **Regras e recomendações**, **Setores & Escaladas**, **Explorar Local** e **Comunidade**, ocultando automaticamente qualquer seção informativa (`SecaoPaginas`) sem conteúdo base, sem subpáginas e sem metadados estruturados associados, sem cards avulsos de créditos fora de `Comunidade`.

#### Scenario: Pico completo exibe cards na ordem canônica com Regras primeiro
- **WHEN** o usuário abre o Hub de um pico que possui conteúdo em `paginas.regras`, `paginas.explorar` e `paginas.comunidade`
- **THEN** o sistema renderiza os cards verticalmente na ordem `Regras e recomendações`, `Setores & Escaladas`, `Explorar Local` e `Comunidade`
- **AND** nenhum card avulso de créditos é renderizado separadamente no Hub.

#### Scenario: Pico sem páginas de regras oculta o card Regras e recomendações
- **WHEN** o usuário abre o Hub de um pico cujo `paginas.regras` não possui `conteudo` base nem `subpaginas`
- **THEN** o card `Regras e recomendações` não é renderizado no Hub do Pico
- **AND** `Setores & Escaladas` aparece como o primeiro card do Hub.

### Requirement: Abertura Direta ou Submenu para Seção Regras
Ao tocar em `Regras e recomendações`, o sistema DEVE (MUST) abrir diretamente o modal textual quando `paginas.regras` tiver apenas `conteudo` base (sem `subpaginas`, título `"Regras e recomendações"`) ou apenas 1 `PaginaTexto` em `subpaginas` (sem `conteudo` base); caso contrário, DEVE navegar para `RegrasPicoPage` exibindo `conteudo` base inline no topo seguido dos cards de `subpaginas` na ordem do Protobuf.

#### Scenario: Regras com exatamente uma página abre diretamente o texto
- **WHEN** o usuário toca em `Regras e recomendações` em um pico sem `conteudo` base e com exatamente uma `PaginaTexto` em `paginas.regras.subpaginas`
- **THEN** o sistema abre diretamente o modal textual dessa única página com seu título e conteúdo Markdown, sem abrir submenu intermediário.

#### Scenario: Regras apenas com conteúdo base abre diretamente o texto
- **WHEN** o usuário toca em `Regras e recomendações` em um pico com `paginas.regras.conteudo` preenchido e sem `subpaginas`
- **THEN** o sistema abre diretamente o modal textual com título localizado de Regras e o Markdown do conteúdo base, sem abrir submenu intermediário.

#### Scenario: Regras com múltiplas páginas abre submenu ordenado
- **WHEN** o usuário toca em `Regras e recomendações` em um pico com duas ou mais subpáginas em `paginas.regras.subpaginas` (ou com `conteudo` base e ao menos uma subpágina)
- **THEN** o sistema navega para a subpágina de regras renderizando o `conteudo` base inline no topo (quando preenchido) seguido por um card clicável para cada `PaginaTexto` em `subpaginas` na exata ordem do Protobuf
- **AND** tocar em qualquer card abre o modal textual daquela única página.

### Requirement: Abertura Direta ou Submenu para Seção Comunidade
Ao tocar em `Comunidade`, o sistema DEVE (MUST) abrir diretamente o modal textual quando não houver associação local e `paginas.comunidade` tiver apenas `conteudo` base (sem `subpaginas`) ou apenas 1 item em `subpaginas` (sem `conteudo` base); caso contrário, DEVE abrir `ComunidadePicoPage` exibindo `conteudo` base inline no topo, cards de `subpaginas` na ordem do Protobuf e o card de associação local.

#### Scenario: Comunidade com uma única página e sem associação abre diretamente o texto
- **WHEN** o usuário toca em `Comunidade` em um pico sem `conteudo` base, com exatamente uma `PaginaTexto` em `paginas.comunidade.subpaginas` e sem `nome_associacao`/`url_filiacao_associacao`
- **THEN** o sistema abre diretamente o modal textual dessa única página sem exibir submenu intermediário.

#### Scenario: Comunidade apenas com conteúdo base e sem associação abre diretamente o texto
- **WHEN** o usuário toca em `Comunidade` em um pico com `paginas.comunidade.conteudo` preenchido, sem `subpaginas` e sem associação local
- **THEN** o sistema abre diretamente o modal textual com título localizado de Comunidade e o Markdown do conteúdo base, sem exibir submenu intermediário.

#### Scenario: Comunidade com múltiplas páginas ou associação exibe submenu na ordem do Protobuf
- **WHEN** o usuário toca em `Comunidade` em um pico com `conteudo` base + subpágina(s), com duas ou mais subpáginas em `paginas.comunidade.subpaginas`, ou com associação local configurada
- **THEN** o sistema navega para a subpágina `Comunidade` renderizando o `conteudo` base inline no topo (quando preenchido), seguido por um card clicável para cada item de `paginas.comunidade.subpaginas` na ordem do Protobuf e pelo card da associação local quando configurada
- **AND** tocar em qualquer card de página abre o modal textual daquela única página.

### Requirement: Página Única por Card sem Carrossel Lateral de Textos
O aplicativo DEVE (MUST) renderizar exatamente uma página Markdown por card clicável em todas as subpáginas informativas do pico, sem agrupar páginas por heurística textual nem abrir modais de carrossel lateral multi-página.

#### Scenario: Múltiplas páginas em Explorar geram cards independentes
- **WHEN** o usuário abre `Explorar Local` em um pico que possui múltiplas subpáginas em `paginas.explorar.subpaginas` (por exemplo, "Como chegar", "Sobre o local" e "Estacionamento")
- **THEN** cada `PaginaTexto` é renderizada como seu próprio card clicável na ordem declarada no Protobuf
- **AND** tocar em qualquer card abre exclusivamente o conteúdo daquela única página em um modal de documento único.

### Requirement: Visibilidade Condicional do Card Explorar Local
O sistema DEVE (MUST) exibir o card "Explorar Local" no Hub do Pico somente quando houver conteúdo base (`paginas.explorar.conteudo`), ao menos uma subpágina em `paginas.explorar.subpaginas`, `descricao` estruturada do pico, ou link/coordenadas geográficas válidas para o Google Maps.

#### Scenario: Pico sem textos de exploração e sem localização oculta Explorar Local
- **WHEN** o usuário abre o Hub de um pico que não possui `paginas.explorar.conteudo`, nem itens em `paginas.explorar.subpaginas`, nem `descricao` do pico, nem `url_google_maps`, nem coordenadas `localizacao`
- **THEN** o card "Explorar Local" não é renderizado na página do pico.

#### Scenario: Pico apenas com coordenadas exibe Explorar Local
- **WHEN** o usuário abre o Hub de um pico sem textos de exploração, mas com coordenadas `localizacao` válidas
- **THEN** o card "Explorar Local" é exibido normalmente no Hub do pico.

#### Scenario: Pico apenas com capa exibe Explorar Local
- **WHEN** o usuário abre o Hub de um pico sem `subpaginas` em `paginas.explorar` nem coordenadas, mas com `paginas.explorar.conteudo` preenchido
- **THEN** o card "Explorar Local" é exibido normalmente no Hub do pico.

### Requirement: Visibilidade Condicional do Card Comunidade
O sistema DEVE (MUST) exibir o card "Comunidade" no Hub do Pico somente quando o croqui possuir `paginas.comunidade.conteudo` preenchido, ao menos uma subpágina em `paginas.comunidade.subpaginas`, ou dados completos de associação local (`nome_associacao` e `url_filiacao_associacao` preenchidos).

#### Scenario: Pico sem dados de comunidade oculta card Comunidade
- **WHEN** o usuário abre o Hub de um pico cujo `paginas.comunidade` não possui `conteudo` base nem `subpaginas` e sem associação local configurada
- **THEN** o card "Comunidade" não é renderizado na página do pico.

#### Scenario: Pico com parceiros ou associação exibe card Comunidade
- **WHEN** o usuário abre o Hub de um pico que possui `paginas.comunidade.conteudo` preenchido, itens em `paginas.comunidade.subpaginas` ou associação local configurada
- **THEN** o card "Comunidade" é exibido no Hub do pico.

### Requirement: Botão Único do Google Maps em Explorar Local com Fallback de Coordenadas
Na subpágina "Explorar Local", o sistema DEVE (MUST) sempre exibir o submenu contendo o conteúdo base opcional (`paginas.explorar.conteudo`) inline no topo, seguido pelo card único "Abrir no Google Maps" como primeiro item clicável (priorizando `url_google_maps` e usando coordenadas `localizacao` E7 como fallback), seguido pelas subpáginas de `paginas.explorar.subpaginas` na exata ordem do Protobuf.

#### Scenario: Prioridade para url_google_maps quando ambos estão presentes
- **WHEN** o usuário acessa "Explorar Local" em um pico que possui `url_google_maps`, `localizacao` e subpáginas em `paginas.explorar.subpaginas`
- **THEN** o sistema renderiza o card "Abrir no Google Maps" antes de todos os cards de `paginas.explorar.subpaginas`
- **AND** tocar nesse card abre a URL definida em `url_google_maps`.

#### Scenario: Fallback automático para coordenadas quando url_google_maps está vazio
- **WHEN** o usuário acessa "Explorar Local" em um pico sem `url_google_maps`, mas com coordenadas `localizacao` válidas em formato E7
- **THEN** o sistema renderiza o card "Abrir no Google Maps" antes dos cards de `paginas.explorar.subpaginas`
- **AND** tocar nesse card abre a URL universal do Google Maps com a latitude e longitude convertidas para graus decimais.

#### Scenario: Capa inline renderizada antes do card do Google Maps e das páginas de explorar
- **WHEN** o usuário acessa "Explorar Local" em um pico que possui `paginas.explorar.conteudo` preenchido, link do Google Maps e subpáginas em `paginas.explorar.subpaginas`
- **THEN** o conteúdo Markdown de `paginas.explorar.conteudo` é renderizado inline no topo, seguido pelo card "Abrir no Google Maps" e depois pelos cards de `paginas.explorar.subpaginas` na ordem do Protobuf.

#### Scenario: Omissão do botão do Google Maps quando não há link nem coordenadas
- **WHEN** o usuário acessa "Explorar Local" em um pico que possui `paginas.explorar.subpaginas`, mas não possui `url_google_maps` nem coordenadas `localizacao` válidas
- **THEN** nenhum botão do Google Maps é exibido e os cards de `paginas.explorar.subpaginas` aparecem na ordem declarada no Protobuf.

### Requirement: Ciclo de Vida Determinístico dos Modelos de Apresentação nas Subpáginas do Pico
As subpáginas informativas e de apoio do Hub do Pico DEVEM (MUST) instanciar, atualizar e descartar seu modelo de apresentação dentro dos marcos de ciclo de vida de estado do componente (inicialização, atualização de propriedades e descarte), jamais recriando o modelo de apresentação ou disparando carregamento assíncrono de traduções durante a função de construção visual de quadros.

#### Scenario: Reconstruções visuais sucessivas em subpágina do pico
- **WHEN** uma subpágina de Regras, Explorar Local, Comunidade ou Apoie sofre múltiplas reconstruções visuais por mudança de tema, mídia/insets ou notificação de idioma sem mudança do croqui alvo
- **THEN** a mesma instância do modelo de apresentação é preservada sem reexecutar carregamentos redundantes durante o desenho do quadro e é descartada limpidamente ao desmontar a página (quando criada internamente).
