# Desenho Técnico: Fidelidade de Dados Reais no Globo 3D e Orçamento de Meio Frame — Onda 3 (PEA-0018)

## Context

Com as Ondas 1 e 2 da `PEA-0018` implementadas (`aresta_app#80` e `aresta_app#95`), restam na camada de visualização geográfica, mídia e busca do `aresta_app` dois grupos de dívidas técnicas mapeados na seção 4 do Anexo Técnico da `PEA-0018`:
1. **Violações residuais do Princípio XI (Zero Mock Data em Produção)**: altitudes fallback `920 m` / `640 m` em `construirMarcadorGloboPico`, domos gaussianos e anéis/cotas sintéticas em `GeradorRelevoLod` / `ExtratorCurvasNivelMundo` quando `!pico.temGradeDemReal`, inferência de `UF` por retângulos geográficos grosseiros em `extrairSiglaUfPico` e URL placeholder `'https://apps.apple.com/app/idXXXXXXXXX'` em `AppVersionChecker.getStoreUrl`.
2. **Gargalos síncronos no UI Isolate (Princípio IX — `< 4–8 ms`)**: `readAsBytesSync` / `listSync` / `readAsStringSync` + `sha256.convert` + `fromBuffer`/`jsonDecode` em `FeedbackMetadataCollector`, `ImagemArquivoAresta`, `ProvedorImagemAresta`, `ArmazenamentoClimaLocal` e `GerenciadorArquivosLocais`; extração `Marching Squares` síncrona em `CenaGloboExplorarViewModel.obterCurvasNivelVisiveis`; `~1.564+` raycasts poligonais por quadro em `MalhaGeograficaGlobo.contemPontoTerrestre`; reconstrução repetida de `Fuzzy` em `GlobalSearch` e `ExplorarViewModel`/`FiltradorCatalogoExplorar`; listas não virtualizadas (`Column` em `SliverToBoxAdapter`) em `SetoresPage`; e consultas SQLite `N+1` em `CatalogoViasCaderneta.atualizar`.

## Goals / Non-Goals

**Goals:**
- Eliminar 100% dos números, relevos, siglas `UF` por bounding-box e links de loja placeholder em `frontend/lib/`.
- Garantir que hashing SHA-256, desserialização Protobuf/JSON de arquivos locais, I/O de disco e extração `Marching Squares` de curvas de nível rodem fora do UI Isolate.
- Reduzir para `O(1)` a consulta terrestre/oceânica em células interiores do globo, memoizar `Fuzzy`, virtualizar `SetoresPage` e `GlobalSearch` e consolidar a busca de vias da caderneta em query SQLite batch `WHERE e.uid IN (...)`.
- Manter 100% de cobertura comportamental LCOV nos arquivos criados e linhas alteradas, zero issues no `flutter analyze --fatal-infos --fatal-warnings` e módulos tocados `<= 650` linhas onde aplicável.

**Non-Goals:**
- Alterar contratos `.proto`, `.sql` ou OpenAPI em `aresta_api` ou serviços de `aresta_backend`.
- Remover arquivos legados inteiros ou fatiar os 13 monólitos históricos `> 650` linhas (escopo exclusivo da **Onda 4**).

## Decisions

### 1. Altitudes `int?`, Terreno Plano Opaco sem DEM e `UF` Oficial (`funcoes_explorar.dart`, `componentes_marcador_globo.dart`, `malha_relevo_lod.dart`, `pintor_terreno_vetores_globo.dart`, `extrator_curvas_nivel_mundo.dart`, `verificador_versao_app.dart`)
- **`MarcadorPicoGlobo` e `PicoRelevoReferencia`**:
  - `MarcadorPicoGlobo.altitudePicoMetros` e `altitudeBaseMetros` tornam-se `int?` (`cota?.altitudePicoMetros` e `cota?.altitudeBaseMetros`).
  - `PilulaExpandidaPicoGlobo` só exibe `acimaDoMar` quando `lodAtual >= 1.75 && pico.altitudePicoMetros != null && pico.altitudePicoMetros! > 0`.
  - Chamadores de `definirElevacaoReferenciaCamera` (`CenaGloboExplorarViewModel` e `SuperficieGloboExplorar`) só repassam a elevação quando `altitudeBaseMetros != null`.
  - Em `MarcadorPicoGlobo.paraReferenciaRelevo()`, `altitudeBaseMetros ?? 0` e `altitudePicoMetros ?? 0` alimentam `PicoRelevoReferencia` apenas como metadado descritivo, pois `GeradorRelevoLod` deixa de usar `altitudePicoMetros`/`altitudeBaseMetros` para fabricar relevo quando `!temGradeDemReal`.
