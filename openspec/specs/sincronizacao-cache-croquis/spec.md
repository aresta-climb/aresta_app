# sincronizacao-cache-croquis Specification

## Purpose

Define a arquitetura de resolução hierárquica e integridade de cache para croquis (`compilado.binarypb`), garantindo cache-busting mandatório, padronização de nomenclatura e expurgo automático sem custo de hashing em tempo de execução.

## Requirements

### Requirement: Cache-Busting Mandatório na Navegação Online
Toda requisição HTTP destinada a carregar o arquivo compilado de um croqui em modo online DEVE (MUST) incluir o parâmetro de consulta `v=<checksum_sha256>`, cujo valor corresponde ao `checksumSha256Croqui` informado no `indice.binarypb`. O sistema DEVE assumir como premissa mandatória a existência desse checksum, não devendo realizar requisições sem o parâmetro de versão.

#### Scenario: Construção da URL de croqui online com parâmetro de versão
- **WHEN** a URL do croqui é resolvida para visualização online sob demanda
- **THEN** a URL gerada contém a query string `?v=<checksumSha256Croqui>` correspondente ao hash cadastrado no índice.

#### Scenario: Prevenção de cache antigo da CDN
- **WHEN** uma nova versão do croqui é publicada no servidor com novo checksum no índice
- **THEN** a requisição online é enviada com o novo hash no parâmetro `v`, forçando a CDN a entregar a versão mais recente em vez de uma resposta em cache estático.

### Requirement: Endereçamento por Conteúdo no Cache Volátil (`temp_cache`)
O cache temporário de croquis consultados sob demanda DEVE (MUST) armazenar os arquivos seguindo o padrão de nomenclatura `compilado.binarypb.<sha256_real>`, onde `<sha256_real>` é o hash SHA-256 calculado diretamente em memória RAM sobre os bytes recebidos na resposta HTTP (`response.bodyBytes`) antes da escrita em disco. A gravação DEVE (MUST) ser realizada de forma atômica através de um arquivo temporário (`.tmp`) renomeado para `compilado.binarypb.<sha256_real>`, registrando `<sha256_real>` na sessão online e expurgando versões irmãs no mesmo diretório do pico que possuam o prefixo `compilado.binarypb.` e hashes divergentes somente após a conclusão da gravação atômica.

#### Scenario: Reutilização imediata de croqui em cache temporário
- **WHEN** o usuário abre um croqui em modo online e o arquivo `compilado.binarypb.<sha256>` já existe no diretório temporário do pico
- **THEN** o sistema lê o croqui diretamente do arquivo existente no cache volátil sem realizar requisições HTTP de rede.

#### Scenario: Gravação com SHA-256 real em memória quando a CDN sofre cache miss e o R2 entrega versão mais nova
- **WHEN** o sistema requisita `compilado.binarypb?v=<hash_antigo>` a partir de um índice local defasado, mas o cache da CDN sofreu despejo (*LRU eviction*) e a origem (R2) retorna os bytes de uma versão mais recente (`<hash_real>`)
- **THEN** o sistema calcula `<hash_real>` em memória a partir de `response.bodyBytes`, grava atomicamente via `.tmp` para `compilado.binarypb.<hash_real>`, registra `<hash_real>` na sessão online e expurga versões anteriores divergentes após o rename.

#### Scenario: Expurgo de versão antiga ao baixar atualização online
- **WHEN** o sistema baixa uma nova versão do croqui online cujo hash calculado em memória é diferente do arquivo temporário existente
- **THEN** o novo arquivo é gravado primeiramente como `.tmp` e renomeado atomicamente para `compilado.binarypb.<novo_hash>`
- **AND** somente após o rename bem-sucedido a versão antiga com o hash defasado é deletada do diretório temporário.

### Requirement: Padronização de Armazenamento Permanente e Migração Transparente
Os croquis baixados para visualização offline permanente no diretório `/downloads` DEVEM (MUST) ser armazenados sob o caminho canônico `<downloads>/<picoId>/compilado.binarypb`. O sistema DEVE realizar migração transparente sob demanda (*lazy migration*) ao detectar o formato legado `<picoId>.binarypb`, renomeando-o para `compilado.binarypb`, e o serviço de sincronização DEVE remover sobras de arquivos legados após atualizar o pico.

