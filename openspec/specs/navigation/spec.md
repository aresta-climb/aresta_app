## Purpose

Define as regras fundamentais de navegação, sincronização da árvore declarativa e preservação de estado da interface do Aresta Climb.

## Requirements

### Requirement: Preservação de Estado da Navegação
O sistema DEVE (MUST) preservar o estado interno (incluindo as posições de rolagem da tela, campos de texto digitados, e os estados de painéis ou sanfonas das páginas) em toda a sua hierarquia visual, restaurando-os intactos quando o usuário navegar de volta para eles.

#### Scenario: Navegando de volta para uma página rolável
- **WHEN** o usuário navega de uma página principal passível de scroll (ex. PicoPage) em direção a uma subpágina mais profunda (ex. SetorPage)
- **AND** o usuário clica no botão "voltar"
- **THEN** o sistema exibe imediatamente a página do Pico exatamente na mesma posição de rolagem (offset) deixada anteriormente.

### Requirement: Sincronia da Árvore de Rotas Declarativa
O componente UI de pilha Declarativa (o `Navigator` nativo) DEVE (MUST) sincronizar perfeitamente as suas ramificações (pages stack) de modo determinístico espelhando o estado interno do `TreeNavigationController`. Qualquer comando de retorno disparado a partir de uma página declarativa da árvore (como o botão voltar da barra superior via `AppNav.back`) DEVE (MUST) delegar a transição ao `TreeNavigationController.goBack()` para avaliar interceptadores de saída antes de remover a página da pilha, reservando o desempilhamento imperativo (`Navigator.pop`) exclusivamente para rotas imperativas sobrepostas (como diálogos, painéis modais ou telas de busca). Adicionalmente, as chaves (Keys) de cada página gerada pelo `Navigator` DEVEM (MUST) ser estritamente únicas baseadas na representação em texto (`toString()`) dos nós. O sistema DEVE garantir que nós logicamente distintos (conforme avaliado pela igualdade na árvore de navegação) nunca produzam a mesma representação de texto, prevenindo conflitos e crashes por chaves duplicadas.

#### Scenario: Retorno gerado pelo Sistema Operacional (Hardware)
- **WHEN** o usuário aciona o recurso nativo de "voltar" de seu dispositivo (botão físico ou gesto na tela)
- **THEN** o sistema DEVE interceptar e disparar `TreeNavigationController.goBack()`
- **AND** o `Navigator` tem de obrigatoriamente refletir a remoção da tela e retroceder suavemente, reativando a camada que repousava por baixo.

#### Scenario: Retorno acionado por botão de interface em página declarativa com interceptador ativo
- **WHEN** o usuário toca no botão "Voltar" da barra superior de uma página declarativa da árvore que possui um interceptador de saída ativo
- **THEN** o sistema avalia o interceptador de saída antes de remover a página da pilha do `Navigator`
- **AND** caso o interceptador cancele o retorno imediato (exibindo um modal de confirmação), a página permanece ativa e montada na pilha declarativa.

#### Scenario: Retorno acionado em rota imperativa sobreposta
- **WHEN** há uma rota imperativa sobreposta (como diálogo, bottom sheet ou delegação de busca) aberta sobre a árvore de navegação e `AppNav.back` é invocado com o contexto dessa rota
- **THEN** o sistema desempilha apenas a rota imperativa sobreposta sem retroceder o nó atual no `TreeNavigationController`.

#### Scenario: Transição entre nós visualmente similares mas logicamente distintos
- **WHEN** o usuário navega de um nó com contexto parcial (ex: uma Via sem setor definido) para um nó atualizado do mesmo recurso com contexto completo (ex: a mesma Via, mas agora com setor resolvido via mapa)
- **THEN** a representação em texto gerada pelo novo nó DEVE ser diferente do nó anterior
- **AND** o `Navigator` DEVE ser capaz de mapear ambos os nós sem lançar uma exceção de chave duplicada (`!keyReservation.contains(key)`).


### Requirement: Navegação Direta para Croquis Não Baixados
O sistema DEVE (MUST) permitir que a seleção de qualquer pico listado nas telas de Explorar (`browse.dart`), Home (`home.dart`) e Mapa Global (`mapa_global.dart`) transicione diretamente para a rota `PicoContextNode` (`PicoDetailsPage`), independentemente de o pico estar previamente baixado ou não no dispositivo.

