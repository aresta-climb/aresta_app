## Why

A **PEA-0017** (*Fundação de Dados Dinâmicos, Previsão Climática Multimodelo e Data Lake Histórico R2*) substitui a leitura de clima ao vivo na tabela `public.estado_clima_picos` do Supabase PostgREST pelo arquivo binário Protobuf público servido em borda no Cloudflare R2 (`https://dinamico.arestaclimb.com/v1/indice.binarypb`), eliminando pressão sobre o teto mensal de `5 GB` de egress gratuito do Supabase e preparando a fundação para previsões multimodelo sem alterar a interface do usuário nesta entrega.

## What Changes

- **Corte limpo na leitura de clima ao vivo (`ClienteClimaAltimetriaSupabase`)**: substitui as consultas PostgREST a `rotaConsultarEstadoClimaPicos` (`/rest/v1/estado_clima_picos`, slots `atual` e `copia_seguranca`) por `GET $urlBaseClimaDinamico$rotaObterIndiceDinamico` (`https://dinamico.arestaclimb.com/v1/indice.binarypb`) usando `ClienteHttpAresta` com cabeçalho `Accept: application/x-protobuf` (sem enviar credenciais Supabase `apikey`/`Authorization` ao host público do R2) e validação condicional `ETag` / `If-None-Match` (`HTTP 304 Not Modified`).
- **Decodificação Protobuf fora do UI Isolate (`DecodificadorIndiceDinamico`)**: adiciona módulo dedicado que executa `IndiceDinamico.fromBuffer(bytes)` dentro de `Isolate.run` (respeitando o orçamento de meio frame `< 4 ms`/`< 8 ms` do Princípio IX), validando estritamente timestamps, anéis geográficos, enumerações (`FonteDeslocamentoChuva_Enum`, `StatusMedicaoChuvaDinamico_Enum`, `StatusSaudeFonteDinamica_Enum`) e sentinelas `NaN` IEEE-754 sob filosofia Fail-Fast antes de construir `SnapshotClimaAltimetria`.
- **Persistência de `ETag` no cache local e coalescência em `ServicoClimaAltimetria`**: persiste `etag_indice_dinamico` (opcional) dentro de `SnapshotClimaAltimetria` (mantendo estritamente os 2 arquivos rotativos `atual` e `seguranca` em `ArmazenamentoClimaLocal`), envia `If-None-Match` apenas quando há snapshot local válido, evita decodificação Protobuf e reescrita em disco em respostas `HTTP 304` (mesclando altimetria SRTM quando `incluirAltimetria == true` e preservando a sincronização de 6 h de `historico_chuva_picos`), e mantém toda a UI, o histórico observado de 14 dias (`PEA-0015`), a altimetria (`snapshots_altimetria_picos`) e a malha viária intactos.
- **Corte limpo de contrato e observabilidade**: remove `SnapshotClimaAltimetria.deContratos` acoplado a `LinhaEstadoClimaPicos`, amplia `EstadoObservabilidadeClimaMapa.avaliar` para reconhecer `radar_rainviewer` e `rainviewer`, garante que erros HTTP definitivos (`4xx`/`500`/`304` sem `If-None-Match`) e corrupções binárias/contratuais propaguem com `StackTrace` completo para `AppLogger.logFalhaSyncOuDownload` (Sentry/Crashlytics), e atualiza o servidor local de Smoke CI (`ServidorSmokeCi` e `main_smoke_ci.dart`) para servir `v1/indice.binarypb`.
- **Fiscalização estática em CI**: amplia `fronteiras_contratos_aresta_api_test.dart` para proibir literais de `dinamico.arestaclimb.com`, `/v1/indice.binarypb` e `/v1/picos/` fora de `lib/aresta_api/` e amplia `campos_clima_depreciados_test.dart` para impedir regressão de leitura a `estado_clima_picos` / `rotaConsultarEstadoClimaPicos` / `LinhaEstadoClimaPicos` em `lib/`.
- **Atualização do submódulo `frontend/lib/aresta_api`**: aponta para o contrato compilado da PEA-0017 (`proto/dinamico.proto` e `openapi/clima_dinamico.yaml`).

## Capabilities

### New Capabilities

- `transporte-indice-dinamico-r2`: Consumo binário em borda de `v1/indice.binarypb` (Cloudflare R2) com validação condicional `ETag`/`If-None-Match` (`HTTP 304`), decodificação Protobuf em `Isolate.run`, preservação do cache rotativo local e observabilidade Fail-Fast no Sentry, mantendo altimetria e histórico observado de 14 dias no Supabase.

### Modified Capabilities

- `fronteiras-contratos-aresta-api`: Inclusão do host `dinamico.arestaclimb.com` e da rota `/v1/indice.binarypb` na fiscalização estática automatizada de contratos canônicos fora de `lib/aresta_api/`.

## Impact

- **Submódulo**: `frontend/lib/aresta_api` (commit da PEA-0017 com `dinamico.pb.dart` e `clima_dinamico.dart`).
- **Código de produção (`frontend/lib/`)**:
  - `constants/constantes_rede.dart` (`urlPadraoClimaDinamico`)
  - `data/modelos/modelos_clima_pico.dart` (`etagIndiceDinamico`, remoção de `deContratos` legado, conversão `CotaAltimetricaPico.deContrato`, suporte prioritário a `rainviewer` com fallback `radar_rainviewer` em `EstadoObservabilidadeClimaMapa`)
  - `services/clima/decodificador_indice_dinamico.dart` (novo módulo)
  - `services/clima/cliente_clima_altimetria_supabase.dart` (`ResultadoSnapshotRemoto`, leitura R2 + ETag/304, preservação de altimetria e histórico no Supabase)
  - `services/clima/servico_clima_altimetria.dart` (coordenação de `ETag` e `HTTP 304`, coalescência e preservação do fluxo offline)
  - `services/smoke_ci/main_smoke_ci.dart` (`urlBaseClimaDinamico`)
  - `services/README.md` (documentação atualizada)
- **Ferramenta de Smoke CI (`frontend/tool/`)**:
  - `tool/release_tools/servidor_smoke_ci.dart` (substituição de `/rest/v1/estado_clima_picos` por `/v1/indice.binarypb` em Protobuf `IndiceDinamico` + `ETag`/`304`, e adição do handler `/rest/v1/historico_chuva_picos`)
- **Testes (`frontend/test/`)**:
  - `constants/constantes_rede_test.dart`
  - `services/clima/decodificador_indice_dinamico_test.dart` (novo, espelho 1:1)
  - `services/clima/cliente_clima_altimetria_supabase_test.dart`
  - `services/clima/servico_clima_altimetria_test.dart`
  - `data/modelos/modelos_clima_pico_test.dart`
  - `fakes/cliente_clima_altimetria_fake.dart` e `fakes/cliente_clima_altimetria_fake_test.dart`
  - `architecture/fronteiras_contratos_aresta_api_test.dart`, `architecture/campos_clima_depreciados_test.dart` e `architecture/README.md`
  - `services/smoke_ci/executor_jornada_smoke_test.dart`, `services/smoke_ci/main_smoke_ci_test.dart` e `tool/release_tools/servidor_smoke_ci_test.dart`
- **Sem novas telas ou alterações de UI**: Globo 3D, selos de umidade e histórico de 14 dias permanecem inalterados.
