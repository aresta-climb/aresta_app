# transporte-indice-dinamico-r2 Specification

## Purpose

Define o transporte canônico de dados climáticos ao vivo no aplicativo móvel via índice binário Protobuf em borda no Cloudflare R2 (`https://dinamico.arestaclimb.com/v1/indice.binarypb`, PEA-0017), garantindo validação condicional HTTP `ETag`/`If-None-Match` (`HTTP 304`), decodificação em `Isolate.run` abaixo do orçamento de meio frame, preservação de altimetria e histórico observado de 14 dias no Supabase e observabilidade Fail-Fast no Sentry.

## Requirements

### Requirement: Leitura Canônica do Índice Dinâmico em Cloudflare R2 sem Credenciais Supabase
O cliente de sincronização climática SHALL obter o clima ao vivo via `GET` em `$urlBaseClimaDinamico$rotaObterIndiceDinamico` (`clima_dinamico.dart`) por meio de `ClienteHttpAresta`, enviando `Accept: application/x-protobuf` sem cabeçalhos de credenciais Supabase (`apikey` ou `Authorization`). As consultas de `snapshots_altimetria_picos` e `historico_chuva_picos` SHALL permanecer no Supabase PostgREST.

#### Scenario: Sincronização inicial de clima ao vivo via índice binário Protobuf
- **WHEN** `ClienteClimaAltimetriaSupabase.buscarSnapshotRemoto(incluirAltimetria: false)` é chamado sem `etagAnterior` e o servidor de borda responde `HTTP 200` com um `IndiceDinamico` Protobuf válido e cabeçalho `ETag`
- **THEN** o cliente decodifica os bytes recebidos sem enviar `apikey` nem `Authorization` ao host dinâmico, não consulta `snapshots_altimetria_picos` nem `estado_clima_picos`, e retorna `ResultadoSnapshotRemoto` com `naoModificado == false`, o `SnapshotClimaAltimetria` preenchido e o `ETag` aparado (apenas `.trim()`, preservando aspas duplas e eventual prefixo `W/` conforme RFC 9110).

#### Scenario: Sincronização com inclusão de altimetria SRTM mantendo origem segregada
- **WHEN** `ClienteClimaAltimetriaSupabase.buscarSnapshotRemoto(incluirAltimetria: true)` é chamado
- **THEN** o cliente busca o clima ao vivo em `/v1/indice.binarypb` (sem credenciais Supabase) e busca `snapshots_altimetria_picos` no host Supabase (com `apikey` e `Authorization` quando JWT, mantendo fallback de slot `atual` → `copia_seguranca`), consolidando ambos no resultado retornado.

### Requirement: Validação Condicional HTTP via ETag e Resposta 304 Not Modified
O cliente e o serviço climático SHALL suportar validação condicional HTTP com `ETag` / `If-None-Match` persistida no snapshot local (`etag_indice_dinamico`), enviando `If-None-Match` somente quando houver um snapshot climático válido em memória e evitando decodificação Protobuf ou reescrita de disco desnecessária quando o servidor responder `HTTP 304 Not Modified`.

#### Scenario: Revalidação condicional sem mudança remota (`HTTP 304` sem nova altimetria, com ou sem cabeçalho `ETag` ecoado)
- **WHEN** `ServicoClimaAltimetria` possui snapshot local hidratado com `etag_indice_dinamico = '"v1"'`, o TTL de 10 minutos expira sem necessidade de nova altimetria e o servidor responde `HTTP 304 Not Modified` para a requisição contendo `If-None-Match: "v1"` (ecoando o mesmo `ETag` ou omitindo o cabeçalho `ETag`)
- **THEN** o serviço preserva `etag_indice_dinamico = '"v1"'`, não executa decodificação Protobuf nem regrava `clima_altimetria_atual.json` em disco, preserva os dados climáticos em memória, atualiza o carimbo de sincronização, verifica a necessidade de sincronizar o histórico de 14 dias (TTL 6 h) e notifica os ouvintes de UI uma única vez.

#### Scenario: Revalidação condicional (`HTTP 304`) combinada com necessidade de nova altimetria
- **WHEN** o índice dinâmico retorna `HTTP 304 Not Modified`, mas `incluirAltimetria` é verdadeiro (por exemplo, novo pico no catálogo ausente da altimetria local ou sincronização forçada)
- **THEN** o cliente ainda consulta `snapshots_altimetria_picos` no Supabase e o serviço mescla as novas cotas altimétricas preservando o estado climático e o `ETag` vigentes, persistindo o snapshot consolidado atomicamente em `ArmazenamentoClimaLocal`.

