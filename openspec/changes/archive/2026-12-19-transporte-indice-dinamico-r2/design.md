## Context

Conforme definido na **PEA-0017** (Camada 2 e Anexo Técnico §5), o `aresta_backend` passou a publicar o retrato climático ao vivo e os metadados dinâmicos em formato Protobuf compacto no Cloudflare R2 (`https://dinamico.arestaclimb.com/v1/indice.binarypb`, ~6–10 KB), usando o esquema canônico `proto/dinamico.proto` e as constantes de rota em `openapi/clima_dinamico.yaml` gerados no submódulo `frontend/lib/aresta_api`.

No `aresta_app`, a leitura de clima ao vivo estava acoplada ao Supabase PostgREST (`public.estado_clima_picos`, slots `atual`/`copia_seguranca`) em `ClienteClimaAltimetriaSupabase`, consumindo a cota mensal de egress gratuito do Supabase a cada 10 minutos por dispositivo. Já a altimetria SRTM (`snapshots_altimetria_picos`), a malha viária (`snapshots_malha_viaria_picos`) e o histórico observado de 14 dias (`historico_chuva_picos`, PEA-0015) continuam no Supabase sem alteração de contrato.

## Goals / Non-Goals

**Goals:**
- Migrar com corte limpo a leitura de clima ao vivo em `ClienteClimaAltimetriaSupabase` para `https://dinamico.arestaclimb.com/v1/indice.binarypb` via `ClienteHttpAresta`, importando servidor e rota exclusivamente de `aresta_api/openapi/generated/dart/clima_dinamico.dart`.
- Executar a desserialização `IndiceDinamico.fromBuffer(bytes)` e a validação Fail-Fast fora do UI Isolate usando `Isolate.run` em módulo dedicado (`DecodificadorIndiceDinamico`), respeitando o orçamento de meio frame (`< 4 ms`/`< 8 ms`, Princípio IX).
- Implementar validação condicional HTTP com `ETag` / `If-None-Match` (`HTTP 304 Not Modified`) persistida no snapshot local (`etag_indice_dinamico`), eliminando tráfego, CPU e gravações em disco redundantes quando nada mudou no R2.
- Preservar integralmente `ArmazenamentoClimaLocal` (estritamente 2 arquivos rotativos `atual` + `seguranca`), altimetria SRTM, histórico de 14 dias (`historico_chuva_picos`), observabilidade do mapa e toda a UI atual.
- Garantir observabilidade obrigatória no Sentry via `AppLogger.logFalhaSyncOuDownload` para erros HTTP definitivos (`4xx`/`500`/`304` inesperado) e falhas de contrato/decodificação Protobuf.
- Atualizar `ServidorSmokeCi`, `main_smoke_ci.dart` e testes arquiteturais (`fronteiras_contratos_aresta_api_test.dart` e `campos_clima_depreciados_test.dart`).

**Non-Goals:**
- Nenhuma tela, cartão, filtro ou widget novo de previsão multimodelo no aplicativo (fica para a próxima PEA de produto).
- Download ou persistência de `v1/picos/{pico_id}/previsao.binarypb` (só será consumido quando existir a UI detalhada do pico).
- Alteração nos contratos de `snapshots_altimetria_picos`, `snapshots_malha_viaria_picos` ou `historico_chuva_picos`.
- Remoção de `estado_clima_picos` em `aresta_api/openapi/clima.yaml` ou no `aresta_backend` (etapa diferida pós-release da nova versão do aplicativo).

## Decisions

