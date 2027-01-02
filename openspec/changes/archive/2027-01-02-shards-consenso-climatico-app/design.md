# Design

## Context

Veja `proposal.md` para a motivação de produto e governança da **PMA-0068** (Onda 5 — `aresta_app`).

Atualmente no `aresta_app`:
- `DecodificadorPrevisaoDinamica` (`lib/services/clima/decodificador_previsao_dinamica.dart`) decodifica `PrevisaoPicoDetalhada` e `ResumoDiaPrevisao`, removidos em corte limpo no contrato `dinamico.proto` da PMA-0068 (`aresta_api#75`).
- `GerenciadorArtefatosDinamicosPico` armazena artefatos exclusivamente por `picoId` em `<docs>/dinamico/picos/<picoId>/` (e `<temp>/temp_cache/dinamico/<picoId>/`), assumindo relação 1:1 entre arquivo remoto e pico.
- `ArmazemArtefatoSha256._executarObterComCacheOnline` não validava `sha256(bytes) == spec.checksumSha256` nos ramos `cacheVolatil` e `redeCdn`, criando risco de aceitar payload stale/divergente em leitura online de shards.
- Restrições de engenharia e CI do `aresta_app` (`AGENTS.md`, `pr-code-validator.yml`, `isolamento_mvvm_modulos_test.dart`, `fronteiras_contratos_aresta_api_test.dart`):
  - Zero bloqueio no UI Isolate (`Isolate.run` para toda desserialização Protobuf);
  - **Limite modular `<= 650` linhas** por arquivo em `lib/` (atenção especial aos arquivos atualmente próximos do teto: `armazem_artefato_sha256.dart` = 644, `repositorio_dataset.dart` = 642, `inicializacao_app.dart` = 641);
  - Espelhamento 1:1 de `*_test.dart`, zero `coverage:ignore`, zero mocks internos, **100.00% de cobertura global** (`--minimo=100`);
  - Ratchet de Mutation Testing (`100.0%` nos decodificadores críticos em `kAlvosMutacaoCriticosApp` e `baseline_mutacao.json`, `>= 80%` nos demais módulos modificados);
  - Zero rotas/hosts próprios hardcoded em `lib/` fora de `lib/aresta_api/openapi/generated/dart/`;
  - Atualização obrigatória dos `README.md` arquiteturais afetados (Princípio VI);
  - Nenhuma tela ou widget novo de UI nesta PMA.

## Goals / Non-Goals

**Goals:**
- Corte limpo de `PrevisaoPicoDetalhada`, `SeriePrevisaoFonte`, `ResumoDiaPrevisao` e `TipoArtefatoDinamico.PREVISAO` em todo o `aresta_app`.
- Decodificação e validação estrita Fail-Fast em `Isolate.run` de `ShardConsensoClima`, `ConsensoClimaPico`, `MetadadoShardConsenso`, `ResumoConsensoPicoMapa`, `ResumoDiaConsensoMapa` e `ResumoDinamicoPico.alertas_inmet`, preservando `NaN` IEEE-754.
- Verificação criptográfica SHA-256 obrigatória em todas as camadas de `ArmazemArtefatoSha256` (`garantirOffline`, `cacheVolatil` e `redeCdn`).
- Resolução `picoId → croquiUid` 100% isolada do Modo Experimental (mapa oficial em RAM delegado a `ResolvedorHierarquicoCroqui`, memorização no gerenciador dinâmico e fallback assíncrono em `Isolate.run` lendo `Croqui.uid` de `<docs>/downloads/<picoId>/compilado.binarypb` quando ausente em memória).
- Armazenamento compartilhado deduplicado de shards (`<docs>/dinamico/shards/sXX.binarypb` e `<temp>/temp_cache/dinamico/shards/sXX.binarypb.<sha256>`) com serialização por `shard_id`, verificação anti-SSRF de mesma origem, extração estrita de `?v=<64hex>`, expurgo pós-rebalanceamento condicionado a `lote.falhas.isEmpty` e fallback offline em `<docs>/dinamico/shards/s*.binarypb`.
- Atualização integral do harness de Smoke CI (incluindo fallback headless), teste arquitetural de fronteiras, ratchet crítico de mutação e os 5 `README.md` afetados.

