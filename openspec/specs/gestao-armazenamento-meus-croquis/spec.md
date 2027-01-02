# gestao-armazenamento-meus-croquis Specification

## Purpose

Define o contrato comportamental de visibilidade de armazenamento ocupado, ordenação em memória e seleção múltipla com exclusão em lote de croquis salvos offline na tela *Meus Croquis*, operando 100% offline sem inventar dados quando metadados pré-computados não existirem.

## Requirements

### Requirement: Exibição Instantânea e Honesta de Espaço Ocupado por Croquis Salvos
A tela *Meus Croquis* MUST exibir o total de guias salvos combinado ao espaço total ocupado no cabeçalho e o selo de tamanho em cada cartão somando o tamanho positivo pré-computado no índice local apenas aos arquivos `.binarypb` efetivados na subpasta local de traduções, sem varrer fotos e omitindo o selo quando o índice não trouxer tamanho positivo.

#### Scenario: Cabeçalho e cartões exibem tamanho pré-computado acrescido de traduções locais efetivadas
- **WHEN** o escalador abre a tela *Meus Croquis* possuindo guias salvos com tamanho pré-computado positivo no índice local e arquivos `.binarypb` (ignorando `.tmp`) na subpasta local de traduções
- **THEN** cada cartão exibe seu tamanho formatado (`KB` inteiros abaixo de `1 MB`, `MB` com 1 casa decimal até `< 1 GB` e `GB` com 2 casas decimais acima disso) somando o pacote pré-computado aos bytes das traduções locais efetivadas
- **AND** o cabeçalho exibe a contagem total de guias salvos e a soma do espaço ocupado no aparelho sem realizar varredura recursiva das fotos dos croquis.

#### Scenario: Omissão honesta de selo de tamanho quando metadado pré-computado do índice inexiste
- **WHEN** um croqui salvo localmente em modo experimental ou de edição não possui tamanho pré-computado positivo no índice local (mesmo que possua arquivos auxiliares na subpasta de traduções)
- **THEN** o cartão omite o selo de tamanho em vez de exibir `0 B`, `0,0 MB` ou um tamanho parcial enganoso restrito às traduções
- **AND** o cabeçalho contabiliza o guia salvo na contagem total sem somar bytes fictícios.

### Requirement: Ordenação Determinística em Memória na Lista de Croquis Salvos
A tela *Meus Croquis* MUST permitir alternar instantaneamente em memória a ordenação dos guias salvos entre *Abertos recentemente* (padrão), *Maior tamanho* e *Ordem alfabética (A–Z)*, operando 100% offline sem reler binários de croquis do disco.

#### Scenario: Ordenação padrão por abertura recente com desempate alfabético para nunca abertos
- **WHEN** a tela *Meus Croquis* é aberta ou o escalador seleciona *Abertos recentemente*
- **THEN** os cartões são listados na ordem de prioridade dos últimos croquis consultados pelo escalador, desempatando guias nunca abertos em ordem alfabética insensível a acentos.

#### Scenario: Ordenação decrescente por maior tamanho ocupado
- **WHEN** o escalador seleciona *Maior tamanho*
- **THEN** os cartões são reordenados do maior para o menor tamanho total em bytes, posicionando eventuais croquis sem tamanho conhecido ao final com desempate alfabético.

#### Scenario: Ordenação alfabética insensível a acentos
- **WHEN** o escalador seleciona *Ordem alfabética (A–Z)*
- **THEN** os cartões são reordenados em ordem crescente pelo nome do pico normalizado sem distinção de maiúsculas ou diacríticos.

### Requirement: Modo de Seleção Múltipla com Cancelamento pelo Primeiro Voltar e Bloqueio de Downloads Ativos
A tela *Meus Croquis* MUST oferecer modo de seleção múltipla acionável por botão dedicado ou toque longo em um cartão, com opções de marcar/desmarcar todos e cancelar, bloqueando exclusão múltipla e individual de itens em download/atualização até o commit atômico e interceptando o primeiro Voltar para apenas sair da seleção.

#### Scenario: Entrada no modo de seleção, marcar todos e soma ao vivo do espaço a liberar
- **WHEN** o escalador toca em *Selecionar* ou mantém pressionado um cartão elegível e marca múltiplos croquis (ou aciona *Selecionar todos*)
- **THEN** a interface exibe caixas de seleção nos cartões e uma barra inferior fixa informando a quantidade selecionada e o total formatado de bytes que serão liberados.

#### Scenario: Primeiro comando Voltar cancela apenas a seleção múltipla em Android e iOS
- **WHEN** o modo de seleção múltipla está ativo e o escalador aciona o gesto/botão Voltar do sistema operacional ou o botão Voltar do cabeçalho
- **THEN** o modo de seleção é encerrado e todas as marcações são limpas mantendo o escalador na tela *Meus Croquis* sem dessincronizar a pilha de navegação
- **AND** somente um segundo acionamento de Voltar desempilha a tela *Meus Croquis*.

#### Scenario: Proteção reativa de croquis em download ou commit atômico de atualização
- **WHEN** um croqui salvo entra ou permanece em download manual ou atualização de segundo plano (incluindo a janela até o commit atômico em disco) enquanto *Meus Croquis* está aberta
- **THEN** esse cartão fica bloqueado contra seleção múltipla (sendo desmarcado automaticamente se estava selecionado) e contra exclusão pela lixeira individual até o término da persistência.

### Requirement: Exclusão em Lote Confirmada com Preservação da Exclusão Individual e Sincronização
Ao confirmar a exclusão dos croquis selecionados em diálogo modal, o sistema MUST remover em lote os diretórios selecionados 100% offline, atualizar a interface em uma única transição consolidada informando o resultado ao escalador e preservar intactos o botão de sincronização manual e a exclusão individual fora do modo de seleção.

#### Scenario: Confirmação e execução da exclusão em lote
- **WHEN** o escalador aciona a exclusão na barra inferior do modo de seleção e confirma o diálogo exibindo a quantidade de guias e o espaço a liberar
- **THEN** todos os croquis selecionados elegíveis são removidos do armazenamento offline de uma só vez sem disparar requisições de rede, o modo de seleção é encerrado e a tela exibe confirmação com o resultado da limpeza.

#### Scenario: Falha parcial de armazenamento durante exclusão em lote
- **WHEN** ocorre falha real de sistema de arquivos ao remover um dos diretórios selecionados durante a exclusão em lote
- **THEN** o sistema conclui a remoção dos demais itens elegíveis, registra o erro completo com pilha de execução na observabilidade, mantém na lista apenas os guias que efetivamente permaneceram em disco e exibe aviso honesto de falha parcial ou erro ao escalador.
