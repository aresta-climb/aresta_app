# transporte-indice-dinamico-r2 — Delta PEA-0037

## MODIFIED Requirements

### Requirement: Decodificação Protobuf em Segundo Plano com Validação Fail-Fast
A decodificação de `IndiceDinamico`, `PrevisaoPicoDetalhada` e `ComunidadePico` SHALL executar em `Isolate.run`, validando invariantes físicas, temporais, limites textuais (`<= 280` e `<= 100`), unicidade de chaves por via, presença explícita de `delta_grau`/`grau_sugerido` em `VotoGrauComunidade` e segurança de caminhos/hashes (`pico_id` em `^[A-Za-z0-9_-]{1,128}$`), preservando `NaN` como ausência honesta e ignorando tipos futuros desconhecidos de `TipoArtefatoDinamico` com wire varint válido.

#### Scenario: Decodificação fiel de `IndiceDinamico` completo com campos `NaN` e `resumos_picos`
- **WHEN** `DecodificadorIndiceDinamico.decodificarEmSegundoPlano` recebe `IndiceDinamico` válido contendo `bolhas_chuva`, `bolhas_incendio`, `chuva_24h_por_pico`, `picos_sob_radar`, `saude_fontes` e `resumos_picos` com artefato `PREVISAO` válido e um artefato com código de enum futuro desconhecido (armazenado exclusivamente em `varints` de `unknownFields` do campo `1`)
- **THEN** executa em `Isolate.run`, converte `NaN` em `null`, valida `atualizado_em`/`alerta_inmet_maximo`/`dias_previsao`, extrai o artefato `PREVISAO` (`caminhoRelativo` e `checksumSha256` hex 64) e ignora silenciosamente o artefato de tipo futuro desconhecido sem lançar exceção.

#### Scenario: Rejeição Fail-Fast de payload corrompido ou com enumeração `INDEFINIDO`
- **WHEN** o payload está vazio, truncado ou viola invariantes (campo `1` com `INDEFINIDO` explícito ou wire type não-varint em `unknownFields`, `pico_id` vazio/duplicado ou fora de `^[A-Za-z0-9_-]{1,128}$`, `caminho_relativo` com esquema/`\`/`..`/`?`/`#`/barra inicial/final ou segmento `.tmp`, `checksum_sha256` fora de `^[0-9a-f]{64}$`, tipo conhecido ou `nomeArquivo` duplicado no mesmo pico, ou invariante climática violada)
- **THEN** o decodificador lança `FormatException` ou `InvalidProtocolBufferException`, o serviço reporta o erro com `StackTrace` completo ao Sentry via `AppLogger` e preserva o cache local anterior intacto.

#### Scenario: Decodificação fiel de `ComunidadePico` em segundo plano distinguindo `delta_grau = 0` de ausente
- **WHEN** `DecodificadorIndiceDinamico.decodificarComunidadeEmSegundoPlano` recebe `ComunidadePico` válido contendo `VotoGrauComunidade` com `delta_grau = 0` explícito, comentários com nome/avatar hidratados e alertas ativos com `confirmadores_uids`
- **THEN** executa em `Isolate.run`, valida `pico_id`, `gerado_em` e todos os UIDs NanoID 14c, preserva `hasDeltaGrau() == true` com `deltaGrau == 0`, e devolve o `ComunidadePico` validado.

#### Scenario: Rejeição Fail-Fast de `ComunidadePico` corrompido ou com invariante violada
- **WHEN** `decodificarComunidadeEmSegundoPlano` recebe payload vazio, `pico_id` inseguro ou maior que 128 caracteres, `gerado_em` inválido, `escalada_uid` duplicado ou inválido, `autor_id_publico` duplicado em `votos_grau`, `uid` duplicado em comentários/alertas, voto sem `delta_grau` nem `grau_sugerido` ou com `delta_grau` fora de `-2..+2`, comentário vazio ou maior que 280 caracteres, ou alerta com `categoria == INDEFINIDO` ou detalhe maior que 100 caracteres
- **THEN** lança `FormatException` imediatamente dentro de `Isolate.run` sem gravar `temp_cache`, expor dados parciais ou corromper o cache anterior.

### Requirement: Sincronizador Dinâmico Independente com Isolamento e Serialização por Pico
`SyncDinamicoService` SHALL orquestrar `dinamico.arestaclimb.com` para `PREVISAO` e `COMUNIDADE` com nomes de arquivo derivados dos contratos de `aresta_api`, isolado do Modo Experimental em `<docs>/dinamico/` e `<temp>/temp_cache/dinamico/`, serializado por `picoId`, retomando artefatos em `HTTP 304`, retentando 1x sem `If-None-Match` em SHA divergente e reportando ao Sentry se persistir.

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

## ADDED Requirements

### Requirement: Sincronização, Limpeza Integral sem Vestígios e Leitura em 4 Camadas de `ComunidadePico`
`SyncDinamicoService` (implementando `LeitorComunidadeDinamica`) SHALL habilitar `COMUNIDADE`, remover atomicamente `comunidade.binarypb` (offline, `temp_cache` e RAM) quando ausente no índice carregado (mesmo sem outros artefatos), e expor `obterComunidadePico(picoId)` em 4 camadas sem ler cache obsoleto.

#### Scenario: Remoção automática de `comunidade.binarypb` offline e `temp_cache` quando o pico deixa de listar `COMUNIDADE` no índice
- **WHEN** um pico oficial possui `previsao.binarypb` e `comunidade.binarypb` em `<docs>/dinamico/picos/<picoId>/` e/ou `comunidade.binarypb*` em `<temp>/temp_cache/dinamico/<picoId>/`, e a nova versão de `v1/indice.binarypb` omite `COMUNIDADE` (ou omite integralmente o pico)
- **THEN** `_sincronizarArtefatosPicosOficiais` e `garantirArtefatosOfflinePico` executam a limpeza sob `_executarSerializadoPorPico` mesmo quando `resumo == null` ou `specs` estiver vazio, removendo `comunidade.binarypb` offline e `comunidade.binarypb*` de `temp_cache`, limpando o cache em RAM, preservando `previsao.binarypb` intacto e retornando `null` em `obterComunidadePico(picoId)` e `obterArtefatoPico(picoId, COMUNIDADE)`.

#### Scenario: Leitura em 4 camadas de `ComunidadePico` com curto-circuito limpo quando ausente no índice carregado
- **WHEN** `obterComunidadePico(picoId)` é chamado com índice já carregado contendo artefato `COMUNIDADE` para `picoId`
- **THEN** resolve na ordem `RAM (SHA-256) → offline → temp_cache → CDN (?v=<sha256>)`, validando `ComunidadePico.picoId == picoId` em `Isolate.run`
- **AND** quando o índice já está carregado e não declara `COMUNIDADE` para `picoId`, expurga qualquer `comunidade.binarypb*` residual em `temp_cache`/offline/RAM e retorna `null` imediatamente sem acionar o salva-vidas de `ArmazemArtefatoSha256`.