### 1. Módulo dedicado `DecodificadorIndiceDinamico` com `Isolate.run`
Em vez de embutir lógica binária Protobuf e `dart:isolate` dentro de `modelos_clima_pico.dart` ou `cliente_clima_altimetria_supabase.dart`, criamos `frontend/lib/services/clima/decodificador_indice_dinamico.dart` com espelho 1:1 `decodificador_indice_dinamico_test.dart`.
- `DecodificadorIndiceDinamico.decodificarEmSegundoPlano(Uint8List bytes)` delega para `Isolate.run(() => decodificarSincrono(bytes))`, garantindo função estática pura sem captura de closures/handles.
- **Mapeamento rigoroso proto3 + IEEE-754 `NaN`**:
  - `gerado_em`: obrigatório e parseável como ISO-8601 (`toUtc()`).
  - Anéis geográficos (`contorno_externo_lon_lat_graus`, `nucleos_intensos`, `rastros_passados`): exige `length >= 6 && length.isEven` e cada `(lon, lat)` finito dentro de `[-180..180]` e `[-90..90]`.
  - `bolhas_chuva`: `id` não vazio, centroide com `lat` finito em `[-90..90]` e `lon` finito em `[-180..180]`, `intensidade_mm_h` finito `>= 0`, `deslocamento_rumo_graus` finito normalizado com `((rumo % 360.0) + 360.0) % 360.0`, `deslocamento_kmh` finito `>= 0`, `fonte_deslocamento`: `RADAR → true`, `INDISPONIVEL → false`, `INDEFINIDO → FormatException`. Cada `RastroPassadoDinamico` exige `horas_atras > 0` e anel válido; `rastros_passados` são ordenados por `horasAtras` decrescente (paridade exata com `BolhaChuvaRegional.deMapa`).
  - `bolhas_incendio`: `id` não vazio, centroide com `lat` finito em `[-90..90]` e `lon` finito em `[-180..180]`, `potencia_frp_mw` finito `> 0`, `total_focos >= 1`, `fonte_satelite` padrão `'INPE_BDQUEIMADAS_NASA_VIIRS_MODIS'` quando vazio.
  - `chuva_24h_por_pico`: `pico_id` não vazio, `status` `INDEFINIDO → FormatException`. Quando `status == MEDIDO`, `mm` deve ser finito e `>= 0` (permitindo `0.0` real omitido no wire proto3 pelo `EscritorWire` TS do backend, quando `hasMm() == false`); nos demais estados, `milimetros` é sempre `null`. `estacao_nome` vazio ou apenas espaços (`trim().isEmpty`) vira `null` (nunca `""`). Em `distancia_km`, `NaN` ou (`!hasDistanciaKm() && estacaoNome == null`) vira `null`; valores negativos ou infinitos lançam `FormatException`; valores `>= 0` com estação associada (inclusive `0.0 km`) são preservados. `leitura_em` vazio vira `null`; preenchido inválido lança `FormatException`.
  - `picos_sob_radar`: rejeita entradas vazias.
  - `saude_fontes`: `fonte_id` não vazio, `verificado_em` ISO-8601 obrigatório, `OK → ok`, `PARCIAL → parcial`, `DEGRADADA | INDISPONIVEL → falha`, `INDEFINIDO → FormatException`.
  - `resumos_picos`: aceito na mensagem Protobuf sem erro (garantindo compatibilidade com o arquivo real publicado pelo `aresta_backend`), sem projeção na UI nesta PEA.

### 2. Tipo de retorno `ResultadoSnapshotRemoto` e persistência do `ETag` dentro de `SnapshotClimaAltimetria`
- `SnapshotClimaAltimetria` ganha o campo opcional `final String? etagIndiceDinamico;` serializado sob a chave `'etag_indice_dinamico'` quando presente e não vazio.
- **Vantagem**: preserva a invariante estrita de `ArmazenamentoClimaLocal` (exatamente 2 arquivos `atual` e `seguranca`, sem terceiro arquivo auxiliar) e permite revalidação condicional com `If-None-Match` imediatamente após reinicialização fria do aplicativo!
- **Upgrade limpo de cache existente**: snapshots antigos em disco sem a chave `'etag_indice_dinamico'` hidratam com `etagIndiceDinamico = null`; a primeira sincronização busca sem `If-None-Match` (`HTTP 200`), obtém e grava o novo `ETag`.
- `FonteRemotaClimaAltimetria.buscarSnapshotRemoto({bool incluirAltimetria = false, String? etagAnterior})` passa a retornar `Future<ResultadoSnapshotRemoto>` com construtores nomeados `ResultadoSnapshotRemoto.atualizado` e `ResultadoSnapshotRemoto.naoModificado`.
- `ServicoClimaAltimetria` só envia `etagAnterior` quando `temSnapshotClima == true` (há snapshot válido em memória). Se a fonte remota retornar `naoModificado` sem snapshot prévio, lança `StateError` (Fail-Fast → Sentry).
- **Normalização estrita de `ETag` (RFC 9110)**: normalizar um cabeçalho `ETag` consiste exclusivamente em `.trim()` (convertendo string vazia em `null`), preservando intactas as aspas duplas (`"..."`) e eventual prefixo weak (`W/"..."`) emitidos pelo Cloudflare CDN/R2.
- Em `HTTP 304`:
  - Se o servidor omitir o cabeçalho `ETag` na resposta `304` (ou enviá-lo vazio), o cliente e o serviço preservam o `etagAnterior` vigente — jamais sobrescrevendo `etag_indice_dinamico` com `null` nem disparando reescrita espúria em disco.
  - Se `altimetriaAtualizada` estiver vazia e o `ETag` efetivo não mudou: evita qualquer decodificação Protobuf e evita reescrever `clima_altimetria_atual.json`, atualiza `_ultimaSincronizacaoUtc`, executa `_sincronizarHistoricoSeNecessario(agora)` e chama `notifyListeners()` uma única vez.
  - Se `altimetriaAtualizada` não estiver vazia (ex.: `incluirAltimetria == true` por novo pico no catálogo ou `forcar: true`) ou o servidor devolveu um novo `ETag` não-nulo distinto do vigente: mescla altimetria preservando as grades DEM anteriores, atualiza e persiste o snapshot consolidado atomicamente, sincroniza histórico se devido e notifica ouvintes uma única vez.

