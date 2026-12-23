# navigation Specification

## ADDED Requirements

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