**Non-Goals:**
- Criar ou alterar telas/widgets de UI de previsão ou secagem da rocha (reservado para PMA futura).
- Alterar o fluxo de `ServicoClimaAltimetria`, altimetria SRTM, histórico de chuva observada de 14 dias no Supabase ou `ComunidadePico`.

## Decisions

### 1. Módulo dedicado `DecodificadorConsensoClimatico` em `Isolate.run` + Ratchet Crítico 100%
- **Escolha:** substituir `decodificador_previsao_dinamica.dart` por `lib/services/clima/decodificador_consenso_climatico.dart` (`abstract final class DecodificadorConsensoClimatico`), incluído em `kAlvosMutacaoCriticosApp` (`frontend/tool/auditor_mutacao.dart`) e `frontend/tool/baseline_mutacao.json` (`100.0%`).
- **Derivação canônica das rotas de shard (Princípio XIII):** construir os dois caminhos relativos esperados a partir de `rotaObterShardConsensoBinarypb` e `rotaObterShardConsensoSemWn3Binarypb` de `clima_dinamico.dart`:
  - `etiqueta = 's${shardId.toString().padLeft(2, '0')}'`;
  - `caminhoLimpo` DEVE igualar exatamente a versão sem `/` inicial de uma das duas rotas substituindo `{shard_id}` por `etiqueta`;
  - Query string DEVE ser exatamente `v=<64hex>` (`^[0-9a-f]{64}$`), sem parâmetros extras, fragmentos `#`, esquemas `://` ou `..`.
- **Datas civis reais e monotonicidade temporal:**
  - Validar `YYYY-MM-DD` verificando `parsed.year == ano && parsed.month == mes && parsed.day == dia` (rejeitando `2026-02-30`).
  - Exigir `inicioUtcS > 0` estritamente crescente em `chuvaPassada6h`, `chuvaFutura6h` e `raiosFuturos6h`; `dataLocal` única e estritamente crescente em `chuvaFutura24h` e `raiosDiurnos`; e `timestampUtcS > 0` estritamente crescente + comprimento alinhado (`0` ou `== timestampUtcS.length`) em todas as colunas de `SerieAtmosferaSecagem`.
- **Bootstrap sem consenso em `DecodificadorIndiceDinamico`:** aceitar índice sem consenso somente quando os 5 campos da raiz estiverem no estado inicial (`consensoGeradoEm.isEmpty && consensoDataInicialLocal.isEmpty && !consensoDegradado && shardsConsenso.isEmpty && consensosPicos.isEmpty`). Se qualquer um deles estiver ativo/preenchido (inclusive `consensoDegradado == true`), exigir consistência integral (`consensoGeradoEm` ISO-8601, `consensoDataInicialLocal` data civil real, `shard_id` únicos, `croqui_uid` NanoID 14c únicos e todo `resumo.shardId` presente em `shards_consenso`).
- **Validação de `ResumoDinamicoPico.alertas_inmet`:** mantida dentro de `DecodificadorIndiceDinamico`, rejeitando `idAviso`/`evento` vazios, `nivel == INDEFINIDO` e timestamps malformados.

### 2. Verificação Criptográfica SHA-256 em Todas as Camadas de `ArmazemArtefatoSha256`
- **Escolha:** em `ArmazemArtefatoSha256._executarObterComCacheOnline`:
  - No ramo `cacheVolatil`: validar `sha256.convert(bytes).toString() == spec.checksumSha256` antes de aceitar o arquivo em cache (evitando leitura de arquivo adulterado sob nome válido).
  - No ramo `redeCdn`: quando `spec.checksumSha256.isNotEmpty`, validar `hashReal == spec.checksumSha256` **antes** de chamar `salvarEmCacheVolatil` (e antes de `validarBytes` ou logo após recebimento). Em divergência, registrar via `AppLogger.instance.logAviso` (`origem: 'sync_artefatos', acao: 'divergencia_sha256'`) e NÃO gravar nem expurgar `temp_cache`, caindo limpo para `salvaVidasCache` (ou `offline`).