#### Scenario: Leitura com migração transparente de arquivo legado
- **WHEN** o sistema tenta carregar um croqui baixado e localiza `<downloads>/<picoId>/<picoId>.binarypb` na ausência de `compilado.binarypb`
- **THEN** o arquivo legado é renomeado atomicamente para `compilado.binarypb`
- **AND** o croqui é carregado normalmente a partir do novo arquivo.

#### Scenario: Limpeza de arquivo legado no download ou atualização do sync
- **WHEN** o serviço de sincronização conclui o download atômico de uma nova versão para `compilado.binarypb`
- **THEN** o sistema verifica se ainda existe o arquivo legado `<picoId>/<picoId>.binarypb` no disco
- **AND** se existir, remove-o para evitar acúmulo de lixo no armazenamento do dispositivo.

### Requirement: Hierarquia Estrita de Resolução e Zero Hashing em Runtime
A obtenção de um croqui DEVE (MUST) seguir a hierarquia de quatro etapas: (1) Sessão ativa em memória RAM, (2) Armazenamento permanente em `/downloads` priorizando `compilado.binarypb` com migração transparente de arquivos legados, (3) Cache volátil em `/temp_cache` indexado pelo hash atual do índice local, e (4) Download remoto direto da CDN em 1 RTT (`?v=<checksum_local>`) quando o `caminhoRelativo` já constar no índice local em memória, disparando a sincronização do índice (`syncIndex`) de forma silenciosa e não-bloqueante em segundo plano (`unawaited`), ou aguardando `syncIndex` antes do download apenas como fallback quando o `caminhoRelativo` do pico for desconhecido no índice local. Toda rotina de leitura e extração de metadados DEVE delegar para esta hierarquia centralizada sem efetuar leituras manuais isoladas ou cálculos de SHA-256 em tempo de execução nas etapas 1, 2 e 3.

#### Scenario: Resolução priorizando memória RAM
- **WHEN** o croqui do pico solicitado já reside na memória RAM da sessão ativa
- **THEN** o croqui é retornado imediatamente sem acessar o sistema de arquivos ou rede.

#### Scenario: Resolução priorizando armazenamento permanente
- **WHEN** o croqui não está na memória RAM mas existe em `/downloads/<picoId>/compilado.binarypb`
- **THEN** o arquivo é lido e desserializado diretamente sem cálculo de SHA-256 e sem acessar o cache volátil ou a rede.

#### Scenario: Fallback transparente para cache volátil e rede em extração de metadados
- **WHEN** o sistema carregar um croqui ou seus metadados quando não residem em armazenamento permanente
- **THEN** a resolução consulta o arquivo indexado por hash no cache volátil e, se ausente e o `caminhoRelativo` já constar no índice local, requisita imediatamente o download remoto da CDN em 1 RTT com `?v=<checksumSha256Croqui>`, grava no cache volátil com o hash SHA-256 real dos bytes recebidos e dispara `syncIndex` de forma não-bloqueante em segundo plano.

#### Scenario: Fallback de sincronização prévia quando o pico ainda não consta no índice local
- **WHEN** o sistema tenta carregar um croqui cujo identificador ainda não possui `caminhoRelativo` no índice local em memória
- **THEN** a resolução aguarda `syncIndex` para atualizar o índice mestre e o catálogo SQLite antes de realizar o download remoto da CDN.

### Requirement: Sincronização Rápida de Índice e Catálogo Não-Bloqueante para Mídias
A sincronização do índice (`syncIndex`) DEVE (MUST) aguardar apenas a verificação do `indice.binarypb` (via ETag) e a sincronização incremental do `catalogo.db`, retornando imediatamente após atualizar os metadados para liberar fluxos dependentes, enquanto a atualização de thumbnails e de croquis baixados executa de forma assíncrona em segundo plano com commit atômico em disco.

#### Scenario: Retorno rápido do syncIndex antes do download de thumbnails e picos
- **WHEN** `syncIndex()` recebe um novo `indice.binarypb` (`200 OK`) do servidor
- **THEN** ele sincroniza o `catalogo.db` imediatamente, dispara o download de thumbnails e atualização de croquis baixados em segundo plano e retorna sem bloquear o chamador pela conclusão das mídias

