# Proposta: Fidelidade de Dados Reais no Globo 3D e Execução Fora do UI Isolate — Onda 3 (PEA-0018)

## Why

Com a `PEA-0018` aprovada e integrada na `main` (`frontend/lib/aresta_api/peas/PEA-0018-blindagem-seguranca-estabilidade-arquitetura-app.md`) e as **Ondas 1 e 2** concluídas (`aresta_app#80` e `aresta_app#95`), precisamos executar a **Onda 3** para eliminar qualquer dado sintético residual em produção (Princípio XI — altitudes padrão `"920 m"`/`"640 m"`, colinas gaussianas procedurais, anéis de nível inventados, caixas geográficas aproximadas de `UF` e URL provisória `idXXXXXXXXX` da App Store no iOS) e retirar do UI Isolate as leituras síncronas de arquivos, desserializações Protobuf/JSON, hashes SHA-256, extração de isolinhas, raycasts poligonais por quadro, reconstruções de índice `Fuzzy`, listas não virtualizadas e consultas SQLite `N+1` que ameaçam o orçamento de meio frame (`< 4 ms` a 120 fps / `< 8 ms` a 60 fps, Princípio IX).

## What Changes

- **Eliminação Integral de Dados Sintéticos e Placeholders em Produção (Princípio XI)**:
  - **Altitudes Reais Anuláveis (`int?`)**: `MarcadorPicoGlobo.altitudePicoMetros` e `altitudeBaseMetros` passam a `int?` (`null` quando `CotaAltimetricaPico` ainda não foi medida pelo SRTM), removendo o fallback fixo `920` / `640` em `construirMarcadorGloboPico` (`funcoes_explorar.dart`) e omitindo o selo `"X m acima do mar"` em `PilulaExpandidaPicoGlobo` (`componentes_marcador_globo.dart`) quando ausente.
  - **Terreno Plano sem Colinas Procedurais nem Curvas Sintéticas**: quando `!pico.temGradeDemReal`, `GeradorRelevoLod` (`malha_relevo_lod.dart`) e `ExtratorCurvasNivelMundo` (`extrator_curvas_nivel_mundo.dart`) deixam de fabricar domos gaussianos, cristas artificiais, trincheiras `-25 m` e escarpas de cobre procedurais, renderizando terreno terrestre plano opaco sem anéis concêntricos nem rótulos `"400 m"` / `"600 m"` inventados.
  - **Sigla `UF` Oficial do Catálogo/Índice**: `extrairSiglaUfPico` (`funcoes_explorar.dart`) consome prioritariamente `ResumoCroqui.estado` (com fallback determinístico apenas para o prefixo canônico de slug `br_<uf>_`), removendo integralmente os retângulos aproximados de latitude/longitude que rotulavam SC/PR como `RS` e Norte/Nordeste como `BA`.
  - **Ocultação de Botão de Atualização iOS sem URL Oficial**: `AppVersionChecker.getStoreUrl` (`verificador_versao_app.dart`) retorna string vazia quando `isIOS && remoteConfig.storeUrlIos.trim().isEmpty` (removendo `'https://apps.apple.com/app/idXXXXXXXXX'`), ocultando o botão de ação da loja no banner de obsolescência e na `AppVersionHardBlockScreen` enquanto a URL oficial da App Store não estiver publicada.
