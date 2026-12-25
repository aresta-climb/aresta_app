# autenticacao-escalador Specification

## ADDED Requirements

### Requirement: Retorno Contextual Pós-Autenticação para a Tela de Conteúdo de Origem
Quando o escalador iniciar o fluxo de autenticação a partir de uma tela interna de conteúdo (como página de via, setor, grupo, pico ou caderneta) e concluir o login (incluindo eventual etapa obrigatória de conclusão de perfil no primeiro acesso), o sistema MUST retornar diretamente para o nó de conteúdo que originou o login, direcionando para a aba de Perfil apenas quando o login tiver partido de uma aba raiz ou atalho direto de conta.

#### Scenario: Login iniciado ao interagir em uma via devolve o escalador para a mesma via
- **WHEN** o escalador desautenticado está na página de detalhes de uma via, aciona uma interação autenticada (como registrar alerta, comentário ou ascensão) e conclui o login
- **THEN** o sistema desempilha a tela de autenticação e restaura imediatamente a página da mesma via na árvore de navegação

#### Scenario: Login iniciado a partir da aba Perfil ou tela inicial abre o Hub do Perfil
- **WHEN** o escalador inicia o login diretamente a partir da aba Perfil ou do cabeçalho de conta da tela inicial e conclui a autenticação
- **THEN** o sistema navega para o Hub do Perfil autenticado com acesso completo ao repositório de croquis para hidratação de nomes de vias e alertas