#### Scenario: Atualização atômica do dataset ativo após conclusão das thumbnails em segundo plano
- **WHEN** a etapa em segundo plano do `syncIndex` conclui o download dos arquivos `.tmp` de thumbnails e croquis
- **THEN** o sistema renomeia os arquivos de forma atômica antes de emitir a atualização final dos cartões na interface

### Requirement: Resolução Unificada e em Camadas para Capas e Cartões de Picos
A exibição de imagens de capa e miniaturas em cartões e cabeçalhos de picos DEVE (MUST) consultar sob demanda o provedor unificado de imagens em camadas no momento da renderização visual, garantindo a ordem estrita de precedência (armazenamento local permanente ➔ cache volátil por hash ➔ streaming remoto da CDN com gravação atômica), sem realizar desvios para provedores de rede puros desprovidos de cache e sem disparar verificações ou pré-carregamentos de arquivos de capa em disco durante o carregamento de metadados do catálogo ou reordenação de picos baixados.

#### Scenario: Resolução de imagem de cartão com pico baixado
- **WHEN** o cartão de pico for renderizado para um croqui salvo localmente
- **THEN** o provedor localiza a imagem de capa ou miniatura no diretório do pico em disco e a exibe sem realizar requisições de rede.

#### Scenario: Resolução de imagem de cartão em modo online com integridade
- **WHEN** o cartão de pico for renderizado para um croqui em modo online
- **THEN** a imagem é consultada no cache volátil através de seu hash SHA-256 e, na ausência, baixada da CDN e persistida atomicamente no cache volátil antes da exibição.

#### Scenario: Carregamento de metadados locais sem resolução antecipada de capa em disco
- **WHEN** o sistema carrega ou atualiza os metadados locais dos croquis salvos offline na memória
- **THEN** ele vincula os dados estruturados do croqui e do pico sem realizar buscas em disco ou chamadas ao provedor de imagem para resolver caminhos de capa antecipadamente.

### Requirement: Reordenação em Memória na Atualização de Prioridade de Navegação
Ao abrir um croqui, a atualização da lista de prioridade de acesso recente DEVE (MUST) persistir a nova ordem de identificadores e reordenar diretamente em memória as coleções de croquis baixados já carregadas no conjunto de dados ativo, sem reconsultar a existência de arquivos no sistema de arquivos e sem reler ou redesserializar binários `compilado.binarypb` do disco.

#### Scenario: Abertura de croqui salvo offline altera a ordem dos croquis baixados
- **WHEN** o usuário abre um croqui salvo offline que não ocupava a primeira posição da lista de croquis baixados
- **THEN** o identificador do croqui é movido para o topo da lista de prioridade persistida
- **AND** as listas de croquis baixados em memória são reordenadas preservando as instâncias já carregadas sem reler arquivos `compilado.binarypb` do disco.

#### Scenario: Abertura de croqui online não reprocessa croquis salvos offline
- **WHEN** o usuário abre um croqui em modo online que não está salvo no armazenamento permanente
- **THEN** a lista de prioridade persistida registra o acesso recente sem disparar releitura de disco ou reconstrução das listas de croquis baixados em memória.

### Requirement: Preservação de Instâncias Carregadas em Atualizações do Conjunto de Dados
Durante a atualização do conjunto de dados ativo após o download ou exclusão de um croqui, ou ao recarregar o índice em memória (`loadIndiceToMemory`), o sistema DEVE (MUST) reaproveitar as instâncias de croquis baixados já desserializadas em memória (incluindo durante a Fase 1 do `syncIndex` quando o checksum no novo índice tiver mudado mas os novos arquivos ainda estiverem sendo baixados em segundo plano pela Fase 2), realizando leitura, substituição e reconstrução reativa (*hot-reload*) apenas para croquis recém-baixados, ainda não carregados ou cujo commit atômico de atualização na Fase 2 tenha acabado de concluir.

