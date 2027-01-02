## REMOVED Requirements

### Requirement: Decodificação Protobuf em Segundo Plano com Validação Fail-Fast
**Reason**: A PMA-0068 removeu em corte limpo as mensagens `PrevisaoPicoDetalhada`, `SeriePrevisaoFonte` e `ResumoDiaPrevisao` de `dinamico.proto`, substituindo-as por `ShardConsensoClima`, `ConsensoClimaPico`, `MetadadoShardConsenso`, `ResumoConsensoPicoMapa` e `ResumoDinamicoPico.alertas_inmet`.
**Migration**: Substituído pelo requisito `Decodificação Protobuf em Segundo Plano de Índice, Shards de Consenso e Comunidade` nesta especificação.

## ADDED Requirements

### Requirement: Decodificação Protobuf em Segundo Plano de Índice, Shards de Consenso e Comunidade
A decodificação de `IndiceDinamico`, `ShardConsensoClima` e `ComunidadePico` SHALL executar em `Isolate.run`, validando invariantes físicas, datas civis reais, ordenação temporal, limites textuais, unicidade de chaves, presença explícita em `VotoGrauComunidade`, integridade de `shards_consenso`/`consensos_picos` e caminhos/hashes seguros, preservando `NaN` IEEE-754 e lançando `FormatException` com contexto diagnóstico.

#### Scenario: Decodificação fiel de `IndiceDinamico` completo com campos `NaN`, `alertas_inmet`, `shards_consenso` e `consensos_picos`
- **WHEN** `DecodificadorIndiceDinamico.decodificarIndiceEmSegundoPlano` recebe `IndiceDinamico` válido contendo `bolhas_chuva`, `bolhas_incendio`, `chuva_24h_por_pico`, `picos_sob_radar`, `saude_fontes`, `resumos_picos` (com `COMUNIDADE`, `alertas_inmet` válidos e um artefato com código de enum futuro desconhecido armazenado exclusivamente em `varints` de `unknownFields` do campo `1`) e consenso na raiz (`consenso_gerado_em`, `consenso_data_inicial_local`, `shards_consenso` e `consensos_picos`)
- **THEN** executa em `Isolate.run`, converte `NaN` do snapshot climático em `null`, valida `atualizado_em`/`alerta_inmet_maximo`/`alertas_inmet`, valida todos os metadados de shard (`?v=<64hex>` e caminho canônico) e todos os resumos por `croqui_uid` (incluindo integridade referencial de `shard_id`), e ignora silenciosamente o artefato de tipo futuro desconhecido sem lançar exceção.

#### Scenario: Aceitação limpa de `IndiceDinamico` sem consenso populado durante bootstrap
- **WHEN** `DecodificadorIndiceDinamico.decodificarIndiceEmSegundoPlano` recebe `IndiceDinamico` com `gerado_em` válido e todos os campos de consenso na raiz no estado inicial (`consenso_gerado_em == ''`, `consenso_data_inicial_local == ''`, `consenso_degradado == false`, `shards_consenso` e `consensos_picos` vazios)
- **THEN** o decodificador aceita o payload sem erro, preservando o funcionamento do tempo real (`bolhas_chuva`, `chuva_24h_por_pico`, `comunidade.binarypb`) antes da primeira publicação de consenso
- **AND** rejeita com `FormatException` caso `consenso_degradado == true` sem os demais campos de consenso preenchidos.

#### Scenario: Rejeição Fail-Fast de payload corrompido, ponteiro de shard pendente ou enumeração `INDEFINIDO`
- **WHEN** o payload está vazio, truncado ou viola invariantes (campo `1` de `ArtefatoDinamicoPico` com `INDEFINIDO` explícito ou wire type não-varint em `unknownFields`, `pico_id` vazio/duplicado/inseguro, `caminho_relativo` inseguro ou `.tmp`, `checksum_sha256` fora de `^[0-9a-f]{64}$`, `alerta_inmet` com campos obrigatórios vazios/nível `INDEFINIDO`/timestamp inválido, `consenso_data_inicial_local` com data inexistente como `2026-02-30`, `shard_id` duplicado, `croqui_uid` duplicado/inválido ou `shard_id` em `consensos_picos` ausente em `shards_consenso`)
- **THEN** o decodificador lança `FormatException` ou `InvalidProtocolBufferException`, o serviço reporta o erro com `StackTrace` completo ao Sentry via `AppLogger` e preserva o cache local anterior intacto.

