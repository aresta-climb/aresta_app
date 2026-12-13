## Purpose

Interface e navegação sequencial entre múltiplos mapas interativos no aplicativo.

## Requirements

### Requirement: Qualidade, Cobertura (TDD) e Docstrings
O sistema DEVE ser desenvolvido utilizando Test-Driven Development (TDD), com o código alcançando obrigatoriamente 100% de cobertura nos testes unitários e de widget das lógicas e componentes modificados. O código alterado DEVE ser bem comentado, adotando docstrings descritivas nas classes e métodos.

#### Scenario: Validação de Código e Testes
- **WHEN** as modificações de contexto forem aplicadas nas classes de navegação e carrossel
- **THEN** a suíte de testes deve passar com 100% de coverage nas áreas afetadas.
- **AND** a documentação em docstrings deve estar presente explicando o motivo e a forma de passagem dos contextos geográficos.

### Requirement: Carrossel de Mapas Interativos
O sistema DEVE (MUST) prover uma interface para navegar de forma sequencial entre múltiplos mapas interativos (`MapasCarrosselPage`), suportando tanto controles explícitos na barra superior (`<` e `>`) com transição deslizante suave quanto swipe horizontal em visão panorâmica. O carrossel DEVE (MUST) manter o indicador de paginação sincronizado, instruir seus mapas a não fazer "pop" ao acionar "Mais Info" e repassar o contexto geográfico (Grupo/Setor) e de objeto (Escalada) para o auto-foco correto.

#### Scenario: Visualizando a via em múltiplos mapas
- **WHEN** o usuário toca no botão "Ver nos mapas (N)" na tela da Via
- **THEN** a tela de Carrossel de Mapas se abre, focando no primeiro mapa com a rota correspondente focada e animada no centro, utilizando o contexto do Grupo e Setor para localizar a referência correta mesmo em estruturas aninhadas do pico.
- **AND** a barra superior de controle exibe "< 01 de N >".

#### Scenario: Trocando de mapa no carrossel
- **WHEN** o usuário toca no botão ">" ou "<" na barra superior
- **THEN** o carrossel desliza suavemente para o mapa adjacente correspondente, atualizando o indicador de paginação na barra superior mesmo que o mapa atual esteja ampliado.
- **AND** o novo mapa automaticamente executa o autozoom para focar e destacar a exata rota referenciada, correspondendo ao seu `referencedId` e `escaladaContextNome` específico daquele mapa, prevenindo a seleção de outras rotas que compartilhem o mesmo marcador visual (SVG).

#### Scenario: Várias vias no mesmo mapa durante a navegação
- **WHEN** o usuário está num carrossel focado na Rota A, mas toca no SVG da Rota B no mesmo mapa
- **THEN** o cartão flutuante da Rota B aparece no rodapé normalmente.
- **AND** o carrossel continua gerindo as configurações da Rota A no topo da tela, mas se a Rota B possui múltiplos mapas, um botão extra surge no cartão flutuante para "Ver nos mapas".

#### Scenario: Acessando Detalhes da Via através do Carrossel
- **WHEN** o usuário toca no botão "Mais Info" no cartão flutuante de uma rota exibida dentro do carrossel, mesmo que seja a rota originalmente focada ao abrir a tela
- **THEN** o sistema DEVE abrir a tela de Detalhes da Via (PUSH) em vez de fechar o carrossel (POP).

### Requirement: Navegação por Swipe Horizontal e Isolamento de Zoom no Carrossel
O carrossel de mapas interativos DEVE (MUST) permitir a troca de página por gesto de arrastar horizontalmente (swipe) com 1 dedo sempre que o mapa ativo estiver em visão panorâmica (`scale <= 1.01`). Quando o mapa ativo estiver ampliado (`scale > 1.01`), o arrasto DEVE (MUST) mover a imagem no `InteractiveViewer` sem trocar a página, mantendo o estado de zoom isolado por página e reabilitando o swipe ao retornar à visão panorâmica.

#### Scenario: Trocando de mapa por swipe horizontal em visão panorâmica
- **WHEN** o usuário está em um mapa do carrossel sem zoom (`scale <= 1.01`) e arrasta horizontalmente para a esquerda ou para a direita com 1 dedo
- **THEN** o carrossel acompanha o movimento do dedo e realiza a transição para a foto seguinte ou anterior com física nativa de paginação.
- **AND** a barra superior atualiza o indicador de paginação (`02 de N`, etc.) e o estado habilitado/desabilitado das setas `<` e `>`.

#### Scenario: Bloqueio do swipe horizontal quando o mapa ativo está ampliado
- **WHEN** o usuário amplia o mapa ativo (`scale > 1.01`, por pinça, duplo toque ou autozoom) e arrasta horizontalmente sobre a imagem
- **THEN** o gesto executa pan na imagem ampliada dentro do `InteractiveViewer` sem trocar a página ativa do carrossel.
- **AND** ao retornar à visão panorâmica (`scale <= 1.01`, seja por zoom-out manual, duplo toque ou botão de recentralizar), o swipe horizontal volta a trocar de foto normalmente.

#### Scenario: Estado de zoom isolado por página no carrossel
- **WHEN** o usuário amplia o Mapa 1, navega para o Mapa 2 (que está em visão panorâmica `1.0x`) pelas setas e arrasta horizontalmente no Mapa 2
- **THEN** o swipe no Mapa 2 funciona normalmente, pois o bloqueio de swipe considera apenas o estado de zoom da página atualmente ativa.

#### Scenario: Pinça com dois dedos em visão panorâmica
- **WHEN** o usuário está em visão panorâmica (`1.0x`) no carrossel e inicia um gesto de pinça com dois dedos sobre o mapa
- **THEN** qualquer arrasto de página pendente é cancelado e o `InteractiveViewer` aplica o zoom de pinça normalmente.

#### Scenario: Swipe no card flutuante de múltiplas vias não move o carrossel
- **WHEN** um marcador com múltiplas vias está selecionado exibindo o card flutuante no rodapé e o usuário arrasta horizontalmente sobre o card
- **THEN** o card alterna para a via anterior/seguinte sem alterar a página ativa do carrossel.
