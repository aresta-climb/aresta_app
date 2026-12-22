## Context

A `PEA-0017` estabeleceu dois índices binários independentes em borda no Cloudflare R2:
- `serving.arestaclimb.com/indice.binarypb`: catálogo editorial de croquis, fotos, thumbnails e `catalogo.db` (ritmo lento, suporta Modo Experimental do Editor Desktop).
- `dinamico.arestaclimb.com/v1/indice.binarypb`: dados vivos de alta frequência (clima ao vivo a cada 10 min, `previsao.binarypb` por pico e, futuramente, `comunidade.binarypb` com comentários, votos de grau e alertas), sempre oficiais e com tráfego de saída gratuito.

Com `aresta-climb/aresta_api#30` e `aresta-climb/aresta_backend#39`, `ResumoDinamicoPico` anuncia uma lista tipada `repeated ArtefatoDinamicoPico arquivos` com `TipoArtefatoDinamico.Enum` (`PREVISAO = 1`), `caminho_relativo` e `checksum_sha256`.

## Goals / Non-Goals

**Goals:**
- Eliminar duplicação entre `serving` e `dinamico` por **composição pura** em `frontend/lib/services/http/` (`BuscadorIndiceEtag` e `ArmazemArtefatoSha256`), tornar `SyncStorage.writeLocalIndice`/`writeETag` atômicos e remover o utilitário legado morto `baixador_atualizacoes.dart`.
- Implementar `SyncDinamicoService` como dono único de `dinamico.arestaclimb.com`, isolado do Modo Experimental, com serialização por `picoId`, retomada em `HTTP 304`, coalescência com fila única de `forcar: true`, retry único sem `If-None-Match` em divergência de SHA-256/4xx, decodificação de `IndiceDinamico` e `PrevisaoPicoDetalhada` em `Isolate.run` e leitura online 4 etapas com proteção contra portal cativo (`validarBytes`).
- Integrar os 4 ganchos de ciclo de vida do app (boot/foreground/timer 10 min, atualização manual, `downloadCrag` oficial *best-effort* e `deleteCrag` oficial) independentes da flag visual `_preferenciaBeta.ativo`.
- Integrar `ServicoClimaAltimetria` reativamente ao `SyncDinamicoService` preservando altimetria local, eliminando duplo `GET /v1/indice.binarypb` e respeitando o limite de 650 linhas em `explorar_view_model.dart`.

**Non-Goals:**
- Nenhuma nova tela ou card visual de previsão multimodelo ou comunidade (próximas PEAs de produto).
- Refatoração interna de `SyncIsolate` (`sync_isolate.dart` roda em `Isolate.spawn` com progresso contínuo multi-mídia de croqui).
- Alteração nos contratos de `snapshots_altimetria_picos`, `snapshots_malha_viaria_picos` ou `historico_chuva_picos` (Supabase).

## Decisions

### 1. Escrita atômica em `SyncStorage` e `BuscadorIndiceEtag` estritamente stateless
- `SyncStorage.writeLocalIndice` e `writeETag` passam a escrever em `<caminho>.<id>.tmp` com `flush: true` e renomear atomicamente para `<caminho>`, eliminando risco de leitura truncada.
- `BuscadorIndiceEtag` **não** escreve em disco: cada consumidor persiste no momento correto (`SyncService` após a Fase 2; `SyncDinamicoService` somente **após** `DecodificadorIndiceDinamico` aprovar os bytes, gravando `indice.binarypb` **antes** de `indice.binarypb.etag`; `ClienteClimaAltimetriaSupabase` sem persistir `.binarypb`/`.etag`).
- Políticas explícitas por consumidor em `BuscadorIndiceEtag.buscarBinarioComEtag`:
  - `retries` (`1` em `ClienteClimaAltimetriaSupabase`, `3` em `SyncNetwork` e `SyncDinamicoService`)
  - `timeoutPorTentativa` (`4s` em `ClienteClimaAltimetriaSupabase`, opcional nos demais)
  - `tratarErrosComoExperimental` (`false` por padrão — **sempre `false` para `dinamico`**, evitando que `EditorDeCroqui.isUrlExperimental` silencie 404/500 reais de `dinamico.arestaclimb.com` no Sentry; `SyncNetwork` passa `EditorDeCroqui.isUrlExperimental(baseUrl)`)
  - `rejeitar304SemEtag` (`true` por padrão em `dinamico` e `ClienteClimaAltimetriaSupabase`; `false` apenas em `SyncNetwork` para preservar testes legados de `serving` que simulam `304` sem `.etag` em disco).