#### Scenario: Download de um novo croqui preserva demais croquis já carregados em memória
- **WHEN** o usuário conclui o download offline de um novo croqui enquanto outros croquis já estavam carregados na lista de baixados
- **THEN** o sistema carrega o binário do novo croqui e reaproveita as instâncias em memória dos croquis anteriormente baixados sem relê-los do disco.

#### Scenario: Preservação sem piscada na Fase 1 e hot-reload atômico na Fase 2 para croqui baixado aberto
- **WHEN** um croqui salvo offline está aberto na tela e a Fase 1 do `syncIndex` carrega um novo `indice.binarypb` com checksum atualizado para esse pico
- **THEN** `loadIndiceToMemory` preserva a instância de `Croqui` já carregada em memória sem exibir tela de carregamento enquanto a Fase 2 baixa os novos arquivos em segundo plano
- **AND** assim que a Fase 2 conclui o rename atômico em `/downloads` e atualiza os metadados do pico, a página aberta reconstrói reativamente (*hot-reload*) com a nova versão do croqui.

#### Scenario: Exclusão de um croqui preserva demais croquis em memória
- **WHEN** o usuário exclui um croqui salvo offline
- **THEN** o croqui excluído é removido da lista de baixados e os demais croquis permanecem com suas instâncias já carregadas em memória sem releitura do disco.

### Requirement: Fallback de Emergência no Cache Volátil em Falha de Rede
Quando o arquivo `compilado.binarypb.<hash_esperado>` não existir no cache volátil (`temp_cache`) e a requisição HTTP para a CDN falhar por ausência de conectividade ou timeout, o sistema DEVE (MUST) verificar se existe qualquer versão anterior `compilado.binarypb.*` no diretório `temp_cache/<picoId>/` e carregá-la como fallback de emergência, registrando o hash correspondente na sessão online.

#### Scenario: Abertura de versão anterior do cache volátil quando sem internet
- **WHEN** o índice local já aponta para `<novo_hash>`, mas o dispositivo está sem conexão com a internet e existe `temp_cache/<picoId>/compilado.binarypb.<hash_antigo>` de uma visualização anterior
- **THEN** o sistema carrega e desserializa `compilado.binarypb.<hash_antigo>` a partir do cache volátil após a falha de rede e abre o croqui normalmente.

### Requirement: Publicação Estagiada de Mídias, Croquis e Manifestos no Deploy
O pipeline de publicação de dados na origem (`update_serving.py`) DEVE (MUST) realizar o upload de arquivos novos ou modificados para o armazenamento de objetos em três estágios sequenciais (cada estágio paralelizado internamente): (1) mídias externas e miniaturas, (2) arquivos `compilado.binarypb`, e (3) manifestos globais (`indice.binarypb`, `indice.yaml`, `catalogo.db`, `arquivos_serving.yaml`) seguidos da invalidação de cache dos manifestos na CDN.

#### Scenario: Ordem estrita de upload evitando envenenamento de cache na CDN
- **WHEN** um deploy contém alterações simultâneas em imagens de setores, arquivos `compilado.binarypb` e `indice.binarypb`
- **THEN** todas as imagens e miniaturas concluem o upload no estágio 1 antes do envio dos arquivos `compilado.binarypb` no estágio 2
- **AND** todos os arquivos `compilado.binarypb` concluem o upload no estágio 2 antes do envio de `indice.binarypb`, `catalogo.db` e `arquivos_serving.yaml` no estágio 3 e do disparo do purge na CDN.

### Requirement: Coalescência Atômica por Pico em Downloads Concorrentes
O serviço de sincronização e download DEVE (MUST) coalescer e serializar solicitações concorrentes para o mesmo `picoId` em ambas as direções (download manual ↔ Fase 2), compartilhando ou serializando a execução até o commit atômico em disco e mantendo `downloadingCrags` ativo durante todo o ciclo.

#### Scenario: Duplo acionamento concorrente do download do mesmo croqui
- **WHEN** uma segunda solicitação de download para o mesmo `picoId` é iniciada enquanto a primeira ainda aguarda permissão de notificação, transfere binários no isolate ou aplica o rename atômico em disco
- **THEN** o sistema reutiliza a operação já em andamento sem instanciar um segundo isolate paralelo sobre o mesmo arquivo `.tmp` e conclui ambas as chamadas com o mesmo resultado sem lançar `FileSystemException` / `OSError (errno = 2)`.

