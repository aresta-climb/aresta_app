## ADDED Requirements

### Requirement: Barra Inferior Principal de Três Abas com Preservação de Estado
A navegação raiz do aplicativo MUST expor exatamente três abas fixas na barra inferior principal — `Início` (índice `0`), `Explorar` (índice `1`) e `Perfil` (índice `2`) — mantendo as abas visitadas montadas em pilha indexada com animações pausadas e foco isolado quando ocultas ou cobertas por páginas empilhadas, e preservando o atalho de toque longo no ícone da aba `Perfil` para abrir diretamente as `Configurações`.

#### Scenario: Troca entre as três abas principais preserva estado e pausa animações ocultas
- **WHEN** o usuário alterna entre as abas `Início`, `Explorar` e `Perfil` na barra inferior principal
- **THEN** o sistema exibe imediatamente a aba selecionada preservando sua posição de rolagem, pausa os tickers e isola o foco das abas inativas

#### Scenario: Toque longo na aba Perfil abre Configurações com ou sem conta
- **WHEN** o usuário mantém pressionado o ícone da aba `Perfil` na barra inferior principal (autenticado ou desautenticado)
- **THEN** o sistema empilha imediatamente a tela de `Configurações` sobre o nó ativo da árvore e retorna a ele ao acionar Voltar

### Requirement: Central de Perfil Aberta sem Login e Estruturada em Duas Seções
A aba `Perfil` MUST abrir diretamente sem bloqueio de login, organizada em duas seções: (1) **Conta e Escaladas** — cabeçalho com edição e 4 métricas quando autenticado, ou convite `Entrar na conta` quando desautenticado, mais `Minha caderneta`, `Meus croquis offline` (com contagem em memória), `Dados e privacidade` e `Sair` (apenas autenticado); e (2) **Aplicativo e Comunidade** — `Configurações`, `Sobre o Time`, canais oficiais, `Termos de Uso e Privacidade` e rodapé de versão.

#### Scenario: Acesso desautenticado e offline à aba Perfil exibe convite discreto e ambas as seções
- **WHEN** o escalador sem conta autenticada e sem internet toca na aba `Perfil`
- **THEN** o sistema renderiza a central completa com o cartão de convite para entrar na conta, `Minha caderneta`, `Meus croquis offline`, `Dados e privacidade`, `Configurações`, `Sobre o Time`, canais da comunidade, `Termos de Uso e Privacidade` e rodapé de versão, ocultando `Editar perfil` e `Sair`

#### Scenario: Acesso autenticado à aba Perfil exibe cabeçalho do atleta, métricas e opção Sair
- **WHEN** o escalador autenticado acessa a aba `Perfil`
- **THEN** a primeira seção exibe o avatar, nome público, clube/associação, botão `Editar perfil`, as 4 métricas (`CADENAS`, `TENTATIVAS`, `PICOS`, `VIAS`) e a opção `Sair`, ocultando o cartão de convite de login

#### Scenario: Subpáginas abertas a partir da aba Perfil desautenticada retornam ao Perfil
- **WHEN** o escalador desautenticado está na aba `Perfil`, abre `Configurações`, `Minha caderneta`, `Meus croquis offline`, `Sobre o Time` ou `Entrar na conta` e aciona o comando Voltar
- **THEN** a árvore de navegação desempilha a tela filha e restaura diretamente a aba `Perfil` na posição anterior, sem desviar o usuário para a aba `Início`

### Requirement: Carrossel Condicional de Croquis Offline na Tela Inicial e Navegação Empilhada de Meus Croquis
A tela `Início` MUST exibir um carrossel horizontal de acesso rápido em 1 toque aos croquis baixados localmente (com atalho `Ver todos` para a página `Meus croquis offline`) exclusivamente quando houver ao menos um croqui salvo no dispositivo, omitindo-se por completo quando não houver downloads. A página `Meus croquis offline` MUST operar como rota empilhada na árvore declarativa com botão de retorno no topo e ação no estado vazio direcionando para a aba `Explorar`.

#### Scenario: Carrossel de croquis offline omitido quando não há guias baixados
- **WHEN** o dispositivo não possui nenhum croqui baixado localmente e o usuário visualiza a aba `Início`
- **THEN** a seção de croquis salvos offline não é renderizada e nenhum quadro vazio ou dado simulado é exibido

