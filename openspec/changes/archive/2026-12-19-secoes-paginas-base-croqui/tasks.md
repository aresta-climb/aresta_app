# Tasks: Seções Simétricas com Conteúdo Base em `Croqui.paginas`

## 1. Submódulo `aresta_api` e Utilitários de Domínio
- [x] 1.1 Sincronizar submódulo `frontend/lib/aresta_api` para o commit `017cbdd` com `SecaoPaginas` e `PaginasCroqui.{regras,explorar,comunidade}`.
- [x] 1.2 Atualizar `frontend/test/utils/paginas_croqui_test.dart` (TDD Red) e implementar `frontend/lib/utils/paginas_croqui.dart` (Green) para leitura de `conteudo` base e `subpaginas` nas três seções, removendo `temCapaCroqui`.
- [x] 1.3 Atualizar `frontend/lib/services/dataset/metadados/extrator_metadados_croqui.dart` e seus testes para ler a imagem de capa a partir de `paginas.explorar.conteudo`.

## 2. ViewModels e Subpáginas (MVVM / Dumb UI)
- [x] 2.1 Atualizar `frontend/test/view/view_models/pico_view_model_test.dart` e `frontend/lib/view/view_models/pico_view_model.dart` para abrir diretamente o texto base solitário em `Regras` e `Comunidade`, mantendo abertura direta para 1 subpágina sem conteúdo base e submenu para demais combinações.
- [x] 2.2 Atualizar `frontend/test/view/view_models/subpaginas_pico_view_model_test.dart` e `frontend/lib/view/view_models/subpaginas_pico_view_model.dart` expondo `exibirConteudoBase*`, `conteudoBase*` e `paginas*` para as três seções.
- [x] 2.3 Atualizar `RegrasPicoPage`, `ExplorarLocalPage`, `ComunidadePicoPage`, `construtor_view_arvore.dart`, `frontend/lib/pages/pico_subpages/README.md` e seus testes de widget para renderizar `conteudo` base inline via `OfflineMarkdown` no topo das três subpáginas.

## 3. Testes de Integração, Contrato, Análise Estática e Arquivamento
- [x] 3.1 Atualizar os demais testes que constroem `Croqui.paginas` (`localizador_destino_uid_test.dart`, `construtor_reativo_pagina_test.dart`, `cache_imagens_online_test.dart`, `mapa_interativo_test.dart`, `protobuf_test.dart`, `normalizador_croqui_test.dart`, etc.).
- [x] 3.2 Executar `flutter analyze --fatal-infos --fatal-warnings` e `flutter test --coverage` verificando 0 erros e 100% de cobertura comportamental nos módulos tocados.
- [x] 3.3 Sincronizar delta specs em `openspec/specs/`, validar rigorosamente com `openspec validate --strict` e arquivar a mudança.
