## MODIFIED Requirements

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