### 2. `ArmazemArtefatoSha256` assíncrono, livre de corrida de `.tmp` e protegido contra portal cativo
- **Zero I/O síncrono na UI Isolate (Princípio IX):** utiliza exclusivamente `Directory.list()`, `File.exists()`, `File.delete()`, `File.readAsBytes()`, `File.writeAsBytes(..., flush: true)` — nunca `listSync()`/`deleteSync()`.
- **`.tmp` exclusivo + coalescência:** usa contador monotônico por operação (`$caminhoFinal.$opId.tmp`) e coalescência em voo em `obterComCacheOnline` pela chave `(dirCacheVolatil, nomeArquivo, checksumSha256)`, impedindo colisão de `.tmp` entre leituras paralelas.
- **Proteção do salva-vidas (`validarBytes`):** `obterComCacheOnline` aceita `FutureOr<void> Function(Uint8List bytes)? validarBytes` executado **antes** de gravar em `temp_cache` e expurgar hashes antigos. Se o servidor/portal cativo devolver HTML `HTTP 200` ou Protobuf corrompido, `temp_cache` permanece intocado, o erro é registrado via `AppLogger` e o salva-vidas devolve a versão anterior válida (`salvaVidasCache`).
- Composto por `SyncDinamicoService`, `ServicoCroquiOnline` (substituindo `_salvarEmCacheVolatil`, `_expurgarVersoesAntigas` e `_carregarVersaoAnteriorDoCacheVolatil`) e `SyncService` (`_downloadFileAtomic`).
- `baixador_atualizacoes.dart` e `baixador_atualizacoes_test.dart` são removidos em corte limpo (0 chamadores em `lib/`).