#### Scenario: Coordenação entre atualização automática de segundo plano e download manual
- **WHEN** a etapa em segundo plano do `syncIndex` está atualizando um croqui salvo offline e o usuário aciona simultaneamente o download manual do mesmo `picoId` (ou vice-versa)
- **THEN** ambas as frentes compartilham ou serializam estritamente a execução por `picoId` até o commit em disco, sem disputa de escrita ou renomeação concorrente no diretório do pico e sem deadlock caso ocorra retentativa por divergência de integridade.

#### Scenario: Preservação contínua do estado de progresso até o commit em disco
- **WHEN** um download de croqui é iniciado (incluindo eventual retentativa após atualização de índice e aplicação atômica de arquivos em disco)
- **THEN** o identificador `picoId` permanece presente em `downloadingCrags` ininterruptamente desde o início da operação até o término de todas as etapas de persistência e atualização de metadados.

### Requirement: Controle de Concorrência e Curto-Circuito de Rede em Downloads em Lote
O sistema DEVE (MUST) limitar downloads concorrentes de miniaturas e mídias externas a no máximo 4 transferências simultâneas e abortar imediatamente os itens pendentes na fila em caso de falha de conectividade, preservando arquivos `.tmp` válidos para retomada. Na Fase 2 do `SyncService`, qualquer falha de conectividade nas miniaturas MUST pular `_checkForUpdates`, e uma falha de conectividade em um croqui offline dentro de `_checkForUpdates` MUST encerrar imediatamente o laço para os demais croquis, transicionando para `SyncStatus.offline`.

#### Scenario: Teto máximo de 4 downloads simultâneos em lote grande
- **WHEN** a sincronização identifica mais de 4 miniaturas ou mídias externas que precisam ser baixadas da CDN
- **THEN** no máximo 4 requisições HTTP de mídia permanecem em voo simultaneamente em qualquer instante até o esvaziamento da fila.

#### Scenario: Curto-circuito imediato da fila em queda de conectividade preservando progresso parcial
- **WHEN** um lote de miniaturas ou mídias está em transferência e a conectividade de rede cai no meio do lote esgotando as tentativas de um item em voo
- **THEN** o sistema não dispara requisições HTTP para os itens que ainda aguardavam vez na fila
- **AND** mantém os arquivos `.tmp` já validados em disco para que sejam retomados sem novo download na sincronização subsequente.

#### Scenario: Falha de conectividade em miniaturas pula atualização de croquis offline na Fase 2
- **WHEN** `_syncThumbnails` falha por conectividade (`teveFalhaConectividade == true`) durante a Fase 2 enquanto existem croquis offline desatualizados em `/downloads/`
- **THEN** a Fase 2 NÃO executa `_checkForUpdates` nem instancia isolates de download para os croquis offline
- **AND** preserva os croquis existentes em disco, não sobrescreve o índice local e define `syncStatus` como `SyncStatus.offline`.

#### Scenario: Falha de conectividade em um croqui offline interrompe o laço para os demais croquis em `_checkForUpdates`
- **WHEN** existem múltiplos croquis offline desatualizados em `/downloads/` e o primeiro falha por conectividade (`teveFalhaConectividade == true`) durante `_checkForUpdates`
- **THEN** o serviço interrompe imediatamente o laço sem iniciar download ou isolate para os croquis restantes
- **AND** encerra a Fase 2 com `SyncStatus.offline` sem acionar `forceBypassCache`.

### Requirement: Validação de Integridade SHA-256 em Memória Antes da Escrita Temporária
Durante o download atômico de miniaturas e mídias de croquis, o sistema DEVE (MUST) calcular e validar o checksum SHA-256 diretamente em memória RAM sobre os bytes recebidos na resposta HTTP antes de gravar o arquivo temporário (`.tmp`) no sistema de arquivos, reservando a leitura e verificação de hash em disco exclusivamente para retomar arquivos `.tmp` pré-existentes de execuções anteriores.

