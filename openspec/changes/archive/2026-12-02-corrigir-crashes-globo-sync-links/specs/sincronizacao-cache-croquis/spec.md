# Spec Delta

## ADDED Requirements

### Requirement: Coalescência Atômica por Pico em Downloads Concorrentes
O serviço de sincronização e download DEVE (MUST) coalescer solicitações concorrentes de download ou atualização para o mesmo identificador de pico (`picoId`), compartilhando uma única execução em voo até a conclusão integral da substituição atômica dos arquivos temporários (`.tmp`) no armazenamento permanente e mantendo o indicador de progresso ativo em `downloadingCrags` durante todo o ciclo da operação.

#### Scenario: Duplo acionamento concorrente do download do mesmo croqui
- **WHEN** uma segunda solicitação de download para o mesmo `picoId` é iniciada enquanto a primeira ainda aguarda permissão de notificação, transfere binários no isolate ou aplica o rename atômico em disco
- **THEN** o sistema reutiliza a operação já em andamento sem instanciar um segundo isolate paralelo sobre o mesmo arquivo `.tmp` e conclui ambas as chamadas com o mesmo resultado sem lançar `FileSystemException` / `OSError (errno = 2)`.

#### Scenario: Coordenação entre atualização automática de segundo plano e download manual
- **WHEN** a etapa em segundo plano do `syncIndex` está atualizando um croqui salvo offline e o usuário aciona simultaneamente o download manual do mesmo `picoId` (ou vice-versa)
- **THEN** ambas as frentes compartilham a mesma execução por `picoId` sem disputa de escrita ou renomeação concorrente no diretório do pico.

#### Scenario: Preservação contínua do estado de progresso até o commit em disco
- **WHEN** um download de croqui é iniciado (incluindo eventual retentativa após atualização de índice e aplicação atômica de arquivos em disco)
- **THEN** o identificador `picoId` permanece presente em `downloadingCrags` ininterruptamente desde o início da operação até o término de todas as etapas de persistência e atualização de metadados.