- **Orçamento de Meio Frame e Execução Pesada em Background (`Isolate.run` / I/O Assíncrono — Princípio IX)**:
  - **I/O Assíncrono, SHA-256 e Desserialização Fora do UI Isolate**:
    - `FeedbackMetadataCollector.collect` (`feedback_metadata_collector.dart`): move leituras de `indice.binarypb`, `compilado.binarypb` e miniaturas, cálculo `sha256.convert` e `Indice.fromBuffer` para `Isolate.run`.
    - `ImagemArquivoAresta` (`imagem_arquivo_aresta.dart`) e `ProvedorImagemAresta` (`provedor_imagem_aresta.dart`): substituem `readAsBytesSync`, `existsSync`, `listSync(recursive: true)`, `deleteSync` e `sha256.convert` síncrono por I/O assíncrono não bloqueante e verificação SHA-256 em `Isolate.run`.
    - `ArmazenamentoClimaLocal` (`armazenamento_clima_local.dart`) e `GerenciadorArquivosLocais` (`gerenciador_arquivos_locais.dart`): migram leituras/decodificações JSON de snapshots climáticos e `NormalizadorCroqui.deBuffer` para I/O assíncrono + `Isolate.run`.
  - **Extração Assíncrona de Isolinhas e Bitmask `O(1)` Terra/Oceano no Globo Explorar**:
    - `CenaGloboExplorarViewModel.obterCurvasNivelVisiveis` (`cena_globo_explorar_view_model.dart`): mantém o retorno síncrono puro em `build()` devolvendo o último conjunto memoizado (ou conjunto vazio, sem cair no fallback síncrono de `paint()`) e agenda `ExtratorCurvasNivelMundo.extrairTileCanonicoMundo` em `Isolate.run` com swap atômico e `notifyListeners()` ao concluir.
    - `MalhaGeograficaGlobo.contemPontoTerrestre` (`malha_relevo_lod.dart` / `pintor_terreno_vetores_globo.dart`): pré-computa uma grade bitmask 2D compacta terra/costa/oceano uma única vez por malha, substituindo os `~1.564+` raycasts poligonais por quadro por consulta `O(1)` em células interiores de terra ou oceano.
  - **Memoização de `Fuzzy`, Virtualização `SliverList.builder` e Consulta SQLite em Lote (`WHERE uid IN`)**:
    - `GlobalSearch` (`busca_global.dart`), `FiltradorCatalogoExplorar` e `ExplorarViewModel` (`explorar_view_model.dart`): pré-normalizam chaves textuais, memoizam instâncias `Fuzzy` e resultados filtrados por estado de filtro/dataset e virtualizam a `ListView.separated` de resultados da `GlobalSearch` (removendo `shrinkWrap: true` dentro de `Expanded`).
    - `SetoresPage` (`lib/pages/pico_subpages/setores_page.dart`): substitui `SliverToBoxAdapter(child: Column(children: ...toList()))` por `SliverList.builder` nas abas de Setores e de Modalidades.
    - `RepositorioCatalogo.obterItensPorUids` (`repositorio_catalogo.dart`) e `CatalogoViasCaderneta.atualizar` (`catalogo_vias_caderneta.dart`): substituem o laço `N+1` de `obterItemPorUid` por consulta parametrizada em lote `WHERE e.uid IN (?, ...)` fatiada em blocos seguros (`<= 500` parâmetros).

## Capabilities

### New Capabilities
- `fidelidade-dados-reais-e-orcamento-meio-frame`: Garantia transversal de ausência de altitudes, relevos, siglas `UF` ou URLs de loja inventados em produção (Princípio XI) e execução fora do UI Isolate para hashing, desserialização binária/JSON, I/O de imagens/snapshots e classificação espacial `O(1)` terra/oceano (Princípio IX).

### Modified Capabilities
- `renderizacao-globo-explorar`: Extração assíncrona de curvas de nível em `Isolate.run` com swap atômico fora de `build()`/`paint()` e renderização de superfície terrestre plana sem colinas procedurais nem cotas sintéticas quando `!temGradeDemReal`.
- `busca-global-catalogo`: Memoização do motor `Fuzzy` com chaves pré-normalizadas por conjunto/filtro ativo e virtualização real da lista de resultados na Busca Global.
- `exploracao-setores-escaladas`: Virtualização sob demanda com `SliverList.builder` das listas de setores/grupos e de escaladas por modalidade em `SetoresPage`.
- `catalogo-sqlite-sync`: Consulta relacional em lote `obterItensPorUids` (`WHERE e.uid IN (...)`) no `RepositorioCatalogo` consumida pela `CatalogoViasCaderneta` sem round-trips `N+1`.
- `in-app-feedback-categorizacao`: Auditoria de integridade (`sha256` e `Indice.fromBuffer`) dos artefatos locais no envio de feedback executada fora do UI Isolate via `Isolate.run`.

## Impact

- Nenhum contrato externo em `aresta_api` ou serviço de `aresta_backend` é alterado nesta onda (100% contido em `aresta_app/frontend/`).
- Módulos impactados em `frontend/lib/`: `view/function_library/funcoes_explorar.dart`, `widgets/explorar/` (`componentes_marcador_globo.dart`, `malha_relevo_lod.dart`, `pintor_curvas_nivel_globo.dart`, `pintor_terreno_vetores_globo.dart`, `superficie_globo_explorar.dart`), `utils/extrator_curvas_nivel_mundo.dart`, `widgets/verificador_versao_app.dart`, `services/feedback/feedback_metadata_collector.dart`, `widgets/imagem_arquivo_aresta.dart`, `widgets/provedor_imagem_aresta.dart`, `services/clima/armazenamento_clima_local.dart`, `services/dataset/armazenamento/gerenciador_arquivos_locais.dart`, `view/view_models/` (`cena_globo_explorar_view_model.dart`, `explorar_view_model.dart`, `filtrador_catalogo_explorar.dart`), `widgets/busca_global.dart`, `pages/pico_subpages/setores_page.dart`, `services/catalogo/repositorio_catalogo.dart` e `services/caderneta/catalogo_vias_caderneta.dart`, além dos respectivos testes espelhados `*_test.dart` e `README.md` pertinentes.
