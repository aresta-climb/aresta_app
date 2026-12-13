## ADDED Requirements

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

## MODIFIED Requirements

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