#### Scenario: Decodificação fiel de `ComunidadePico` em segundo plano distinguindo `delta_grau = 0` de ausente
- **WHEN** `DecodificadorIndiceDinamico.decodificarComunidadeEmSegundoPlano` recebe `ComunidadePico` válido contendo `VotoGrauComunidade` com `delta_grau = 0` explícito, comentários com nome/avatar hidratados e alertas ativos com `confirmadores_uids`
- **THEN** executa em `Isolate.run`, valida `pico_id`, `gerado_em` e todos os UIDs NanoID 14c, preserva `hasDeltaGrau() == true` com `deltaGrau == 0`, e devolve o `ComunidadePico` validado.

#### Scenario: Rejeição Fail-Fast de `ComunidadePico` corrompido ou com invariante violada
- **WHEN** `decodificarComunidadeEmSegundoPlano` recebe payload vazio, `pico_id` inseguro ou maior que 128 caracteres, `gerado_em` inválido, `escalada_uid` duplicado ou inválido, `autor_id_publico` duplicado em `votos_grau`, `uid` duplicado em comentários/alertas, voto sem `delta_grau` nem `grau_sugerido` ou com `delta_grau` fora de `-2..+2`, comentário vazio ou maior que 280 caracteres, ou alerta com `categoria == INDEFINIDO` ou detalhe maior que 100 caracteres
- **THEN** lança `FormatException` imediatamente dentro de `Isolate.run` sem gravar `temp_cache`, expor dados parciais ou corromper o cache anterior.

#### Scenario: Decodificação e rejeição Fail-Fast com diagnóstico contextual em `ShardConsensoClima` e `ResumoConsensoPicoMapa`
- **WHEN** `DecodificadorConsensoClimatico.decodificarShardEmSegundoPlano` recebe `ShardConsensoClima` válido contendo valores `NaN` IEEE-754 em variáveis ausentes (ex.: `transmissividade_solar` noturna ou passos passados sem histórico) OU recebe payload violando invariantes (`gerado_em` inválido, `versao_modelos` vazia, `croqui_uid` inválido/duplicado, probabilidades fora de `0..1`, chuvas/VPD/vento/radiação/evaporação `< 0`, umidade fora de `0..100`, direção do vento fora de `0..360`, transmissividade fora de `0..1`, `±Infinity`, `temp_min_c > temp_max_c`, `proveniencia == INDEFINIDO`, data civil impossível, `inicio_utc_s` não positivo ou não crescente nos blocos de 6 h, `data_local` duplicada/fora de ordem em blocos diários, ou vetores colunares de `SerieAtmosferaSecagem` desalinhados com `timestamp_utc_s` ou não estritamente crescentes)
- **THEN** aceita fielmente o payload válido preservando todos os `NaN` IEEE-754 intactos em `Isolate.run`
- **AND** rejeita qualquer violação lançando `FormatException` contendo `shard`, `pico`, `campo` e `valor` (sem padrão `(<3 dígitos>` que altere `AppLogger.gerarFingerprintFalhaSync`), mantendo o cache local anterior intacto.

### Requirement: Sincronização Deduplicada e Leitura em 4 Camadas de Shards de Consenso Climático
`SyncDinamicoService` e `GerenciadorArtefatosDinamicosPico` SHALL sincronizar shards `ShardConsensoClima` deduplicando por `caminho_relativo_versionado`/`shard_id`, validando `?v=<sha256_64hex>` e mesma origem (anti-SSRF) com isolamento do Modo Experimental, expondo `obterConsensoPico(croquiUid)` em 4 camadas + fallback offline pós-rebalanceamento e preservando shards compartilhados enquanto houver pico baixado dependente.

#### Scenario: Dez picos baixados no mesmo shard geram exatamente uma requisição HTTP
- **WHEN** 10 picos oficiais baixados em `<docs>/downloads/` resolvem seus `croqui_uid` para o mesmo `shard_id` (`s00`) declarado em `IndiceDinamico.shards_consenso` e `SyncDinamicoService.sincronizar()` executa
- **THEN** o gerenciador deduplica por `caminho_relativo_versionado` e executa exatamente 1 `GET` para `/v2/consenso/shards/s00.binarypb?v=<sha256_64hex>`
- **AND** persiste o arquivo validado atomicamente em `<docs>/dinamico/shards/s00.binarypb`, permitindo que `obterConsensoPico(croquiUid)` retorne o `ConsensoClimaPico` de cada um dos 10 picos com `NaN` preservado sem requisições adicionais.

