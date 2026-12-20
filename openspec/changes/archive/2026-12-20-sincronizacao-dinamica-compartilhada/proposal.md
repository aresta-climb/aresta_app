# Proposta: Arquitetura Compartilhada de Sincronização Dinâmica e Artefatos por Pico (`PEA-0017`)

- **PEA vinculada:** `PEA-0017` (*Status: Aprovada*, Anexo Técnico atualizado em `aresta-climb/aresta_api#30`)

## Why

A primeira entrega de `aresta_app` na `PEA-0017` migrou o clima ao vivo em `ServicoClimaAltimetria` para `dinamico.arestaclimb.com/v1/indice.binarypb`, mas deixou dois problemas estruturais em aberto:
1. **Duplicação de infraestrutura de sincronização:** `SyncNetwork` (`serving.arestaclimb.com`) e `ClienteClimaAltimetriaSupabase` (`dinamico.arestaclimb.com`) duplicaram a validação condicional HTTP `ETag`/`If-None-Match`, enquanto `SyncService`, `ServicoCroquiOnline` e o utilitário legado morto `UpdateDownloader` (`baixador_atualizacoes.dart`) espalharam lógica de verificação SHA-256, escrita atômica `.tmp → rename`, cache volátil (`temp_cache.<sha256>`) e salva-vidas offline.
2. **Ausência de sincronização dos sub-arquivos dinâmicos por pico (`previsao.binarypb` hoje; `comunidade.binarypb` no futuro):** o aplicativo ainda não sincroniza `ResumoDinamicoPico.arquivos` para picos baixados oficiais, não oferece cache automático em disco com salva-vidas para picos online, nem coordena o sync dinâmico nos gatilhos globais (abertura do app, retorno ao foreground, botões manuais de atualização, `downloadCrag` e `deleteCrag`).

## What Changes

- **Atualizar submódulo `aresta_api`** para o contrato tipado `TipoArtefatoDinamico` + `ArtefatoDinamicoPico` + `ResumoDinamicoPico.arquivos` (`aresta-climb/aresta_api#30`).
- **Fortalecer `SyncStorage`** tornando `writeLocalIndice` e `writeETag` estritamente atômicos (`.tmp` exclusivo + `flush: true` + `rename`).
- **Extrair duas bibliotecas compartilhadas por composição em `frontend/lib/services/http/`** (reaproveitando `SyncStorage` e `executarLoteComConcorrenciaLimitada`, 100% I/O assíncrono):
  - `BuscadorIndiceEtag`: cliente HTTP condicional stateless (`ETag`/`If-None-Match` → `304`, `forceBypassCache`, retries/timeout configuráveis por consumidor, flag explícita `tratarErrosComoExperimental`, rejeição Fail-Fast de `HTTP 304` sem `If-None-Match`), composto por `SyncNetwork`, `ClienteClimaAltimetriaSupabase` e `SyncDinamicoService`.
  - `ArmazemArtefatoSha256`: gerenciamento unificado de sub-arquivos por pico versionados por SHA-256 com `.tmp` exclusivo por operação, validador opcional `validarBytes` antes de gravar/expurgar `temp_cache` (proteção contra portal cativo/bytes corrompidos), promoção offline com reaproveitamento de `.tmp`/`temp_cache`, leitura online com salva-vidas offline (`salvaVidasCache`) e lote paralelo com curto-circuito de rede — composto por `SyncDinamicoService`, `ServicoCroquiOnline` e `SyncService`.
  - **Corte limpo:** remover o utilitário legado morto `baixador_atualizacoes.dart` + teste legado (0 chamadores em `lib/`).