#### Scenario: Rejeição em memória sem escrita em disco quando o SHA-256 diverge
- **WHEN** o servidor retorna HTTP 200 com bytes cujo hash SHA-256 calculado em memória difere do checksum esperado pelo índice ou manifesto do croqui
- **THEN** o sistema rejeita os bytes imediatamente sem gravar nem deixar arquivo `.tmp` inválido em disco e sinaliza falha de integridade.

#### Scenario: Gravação única sem releitura redundante quando o SHA-256 confere
- **WHEN** o servidor retorna HTTP 200 com bytes cujo hash SHA-256 calculado em memória corresponde exatamente ao checksum esperado
- **THEN** o sistema grava o arquivo `.tmp` em disco sem precisar reabrir o arquivo recém-gravado para recalcular o hash.

### Requirement: Retentativa com Bypass de Cache Restrita a Divergência de Integridade
O sistema DEVE (MUST) acionar a retentativa automática de `syncIndex` com `forceBypassCache: true` exclusivamente quando a falha decorrer de divergência de SHA-256 ou status HTTP `4xx` (como `404`). Em falhas puras de conectividade ou timeout, o sistema NÃO DEVE (MUST NOT) reexecutar `syncIndex` com bypass de cache, mantendo o índice local e transicionando para `SyncStatus.offline`.

#### Scenario: Falha por queda de rede em segundo plano não dispara bypass de cache
- **WHEN** a atualização de miniaturas ou de croquis falha exclusivamente por erro de conectividade, socket abortado ou timeout
- **THEN** o sistema encerra a tentativa sem reexecutar `syncIndex` com `forceBypassCache: true`, mantém o índice local intacto e atualiza o status de sincronização para `SyncStatus.offline`.

#### Scenario: Divergência de checksum SHA-256 ou HTTP 404 aciona atualização forçada do índice
- **WHEN** o download de uma miniatura ou mídia de croqui recebe bytes com SHA-256 divergente do índice local ou status HTTP `404`
- **THEN** o sistema executa uma única retentativa de `syncIndex` com `forceBypassCache: true` para obter o manifesto atualizado ignorando caches intermediários.

### Requirement: Exclusão Mútua e Serialização do Ciclo Completo de Sincronização
O serviço de sincronização DEVE (MUST) manter no máximo um ciclo completo (`Fase 1 + Fase 2`) em execução simultânea. Chamadas sem `forceBypassCache` durante Fase 2 ativa retornam imediatamente compartilhando a mesma `tarefaMidiasEmSegundoPlano`. Chamadas com `forceBypassCache: true` durante um ciclo ativo aguardam sua conclusão e se coalescem em uma única rodada subsequente, enquanto a retentativa interna por divergência de integridade executa no mesmo ciclo sem deadlock.

#### Scenario: Múltiplas chamadas concorrentes de syncIndex durante Fase 2 ativa
- **WHEN** uma sincronização inicia a Fase 2 após receber `200 OK` em `indice.binarypb` e novas chamadas `syncIndex()` (sem `forceBypassCache`) são disparadas enquanto a Fase 2 ainda atualiza miniaturas ou croquis baixados
- **THEN** o sistema NÃO dispara novo `GET /indice.binarypb` nem inicia uma segunda Fase 2 paralela
- **AND** retorna imediatamente da Fase 1 preservando a mesma `tarefaMidiasEmSegundoPlano` em andamento para chamadores que aguardam a conclusão completa
- **AND** todos os croquis offline atualizados permanecem íntegros em `/downloads/<picoId>/compilado.binarypb` após a finalização do ciclo e em recargas subsequentes do disco.

#### Scenario: Chamada com forceBypassCache durante Fase 2 ativa executa em sequência sem corrida
- **WHEN** uma chamada `syncIndex(forceBypassCache: true)` é acionada enquanto uma Fase 2 anterior ainda está em execução
- **THEN** a nova rodada aguarda a conclusão integral da Fase 2 em curso antes de buscar o novo índice e iniciar sua própria Fase 2
- **AND** múltiplas chamadas `forceBypassCache: true` recebidas durante essa espera são coalescidas em uma única rodada subsequente.

