## MODIFIED Requirements

### Requirement: Decodificação Protobuf em Segundo Plano com Validação Fail-Fast
A decodificação de `IndiceDinamico` e `PrevisaoPicoDetalhada` SHALL executar em `Isolate.run`, validando invariantes físicas, temporais, unicidade e segurança de caminhos/hashes, preservando `NaN` como ausência honesta e ignorando tipos futuros desconhecidos de `TipoArtefatoDinamico` com wire varint válido.

#### Scenario: Decodificação fiel de `IndiceDinamico` completo com campos `NaN` e `resumos_picos`
- **WHEN** `DecodificadorIndiceDinamico.decodificarEmSegundoPlano` recebe `IndiceDinamico` válido contendo `bolhas_chuva`, `bolhas_incendio`, `chuva_24h_por_pico`, `picos_sob_radar`, `saude_fontes` e `resumos_picos` com artefato `PREVISAO` válido e um artefato com código de enum futuro desconhecido (armazenado exclusivamente em `varints` de `unknownFields` do campo `1`)
- **THEN** executa em `Isolate.run`, converte `NaN` em `null`, valida `atualizado_em`/`alerta_inmet_maximo`/`dias_previsao`, extrai o artefato `PREVISAO` (`caminhoRelativo` e `checksumSha256` hex 64) e ignora silenciosamente o artefato de tipo futuro desconhecido sem lançar exceção.