#### Scenario: Rejeição anti-SSRF e validação estrita de `?v=<sha256_64hex>` em `MetadadoShardConsenso`
- **WHEN** um `MetadadoShardConsenso` contém URL de outra origem (`https://atacante.exemplo/...`), caminho fora das rotas canônicas derivadas de `clima_dinamico.dart`, divergência entre `shard_id` e `sXX.binarypb`, ou query `v` ausente/malformada (fora de `^[0-9a-f]{64}$` ou com parâmetros extras)
- **THEN** o decodificador e o gerenciador lançam `FormatException` imediatamente sem disparar requisição HTTP nem gravar arquivos em disco.

#### Scenario: Leitura online rejeita shard estruturalmente válido cujo SHA-256 diverge de `?v=<64hex>` preservando salva-vidas
- **WHEN** `obterConsensoPico(croquiUid)` já possui uma versão anterior íntegra em `temp_cache` e a CDN/proxy devolve `HTTP 200` com um `ShardConsensoClima` estruturalmente válido do mesmo `shard_id` mas com SHA-256 divergente do declarado em `?v=<64hex>`
- **THEN** `ArmazemArtefatoSha256.obterComCacheOnline` rejeita a resposta divergente sem sobrescrever nem expurgar `temp_cache`, registra a anomalia via `AppLogger` e devolve o consenso anterior íntegro via `salvaVidasCache`.

#### Scenario: Leitura em 4 camadas de `ConsensoClimaPico` por `croqui_uid` preservando `NaN` e fallback offline pós-rebalanceamento
- **WHEN** `SyncDinamicoService.obterConsensoPico(croquiUid)` é chamado para um NanoID 14c presente em `consensos_picos` (ou com índice ausente/corrompido no boot offline)
- **THEN** resolve na ordem `RAM (SHA-256 do shard) -> <docs>/dinamico/shards/sXX.binarypb -> <temp>/temp_cache/dinamico/shards/sXX.binarypb.<sha256> -> CDN (?v=<sha256>) -> salva-vidas` validando `ShardConsensoClima.shardId == metadado.shardId` em `Isolate.run` e preservando `NaN` IEEE-754
- **AND** quando o índice estiver ausente ou o shard apontado após rebalanceamento falhar na rede sem conter `croquiUid` localmente, inspeciona os shards locais salvos em `<docs>/dinamico/shards/s*.binarypb` via `Isolate.run` (com cache em memória por SHA-256) para devolver o último `ConsensoClimaPico` íntegro salvo em disco.

#### Scenario: Exclusão de pico preserva shard compartilhado e expurga shard órfão sob trava
- **WHEN** dois picos oficiais (`pico_a` e `pico_b`) compartilham o shard `s00` e `removerArtefatosOfflinePico('pico_a')` é executado após excluir `pico_a` de `<docs>/downloads/`
- **THEN** `<docs>/dinamico/picos/pico_a/` é removido, mas `<docs>/dinamico/shards/s00.binarypb` permanece intacto porque `pico_b` ainda o referencia
- **AND** após excluir também `pico_b` e chamar `removerArtefatosOfflinePico('pico_b')`, o shard órfão `<docs>/dinamico/shards/s00.binarypb` é removido atomicamente sob serialização por `shard_id` sem deixar arquivos zumbis em corridas concorrentes.

#### Scenario: Expurgo pós-rebalanceamento só ocorre após sucesso total do lote e Modo Experimental não contamina resolução oficial
- **WHEN** um novo `IndiceDinamico` move `pico_a` de `s00` para `s01` durante `SyncDinamicoService.sincronizar()`
- **THEN** se o download de `s01.binarypb` falhar, `<docs>/dinamico/shards/s00.binarypb` é preservado intacto em disco e continua legível via `obterConsensoPico`
- **AND** somente quando todos os shards necessários do lote forem persistidos com sucesso (`lote.falhas.isEmpty`), o shard órfão `s00.binarypb` é expurgado; além disso, ativar o Modo Experimental nunca contamina o mapa oficial `picoId -> croquiUid` nem os shards oficiais em `<docs>/dinamico/shards/`.

## MODIFIED Requirements

### Requirement: Compatibilidade de Observabilidade e Smoke CI com o Índice Dinâmico
`EstadoObservabilidadeClimaMapa.avaliar` SHALL consultar exclusivamente a chave canônica `rainviewer` (sem fallback legado para `radar_rainviewer`), e `ServidorSmokeCi`, `main_smoke_ci.dart` e `ExecutorJornadaSmoke` SHALL servir e validar ponta a ponta `/v1/indice.binarypb` com `shards_consenso`, `consensos_picos` e `COMUNIDADE`, `/v2/consenso/shards/s00.binarypb?v=<sha256>` e `/rest/v1/historico_chuva_picos`.