- **Gestão do teto de 650 linhas (`armazem_artefato_sha256.dart` = 644 linhas):** enxugar docstrings redundantes / consolidar helper privado de verificação SHA-256 em `armazem_artefato_sha256.dart` para mantê-lo confortavelmente abaixo de `640` linhas.

### 3. Resolução `picoId → croquiUid` 100% Isolada do Modo Experimental + Fallback em `Isolate.run`
- **Escolha:**
  - **Camada de repositório oficial (delegada a `ResolvedorHierarquicoCroqui` para manter `repositorio_dataset.dart <= 650` linhas):** manter em `ResolvedorHierarquicoCroqui` o mapa `_croquiUidOficialPorPicoId` atualizado exclusivamente quando `!editorDeCroqui.isExperimentalMode.value` (ao carregar índice oficial, concluir download oficial ou vincular croqui oficial) e **nunca** sobrescrito nem limpo ao alternar para Modo Experimental. `DatasetRepository` expõe método encaminhador de 1 linha `String? obterCroquiUidPorPicoId(String picoId)`.
  - **Camada de gerenciador dinâmico (`GerenciadorArtefatosDinamicosPico`):**
    1. Memoriza `picoId → croquiUid` em `_croquiUidCachePorPicoId` sempre que recebido explicitamente em `garantirArtefatosOfflinePico(picoId, croquiUid: ...)` ou retornado pelo callback `resolverCroquiUidPorPicoId(picoId)`.
    2. Quando `picoId` existir fisicamente em `<docs>/downloads/<picoId>/` (`compilado.binarypb` ou `<picoId>.binarypb`) mas não estiver resolvido em memória (ex.: Cold Start antes do índice hidratar ou instância standalone sem callback), lê `Croqui.uid` via `Isolate.run` (1 única vez por pico, memorizado em `_croquiUidCachePorPicoId` e invalidado em `removerArtefatosOfflinePico(picoId)`).
  - **Todos os 4 pontos de composição** (`inicializacao_app.dart`, `main_smoke_ci.dart`, `verificador_invariantes_servidor_smoke.dart` fallback headless e `captura_screenshots_lojas_main.dart`) injetam `resolverCroquiUidPorPicoId: datasetRepo.obterCroquiUidPorPicoId`.

### 4. Armazenamento Compartilhado, Deduplicação, Proteção Pós-Rebalanceamento e Leitura em 4 Camadas + Salva-Vidas em Disco
- **Escolha:**
  - Diretórios dedicados de shards: `<docs>/dinamico/shards/sXX.binarypb` (offline permanente) e `<temp>/temp_cache/dinamico/shards/sXX.binarypb.<sha256>` (cache volátil).
  - Em `sincronizarArtefatosPicosOficiais`: coletar os `MetadadoShardConsenso` necessários deduplicando por `caminhoRelativoVersionado` (e `shardId`), garantindo que `N` picos baixados no mesmo shard gerem **exatamente 1** `GET`.
  - Trava separada por `shardId` (`_travasPorShard` via `executarSerializadoPorShard`), com `confirmarPosseAntesDoCommit: () => _existePicoOficialParaShard(shardId, consensosPorUid)` (que aproveita `_croquiUidCachePorPicoId` + fallback `Isolate.run`, jamais abortando o próprio commit).
  - **Proteção contra perda offline pós-rebalanceamento:** em `sincronizarArtefatosPicosOficiais`, o expurgo de shards órfãos em `<docs>/dinamico/shards/` só executa quando **`loteShards.falhas.isEmpty`** (todos os novos shards já gravados com integridade em disco).
  - **Expurgo em `removerArtefatosOfflinePico(picoId)`:** remove `<docs>/dinamico/picos/<picoId>`, invalida `_cacheComunidadeRam.remove(picoId)` e `_croquiUidCachePorPicoId.remove(picoId)`, e executa `purgarShardsOrfaosOffline` (se não restar nenhum pico em `<docs>/downloads/`, remove todos os `s*.binarypb` sob trava por `shardId`; se restarem picos e todos tiverem `croquiUid` resolvido com índice carregado, remove apenas shards não referenciados por nenhum pico restante, preservando shards compartilhados por picos irmãos).
  - **Leitura `obterConsensoPico(croquiUid)` em 4 camadas + salva-vidas em shards locais:**
    1. Valida `croquiUid` (NanoID 14c).
    2. Se o shard estiver mapeado no índice carregado (`resumoConsenso` + `metadadoShard`):
       - **Camada 1 (RAM):** `_cacheShardRam[shardId]` com `checksum == infoShard.checksumSha256` retorna `picosPorUid[croquiUid]` em `O(1)`.
       - **Camadas 2–4:** `armazemArtefato.obterComCacheOnline(spec, validarBytes: ...)` (com verificação SHA-256 estrita em `cacheVolatil` e `redeCdn`, decodificação única em `Isolate.run` + verificação `shard.shardId == metadadoShard.shardId`), indexando em `_cacheShardRam` e `_cacheShardsDecodificadosPorHash[leitura.checksumEfetivo]`.
       - Se o retorno (`offline` ou `salvaVidasCache`) já contiver `croquiUid`, devolve imediatamente (reaproveitando `_cacheShardsDecodificadosPorHash` sem re-executar `Isolate.run` em leituras offline repetidas).
    3. **Salva-vidas final em `<docs>/dinamico/shards/s*.binarypb`:** quando `indiceAtual == null` (ex.: `dinamico/indice.binarypb` ausente/corrompido no boot offline) OU quando a leitura do `shardId` apontado pelo índice falhou / retornou shard antigo que não contém `croquiUid` (ex.: rebalanceamento `s00 → s01` interrompido sem rede), percorre os arquivos `s*.binarypb` existentes em `<docs>/dinamico/shards/`, calcula o SHA-256 do arquivo (reaproveitando `_cacheShardsDecodificadosPorHash[hash]` para evitar `Isolate.run` repetido) e devolve o `ConsensoClimaPico` mais recente (maior `geradoEm`) encontrado para `croquiUid` — garantindo disponibilidade offline ininterrupta sem jamais inventar dados.