#### Scenario: Retentativa interna de integridade na Fase 2 sem deadlock
- **WHEN** a Fase 2 detecta divergência de SHA-256 ou HTTP `4xx` em mídia ou croqui e aciona a retentativa interna com `forceBypassCache: true`
- **THEN** a retentativa executa dentro do mesmo ciclo serializado sem bloquear indefinidamente e mantendo a trava da Fase 2 ativa até sua conclusão final.

### Requirement: Commit Atômico Fail-Fast sem Deleção Prévia de Arquivos Persistidos
A efetivação em disco DEVE (MUST) pré-validar todos os arquivos `.tmp` antes de alterar destinos, promover mídias antes de `compilado.binarypb`, substituir cada destino via `rename` direto sem deletar previamente o arquivo existente e só depois remover obsoletos (sem remover destinos promovidos). Se qualquer `.tmp` esperado faltar, DEVE (MUST) registrar erro via `AppLogger` e lançar exceção explícita preservando todos os arquivos anteriores.

#### Scenario: Arquivo temporário ausente aborta commit preservando croqui offline existente
- **WHEN** a efetivação atômica é invocada contendo uma entrada cujo arquivo `.tmp` não existe em disco enquanto o arquivo final `compilado.binarypb` já existe
- **THEN** o sistema registra o erro via `AppLogger`, lança `FileSystemException` sem renomear nem remover nenhum arquivo
- **AND** o arquivo `compilado.binarypb` existente em `/downloads/<picoId>/` permanece intacto com seu conteúdo anterior.

#### Scenario: Substituição atômica direta promove mídias antes de compilado.binarypb
- **WHEN** um lote de atualização contém mídias externas `.tmp` e `compilado.binarypb.tmp` para um croqui já baixado
- **THEN** cada arquivo de destino é substituído diretamente via `rename` sem deleção prévia do arquivo anterior
- **AND** `compilado.binarypb` é promovido somente após a promoção das mídias do lote, mantendo o croqui íntegro e reconhecível como baixado.

### Requirement: Verificação Somente-Leitura de Integridade em Mídias Já Persistidas
Ao inspecionar arquivos de mídia já existentes no diretório permanente do croqui (`/downloads/<picoId>/`) para decidir quais arquivos precisam ser baixados na atualização, o sistema DEVE (MUST) executar verificação de hash SHA-256 estritamente somente-leitura, sendo proibido deletar arquivos reais já commitados em disco antes da efetivação atômica da nova versão. A remoção automática de arquivos com hash divergente DEVE (MUST) ficar restrita exclusivamente a arquivos temporários (`.tmp`).

#### Scenario: Falha de rede durante atualização preserva mídias reais anteriores em disco
- **WHEN** um croqui já baixado inicia uma atualização em que uma imagem existente em `/downloads/<picoId>/` possui hash divergente da nova versão, mas o download remoto da nova imagem falha por erro de rede ou timeout
- **THEN** a rotina de atualização não deleta a imagem real existente durante a checagem de integridade
- **AND** tanto `compilado.binarypb` quanto a imagem anterior permanecem intactos no armazenamento permanente do croqui.

### Requirement: Confinamento Canônico contra Path Traversal em Downloads e Mídias Markdown
Todo `picoId` e caminho relativo de arquivo em downloads ou imagens Markdown MUST exigir slug estrito (`^[a-z0-9_-]+$`), rejeitar `..`, barras invertidas e caminhos absolutos e permanecer contido na raiz autorizada; links Markdown MUST permitir apenas esquemas `https` e `http`.

#### Scenario: Arquivo externo ou picoId contendo segmento de escape de diretório é bloqueado
- **WHEN** um índice ou pacote de croqui declara `picoId` ou caminho de mídia contendo `../`, caminho absoluto ou escape para fora de `downloads/`
- **THEN** o sistema MUST abortar imediatamente a operação de arquivo sem tocar fora da pasta autorizada e registrar erro na observabilidade

#### Scenario: Imagem ou link Markdown com caminho fora do diretório do pico ou esquema não-web é recusado
- **WHEN** um texto Markdown referencia `![img](../../shared_prefs/...)` ou um link com esquema `tel:`/`intent:`/`file:`
- **THEN** o componente MUST recusar a leitura fora do diretório do pico e ignorar o acionamento externo do esquema não autorizado

