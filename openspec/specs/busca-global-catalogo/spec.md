# busca-global-catalogo Specification

## Purpose

Fornece busca global instantânea e 100% offline desde a instalação sobre todos os picos, grupos, setores e escaladas do catálogo nacional utilizando o banco SQLite `catalogo.db`, pesquisa aproximada (`Fuzzy`), priorização de croquis salvos offline e navegação direta por UID.

## Requirements

### Requirement: Indexação Global Completa via `catalogo.db`
A Busca Global DEVE (MUST) carregar os registros de croquis (`catalogo_croquis`) e entidades (`catalogo_aresta` com tipos `escalada`, `setor` e `grupo`) a partir do `RepositorioCatalogo` (`catalogo.db`) utilizando junção relacional (`LEFT JOIN`) por UID para resolver nomes de setores pais, grupos pais, picos, cidades e estados, tornando 100% do acervo pesquisável mesmo para croquis que nunca foram baixados.

#### Scenario: Pesquisa por via de um croqui ainda não baixado
- **WHEN** o usuário abre a Busca Global recém-instalado (sem croquis baixados) e digita o nome de uma via catalogada no `catalogo.db`
- **THEN** a via é exibida nos resultados com sua modalidade, graduação, nome do setor, nome do pico e estado.

#### Scenario: Filtro por categoria e modalidade
- **WHEN** o usuário seleciona um filtro na Busca Global (`Todos`, `Picos`, `Setores`, `Esportivas`, `Móveis`, `Boulders`, `Highlines`)
- **THEN** a busca restringe os resultados às linhas correspondentes (`catalogo_croquis` para `Picos`, `tipo == 'setor'` ou `'grupo'` para `Setores`, e `escalada_tipo` correspondente para cada modalidade de escalada).

### Requirement: Pesquisa Aproximada (`Fuzzy`) com Priorização de Croquis Offline
A Busca Global DEVE (MUST) executar pesquisa aproximada (`Fuzzy`) tolerante a erros de digitação e acentuação sobre título e subtítulo dos itens do catálogo, e DEVE ordenar os resultados aplicando prioridade (boost de relevância) aos itens pertencentes a croquis já baixados offline (`isDownloaded == true`).

#### Scenario: Desempate e priorização de resultados salvos offline
- **WHEN** o usuário pesquisa um termo que coincide com entidades de relevância similar em um croqui baixado offline e em um croqui não baixado
- **THEN** as entidades pertencentes ao croqui baixado offline são posicionadas no topo da lista de resultados, antes das entidades disponíveis apenas online.

### Requirement: Badge Visual de Disponibilidade Offline
Cada item da lista de resultados da Busca Global pertencente a um croqui salvo localmente (`isDownloaded == true`) DEVE (MUST) exibir uma badge visual explícita indicando que o conteúdo está disponível **`Offline`**.

#### Scenario: Renderização de item salvo offline vs item do catálogo online
- **WHEN** a lista de resultados da Busca Global exibe um item de croqui já baixado e outro de croqui não baixado
- **THEN** o item baixado exibe a badge **`Offline`** destacada com ícone de confirmação, enquanto o item não baixado exibe o indicador de carregamento na nuvem.

### Requirement: Navegação Direta por UID a partir da Busca Global
Ao tocar em um resultado da Busca Global, o sistema MUST bloquear toques concorrentes (`0 ms`), desacoplar o carregamento do ciclo de vida da rota da busca, cancelar temporizadores no descarte e exibir carregamento bloqueante apenas após `150 ms`. Ao concluir ou falhar (mesmo com a busca desmontada), MUST remover a rota de carregamento antes de abrir o destino ou exibir `ModalCroquiSemConexao`.

#### Scenario: Toque em pico ou via não baixados na Busca Global conclui navegação mesmo após fechamento da busca
- **WHEN** o usuário toca em um pico (`ResumoPico`) ou entidade (`uid`) não baixados nos resultados da Busca Global e a rota da Busca Global se fecha enquanto o download sob demanda está em andamento
- **THEN** o carregamento prossegue no contexto do navegador raiz, remove o diálogo de carregamento exatamente ao concluir e abre a página do croqui ou entidade sem travar o spinner na tela

#### Scenario: Desmontagem da Busca Global antes de 150 ms ou durante requisição em voo
- **WHEN** o componente de Busca Global é desmontado antes de o temporizador de `150 ms` disparar ou enquanto uma resolução remota por `uid` está em andamento
- **THEN** o temporizador pendente é cancelado sem acessar nós de foco descartados e qualquer diálogo de carregamento já aberto no navegador raiz é removido no bloco de finalização independentemente de `mounted`

#### Scenario: Toque em via de um croqui não baixado na Busca Global
- **WHEN** o usuário toca em uma escalada nos resultados da Busca Global cujo croqui ainda não está salvo localmente, há conexão com a internet e o download sob demanda leva mais de `150 ms`
- **THEN** o aplicativo exibe o modal bloqueante de carregamento (`"Abrindo <título>..."`), carrega o croqui sob demanda na sessão online, fecha o modal de carregamento e abre diretamente a tela de detalhes daquela escalada com toda a sua hierarquia (`PicoNode -> SetorNode -> ViaNode`).