### 3. Isolamento de cabeçalhos entre R2 Público e Supabase
- Requisições a `urlBaseClimaDinamico` (`/v1/indice.binarypb`) enviam exclusivamente `Accept: application/x-protobuf` e, quando aplicável, `If-None-Match`. Jamais enviam `apikey` ou `Authorization` do Supabase.
- Requisições ao Supabase (`snapshots_altimetria_picos` e `historico_chuva_picos`) mantêm `_cabecalhosSupabase` inalterados (`apikey`, `Accept: application/json`, e `Authorization: Bearer` somente para JWT `eyJ...`).
- `NetworkConstants.urlPadraoClimaDinamico` (identificador em português conforme Princípios I e VII) deriva diretamente de `urlServidorPadraoClimaDinamico` (`clima_dinamico.dart`) com override `--dart-define=CLIMA_DINAMICO_URL=...`.

### 4. Corte limpo e observabilidade no `AppLogger`
- Removemos `SnapshotClimaAltimetria.deContratos` (último ponto acoplado a `LinhaEstadoClimaPicos`) e adicionamos conversão limpa `CotaAltimetricaPico.deContrato` / mapeamento de `LinhaSnapshotAltimetriaPicos`.
- Toda falha HTTP no índice dinâmico (inclusive `HTTP 304` inesperado sem `If-None-Match`, `404`, `403`, `500`) lança `HttpException('Erro HTTP <codigo> ...', uri: uri)`. Como `AppLogger.isFalhaConexaoOuTimeout` classifica `408, 429, 502, 503, 504` como transitórios (breadcrumb) e `304, 400, 401, 403, 404, 500` além de `FormatException`/`InvalidProtocolBufferException` como definitivos, todas as falhas de contrato ou HTTP definitivas são reportadas ao Sentry/Crashlytics com `StackTrace` completo.
- `EstadoObservabilidadeClimaMapa.avaliar` prioriza a chave canônica da PEA-0017: `saudeFontes['rainviewer'] ?? saudeFontes['radar_rainviewer']`, garantindo fidelidade tanto nos ticks normais quanto nos ticks de backoff do novo orquestrador e mantendo compatibilidade com caches locais pré-upgrade.

```mermaid
flowchart TD
    Svc["ServicoClimaAltimetria (TTL 10 min)"] -->|"etagAnterior (se temSnapshotClima)"| Cli["ClienteClimaAltimetriaSupabase"]
    Cli -->|"GET /v1/indice.binarypb + If-None-Match (sem apikey)"| R2["dinamico.arestaclimb.com (R2)"]
    R2 -->|"HTTP 200 (bytes + ETag)"| Iso["DecodificadorIndiceDinamico (Isolate.run)"]
    R2 -->|"HTTP 304 Not Modified"| Skip["Zero decode / zero reescrita se altimetria ok"]
    Cli -->|"incluirAltimetria=true (com apikey)"| SupAlt["Supabase: snapshots_altimetria_picos"]
    Svc -->|"TTL 6h (com apikey)"| SupHist["Supabase: historico_chuva_picos"]
    Iso -->|"SnapshotClimaAltimetria + ETag"| Disk["ArmazenamentoClimaLocal (atual + seguranca)"]
    Iso -.->|"FormatException / InvalidProtocolBufferException"| Sentry["AppLogger -> Sentry / Crashlytics"]
```

## Risks / Trade-offs

- **Dependência de disponibilidade de `dinamico.arestaclimb.com` antes do release do app** → Mitigação: ordem coordenada de deploy definida na PEA-0017 (subir `aresta_backend` e configurar bucket público R2 + domínio `dinamico.arestaclimb.com` antes do release do `aresta_app`); em caso de indisponibilidade transitória em campo, o app preserva integralmente o cache local em disco.
- **Overhead de spawn de `Isolate.run` em aparelhos antigos** → Mitigação: `Isolate.run` dispara no máximo 1 vez a cada 10 minutos quando há mudança de `ETag` (`HTTP 200`), nunca durante gestos ou animações de frame, garantindo que o UI Isolate permaneça estritamente abaixo do orçamento de meio frame (`< 4 ms`/`< 8 ms`).
- **Smoke CI local usa um único host loopback** → Mitigação: `main_smoke_ci.dart` e `executor_jornada_smoke_test.dart` injetam `urlBaseClimaDinamico: cfg.uriBase.toString()` no `ClienteClimaAltimetriaSupabase`, e `ServidorSmokeCi` serve `/v1/indice.binarypb` em Protobuf válido com `ETag`/`304`.

## Migration Plan

1. Aprovação e merge prévio de `aresta-climb/aresta_api#26` (contratos `dinamico.proto` e `clima_dinamico.yaml`).
2. Provisionamento dos buckets R2 e deploy de `aresta-climb/aresta_backend#34` publicando `https://dinamico.arestaclimb.com/v1/indice.binarypb`.
3. Merge e release desta mudança no `aresta_app` (PR em Draft até o merge de `aresta_api#26`).
4. **Etapa diferida pós-release (fora desta mudança)**: após adoção do novo app em produção, remover `estado_clima_picos`, `rotacionar_estado_clima_picos` e rotas legadas em `aresta_api/openapi/clima.yaml`.