- **Superfície plana sem colinas procedurais e sem vazamento de azul oceânico**:
  - `GeradorRelevoLod.amostrarElevacaoObjetoComPeso`: quando `!pico.temGradeDemReal`, retorna imediatamente `(elevacaoMetros: 0.0, peso: 0.0)` (removendo os domos gaussianos, cristas e `_sementeDeterministica`).
  - `GeradorRelevoLod.amostrarTerrenoRegionalContinuo`: remove `ganhoCumeSintetico`, `somaPlanalto` e pisos sintéticos `180 m`, retornando apenas a elevação real interpolada (da grade regional SRTM ou das grades DEM locais `temGradeDemReal`) ou `0.0` quando não houver medição SRTM na coordenada.
  - Em `PintorTerrenoVetoresGlobo.desenharTerrenoDetalhadoContinuo`: quando `ehTerra == true`, o continente confirmado mantém opacidade terrestre plena (`alfaCosta = 1.0`, cor basal de rocha/solo) mesmo com `el == 0.0`, impedindo que a ausência honesta de DEM exponha o fundo azul do oceano sob o continente.
  - Em `ExtratorCurvasNivelMundo.extrairTileCanonicoMundo`: ignora picos com `!p.temGradeDemReal` ao classificar `ehEscarpa`; como regiões sem DEM permanecem em `0.0 m` (`zMax < 25.0`), zero curvas ou rótulos `"400 m"`/`"600 m"` são emitidos.
- **`extrairSiglaUfPico` e `AppVersionChecker.getStoreUrl`**:
  - `extrairSiglaUfPico` recebe `String estado = ''`: retorna `estado.trim().toUpperCase()` quando possuir 2 letras válidas, faz fallback apenas para o prefixo determinístico de slug `(?:^|/|_)br_([a-zA-Z]{2})(?:_|/)` em `id`/`caminhoRelativo` e retorna `''` caso contrário (eliminando os 7 retângulos de lat/lon). `ExplorarViewModel` repassa `estado: m.estado`.
  - `AppVersionChecker.getStoreUrl` retorna `remoteConfig.storeUrlIos.trim()` no iOS (vazio `''` quando não configurado); o banner suave oculta o `TextButton` e `AppVersionHardBlockScreen` aceita `VoidCallback? onUpdatePressed` ocultando o `FilledButton` quando a URL da loja estiver vazia.

### 2. Isolinhas em `Isolate.run` com Swap Atômico e Bitmask `O(1)` Terra/Oceano (`cena_globo_explorar_view_model.dart`, `malha_relevo_lod.dart`)
- **Bitmask espacial 2D em `MalhaGeograficaGlobo`**:
  - Uma grade compacta `Uint8List` (ex.: `360 x 180` ou `720 x 360`, codificando `0 = oceano puro`, `1 = terra pura`, `2 = célula costeira mista` cujos 4 cantos/amostras cruzam ou tangenciam segmentos de anéis poligonais) é construída no Isolate de decodificação de `geometria_mundo.bin` e cacheada via `Expando` para instâncias `const MalhaGeograficaGlobo` em testes.
  - `contemPontoTerrestre` consulta a célula em `O(1)`: retorna `false` para `0`, `true` para `1`, e só executa `_pontoEmAnelLonLat` quando a célula for `2` (costa), preservando 100% da precisão sub-grau no litoral sem custar `1.564` varreduras poligonais por quadro.