#### Scenario: Rejeição Fail-Fast de `HTTP 304` inesperado sem cabeçalho `If-None-Match`
- **WHEN** o cliente executa `buscarSnapshotRemoto` sem `etagAnterior` e o servidor responde `HTTP 304`
- **THEN** o cliente lança `HttpException` explícita contendo `HTTP 304`, impedindo qualquer degradação silenciosa e acionando reporte ao Sentry via `AppLogger.logFalhaSyncOuDownload`.

### Requirement: Decodificação Protobuf em Segundo Plano com Validação Fail-Fast
A decodificação binária de `IndiceDinamico` SHALL ocorrer em `Isolate.run` (fora do UI Isolate do Flutter, atendendo ao orçamento de meio frame) e validar estritamente todas as invariantes físicas, temporais e de contrato antes de produzir `SnapshotClimaAltimetria`, tratando sentinelas IEEE-754 `NaN` como ausência honesta sem fabricar zeros.

#### Scenario: Decodificação fiel de `IndiceDinamico` completo com campos `NaN` e `resumos_picos`
- **WHEN** `DecodificadorIndiceDinamico.decodificarEmSegundoPlano` recebe bytes Protobuf válidos contendo `bolhas_chuva` (com `fonte_deslocamento = RADAR` e `INDISPONIVEL`, núcleos intensos e rastros passados), `bolhas_incendio`, `chuva_24h_por_pico` (incluindo `MEDIDO` com `0.0 mm`, `SEM_MEDICAO` e `SEM_PLUVIOMETRO` com `mm = NaN` e `distancia_km = NaN`), `picos_sob_radar`, `saude_fontes` (`OK`, `PARCIAL`, `DEGRADADA`, `INDISPONIVEL`) e `resumos_picos`
- **THEN** o decodificador executa em `Isolate.run`, converte `NaN` em `null` (preservando `0.0 mm` real apenas quando `status == MEDIDO`), mapeia `DEGRADADA` e `INDISPONIVEL` para `StatusSaudeFonteClima.falha`, preserva a integridade dos anéis geográficos e ignora `resumos_picos` sem erro até a introdução da futura UI.

#### Scenario: Rejeição Fail-Fast de payload corrompido ou com enumeração `INDEFINIDO`
- **WHEN** o servidor retorna corpo vazio, bytes Protobuf truncados, `gerado_em` inválido, anel geográfico com contagem ímpar ou menor que 6 coordenadas, centroide ou vértice fora de `[-90..90]`/`[-180..180]`, `deslocamento_rumo_graus` não finito, `horas_atras <= 0` em rastro passado, `mm` negativo ou `NaN` em registro `MEDIDO`, ou enumeração `INDEFINIDO` (`0`) em `fonte_deslocamento`, `status` de chuva ou `status` de saúde de fonte
- **THEN** o decodificador lança `FormatException` ou `InvalidProtocolBufferException`, o serviço reporta o erro com `StackTrace` completo ao `AppLogger.logFalhaSyncOuDownload` (Sentry/Crashlytics) e preserva intacto o cache local anterior em disco e memória.

### Requirement: Compatibilidade de Observabilidade e Smoke CI com o Índice Dinâmico
A avaliação de degradação do radar no mapa (`EstadoObservabilidadeClimaMapa.avaliar`) SHALL priorizar a chave canônica `rainviewer` publicada pela PEA-0017 (com fallback para a chave legada `radar_rainviewer` de caches pré-upgrade), e o servidor local de Smoke CI (`ServidorSmokeCi` / `main_smoke_ci.dart`) SHALL substituir `/rest/v1/estado_clima_picos` por `/v1/indice.binarypb` em Protobuf válido com `ETag`/`304` e responder `/rest/v1/historico_chuva_picos`.

#### Scenario: Detecção de falha do radar priorizando a chave canônica `rainviewer`
- **WHEN** `EstadoObservabilidadeClimaMapa.avaliar` recebe `saude_fontes` contendo `rainviewer` com status `falha` (mesmo que `radar_rainviewer` esteja `ok` ou ausente) ou apenas `radar_rainviewer` com status `falha` em cache pré-upgrade
- **THEN** `radarIndisponivel` e `possuiAlertaDegradacao` resultam verdadeiros com `radarFalhouEmUtc` igual ao `verificadoEm` da fonte avaliada.

#### Scenario: Jornada de Smoke CI consumindo índice dinâmico Protobuf e histórico em loopback
- **WHEN** `ServidorSmokeCi` recebe `GET /v1/indice.binarypb` e `GET /rest/v1/historico_chuva_picos` durante a jornada de Smoke Test pós-build
- **THEN** responde `HTTP 200` com `Content-Type: application/x-protobuf`, cabeçalho `ETag` e payload `IndiceDinamico` decodificável pelo aplicativo (respondendo `HTTP 304` quando revalidado com o mesmo `If-None-Match`), e responde `HTTP 200` com array JSON válido para `/rest/v1/historico_chuva_picos`.