#### Scenario: Abertura em 1 toque e navegação para Meus croquis offline com retorno previsível
- **WHEN** há croquis baixados localmente e o usuário toca em um cartão do carrossel da tela `Início` ou toca em `Ver todos`
- **THEN** o toque no cartão abre diretamente a página do pico offline e o toque em `Ver todos` empilha a página `Meus croquis offline` com botão de voltar (toque simples recua um nível; toque longo retorna ao `Início`)

#### Scenario: Falha de integridade ou ausência de arquivo ao abrir croqui listado como baixado reporta erro
- **WHEN** o usuário tenta abrir (pela tela `Início` ou pela página `Meus croquis offline`) um croqui listado como salvo offline cujo arquivo binário está ausente, corrompido ou sem picos
- **THEN** o sistema registra imediatamente erro com pilha completa na observabilidade e apresenta aviso explícito orientando a ressincronização do guia

## MODIFIED Requirements

### Requirement: Desfoco Automático da Busca da Aba Explorar em Interações Externas e Transições de Navegação
O sistema DEVE (MUST) des-selecionar imediatamente a caixa de texto de busca da aba `Explorar` ao interagir fora dela, iniciar rolagem/arrasto, submeter pelo teclado ou sair da aba, preservando o termo digitado e sem reabrir o teclado ao retornar. Ao acionar o botão limpar (`X`), o sistema DEVE (MUST) limpar o texto mantendo o estado de foco vigente.

#### Scenario: Toque em elemento externo na aba Explorar des-seleciona a busca preservando o texto
- **WHEN** o usuário digita um termo na caixa de busca da aba `Explorar` mantendo o campo focado
- **AND** toca em outro elemento da interface (como card de pico, pílula de modalidade, botão de filtros ou área externa)
- **THEN** a caixa de texto perde o foco imediatamente
- **AND** o termo digitado permanece preenchido na barra de busca mantendo a filtragem ativa

#### Scenario: Retorno à aba Explorar após abrir outra página ou trocar de aba não reabre o teclado
- **WHEN** o usuário foca a caixa de busca na aba `Explorar` e digita um termo
- **AND** navega para outra aba da barra inferior (`Início` ou `Perfil`) ou empilha uma rota filha (ex: página de um Pico ou Mapa Global)
- **AND** retorna para a aba `Explorar`
- **THEN** a aba `Explorar` preserva o termo digitado na caixa de busca
- **AND** a caixa de texto permanece des-selecionada sem reabrir o teclado automaticamente

#### Scenario: Acionamento do botão limpar preserva o estado de foco da caixa de busca
- **WHEN** há texto preenchido na caixa de busca da aba `Explorar` e o usuário toca no botão limpar (`X`) enquanto a caixa está focada
- **THEN** o texto é limpo e a caixa de texto permanece focada para nova digitação
- **WHEN** há texto preenchido na caixa de busca da aba `Explorar` e o usuário toca no botão limpar (`X`) enquanto a caixa está des-selecionada
- **THEN** o texto é limpo e a caixa de texto permanece des-selecionada

#### Scenario: Rolagem da lista ou interação no globo des-seleciona a caixa de busca
- **WHEN** a caixa de busca da aba `Explorar` está focada
- **AND** o usuário inicia arrasto vertical na lista de picos, na alça da gaveta ou gesto de navegação no globo 3D
- **THEN** a caixa de texto perde o foco e recolhe o teclado preservando o termo buscado

### Requirement: Ausência de Nós e Rotas Órfãs na Árvore Declarativa
A árvore de navegação declarativa DEVE (MUST) conter exclusivamente nós e construtores de página que possuam fluxos ativos alcançáveis pelo usuário ou por links profundos suportados, removendo integralmente rotas e páginas descontinuadas (como páginas avulsas de GPS ou a antiga aba isolada de Comunidade) para não manter código morto sem ponto de entrada.

#### Scenario: Resolução completa dos nós suportados pela árvore declarativa
- **WHEN** o construtor declarativo da árvore mapeia os tipos de nós válidos do aplicativo
- **THEN** apenas nós ativos de produto são registrados, sem ramificações ou páginas órfãs de GPS ou de aba isolada de Comunidade sem ponto de entrada
