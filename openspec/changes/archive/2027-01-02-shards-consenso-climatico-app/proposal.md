# Proposal

## Why

A **PMA-0068** (aprovada e integrada na `main` em `frontend/lib/aresta_api/pmas/PMA-0068-consenso-climatico-onnx-shards-borda.md` e `pmas/anexos/PMA-0068-anexo-tecnico.md`) substituiu em corte limpo o transporte legado por pico de séries meteorológicas individuais (`PrevisaoPicoDetalhada` em `v1/picos/{pico_id}/previsao.binarypb`) pelo consenso climático ONNX unificado em shards regionais equilibrados (`ShardConsensoClima` em `v2/consenso/shards/sXX.binarypb?v=<sha256>`), indexado por `croqui_uid` (NanoID 14c) diretamente na raiz de `IndiceDinamico`.

O aplicativo móvel (`aresta_app`) precisa atualizar o submódulo `frontend/lib/aresta_api` para o contrato da PMA-0068, remover o decodificador e o transporte legados de `PrevisaoPicoDetalhada`, implementar decodificação Fail-Fast em `Isolate.run`, garantir validação criptográfica SHA-256 em todas as camadas de leitura (inclusive online e cache volátil), sincronização deduplicada de shards compartilhados (1 único `GET` para múltiplos picos baixados no mesmo shard) com resiliência offline pós-rebalanceamento e isolamento total do Modo Experimental, e atualizar os harnesses de Smoke CI, testes arquiteturais e `README.md` pertinentes — sem introduzir telas ou widgets novos de UI nesta PMA.

## What Changes

- **Submódulo de contratos (`frontend/lib/aresta_api`):** aponta para o contrato da PMA-0068 (corte limpo de `PrevisaoPicoDetalhada`, `SeriePrevisaoFonte`, `ResumoDiaPrevisao` e `TipoArtefatoDinamico.PREVISAO`, introduzindo `MetadadoShardConsenso`, `ResumoConsensoPicoMapa`, `ResumoDiaConsensoMapa`, `ShardConsensoClima`, `ConsensoClimaPico`, `SerieAtmosferaSecagem`, blocos de chuva/raios e `ResumoDinamicoPico.alertas_inmet`).
- **BREAKING — Remoção do decodificador e leitura de `PrevisaoPicoDetalhada`:** remove `lib/services/clima/decodificador_previsao_dinamica.dart` (+ `_test.dart`), `DecodificadorIndiceDinamico.decodificarPrevisao*`, `SyncDinamicoService.obterPrevisaoPico` e `GerenciadorArtefatosDinamicosPico.obterPrevisaoPico`.
- **Novo decodificador Fail-Fast de consenso em `Isolate.run`:** cria `lib/services/clima/decodificador_consenso_climatico.dart` (+ `_test.dart`, incluído no ratchet crítico de mutação em `100.0%`) para validar e decodificar `ShardConsensoClima`, `ConsensoClimaPico`, `MetadadoShardConsenso` (validando caminho canônico derivado de `clima_dinamico.dart`, consistência `shard_id ↔ sXX.binarypb` e query estrita `?v=<64hex>`), `ResumoConsensoPicoMapa` e `ResumoDiaConsensoMapa`, preservando `NaN` IEEE-754 como ausência honesta e rejeitando `±Infinity`, datas civis impossíveis, séries fora de ordem/desalinhadas e violações físicas.
- **Atualização de `DecodificadorIndiceDinamico`:** remove validação de `dias_previsao`, valida `ResumoDinamicoPico.alertas_inmet` e valida atomicamente os campos de consenso na raiz de `IndiceDinamico` (`consenso_gerado_em`, `consenso_data_inicial_local`, `consenso_degradado`, `shards_consenso`, `consensos_picos`), aceitando índice sem consenso durante bootstrap (somente quando todos os 5 campos estiverem no estado inicial/vazio) e rejeitando ponteiros pendentes (`shard_id` inexistente).
- **Validação SHA-256 estrita em leitura online/cache volátil (`ArmazemArtefatoSha256`):** verifica `sha256(bytes) == spec.checksumSha256` (quando `spec.checksumSha256.isNotEmpty`) tanto na leitura de `cacheVolatil` quanto antes de `salvarEmCacheVolatil` em `redeCdn`, preservando `salvaVidasCache` em divergência de hash e eliminando cache-miss perpétuo.
- **Transporte deduplicado, isolamento do Modo Experimental e ciclo de vida seguro de shards compartilhados:** atualiza `GerenciadorArtefatosDinamicosPico`, `SyncDinamicoService`, `ResolvedorHierarquicoCroqui`, `DatasetRepository`, `ExecutorIsolateDownloadCroqui` e todos os pontos de composição (`inicializacao_app.dart`, `main_smoke_ci.dart`, `verificador_invariantes_servidor_smoke.dart`, `captura_screenshots_lojas_main.dart`) para:
  - Resolver `picoId → croquiUid` exclusivamente do catálogo oficial (nunca contaminado pelo Modo Experimental), com memorização em RAM e fallback lazy via `Isolate.run` sobre `<docs>/downloads/<picoId>/compilado.binarypb`;
  - Deduplicar downloads em lote por `caminho_relativo_versionado` / `shard_id` (ex.: 10 picos baixados no mesmo shard disparam exatamente 1 `GET` HTTP), armazenando em `<docs>/dinamico/shards/sXX.binarypb` e `<temp>/temp_cache/dinamico/shards/sXX.binarypb.<sha256>` com proteção anti-SSRF de mesma origem;
  - Expor `SyncDinamicoService.obterConsensoPico(String croquiUid)` em 4 camadas (`RAM -> offline -> temp_cache -> CDN -> salva-vidas`, incluindo varredura salva-vidas final dos shards locais `<docs>/dinamico/shards/s*.binarypb` quando o índice estiver ausente ou após rebalanceamento interrompido) e expor getters imutáveis `shardsConsensoPorId` e `consensosPorUid`;
  - Preservar shards compartilhados durante `deleteCrag` enquanto outro pico baixado depender do mesmo `shard_id`, e só expurgar shards órfãos pós-rebalanceamento em `sincronizarArtefatosPicosOficiais` quando `loteShards.falhas.isEmpty`.