#### Scenario: Seleção de pico não baixado na grade de croquis
- **WHEN** o usuário toca no card de um pico que possui `isDownloaded == false`
- **THEN** o sistema despacha a navegação para `AppNav.toPico`
- **AND** renderiza a página de detalhes em modo online sem exibir modais de bloqueio de download.

#### Scenario: Seleção de marcador de pico não baixado no Mapa Global
- **WHEN** o usuário seleciona um pico no Mapa Global e toca para abrir seus detalhes
- **THEN** a tela de detalhes do pico é aberta imediatamente consumindo os dados da sessão online.

### Requirement: Contexto de Modo Online na Árvore de Navegação
Os nós de navegação contextualizados a um pico (`PicoContextNode` e seus descendentes `SetorNode`, `ViaNode`, `MapaInterativoNode`) DEVEM (MUST) propagar e manter acessível o estado indicativo de que o pico está sendo visualizado em sessão online, permitindo que as subpáginas renderizem os controles e proteções de modo online.

#### Scenario: Navegação de subpágina dentro de um croqui online
- **WHEN** o usuário navega da página do Pico para um Setor ou Via de um croqui online
- **THEN** a subpágina herda o contexto online
- **AND** mantém o banner e os comportamentos de proteção ativos.

### Requirement: Reconstrução de Linhagem Ascendente em Deep Links
O sistema DEVE (MUST) garantir que qualquer navegação disparada a partir de deep link externo monte a linhagem declarativa completa de ancestrais na árvore de nós (`NavNode`), de modo que o botão voltar ou o gesto de retorno do sistema transicione retroativamente pelos nós pais (`ViaNode -> SetorNode -> PicoNode -> HomeNode`) em vez de fechar o aplicativo ou desorientar o usuário.

#### Scenario: Retorno a partir de uma via aberta por deep link
- **WHEN** o usuário abre uma Via via deep link e aciona o comando voltar
- **THEN** a árvore de navegação retrocede para o Setor pai daquela via
- **AND** um acionamento subsequente retrocede para a página do Pico correspondente, até atingir a raiz (Home).

#### Scenario: Retorno a partir de um setor dentro de grupo aberto por deep link
- **WHEN** o usuário abre um Setor filho de um Grupo via deep link e aciona o comando voltar
- **THEN** a árvore de navegação retrocede para a visualização do Grupo pai
- **AND** o retorno subsequente alcança o Pico pai.

### Requirement: Rota Unificada de Exploração de Setores e Escaladas
A árvore de navegação declarativa DEVE (MUST) manter uma rota unificada para a exploração de setores e escaladas de um pico (`SetoresNode`), capaz de receber opcionalmente uma modalidade ou aba inicial para exibição, garantindo retrocompatibilidade com links ou histórico que apontem para o índice de escaladas.

#### Scenario: Transição para a rota de exploração a partir do Hub
- **WHEN** o usuário seleciona o card de exploração no Hub do Pico
- **THEN** o controlador de navegação direciona para o nó unificado `SetoresNode`
- **AND** a árvore de navegação reflete o caminho `Início -> Pico (cragId) -> Setores`.

#### Scenario: Compatibilidade com requisição direta de índice de escaladas
- **WHEN** uma navegação ou deep link requisitar abertura direta do catálogo de escaladas (`IndiceEscaladasNode`)
- **THEN** o sistema resolve a navegação direcionando para a visualização correspondente na página de exploração unificada.


### Requirement: Preservação de Instâncias de Páginas e ViewModels na Pilha Declarativa
O controlador de navegação em árvore (`TreeNavigationWrapper`) DEVE (MUST) preservar e reutilizar as instâncias de `Page` e seus respectivos ViewModels para nós que permanecem inalterados na pilha de rotas durante transições de navegação (push ou pop), evitando reconstruções e reinstanciações de rotas subjacentes. Como páginas em cache não remontam ao retornar de subpáginas filhas, interceptadores de retorno (`onBackInterceptor`) DEVEM (MUST) permanecer ativos enquanto a navegação permanecer no mesmo croqui (`staysInSameCroqui == true`), e toda rota modal imperativa sobreposta à árvore DEVE (MUST) ser aberta no `Navigator` raiz (`rootNavigator: true` / `useRootNavigator: true`) acima do `PopScope` do `TreeNavigationWrapper`.