### 3. Segurança estrita, compatibilidade de enum aberto e `PrevisaoPicoDetalhada` em `Isolate.run`
- **Validação de segurança em `DecodificadorIndiceDinamico` e métodos públicos de `SyncDinamicoService`:**
  - `picoId`: exige `^[A-Za-z0-9_-]+$` (bloqueia `/`, `\`, `.`, `..`, espaços e vazio).
  - `caminhoRelativo`: proíbe `://`, `\`, leading/trailing `/`, `?`, `#`, segmentos `.`/`..`, segmento final vazio ou terminado em `.tmp`; além disso, `SyncDinamicoService` valida `uriResolvida.origin == uriBase.origin` (anti-SSRF).
  - `checksumSha256`: exige estritamente `^[0-9a-f]{64}$`.
  - **Unicidade Fail-Fast:** rejeita `pico_id` duplicado em `resumos_picos`, `tipo` conhecido duplicado no mesmo pico e `nomeArquivo` (`caminhoRelativo.split('/').last`) duplicado no mesmo pico.
- **Enum aberto (`TipoArtefatoDinamico` em `protobuf` 6.1.0):**
  - Se `artefato.hasTipo()` for verdadeiro → rejeita `INDEFINIDO` (`0`) com `FormatException` e aceita conhecidos (`PREVISAO`).
  - Se `!artefato.hasTipo()` → inspeciona `final campo = artefato.unknownFields.getField(1)`: só ignora como tipo futuro se `campo != null && campo.varints.isNotEmpty && campo.fixed32s.isEmpty && campo.fixed64s.isEmpty && campo.lengthDelimited.isEmpty && campo.groups.isEmpty`. Qualquer outro caso (ausente ou wire type corrompido) lança `FormatException`.
- **Validação de `ResumoDinamicoPico`:** `atualizado_em` pode ser vazio quando o pico ainda não tem previsão publicada, e exige ISO-8601 válido quando preenchido; `alerta_inmet_maximo` rejeita `INDEFINIDO` (`0`); cada `ResumoDiaPrevisao` valida `data_local` (`YYYY-MM-DD`), `total_modelos >= 0`, `modelos_com_chuva` em `0..total_modelos` e floats finitos ou `NaN`.
- **`obterPrevisaoPico(picoId)` em `Isolate.run`:** hidrata `<docs>/dinamico/indice.binarypb` sob demanda se ainda não carregado; quando sem índice, deriva o nome do arquivo fallback de `rotaObterPrevisaoPico.split('/').last` (zero hardcode de `/v1/picos/`); valida e decodifica `PrevisaoPicoDetalhada` em `Isolate.run` (passado também como `validarBytes` ao `ArmazemArtefatoSha256`!).

### 4. Isolamento do Modo Experimental, Serialização por `picoId` e Retomada em `HTTP 304`
- **Isolamento oficial:** `SyncDinamicoService` persiste em `<docs>/dinamico/` e `<temp>/temp_cache/dinamico/` e lista picos baixados oficiais lendo exclusivamente `<docs>/downloads/` (pastas contendo `compilado.binarypb` ou `<id>.binarypb`, ignorando `thumbnails`), jamais dependendo de `activeDataset` em Modo Experimental. `SyncService.downloadCrag` (nos 2 caminhos de sucesso: download direto e coalescência com Fase 2) e `DatasetRepository.deleteCrag` só acionam ganchos dinâmicos quando `!editorDeCroqui.isExperimentalMode.value`.
- **Serialização por `picoId`:** `SyncDinamicoService` mantém fila encadeada `_travasPorPico[picoId]` compartilhada por Fase 2, `garantirArtefatosOfflinePico(picoId)` e `removerArtefatosOfflinePico(picoId)`. Antes de promover `.tmp → final`, revalida que o pico ainda existe em `<docs>/downloads/` (impedindo arquivos zumbis pós-exclusão).
- **Coalescência de `forcar: true` e Retomada em `HTTP 304`:**
  - Se `sincronizar(forcar: true)` chegar durante ciclo automático em voo, enfileira uma rodada única coalescida de bypass após o ciclo atual (mesmo padrão de `SyncService.syncIndex`).
  - Mesmo quando `v1/indice.binarypb` devolve `HTTP 304`, a Fase 2 varre os picos baixados oficiais via `verificarIntegridadeArquivoExistente` (zero rede quando íntegros) e baixa apenas os artefatos faltantes/divergentes.
  - No retry único por divergência de SHA-256 ou `HTTP 4xx`, `SyncDinamicoService` chama `BuscadorIndiceEtag` com `etagLocal: null` e `forceBypassCache: true`, impedindo resposta `304` stale.

### 5. `ServicoClimaAltimetria` reativo + 4 Ganchos + `MyApp` sem timer vazado
```mermaid
flowchart TD
    subgraph Ganchos["4 Ganchos de Ciclo de Vida (Independentes da Flag Beta)"]
        G1["Boot (setupAppServices) + Foreground (resumed com TTL 10 min) + Timer 10 min"]
        G2["Manual (handleManualSync, handleSyncServing, sincronizarClimaForcado)"]
        G3["SyncService.downloadCrag oficial (best-effort nos 2 caminhos de sucesso)"]
        G4["DatasetRepository.deleteCrag oficial (remove dinamico/picos/picoId)"]
    end

    subgraph Motores["Orquestradores por Composicao"]
        S1["SyncService (serving.arestaclimb.com)"]
        S2["SyncDinamicoService (dinamico.arestaclimb.com)"]
        C1["ServicoClimaAltimetria (escuta S2 + SRTM/Hist14d Supabase)"]
    end

    subgraph Base["Bibliotecas Compartilhadas (services/http/)"]
        B1["BuscadorIndiceEtag (stateless)"]
        B2["ArmazemArtefatoSha256 (async + validarBytes)"]
        B3["SyncStorage (escrita atomica) + executarLoteComConcorrenciaLimitada"]
    end

    G1 --> S1
    G1 --> S2
    G2 --> S1
    G2 --> S2
    G3 --> S1
    G3 -->|"best-effort"| S2
    G4 --> S1
    G4 --> S2

    S2 -->|"notifica IndiceDinamico"| C1
    S1 --> B1
    S1 --> B2
    S1 --> B3
    S2 --> B1
    S2 --> B2
    S2 --> B3
```

- **Proteção de altimetria no boot:** quando `ServicoClimaAltimetria` está acoplado a um `SyncDinamicoService`, ao receber notificação de novo `IndiceDinamico`, executa `await inicializar()` (carregando semente embarcada + `clima_altimetria_atual.json`) **antes** de mesclar e gravar em `ArmazenamentoClimaLocal`.
- **Zero duplo GET / zero duplo timer:** quando acoplado ao `SyncDinamicoService`, `ServicoClimaAltimetria.sincronizarSeNecessario(forcar: ...)` delega o fetch R2 a `SyncDinamicoService.sincronizar(forcar: forcar)` e consulta no Supabase apenas `snapshots_altimetria_picos` (quando faltam cotas ou `forcar: true`) e `historico_chuva_picos` (TTL 6h). Modo standalone (`syncDinamico == null`) permanece intacto para testes unitários isolados. `ExplorarViewModel` preserva o limite de `<= 650` linhas e mantém `fakeClimaBeta.totalChamadas == 0` quando `_preferenciaBeta.ativo == false`.
- **Ciclo de vida em `MyApp` e `setupAppServices`:**
  - `SyncDinamicoService? syncDinamicoService` é parâmetro opcional em `setupAppServices`, `MyApp`, `SyncService`, `DatasetRepository`, `handleManualSync` e `handleSyncServing` (instanciado e injetado em `main.dart` e `main_smoke_ci.dart`, evitando rede real nos 19 `testWidgets` de `main_test.dart` e em `inicializacao_app_test.dart`).
  - `_MyAppState.didChangeAppLifecycleState` cancela o timer periódico em `paused`, `inactive`, `hidden` e `detached`; em `resumed`, verifica `!_needsMigration` e `!await widget.syncService.isNetworkDisabled()`, retoma o timer e chama `syncDinamicoService.sincronizar()` respeitando o TTL de 10 min (cooldown anti-spam em transições curtas).

## Risks / Trade-offs

- **Download de `previsao.binarypb` (~8–12 KB) para picos baixados oficiais antes da UI de previsão:** tráfego baixo (~10 KB por pico baixado, só quando o SHA-256 muda) que valida toda a fundação offline/online ponta a ponta para previsão e futura comunidade.
- **Compatibilidade com testes existentes de `SyncService` / `MyApp` / `ExplorarViewModel`:** injeção opcional de `SyncDinamicoService` + modo standalone preservado em `ServicoClimaAltimetria` + flag `rejeitar304SemEtag: false` em `SyncNetwork` garantem zero regressões nos 2.596+ testes existentes.