## Matriz de Integração Transversal

| Dimensão / Superfície | Ponto Existente no Repositório | Integração Planejada |
| :--- | :--- | :--- |
| **Boot inicial e composição** | `inicializacao_app.dart` (`641` l.), `main_smoke_ci.dart`, `verificador_invariantes_servidor_smoke.dart` (headless), `captura_screenshots_lojas_main.dart` | Todos os 4 pontos injetam `resolverCroquiUidPorPicoId: datasetRepo.obterCroquiUidPorPicoId`; `inicializacao_app.dart` mantido `<= 650` linhas. |
| **Isolamento do Modo Experimental** | `resolvedor_hierarquico_croqui.dart`, `repositorio_dataset.dart` (`642` l.) | Mapa `_croquiUidOficialPorPicoId` atualizado apenas quando `!editorDeCroqui.isExperimentalMode.value`; `DatasetRepository` adiciona apenas 1 encaminhador curto (`<= 650` linhas). |
| **Download offline (`downloadCrag`)** | `executor_isolate_download_croqui.dart` | Passa `croquiUid` para `garantirArtefatosOfflinePico`; memoriza em `_croquiUidCachePorPicoId` para garantir posse no commit atômico; preserva best-effort e isolamento do Modo Experimental. |
| **Exclusão offline (`deleteCrag`)** | `repositorio_dataset.dart` (`_excluirCroquiLocal`) | Apaga `<docs>/downloads/<id>` antes de `removerArtefatosOfflinePico(id)`, preservando shards compartilhados por picos irmãos e removendo shards órfãos sob trava por `shardId`. |
| **Fase 2, Rebalanceamento e `HTTP 304`** | `sync_dinamico_service.dart`, `gerenciador_artefatos_dinamicos_pico.dart`, `armazem_artefato_sha256.dart` (`644` l.) | Deduplica shards (`10 picos -> 1 GET`), valida SHA-256 em todas as camadas, só expurga shards órfãos pós-rebalanceamento quando `loteShards.falhas.isEmpty`, mantém retomada em `304` + 1 retentativa sem `If-None-Match` + `logError` com fingerprint se persistir. |
| **Clima ao vivo, Altimetria e Comunidade** | `servico_clima_altimetria.dart`, `cliente_clima_altimetria.dart`, `repositorio_interacoes_via.dart` | Inalterados em contrato público; `COMUNIDADE` isolada em `<docs>/dinamico/picos/<picoId>/` sem tocar `<docs>/dinamico/shards/`. |
| **Fronteiras de Contratos e Mutação (CI)** | `fronteiras_contratos_aresta_api_test.dart`, `auditor_mutacao.dart`, `baseline_mutacao.json` | Adiciona `'/v1/sem_wn3/'`, `'/v2/consenso/'` e `'/v2/meta/'` a `trechosProibidosForaDeArestaApi`; adiciona `decodificador_consenso_climatico.dart` a `kAlvosMutacaoCriticosApp` e `baseline_mutacao.json` (`100.0%`). |
| **Documentação Arquitetural (Princípio VI)** | `frontend/lib/README.md`, `frontend/lib/services/README.md`, `frontend/lib/services/http/README.md`, `frontend/lib/services/smoke_ci/README.md`, `docs/recursos/README.md` | Atualiza todos os 5 arquivos removendo referências a `PrevisaoPicoDetalhada`/`previsao.binarypb` e documentando shards de consenso ONNX. |
| **UI / Widgets / i18n / RTL** | `lib/pages/`, `lib/widgets/`, `lib/view/` | **N/A justificado (PMA-0068 Anexo §2.5):** nenhuma tela, widget ou string de UI é criada ou alterada nesta PMA. |
| **Robô Caótico (`test/caos/`)** | `test/caos/fabrica_dataset_caos.dart` | `IndiceDinamico(geradoEm: ...)` mínimo permanece 100% válido no bootstrap sem consenso. |
| **Smoke CI pós-build** | `servidor_smoke_ci.dart`, `verificador_invariantes_servidor_smoke.dart`, `executor_jornada_smoke.dart`, `main_smoke_ci.dart` | `ServidorSmokeCi` publica `ResumoCroqui.croquiUid = 'crqSmokeCi0001'`, `shardsConsenso` (`s00`) + `consensosPicos` e serve `/v2/consenso/shards/s00.binarypb?v=<sha256>`. `VerificadorInvariantesServidorSmoke` valida `obterConsensoPico`, persistência de `dinamico/shards/s00.binarypb` + `comunidade.binarypb` no `downloadCrag`, preservação na exclusão de conta e remoção no `deleteCrag` (inclusive caminho headless). |
| **Jornada Ponta a Ponta e Cenários Adversariais** | `gerenciador_artefatos_dinamicos_pico_test.dart`, `sync_dinamico_service_test.dart`, `armazem_artefato_sha256_test.dart`, `executor_jornada_smoke_test.dart` | Loopback HTTP real validando: `10 picos -> 1 GET` (determinístico, zero wall-clock), 50 picos/shard em `Isolate.run` com `NaN`, payload online `ShardConsensoClima` válido com SHA-256 divergente preservando `salvaVidasCache`, rebalanceamento `s00 → s01` com falha de rede preservando leitura offline de `s00.binarypb`, sync oficial com `isExperimentalMode == true` e `garantirArtefatosOfflinePico` sem índice em memória, e jornada completa `ExecutorJornadaSmoke`. |

## Risks / Trade-offs

- **[Margem apertada do teto de `650` linhas em 3 arquivos existentes]** → **Mitigação:** delegar o mapa oficial `picoId → croquiUid` a `ResolvedorHierarquicoCroqui` (`395` linhas), enxugar comentários verbosos em `armazem_artefato_sha256.dart` (`644` → `<= 640` linhas) e validar explicitamente `isolamento_mvvm_modulos_test.dart` em cada etapa.
- **[Mutation Testing 100% em `decodificador_indice_dinamico.dart` e `decodificador_consenso_climatico.dart`]** → **Mitigação:** cobrir sistematicamente cada fronteira numérica, data impossível, ordenação temporal, duplicidade e erro, e executar `dart run tool/auditor_mutacao.dart --somente-modificados` localmente antes do Portão 2.
- **[Dependência de merge do submódulo `aresta_api#75`]** → **Mitigação:** abrir o PR de `aresta_app` como Draft (`--draft`) declarando dependência explícita de `aresta-climb/aresta_api#75` e atualizar o ponteiro do submódulo após o merge na `main`.