#### Scenario: Empilhamento de nova página sobre a página do Pico
- **WHEN** o usuário está na página de detalhes do Pico (`PicoNode`) e navega para um Setor (`SetorNode`), Via (`ViaNode`) ou Mapa (`MapasCarrosselNode`)
- **THEN** a `Page` e o `PicoViewModel` correspondentes ao `PicoNode` subjacente são reutilizados na lista declarativa do `Navigator` sem reinstanciação durante a animação de transição

### Requirement: Injeção do DatasetResolver Compartilhado no Construtor Reativo de Página
O `PageListenableBuilder` DEVE (MUST) resolver e disponibilizar a instância compartilhada do `DatasetResolver` do croqui ativo para as páginas filhas da hierarquia, garantindo acesso imediato O(1) às entidades resolvidas durante a transição de rota.

#### Scenario: Construção de página de Setor, Via ou Mapa via PageListenableBuilder
- **WHEN** o `PageListenableBuilder` constrói uma página contextualizada a um croqui
- **THEN** ele obtém a instância cacheada de `DatasetResolver` do `Pico`/`Croqui` atual e resolve o setor, grupo e escalada sem reindexar o pico

### Requirement: Minimização Não-Destrutiva ao Acionar Retorno na Raiz da Navegação
Quando o usuário acionar o comando de retorno do sistema operacional estando na raiz da tela inicial (`HomeNode`), o sistema DEVE (MUST) enviar a tarefa do aplicativo para segundo plano preservando a atividade principal e o motor de renderização vivos em memória, evitando a destruição da atividade e forçar um novo *Cold Start* na reabertura subsequente. Como a `FlutterEngine` permanece residente em memória entre dias quando minimizada, guardas de sessão em memória que precisam reiniciar periodicamente DEVEM (MUST) vincular seu estado à data civil local (com relógio injetável para testes) em vez de depender de uma flag `static bool` simples.

#### Scenario: Botão ou gesto Voltar acionado na raiz da Home no Android
- **WHEN** o usuário está na raiz da aba inicial (`HomeNode`) sem diálogos ou painéis de feedback abertos e aciona o gesto ou botão "Voltar" do sistema
- **THEN** o aplicativo move a tarefa para segundo plano (`moveTaskToBack`) mantendo a `MainActivity` e a `FlutterEngine` ativas em memória
- **AND** ao reabrir o aplicativo em seguida, a sessão retoma instantaneamente (*Warm/Hot Start*) sem reinicializar o motor nem travar na splash screen

#### Scenario: Fallback seguro quando o canal nativo não está disponível
- **WHEN** o usuário aciona o comando "Voltar" na raiz da `HomeNode` em ambiente de teste de widget ou plataforma onde o canal nativo de minimização não está registrado
- **THEN** o sistema realiza fallback seguro para `SystemNavigator.pop()` sem lançar exceção não tratada

### Requirement: Desfoco Automático da Busca da Aba Explorar em Interações Externas e Transições de Navegação
O sistema DEVE (MUST) des-selecionar imediatamente a caixa de texto de busca da aba `Explorar` ao interagir fora dela, iniciar rolagem/arrasto, submeter pelo teclado ou sair da aba, preservando o termo digitado e sem reabrir o teclado ao retornar. Ao acionar o botão limpar (`X`), o sistema DEVE (MUST) limpar o texto mantendo o estado de foco vigente.

#### Scenario: Toque em elemento externo na aba Explorar des-seleciona a busca preservando o texto
- **WHEN** o usuário digita um termo na caixa de busca da aba `Explorar` mantendo o campo focado
- **AND** toca em outro elemento da interface (como card de pico, pílula de modalidade, botão de filtros ou área externa)
- **THEN** a caixa de texto perde o foco imediatamente
- **AND** o termo digitado permanece preenchido na barra de busca mantendo a filtragem ativa

#### Scenario: Retorno à aba Explorar após abrir outra página ou trocar de aba não reabre o teclado
- **WHEN** o usuário foca a caixa de busca na aba `Explorar` e digita um termo
- **AND** navega para outra aba da barra inferior (ex: `Início`, `Comunidade` ou `Perfil`) ou empilha uma rota filha (ex: página de um Pico ou Mapa Global)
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