- **Extração assíncrona de curvas de nível**:
  - `CenaGloboExplorarViewModel.obterCurvasNivelVisiveis` verifica se todos os tiles visíveis (`tilesMacro` e `tilesFinos`) já estão em `_cacheTilesCurvas`.
  - Se todos estiverem presentes, monta/retorna o `ConjuntoCurvasNivelMundo` sincronamente em `< 0.5 ms`.
  - Se houver tiles faltantes, agenda um job deduplicado em `Isolate.run` enviando apenas estruturas puras (`GradeElevacaoRegionalOffline?`, `List<PicoRelevoReferencia>` com `gradeDemMetros` e chaves dos tiles faltantes — sem capturar `ChangeNotifier` nem `ui.Image`), retornando imediatamente `_curvasMemoizadas` anterior ou um `ConjuntoCurvasNivelMundo` vazio não nulo (para que `PintorCurvasNivelGlobo` jamais caia no fallback síncrono durante `paint()`). Ao concluir, grava os tiles em `_cacheTilesCurvas`, invalida `_chaveConjuntoCurvasMemoizado` e invoca `notifyListeners()` se `!_descartado`.

### 3. I/O Assíncrono + `Isolate.run` em Feedback, Imagens, Clima e Croquis Locais
- **`FeedbackMetadataCollector`**: extrai uma função estática/top-level executada via `Isolate.run` que recebe os caminhos candidatos e hashs esperados e realiza toda a verificação de arquivos, `readAsBytes`, `sha256.convert` e `Indice.fromBuffer` em background.
- **`ImagemArquivoAresta` e `ProvedorImagemAresta`**:
  - `ImagemArquivoAresta._carregarAssincrono` substitui `arquivo.readAsBytesSync()` por `await arquivo.readAsBytes()`.
  - `ProvedorImagemAresta` converte `existsSync`, `_expurgarVersoesAntigas` (`listSync`/`deleteSync`) e `_buscarArquivoNoDiretorio` (`listSync(recursive: true)`) para operações assíncronas (`exists()`, `list()`, `delete()`) e calcula `sha256.convert(response.bodyBytes)` em `Isolate.run`.
- **`ArmazenamentoClimaLocal` e `GerenciadorArquivosLocais`**:
  - `ArmazenamentoClimaLocal` substitui `existsSync`, `createSync` e `readAsStringSync` por `await exists()`, `await create(recursive: true)` e `await readAsString()`, decodificando snapshots JSON em `Isolate.run`.
  - `GerenciadorArquivosLocais` executa `NormalizadorCroqui.deBuffer(bytes)` dentro de `Isolate.run` e registra a instância retornada como normalizada no Isolate principal (`NormalizadorCroqui.normalizarCroqui` idempotente ou marcação leve) para preservar `NormalizadorCroqui.estaNormalizado(croqui) == true`.

### 4. Memoização de `Fuzzy`, Virtualização `SliverList.builder` e SQLite Batch `WHERE uid IN`
- **`GlobalSearch`, `FiltradorCatalogoExplorar` e `ExplorarViewModel`**:
  - Pré-computam os campos normalizados de busca por item e memoizam a instância `Fuzzy` por identidade/versão da lista base (e filtro ativo na `GlobalSearch`), além de memoizar `picosFiltrados` em `ExplorarViewModel` invalidando apenas quando dataset, filtros ou termo de busca mudarem.
  - Na `GlobalSearch`, remove-se `shrinkWrap: true` da `ListView.separated` já contida em `Expanded`, habilitando virtualização real de viewport sem alterar a semântica síncrona dos testes de digitação.
- **`SetoresPage`**:
  - Substitui `SliverToBoxAdapter(child: Column(...))` por `SliverList.builder` em `_buildSliverSetores` e `_buildSliverModalidade`, pré-indexando as escaladas filtradas por setor/grupo antes da construção do sliver para eliminar custo `O(S * V)` durante a rolagem.
- **`RepositorioCatalogo.obterItensPorUids` e `CatalogoViasCaderneta.atualizar`**:
  - `RepositorioCatalogo.obterItensPorUids(Iterable<String> uids)` deduplica UIDs não vazios, fatia em blocos de `500` parâmetros e retorna `Map<String, ItemCatalogoBusca>` dentro de `_executarSerializado`.
  - `CatalogoViasCaderneta.atualizar` coleta os UIDs ausentes de `proximoCache` e faz uma única chamada `await catalogo.obterItensPorUids(uidsFaltantes)`.