### Requirement: Verificação Obrigatória de Hash SHA-256 Antes da Gravação de Imagens Online
Ao baixar uma imagem sob demanda em modo online, o provedor MUST calcular o hash SHA-256 sobre os bytes recebidos em memória e confirmar igualdade com o `checksumSha256` esperado antes de persistir no cache local, descartando respostas divergentes.

#### Scenario: Resposta HTTP corrompida ou de portal cativo ao carregar imagem online
- **WHEN** o download online de uma foto retorna status `200`, mas o SHA-256 dos bytes recebidos diverge do `checksumSha256` do croqui
- **THEN** o sistema MUST descartar os bytes sem gravar arquivo no cache local e registrar a falha de integridade na observabilidade

### Requirement: Descoberta de Atalho LAN da Prévia Restrita a Redes Privadas RFC-1918 com Fallback pelo Relay
Na prévia remota (`GET /{codigo}/meta`), o atalho direto `urlLocal` MUST ser aceito apenas para IPv4 privado RFC-1918 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) em origem `http://{ip}:{porta}` limpa com `/handshake` válido; caso contrário, a sessão MUST seguir pelo túnel `previa.arestaclimb.com`.

#### Scenario: Computador e celular no mesmo Wi-Fi doméstico usam conexão direta LAN
- **WHEN** `GET /{codigo}/meta` informa um IP privado RFC-1918 e `/handshake` responde dentro do timeout confirmando o serviço do Editor
- **THEN** o aplicativo MUST ativar a conexão direta pela LAN local economizando banda do túnel

#### Scenario: Endereço loopback ou público anunciado em urlLocal ou Wi-Fi público isolado cai para o relay
- **WHEN** `urlLocal` aponta para `127.0.0.1`, `169.254.169.254`, host público externo ou sofre timeout de `/handshake` em Wi-Fi público isolado/4G
- **THEN** o sistema MUST descartar o atalho local sem sondar endereços não-RFC-1918 e manter a sessão pelo túnel `https://previa.arestaclimb.com/{codigo}`

### Requirement: Resiliência contra Terminação Abrupta do Isolate de Sincronização e Preservação do Singleton
O sincronizador MUST monitorar portas `onError` e `onExit` do Isolate de download para destravar filas em falhas abruptas, gravar a URL experimental antes de notificar troca de modo e reutilizar sua instância singleton ao abrir prévias por deep link.

#### Scenario: Morte inesperada do Isolate de download não trava fila pelo restante da sessão
- **WHEN** o Isolate de download encerra abruptamente ou lança erro fatal fora do canal normal de mensagens
- **THEN** o serviço principal MUST capturar o evento pelas portas `onError`/`onExit`, registrar o erro na observabilidade e liberar o mutex de download

### Requirement: Exclusão em Lote Coalescida e Passiva de Croquis Offline
Ao excluir múltiplos croquis salvos offline em lote, o repositório MUST ignorar itens em download/atualização ativa, remover cada diretório permanente junto de seus artefatos dinâmicos e do cache passivo de traduções (sem desserializar binários do disco nem disparar requisições de rede), limpar a lista de prioridade uma única vez e emitir exatamente uma notificação no conjunto de dados ativo.

#### Scenario: Remoção de múltiplos croquis emite única notificação coalescida sem I/O ou rede espúrios
- **WHEN** uma exclusão em lote é executada para múltiplos croquis salvos offline sem downloads ativos nesses identificadores
- **THEN** o sistema remove os diretórios de download, os artefatos dinâmicos offline e as entradas de cache de tradução sem abrir Isolates de leitura nem chamadas HTTP, expurga seus identificadores da lista de prioridade em uma única gravação e emite exatamente uma notificação no conjunto de dados ativo preservando em memória os croquis restantes.

#### Scenario: Proteção contínua de itens em download ou commit atômico da Fase 2 contra exclusão
- **WHEN** um croqui salvo está em download manual ou reservado na Fase 2 da sincronização até a conclusão do commit atômico em disco
- **THEN** seu identificador permanece sinalizado como transferência em andamento durante toda a janela até o término do commit atômico e qualquer tentativa de exclusão individual ou em lote ignora esse croqui preservando seus arquivos `.tmp` e definitivos.