#### Scenario: Rejeição Fail-Fast de payload corrompido ou com enumeração `INDEFINIDO`
- **WHEN** o payload está vazio, truncado ou viola invariantes (campo `1` com `INDEFINIDO` explícito ou wire type não-varint em `unknownFields`, `pico_id` vazio/duplicado ou fora de `^[A-Za-z0-9_-]+$`, `caminho_relativo` com esquema/`\`/`..`/`?`/`#`/barra inicial/final ou segmento `.tmp`, `checksum_sha256` fora de `^[0-9a-f]{64}$`, tipo conhecido ou `nomeArquivo` duplicado no mesmo pico, ou invariante climática violada)
- **THEN** o decodificador lança `FormatException` ou `InvalidProtocolBufferException`, o serviço reporta o erro com `StackTrace` completo ao Sentry via `AppLogger` e preserva o cache local anterior intacto.

### Requirement: Compatibilidade de Observabilidade e Smoke CI com o Índice Dinâmico
`EstadoObservabilidadeClimaMapa.avaliar` SHALL priorizar a chave `rainviewer` (com fallback para `radar_rainviewer` em caches pré-upgrade), e `ServidorSmokeCi`, `main_smoke_ci.dart` e `ExecutorJornadaSmoke` SHALL servir e validar ponta a ponta `/v1/indice.binarypb` com `arquivos` (`PREVISAO`), `/v1/picos/{pico_id}/previsao.binarypb` e `/rest/v1/historico_chuva_picos`.

#### Scenario: Detecção de falha do radar priorizando a chave canônica `rainviewer`
- **WHEN** `EstadoObservabilidadeClimaMapa.avaliar` recebe `saude_fontes` contendo `rainviewer` com status `falha` (ou apenas `radar_rainviewer` em cache pré-upgrade)
- **THEN** `radarIndisponivel` e `possuiAlertaDegradacao` resultam verdadeiros com `radarFalhouEmUtc` igual ao `verificadoEm` da fonte avaliada.

#### Scenario: Jornada de Smoke CI consumindo índice dinâmico Protobuf e histórico em loopback
- **WHEN** `ServidorSmokeCi` recebe `GET /v1/indice.binarypb`, `GET /v1/picos/serra_smoke_ci/previsao.binarypb` e `GET /rest/v1/historico_chuva_picos` durante a execução de `ExecutorJornadaSmoke`
- **THEN** responde `HTTP 200` com `IndiceDinamico` válido (`arquivos` contendo `PREVISAO` com SHA-256 real e `ETag`/`HTTP 304`), responde `HTTP 200` com `PrevisaoPicoDetalhada` válido decodificado por `SyncDinamicoService.obterPrevisaoPico` e responde `HTTP 200` com JSON válido no histórico.

## ADDED Requirements

### Requirement: Bibliotecas Compartilhadas por Composição para ETag e Artefatos SHA-256
O aplicativo SHALL prover `BuscadorIndiceEtag` (stateless, políticas explícitas por consumidor) e `ArmazemArtefatoSha256` (100% I/O assíncrono, `.tmp` exclusivo por operação e `validarBytes` pré-commit) em `services/http/`, com escrita atômica em `SyncStorage` e remoção de `baixador_atualizacoes.dart`.

#### Scenario: Reaproveitamento de artefato em cache volátil na promoção para armazenamento offline
- **WHEN** `ArmazemArtefatoSha256.garantirOffline` é invocado para um artefato cujo arquivo `<nome>.<sha256>` íntegro já existe em `temp_cache`
- **THEN** copia o arquivo para `.tmp` exclusivo, valida o SHA-256, promove atomicamente para o diretório offline via `SyncStorage` e conclui sem requisição HTTP.

#### Scenario: Proteção do salva-vidas em cache volátil contra portal cativo ou payload corrompido
- **WHEN** `ArmazemArtefatoSha256.obterComCacheOnline` já possui `<nome>.<hash_valido>` em `temp_cache` e a rede retorna `HTTP 200` com bytes rejeitados por `validarBytes` (ex.: HTML de portal cativo) ou falha de conexão
- **THEN** o armazém não grava nem expurga `temp_cache`, reporta a falha via `AppLogger` e devolve a versão anterior íntegra com origem `salvaVidasCache`.

### Requirement: Sincronizador Dinâmico Independente com Isolamento e Serialização por Pico
`SyncDinamicoService` SHALL orquestrar `dinamico.arestaclimb.com` por composição, isolado do Modo Experimental em `<docs>/dinamico/` e `<temp>/temp_cache/dinamico/`, serializando operações por `picoId`, retomando picos pendentes mesmo em `HTTP 304`, enfileirando `forcar: true` concorrente e retentando 1x sem `If-None-Match` em divergência de SHA-256/4xx.

#### Scenario: Retomada de artefato pendente em `HTTP 304` e retentativa única sem `If-None-Match` em SHA divergente
- **WHEN** um pico oficial em `<docs>/downloads/` está sem `previsao.binarypb` durante um ciclo `HTTP 304`, ou a CDN devolve bytes com SHA-256 divergente
- **THEN** a Fase 2 executa verificação somente-leitura mesmo em `304`, dispara 1 retentativa com `forceBypassCache: true` omitindo `If-None-Match` quando houver divergência de integridade, e promove atomicamente `<docs>/dinamico/picos/<picoId>/previsao.binarypb`.

#### Scenario: Exclusão concorrente de pico durante download dinâmico não deixa arquivos zumbis
- **WHEN** `removerArtefatosOfflinePico(picoId)` é chamado enquanto `garantirArtefatosOfflinePico(picoId)` ou a Fase 2 está em andamento para o mesmo `picoId`
- **THEN** as operações são serializadas por `picoId` e o commit revalida que o pico oficial ainda existe em `<docs>/downloads/`, garantindo ausência de `FileSystemException` espúria e zero arquivos zumbis após a exclusão.

#### Scenario: Isolamento de falhas parciais e proteção do índice válido em disco
- **WHEN** um sub-arquivo dinâmico falha na Fase 2 ou um novo `IndiceDinamico` falha na validação de `DecodificadorIndiceDinamico`
- **THEN** o índice válido anterior e os demais artefatos permanecem íntegros em disco e memória (`.binarypb` só é persistido antes de `.etag` após validação completa), e a falha é reportada via `AppLogger`.

### Requirement: Coordenação nos 4 Ganchos de Ciclo de Vida e Integração Reativa do Clima
O aplicativo SHALL coordenar `SyncDinamicoService` (injetado opcionalmente, independente de `_preferenciaBeta.ativo`) nos 4 ganchos — boot/foreground/timer (10 min com cancelamento em `paused`/`inactive`/`hidden`/`detached` e guarda `isNetworkDisabled`/`!needsMigration`), atualização manual (`forcar: true`), `downloadCrag` oficial (*best-effort*) e `deleteCrag` oficial — e SHALL conectar `ServicoClimaAltimetria` reativamente sem duplicar `GET /v1/indice.binarypb` nem apagar altimetria local.

#### Scenario: Download e exclusão em Modo Experimental não alteram artefatos dinâmicos oficiais
- **WHEN** o usuário baixa ou exclui uma prévia de croqui com o Modo Experimental ativo
- **THEN** `SyncService.downloadCrag` e `DatasetRepository.deleteCrag` ignoram os ganchos dinâmicos e preservam intacto `<docs>/dinamico/picos/<picoId>/` do catálogo oficial.

#### Scenario: Download offline oficial garante previsão em melhor esforço sem bloquear falha dinâmica
- **WHEN** `SyncService.downloadCrag` conclui no catálogo oficial (por download direto ou coalescência com Fase 2) enquanto `dinamico.arestaclimb.com` está indisponível
- **THEN** `downloadCrag` retorna `true` com o croqui persistido, registra a falha dinâmica via `AppLogger` e permite retomada automática no próximo ciclo de `SyncDinamicoService.sincronizar`.

#### Scenario: Sincronização no boot preserva altimetria local e evita duplo GET em `ServicoClimaAltimetria`
- **WHEN** `SyncDinamicoService` entrega um novo `IndiceDinamico` no boot antes de a aba Explorar inicializar `ServicoClimaAltimetria`
- **THEN** `ServicoClimaAltimetria` hidrata primeiro a semente/cache de altimetria antes de mesclar e persistir em `ArmazenamentoClimaLocal`, e chamadas subsequentes a `sincronizarSeNecessario()` delegam a busca R2 ao `SyncDinamicoService` consultando no Supabase apenas altimetria/histórico quando devidos.
