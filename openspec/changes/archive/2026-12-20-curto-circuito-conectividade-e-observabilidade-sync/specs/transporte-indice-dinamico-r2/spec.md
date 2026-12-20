## MODIFIED Requirements

### Requirement: Sincronizador Dinâmico Independente com Isolamento e Serialização por Pico
`SyncDinamicoService` SHALL orquestrar `dinamico.arestaclimb.com` isolado do Modo Experimental em `<docs>/dinamico/` e `<temp>/temp_cache/dinamico/`, serializando por `picoId`, retomando artefatos mesmo em `HTTP 304`, enfileirando `forcar: true` concorrente, interrompendo `garantirArtefatosOfflinePico` em falha de conectividade, expondo `teveFalhaConectividade` em `ResultadoSyncDinamico` (falso em `IndiceEtagErroServidor`), retentando 1x sem `If-None-Match` em divergência de SHA-256/4xx e reportando ao Sentry via `logError` se a divergência persistir após o bypass.

#### Scenario: Retomada de artefato pendente em `HTTP 304` e retentativa única sem `If-None-Match` em SHA divergente
- **WHEN** um pico oficial em `<docs>/downloads/` está sem `previsao.binarypb` durante um ciclo `HTTP 304`, ou a CDN devolve bytes com SHA-256 divergente
- **THEN** a Fase 2 executa verificação somente-leitura mesmo em `304`, dispara 1 retentativa com `forceBypassCache: true` omitindo `If-None-Match` quando houver divergência de integridade, e promove atomicamente `<docs>/dinamico/picos/<picoId>/previsao.binarypb`.

#### Scenario: Divergência de SHA-256 persistente após retentativa forçada é reportada via `logError` ao Sentry
- **WHEN** a CDN/R2 devolve bytes com SHA-256 divergente do declarado em `v1/indice.binarypb` tanto na primeira rodada quanto na retentativa forçada (`bypassSemEtag: true`)
- **THEN** a primeira tentativa registra apenas `logAviso` (evitando falso erro em cache stale recuperável)
- **AND** ao confirmar que a divergência persistiu após o bypass, `SyncDinamicoService` registra a falha definitiva via `AppLogger.instance.logError` com `StackTrace` completo, preservando eventuais artefatos anteriores íntegros em disco.

#### Scenario: Queda de conectividade em `garantirArtefatosOfflinePico` interrompe o laço de artefatos do pico
- **WHEN** um pico possui artefatos suportados em `garantirArtefatosOfflinePico` e ocorre falha de conectividade (`falhaConectividade == true`)
- **THEN** o serviço interrompe imediatamente o laço sem disparar requisições HTTP para os artefatos seguintes daquele pico e retorna `false`.

#### Scenario: Exclusão concorrente de pico durante download dinâmico não deixa arquivos zumbis
- **WHEN** `removerArtefatosOfflinePico(picoId)` é chamado enquanto `garantirArtefatosOfflinePico(picoId)` ou a Fase 2 está em andamento para o mesmo `picoId`
- **THEN** as operações são serializadas por `picoId` e o commit revalida que o pico oficial ainda existe em `<docs>/downloads/`, garantindo ausência de `FileSystemException` espúria e zero arquivos zumbis após a exclusão.

#### Scenario: Isolamento de falhas parciais e proteção do índice válido em disco
- **WHEN** um sub-arquivo dinâmico falha na Fase 2 ou um novo `IndiceDinamico` falha na validação de `DecodificadorIndiceDinamico`
- **THEN** o índice válido anterior e os demais artefatos permanecem íntegros em disco e memória (`.binarypb` só é persistido antes de `.etag` após validação completa), e a falha é reportada via `AppLogger`.

### Requirement: Coordenação nos 4 Ganchos de Ciclo de Vida e Integração Reativa do Clima
O aplicativo SHALL coordenar `SyncDinamicoService` nos 4 ganchos (boot/foreground/timer de 10 min, atualização manual, `downloadCrag` oficial *best-effort* e `deleteCrag` oficial) e SHALL conectar `ServicoClimaAltimetria` reativamente sem duplicar `GET /v1/indice.binarypb` nem apagar altimetria local. Na sincronização acoplada, `ServicoClimaAltimetria` SHALL curto-circuitar consultas ao Supabase quando o R2 falhar por conectividade (`teveFalhaConectividade == true`), mantendo o Supabase independente em erros HTTP do servidor R2 (ex.: `HTTP 500`).

#### Scenario: Download e exclusão em Modo Experimental não alteram artefatos dinâmicos oficiais
- **WHEN** o usuário baixa ou exclui uma prévia de croqui com o Modo Experimental ativo
- **THEN** `SyncService.downloadCrag` e `DatasetRepository.deleteCrag` ignoram os ganchos dinâmicos e preservam intacto `<docs>/dinamico/picos/<picoId>/` do catálogo oficial.

#### Scenario: Download offline oficial garante previsão em melhor esforço sem bloquear falha dinâmica
- **WHEN** `SyncService.downloadCrag` conclui no catálogo oficial (por download direto ou coalescência com Fase 2) enquanto `dinamico.arestaclimb.com` está indisponível
- **THEN** `downloadCrag` retorna `true` com o croqui persistido, registra a falha dinâmica via `AppLogger` e permite retomada automática no próximo ciclo de `SyncDinamicoService.sincronizar`.

#### Scenario: Sincronização no boot preserva altimetria local, evita duplicação em JSON e evita duplo GET em `ServicoClimaAltimetria`
- **WHEN** `SyncDinamicoService` entrega um novo `IndiceDinamico` Protobuf no boot antes de a aba Explorar inicializar `ServicoClimaAltimetria`
- **THEN** `ServicoClimaAltimetria` projeta o clima ao vivo diretamente em memória (sem regravar `ArmazenamentoClimaLocal` em JSON nem tocar na altimetria local), ao inicializar preserva tanto a altimetria do disco/semente quanto o clima mais recente já hidratado do Protobuf, e chamadas subsequentes a `sincronizarSeNecessario()` delegam a busca R2 ao `SyncDinamicoService` consultando no Supabase apenas altimetria/histórico quando devidos.

#### Scenario: Curto-circuito do Supabase quando R2 falha por ausência de conectividade, preservando independência em HTTP 500 do R2
- **WHEN** `ServicoClimaAltimetria.sincronizarSeNecessario` executa acoplado a `SyncDinamicoService` e a busca no R2 falha por falta de rede (`teveFalhaConectividade == true`)
- **THEN** `ServicoClimaAltimetria` encerra a sincronização sem consultar `snapshots_altimetria_picos` nem `historico_chuva_picos` no Supabase, preservando o cache local
- **AND** quando a busca no R2 falha por erro HTTP do servidor R2 (ex.: `HTTP 500`, `teveFalhaConectividade == false`), `ServicoClimaAltimetria` mantém as consultas devidas de altimetria e histórico no Supabase de forma independente.