- **Criar `SyncDinamicoService`** (por composição de `BuscadorIndiceEtag`, `ArmazemArtefatoSha256`, `SyncStorage` e `DecodificadorIndiceDinamico`):
  - Isolado do Modo Experimental do Editor: persiste `<docs>/dinamico/indice.binarypb` + `.etag` (sempre gravando `.binarypb` antes de `.etag` e apenas após validação Fail-Fast), sub-arquivos offline em `<docs>/dinamico/picos/<picoId>/...` e cache volátil em `<temp>/temp_cache/dinamico/<picoId>/...`; descobre picos baixados oficiais exclusivamente em `<docs>/downloads/` e ignora ganchos originados no Modo Experimental.
  - Serializa operações concorrentes por `picoId` (Fase 2, `garantirArtefatosOfflinePico` e `removerArtefatosOfflinePico`) com revalidação de posse antes do commit, eliminando corrida de `.tmp` e arquivos zumbis pós-exclusão.
  - Coalesce chamadas concorrentes de `sincronizar()`, enfileirando uma rodada única de bypass quando `forcar: true` chega durante ciclo em voo; retoma artefatos faltantes/divergentes mesmo em `HTTP 304`; executa 1 retentativa sem `If-None-Match` + `forceBypassCache: true` em divergência de SHA-256/4xx.
  - Expõe `obterArtefatoPico` / `obterPrevisaoPico` (decodificação e validação de `PrevisaoPicoDetalhada` em `Isolate.run`, hierarquia RAM → offline → `temp_cache` → CDN → salva-vidas, hidratando índice local sob demanda).
- **Integrar os 4 ganchos do ciclo de vida do aplicativo (independentes de `_preferenciaBeta.ativo`, com `SyncDinamicoService` opcionalmente injetado):**
  1. **Boot (`setupAppServices`) + Foreground (`MyApp.didChangeAppLifecycleState`: `resumed` com cooldown TTL 10 min e cancelamento de timer em `paused`/`inactive`/`hidden`/`detached`)**, respeitando `isNetworkDisabled()` e `!needsMigration`.
  2. **Atualização manual / pull-to-refresh** (`handleManualSync`, `handleSyncServing`, `ExplorarViewModel.sincronizarClimaForcado`).
  3. **Download offline oficial (`SyncService.downloadCrag`, incluindo retorno antecipado da coalescência com Fase 2)**: aciona `garantirArtefatosOfflinePico(id)` em **melhor esforço** (*best-effort*, nunca falha o croqui).
  4. **Exclusão offline oficial (`DatasetRepository.deleteCrag`, somente fora do Modo Experimental)**: limpa `<docs>/dinamico/picos/<picoId>/`.
- **Integrar `ServicoClimaAltimetria` reativamente ao `SyncDinamicoService`** (hidratando altimetria local antes de mesclar/persistir, delegando o fetch R2 ao `SyncDinamicoService` para eliminar duplo `GET /v1/indice.binarypb` e timers concorrentes, preservando modo standalone em testes unitários).
- **Atualizar `ServidorSmokeCi`, `main_smoke_ci.dart` e `ExecutorJornadaSmoke`** para servir e exercitar ponta a ponta `ResumoDinamicoPico.arquivos` (`PREVISAO`) e `obterPrevisaoPico('serra_smoke_ci')`.

## Capabilities

### Modified Capabilities
- `transporte-indice-dinamico-r2`: incorpora composição compartilhada (`BuscadorIndiceEtag`, `ArmazemArtefatoSha256`), decodificação segura de `ResumoDinamicoPico.arquivos` (com compatibilidade futura para enums desconhecidos e validação estrita de caminhos/hashes), `SyncDinamicoService` com isolamento do Modo Experimental e serialização por `picoId`, integração reativa com `ServicoClimaAltimetria`, os 4 ganchos de ciclo de vida e verificação Smoke CI ponta a ponta.

## Impact

- `frontend/lib/aresta_api` (submódulo)
- `frontend/lib/services/http/`: novos `buscador_indice_etag.dart`, `armazem_artefato_sha256.dart`, `sync_dinamico_service.dart`; evoluções em `sync_armazenamento.dart`, `sync_rede.dart`, `sync_service.dart`, `servico_croqui_online.dart`; remoção de `baixador_atualizacoes.dart`
- `frontend/lib/services/clima/`: `decodificador_indice_dinamico.dart`, `cliente_clima_altimetria_supabase.dart`, `servico_clima_altimetria.dart`
- `frontend/lib/services/`: `inicializacao_app.dart`, `repositorio_dataset.dart`
- `frontend/lib/main.dart`, `frontend/lib/view/function_library/biblioteca_funcoes_comuns.dart`, `frontend/lib/view/view_models/explorar_view_model.dart`
- `frontend/lib/services/smoke_ci/main_smoke_ci.dart`, `frontend/lib/services/smoke_ci/executor_jornada_smoke.dart`, `frontend/tool/release_tools/servidor_smoke_ci.dart`
- Espelhos 1:1 de testes em `frontend/test/`
