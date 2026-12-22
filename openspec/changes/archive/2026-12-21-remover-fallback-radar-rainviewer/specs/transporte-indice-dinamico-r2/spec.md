# Delta Spec: transporte-indice-dinamico-r2

## MODIFIED Requirements

### Requirement: Compatibilidade de Observabilidade e Smoke CI com o Índice Dinâmico
`EstadoObservabilidadeClimaMapa.avaliar` SHALL consultar exclusivamente a chave canônica `rainviewer` (sem fallback legado para `radar_rainviewer`), e `ServidorSmokeCi`, `main_smoke_ci.dart` e `ExecutorJornadaSmoke` SHALL servir e validar ponta a ponta `/v1/indice.binarypb` com `arquivos` (`PREVISAO`), `/v1/picos/{pico_id}/previsao.binarypb` e `/rest/v1/historico_chuva_picos`.

#### Scenario: Detecção de falha do radar priorizando a chave canônica `rainviewer`
- **WHEN** `EstadoObservabilidadeClimaMapa.avaliar` recebe `saude_fontes` contendo `rainviewer` com status `falha`
- **THEN** `radarIndisponivel` e `possuiAlertaDegradacao` resultam verdadeiros com `radarFalhouEmUtc` igual ao `verificadoEm` de `rainviewer`, e chaves legadas como `radar_rainviewer` SHALL NOT ser usadas como fallback.

#### Scenario: Jornada de Smoke CI consumindo índice dinâmico Protobuf e histórico em loopback
- **WHEN** `ServidorSmokeCi` recebe `GET /v1/indice.binarypb`, `GET /v1/picos/serra_smoke_ci/previsao.binarypb` e `GET /rest/v1/historico_chuva_picos` durante a execução de `ExecutorJornadaSmoke`
- **THEN** responde `HTTP 200` com `IndiceDinamico` válido (`arquivos` contendo `PREVISAO` com SHA-256 real e `ETag`/`HTTP 304`), responde `HTTP 200` com `PrevisaoPicoDetalhada` válido decodificado por `SyncDinamicoService.obterPrevisaoPico` e responde `HTTP 200` com JSON válido no histórico.
