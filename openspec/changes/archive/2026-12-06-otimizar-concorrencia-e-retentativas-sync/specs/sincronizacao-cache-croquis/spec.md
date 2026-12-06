# Spec Delta

## ADDED Requirements

### Requirement: Controle de Concorrência e Curto-Circuito de Rede em Downloads em Lote
O sistema DEVE (MUST) limitar downloads concorrentes de miniaturas e mídias externas a no máximo 4 transferências simultâneas. Ao detectar falha definitiva de conectividade em qualquer item do lote após suas retentativas locais, o sistema DEVE (MUST) abortar imediatamente os itens ainda na fila sem abrir novos sockets, preservando os arquivos `.tmp` já validados para retomada futura.

#### Scenario: Teto máximo de 4 downloads simultâneos em lote grande
- **WHEN** a sincronização identifica mais de 4 miniaturas ou mídias externas que precisam ser baixadas da CDN
- **THEN** no máximo 4 requisições HTTP de mídia permanecem em voo simultaneamente em qualquer instante até o esvaziamento da fila.

#### Scenario: Curto-circuito imediato da fila em queda de conectividade preservando progresso parcial
- **WHEN** um lote de miniaturas ou mídias está em transferência e a conectividade de rede cai no meio do lote esgotando as tentativas de um item em voo
- **THEN** o sistema não dispara requisições HTTP para os itens que ainda aguardavam vez na fila
- **AND** mantém os arquivos `.tmp` já validados em disco para que sejam retomados sem novo download na sincronização subsequente.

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