#### Scenario: Detecção de falha do radar priorizando a chave canônica `rainviewer`
- **WHEN** `EstadoObservabilidadeClimaMapa.avaliar` recebe `saude_fontes` contendo `rainviewer` com status `falha`
- **THEN** `radarIndisponivel` e `possuiAlertaDegradacao` resultam verdadeiros com `radarFalhouEmUtc` igual ao `verificadoEm` de `rainviewer`, e chaves legadas como `radar_rainviewer` SHALL NOT ser usadas como fallback.

#### Scenario: Jornada de Smoke CI consumindo índice dinâmico Protobuf e histórico em loopback
- **WHEN** `ServidorSmokeCi` recebe `GET /v1/indice.binarypb`, `GET /v2/consenso/shards/s00.binarypb?v=<sha256>`, `GET /v1/picos/serra_smoke_ci/comunidade.binarypb` e `GET /rest/v1/historico_chuva_picos` durante a execução de `ExecutorJornadaSmoke`
- **THEN** responde `HTTP 200` com `IndiceDinamico` válido (`shards_consenso`, `consensos_picos` indexado por `crqSmokeCi0001`, `COMUNIDADE` com SHA-256 real e `ETag`/`HTTP 304`), responde `HTTP 200` com `ShardConsensoClima` válido decodificado por `SyncDinamicoService.obterConsensoPico` e responde `HTTP 200` com JSON válido no histórico.

### Requirement: Bibliotecas Compartilhadas por Composição para ETag e Artefatos SHA-256
O aplicativo SHALL prover `BuscadorIndiceEtag` (stateless, políticas explícitas por consumidor) e `ArmazemArtefatoSha256` (100% I/O assíncrono, `.tmp` exclusivo por operação, validação criptográfica SHA-256 em todas as camadas e `validarBytes` pré-commit) em `services/http/`, com escrita atômica em `SyncStorage` e remoção de `baixador_atualizacoes.dart`.

#### Scenario: Reaproveitamento de artefato em cache volátil na promoção para armazenamento offline
- **WHEN** `ArmazemArtefatoSha256.garantirOffline` é invocado para um artefato cujo arquivo `<nome>.<sha256>` íntegro já existe em `temp_cache`
- **THEN** copia o arquivo para `.tmp` exclusivo, valida o SHA-256, promove atomicamente para o diretório offline via `SyncStorage` e conclui sem requisição HTTP.

#### Scenario: Proteção do salva-vidas em cache volátil contra portal cativo ou payload corrompido
- **WHEN** `ArmazemArtefatoSha256.obterComCacheOnline` já possui `<nome>.<hash_valido>` em `temp_cache` e a rede retorna `HTTP 200` com bytes rejeitados por `validarBytes` (ex.: HTML de portal cativo), bytes com SHA-256 divergente de `spec.checksumSha256` (quando não vazio) ou falha de conexão
- **THEN** o armazém não grava nem expurga `temp_cache`, reporta a falha via `AppLogger` e devolve a versão anterior íntegra com origem `salvaVidasCache`.

### Requirement: Sincronizador Dinâmico Independente com Isolamento e Serialização por Pico
`SyncDinamicoService` SHALL orquestrar `dinamico.arestaclimb.com` para artefatos por pico (`COMUNIDADE`) e shards compartilhados de consenso (`ShardConsensoClima`) com caminhos derivados de `aresta_api`, isolado do Modo Experimental em `<docs>/dinamico/` e `<temp>/temp_cache/dinamico/`, serializado por `picoId` e `shardId`, retomando artefatos em `HTTP 304`, retentando 1x sem `If-None-Match` em SHA divergente e reportando ao Sentry se persistir.

#### Scenario: Retomada de artefato pendente em `HTTP 304` e retentativa única sem `If-None-Match` em SHA divergente
- **WHEN** um pico oficial em `<docs>/downloads/` está sem `comunidade.binarypb` ou sem seu shard `sXX.binarypb` durante um ciclo `HTTP 304`, ou a CDN devolve bytes com SHA-256 divergente
- **THEN** a Fase 2 executa verificação somente-leitura mesmo em `304`, dispara 1 retentativa com `forceBypassCache: true` omitindo `If-None-Match` quando houver divergência de integridade, e promove atomicamente `<docs>/dinamico/picos/<picoId>/comunidade.binarypb` e `<docs>/dinamico/shards/sXX.binarypb`.

