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

### Requirement: Interceptadores de Saída Vinculados ao Nó Proprietário
O controlador da árvore declarativa MUST vincular cada interceptador de saída ao nó específico que o registrou, avaliando o interceptador sempre que qualquer transição declarativa (`voltar`, `ir para o início` ou navegação para fora da subárvore daquele nó) estiver prestes a remover o nó proprietário da pilha ativa, e concluindo integralmente a transição originalmente solicitada quando a saída for autorizada.

#### Scenario: Navegação interna dentro da subárvore do nó proprietário preserva o interceptador
- **WHEN** um nó de croqui registra um interceptador de saída e o usuário navega entre setores, grupos, vias, páginas textuais ou mapas pertencentes ao mesmo croqui
- **THEN** o interceptador permanece registrado no nó proprietário sem ser disparado nem sobrescrito pelas transições internas

#### Scenario: Retorno direto ao início a partir de subpágina aciona o interceptador do ancestral
- **WHEN** o usuário está em uma subpágina profunda de um croqui com interceptador ativo e aciona o retorno direto à tela inicial
- **THEN** o sistema avalia o interceptador do nó ancestral antes de desmontar a pilha do croqui e, uma vez confirmada a saída, transiciona diretamente para a tela inicial em vez de retroceder apenas um nível

### Requirement: Unicidade de Caminhos e Preservação de Linhagem no Carrossel de Mapas
Os nós de visualização do carrossel de mapas MUST compor sua identidade textual utilizando o caminho relativo completo de cada imagem de mapa (evitando colisões entre arquivos homônimos em diretórios distintos), MUST preservar nós de via intermediários na pilha quando o contexto de via em foco mudar e MUST ressincronizar a página visível sempre que o índice solicitado divergir da página atualmente exibida pelo usuário.

#### Scenario: Transição entre dois mapas com mesmo nome de arquivo em pastas distintas
- **WHEN** o usuário navega entre mapas de setores ou grupos distintos cujas imagens possuem o mesmo nome base em subdiretórios diferentes (ex.: `setor_a/mapa.webp` e `setor_b/mapa.webp`)
- **THEN** cada nó produz uma chave declarativa única sem causar colisão de páginas no navegador

#### Scenario: Abertura do mapa do setor a partir de uma via após já tê-lo visitado pelo setor
- **WHEN** o usuário abre o mapa a partir da página do setor, seleciona uma via para abrir sua página de detalhes e, dentro da via, toca para visualizar a via no mapa
- **THEN** a árvore mantém a página da via na pilha intermediária de modo que o comando Voltar retorne do mapa para a página da via

#### Scenario: Reenvio do índice inicial após deslize manual no carrossel
- **WHEN** o carrossel foi aberto na primeira página, o usuário desliza manualmente para outra página e uma atualização declarativa solicita novamente a primeira página
- **THEN** o carrossel reposiciona a visualização na primeira página solicitada

### Requirement: Proteção da Rota Raiz em Diálogos Bloqueantes de Abertura de Croqui
Qualquer diálogo modal de carregamento exibido durante a abertura sob demanda de um croqui MUST bloquear o fechamento acidental pelo botão Voltar do sistema enquanto o carregamento estiver ativo e MUST remover exclusivamente a sua própria rota modal ao concluir ou falhar, jamais desempilhando a rota raiz da aplicação.

#### Scenario: Botão Voltar pressionado durante carregamento sob demanda de croqui
- **WHEN** o usuário seleciona um croqui não baixado e pressiona o botão físico ou gesto Voltar durante a requisição de carregamento
- **THEN** o diálogo bloqueante permanece íntegro até a conclusão ou falha da tentativa e, ao encerrar, remove apenas a rota do próprio diálogo mantendo a árvore principal visível

#### Scenario: Exceção ou desmontagem do chamador durante abertura de croqui
- **WHEN** a obtenção do croqui falha com exceção ou o widget que disparou a abertura é desmontado antes do término da requisição
- **THEN** a rota do diálogo de carregamento é removida deterministicamente sem deixar indicador infinito preso na tela e sem afetar a rota raiz

### Requirement: Deduplicação de Carregamento e Poda Cirúrgica de Nós Inválidos
O construtor reativo de páginas contextualizadas a um croqui MUST deduplicar requisições simultâneas de carregamento para o mesmo identificador de croqui quando múltiplas páginas da mesma linhagem montam no mesmo quadro e, caso o croqui ou entidade alvo deixe de existir, MUST podar exclusivamente o nó inválido da árvore de navegação sem desempilhar rotas não relacionadas no topo.

#### Scenario: Montagem simultânea de linhagem profunda de um croqui não carregado em memória
- **WHEN** uma navegação direta monta simultaneamente as páginas de Pico, Setor e Via de um mesmo croqui
- **THEN** o sistema dispara apenas uma única operação de carregamento para aquele identificador de croqui

#### Scenario: Remoção de entidade subjacente com outra tela empilhada no topo
- **WHEN** um nó intermediário da árvore torna-se inválido após atualização de dados enquanto uma tela global (como Configurações ou Login) está no topo da pilha
- **THEN** o sistema remove apenas o nó inválido e seus descendentes dependentes, preservando a tela global ativa no topo

### Requirement: Resolução de Escalada sem Setor Explícito
Quando um nó de via referenciar o nome de uma escalada sem informar o nome do setor pai, o resolvedor de entidades do croqui MUST localizar a escalada varrendo os setores do grupo informado (ou todos os setores avulsos e agrupados do pico), preenchendo automaticamente o setor e o grupo correspondentes.

#### Scenario: Abertura de nó de via contendo apenas identificador do croqui e nome da escalada
- **WHEN** a árvore navega para uma via cujo nome de setor está omitido
- **THEN** o sistema localiza a escalada e seu setor hospedeiro no pico e renderiza a página da via sem falhar com erro de entidade não encontrada

### Requirement: Ausência de Nós e Rotas Órfãs na Árvore Declarativa
A árvore de navegação declarativa DEVE (MUST) conter exclusivamente nós e construtores de página que possuam fluxos ativos alcançáveis pelo usuário ou por links profundos suportados, removendo integralmente rotas e páginas descontinuadas (como páginas avulsas de GPS ou a antiga aba isolada de Comunidade) para não manter código morto sem ponto de entrada.

#### Scenario: Resolução completa dos nós suportados pela árvore declarativa
- **WHEN** o construtor declarativo da árvore mapeia os tipos de nós válidos do aplicativo
- **THEN** apenas nós ativos de produto são registrados, sem ramificações ou páginas órfãs de GPS ou de aba isolada de Comunidade sem ponto de entrada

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