#### Scenario: Bloqueio de múltiplos toques concorrentes durante o carregamento na Busca Global
- **WHEN** o usuário toca repetidamente em um resultado da Busca Global enquanto a resolução ou requisição de rede ainda está em andamento (mesmo antes dos `150 ms` iniciais)
- **THEN** a trava de concorrência e o modal bloqueante impedem a abertura de resoluções duplicadas, garantindo que no máximo uma navegação ou um único modal de falta de conexão seja exibido.

#### Scenario: Resolução ou falha instantânea (< 150 ms) sem piscar modal de carregamento
- **WHEN** o usuário toca em um resultado da Busca Global e a resolução conclui ou falha em menos de `150 ms` (ex: croqui salvo localmente ou falha imediata de socket em Modo Avião)
- **THEN** o aplicativo cancela a abertura do modal `"Abrindo..."` e abre diretamente a página de destino ou o `ModalCroquiSemConexao` sem piscar um diálogo intermediário na tela.

#### Scenario: Toque em entidade de croqui presente no cache volátil sem internet
- **WHEN** o usuário está sem internet e toca em uma via, setor, grupo ou pico na Busca Global cujo croqui não está em `/downloads`, mas possui o `compilado.binarypb.<sha256>` salvo em `/temp_cache`
- **THEN** o aplicativo carrega o croqui a partir do `/temp_cache` e abre diretamente a página da entidade sem exibir modal de falta de conexão.

#### Scenario: Toque em via, setor, grupo ou pico não baixado na Busca Global sem internet
- **WHEN** o usuário está sem internet e toca em um resultado da Busca Global cujo croqui não está salvo em `/downloads` nem em `/temp_cache`
- **THEN** o aplicativo fecha o modal de carregamento (caso tenha sido exibido) e apresenta uma única instância do modal *bottom sheet* informando o nome da entidade, o croqui ao qual pertence e que o dispositivo está sem conexão, permitindo tocar em **"Tentar novamente"** para abrir o destino quando a conexão voltar.

### Requirement: Reatividade Automática da Busca Global a Atualizações do Catálogo e Troca de Modo
O widget `GlobalSearch` DEVE (MUST) escutar alterações em `RepositorioCatalogo.versaoNotificador` e `DatasetRepository.activeDataset`, invalidando o cache em memória e recarregando automaticamente as entidades do `catalogo.db` ativo sempre que o catálogo for atualizado (via sincronização em segundo plano ou Live Reload) ou quando o usuário alternar entre o Modo Oficial e o Modo Experimental. Quando já houver dados carregados em memória (`_allData` não vazio), a recarga reativa DEVE (MUST) ocorrer de forma silenciosa em segundo plano sem desmontar a lista de resultados visível para exibir indicador de carregamento.

#### Scenario: Atualização imediata da Busca Global após Live Reload no Modo Experimental
- **WHEN** o aplicativo está no Modo Experimental e uma nova versão do `catalogo.db` experimental é aplicada pelo `SyncService` (incrementando `RepositorioCatalogo.versaoNotificador`) ou `activeDataset` é atualizado com a `GlobalSearch` expandida
- **THEN** a `GlobalSearch` recarrega silenciosamente em segundo plano sem substituir a `ListView` por um `CircularProgressIndicator` e passa a exibir imediatamente as vias, setores, grupos e picos atualizados.

#### Scenario: Isolamento de resultados na Busca Global ao entrar ou sair do Modo Experimental
- **WHEN** o usuário alterna entre o Modo Oficial e o Modo Experimental
- **THEN** o `DatasetRepository` limpa as sessões online em memória do modo anterior e a `GlobalSearch` exibe exclusivamente as entidades pertencentes ao catálogo e índice do modo ativo.

### Requirement: Memoização de Índice `Fuzzy` e Virtualização da Lista de Resultados na Busca Global
O componente `GlobalSearch` DEVE (MUST) pré-normalizar as chaves textuais pesquisáveis ao carregar os itens do catálogo, memoizar a instância do índice `Fuzzy` por combinação de conjunto de dados e filtro de categoria ativo (evitando reconstruir o índice a cada tecla digitada) e renderizar a lista de resultados de forma virtualizada sob demanda dentro da área expandida (sem `shrinkWrap: true`).

#### Scenario: Digitação sucessiva de caracteres mantendo o mesmo filtro de categoria
- **WHEN** o usuário digita múltiplos caracteres consecutivos na Busca Global sem trocar o chip de categoria nem atualizar a versão do catálogo
- **THEN** a busca reutiliza o índice `Fuzzy` já memoizado para aquela categoria e constrói apenas os `ListTile`s visíveis na janela de rolagem.
