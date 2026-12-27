## ADDED Requirements

### Requirement: Cobertura Obrigatória do Acionador de Feedback nas Barras e Painéis de Filtro
Todas as páginas navegáveis e rotas de tela cheia de usuário — incluindo detalhes da via, autenticação, busca global e exclusão de conta — bem como o painel modal de filtros e ordenação da aba Explorar DEVEM (MUST) expor o botão padronizado de feedback na extremidade final do cabeçalho, excetuando-se exclusivamente telas bloqueantes ou transitórias de sistema documentadas em verificação arquitetural.

#### Scenario: Abertura contextual do feedback na página da via
- **WHEN** o usuário toca no botão de feedback na barra superior da página de detalhes de uma via
- **THEN** o sistema resolve o identificador do croqui ativo na árvore de navegação e abre a folha de feedback exibindo o seletor entre sugestão sobre o croqui e sugestão sobre o aplicativo.

#### Scenario: Guarda arquitetural detecta nova página ou rota sem botão de feedback
- **WHEN** uma nova página ou rota de tela cheia é adicionada sem barra padrão com feedback, sem acionador explícito de feedback e fora da lista estrita de telas bloqueantes de sistema
- **THEN** a suíte de testes arquiteturais falha apontando o módulo desprotegido.

### Requirement: Isolamento de Modo Neutro em Telas Globais Empilhadas Sobre Croquis
Quando o usuário estiver visualizando uma tela global neutra ou painel neutro (como autenticação, perfil, busca global, exclusão de conta ou filtros do Explorar), mesmo tendo navegado até ela a partir de um pico, setor ou via, o acionamento de feedback DEVE (MUST) abrir em modo neutro de aplicativo sem herdar o identificador do croqui ancestral oculto na pilha.

#### Scenario: Escalador abre autenticação a partir de uma via e aciona feedback
- **WHEN** o escalador desautenticado está em uma via, transiciona para a tela de login (ou abre busca global / exclusão de conta) e toca no botão de feedback
- **THEN** a folha de feedback abre com dimensionamento neutro sem exibir o seletor entre croqui e aplicativo e categoriza o envio automaticamente como aplicativo.