#### Scenario: Divergência de SHA-256 persistente após retentativa forçada é reportada via `logError` ao Sentry
- **WHEN** a CDN/R2 devolve bytes com SHA-256 divergente do declarado em `v1/indice.binarypb` tanto na primeira rodada quanto na retentativa forçada (`bypassSemEtag: true`)
- **THEN** a primeira tentativa registra apenas `logAviso` (evitando falso erro em cache stale recuperável)
- **AND** ao confirmar que a divergência persistiu após o bypass, `SyncDinamicoService` registra a falha definitiva via `AppLogger.instance.logError` com `StackTrace` completo, preservando eventuais artefatos anteriores íntegros em disco.

#### Scenario: Queda de conectividade em `garantirArtefatosOfflinePico` interrompe o laço de artefatos do pico
- **WHEN** um pico possui artefatos suportados e shard de consenso em `garantirArtefatosOfflinePico` e ocorre falha de conectividade (`falhaConectividade == true`)
- **THEN** o serviço interrompe imediatamente sem disparar requisições HTTP para os artefatos/shards seguintes daquele pico e retorna `false`.

#### Scenario: Exclusão concorrente de pico durante download dinâmico não deixa arquivos zumbis
- **WHEN** `removerArtefatosOfflinePico(picoId)` é chamado enquanto `garantirArtefatosOfflinePico(picoId)` ou a Fase 2 está em andamento para o mesmo `picoId`
- **THEN** as operações são serializadas por `picoId` (para `COMUNIDADE`) e por `shardId` (para shards), e o commit revalida posse oficial em `<docs>/downloads/`, garantindo ausência de `FileSystemException` espúria e zero arquivos zumbis após a exclusão.

#### Scenario: Isolamento de falhas parciais e proteção do índice válido em disco
- **WHEN** um sub-arquivo dinâmico ou shard falha na Fase 2 ou um novo `IndiceDinamico` falha na validação de `DecodificadorIndiceDinamico`
- **THEN** o índice válido anterior e os demais artefatos permanecem íntegros em disco e memória (`.binarypb` só é persistido antes de `.etag` após validação completa), e a falha é reportada via `AppLogger`.

### Requirement: Sincronização, Limpeza Integral sem Vestígios e Leitura em 4 Camadas de `ComunidadePico`
`SyncDinamicoService` (implementando `LeitorComunidadeDinamica`) SHALL habilitar `COMUNIDADE`, remover atomicamente `comunidade.binarypb` (offline, `temp_cache` e RAM) quando ausente no índice carregado (mesmo sem outros artefatos), e expor `obterComunidadePico(picoId)` em 4 camadas sem ler cache obsoleto.

#### Scenario: Remoção automática de `comunidade.binarypb` offline e `temp_cache` quando o pico deixa de listar `COMUNIDADE` no índice
- **WHEN** um pico oficial possui shard de consenso em `<docs>/dinamico/shards/sXX.binarypb` e `comunidade.binarypb` em `<docs>/dinamico/picos/<picoId>/` e/ou `comunidade.binarypb*` em `<temp>/temp_cache/dinamico/<picoId>/`, e a nova versão de `v1/indice.binarypb` omite `COMUNIDADE` (ou omite integralmente o pico em `resumos_picos`)
- **THEN** `sincronizarArtefatosPicosOficiais` e `garantirArtefatosOfflinePico` executam a limpeza sob `executarSerializadoPorPico` mesmo quando `resumo == null` ou `specs` estiver vazio, removendo `comunidade.binarypb` offline e `comunidade.binarypb*` de `temp_cache`, limpando o cache em RAM, preservando `<docs>/dinamico/shards/sXX.binarypb` intacto e retornando `null` em `obterComunidadePico(picoId)` e `obterArtefatoPico(picoId, COMUNIDADE)`.

#### Scenario: Leitura em 4 camadas de `ComunidadePico` com curto-circuito limpo quando ausente no índice carregado
- **WHEN** `obterComunidadePico(picoId)` é chamado com índice já carregado contendo artefato `COMUNIDADE` para `picoId`
- **THEN** resolve na ordem `RAM (SHA-256) → offline → temp_cache → CDN (?v=<sha256>)`, validando `ComunidadePico.picoId == picoId` em `Isolate.run`
- **AND** quando o índice já está carregado e não declara `COMUNIDADE` para `picoId`, expurga qualquer `comunidade.binarypb*` residual em `temp_cache`/offline/RAM e retorna `null` imediatamente sem acionar o salva-vidas de `ArmazemArtefatoSha256`.