- **Atualização do Smoke CI, testes arquiteturais e documentação (`README.md`):** migra `ServidorSmokeCi`, `VerificadorInvariantesServidorSmoke`, `ExecutorJornadaSmoke`, `fronteiras_contratos_aresta_api_test.dart` (bloqueando hardcode de `/v1/sem_wn3/`, `/v2/consenso/` e `/v2/meta/`), `auditor_mutacao.dart`/`baseline_mutacao.json` e os 5 `README.md` arquiteturais afetados.
- **Escopo estrito de UI:** nenhuma tela ou widget novo de UI nesta mudança (conforme PMA-0068 Anexo §2.5).

## Capabilities

### New Capabilities

_(Nenhuma nova capacidade isolada — a mudança evolui diretamente as capacidades existentes de transporte dinâmico R2 e smoke test pós-build.)_

### Modified Capabilities

- `transporte-indice-dinamico-r2`: substitui em corte limpo o transporte e decodificação de `PrevisaoPicoDetalhada` (`PREVISAO` por pico) pela decodificação Fail-Fast em `Isolate.run` de `ShardConsensoClima`/`ConsensoClimaPico`, validação SHA-256 em todas as camadas de leitura (`ArmazemArtefatoSha256`), validação de `alertas_inmet` e dos campos de consenso na raiz de `IndiceDinamico`, deduplicação de download por shard compartilhado com isolamento do Modo Experimental, leitura em 4 camadas + fallback offline pós-rebalanceamento via `obterConsensoPico(croquiUid)` e expurgo seguro de shards órfãos.
- `smoke-test-pos-build`: atualiza os requisitos de jornada pós-build e `ServidorSmokeCi` substituindo `previsao.binarypb` por shard de consenso (`s00.binarypb` em `<docs>/dinamico/shards/`) e `obterConsensoPico` mantendo `comunidade.binarypb` e `ETag`/`HTTP 304`.

## Impact

- **Contratos / Submódulos:** `frontend/lib/aresta_api` atualizado para o commit da PMA-0068 (`aresta-climb/aresta_api#75`).
- **Módulos removidos:** `frontend/lib/services/clima/decodificador_previsao_dinamica.dart` e `frontend/test/services/clima/decodificador_previsao_dinamica_test.dart`.
- **Novos módulos:** `frontend/lib/services/clima/decodificador_consenso_climatico.dart` e `frontend/test/services/clima/decodificador_consenso_climatico_test.dart`.
- **Módulos modificados:**
  - `frontend/lib/services/clima/decodificador_indice_dinamico.dart`
  - `frontend/lib/services/http/armazem_artefato_sha256.dart`
  - `frontend/lib/services/http/gerenciador_artefatos_dinamicos_pico.dart`
  - `frontend/lib/services/http/sync_dinamico_service.dart`
  - `frontend/lib/services/http/executor_isolate_download_croqui.dart`
  - `frontend/lib/services/dataset/resolvedor_hierarquico_croqui.dart` e `frontend/lib/services/repositorio_dataset.dart`
  - `frontend/lib/services/inicializacao_app.dart`
  - `frontend/lib/services/smoke_ci/verificador_invariantes_servidor_smoke.dart`, `executor_jornada_smoke.dart`, `main_smoke_ci.dart`
  - `frontend/tool/release_tools/servidor_smoke_ci.dart`, `frontend/tool/auditor_mutacao.dart`, `frontend/tool/baseline_mutacao.json`
  - `frontend/integration_test/captura_screenshots_lojas_main.dart`
  - Documentação: `frontend/lib/README.md`, `frontend/lib/services/README.md`, `frontend/lib/services/http/README.md`, `frontend/lib/services/smoke_ci/README.md`, `docs/recursos/README.md`
  - Testes: `fronteiras_contratos_aresta_api_test.dart` e todas as suítes espelhadas 1:1 correspondentes.
- **Observabilidade e Performance:** zero trabalho síncrono pesado no UI Isolate (`Isolate.run` em todas as decodificações Protobuf), limite `<= 650` linhas em todo arquivo de `lib/`, 100% de cobertura global (`--minimo=100`), ratchet de mutação >= baseline (`100%` em `decodificador_indice_dinamico.dart` e `decodificador_consenso_climatico.dart`, `>= 80%` nos demais módulos modificados) e zero dados fabricados/mockados em produção.
