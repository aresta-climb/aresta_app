# Proposal: Seções Simétricas com Conteúdo Base em `Croqui.paginas`

## Why

O contrato canônico em `aresta_api` (`croqui.proto`) evoluiu `PaginasCroqui` para três seções simétricas `SecaoPaginas` (`regras = 5`, `explorar = 6`, `comunidade = 7`), cada uma contendo um texto Markdown base (`conteudo`) e uma lista ordenada de subpáginas (`repeated PaginaTexto subpaginas`), removendo o campo assimétrico `capa`. O aplicativo `aresta_app` precisa adotar esse contrato (corte limpo, sem fallback legado) para renderizar o conteúdo base de cada seção no topo dos submenus — e abrir diretamente o texto base em `Regras` e `Comunidade` quando não houver subpáginas (nem associação local em `Comunidade`).

## What Changes

- Sincronizar o submódulo `frontend/lib/aresta_api` para o commit `017cbdd` com `SecaoPaginas` e `PaginasCroqui.{regras,explorar,comunidade}`.
- Atualizar `lib/utils/paginas_croqui.dart` para ler `conteudo` base e `subpaginas` em todas as seções (`regras`, `explorar`, `comunidade`), removendo o auxiliar legado `temCapaCroqui`.
- Atualizar `lib/view/view_models/pico_view_model.dart` para abrir diretamente o modal textual em `Regras` e `Comunidade` quando houver apenas `conteudo` base (sem subpáginas e, em `Comunidade`, sem associação local) ou apenas 1 subpágina sem `conteudo` base; caso contrário, abrir o submenu correspondente.
- Atualizar `lib/view/view_models/subpaginas_pico_view_model.dart`, `RegrasPicoPage`, `ExplorarLocalPage`, `ComunidadePicoPage`, `construtor_view_arvore.dart`, `ExtratorMetadadosCroqui` e `README.md` para exibir o `conteudo` base inline via `OfflineMarkdown` no topo das três subpáginas (antes do Google Maps em `Explorar` e antes dos cards de `subpaginas` em todas as seções).
- Atualizar todos os testes unitários, de widget e de integração com cobertura comportamental de 100% nos módulos tocados.

## Capabilities

### Modified Capabilities
- `subpaginas-hub-pico`: Suporte simétrico a `SecaoPaginas` (`conteudo` base inline + `subpaginas`) em Regras, Explorar Local e Comunidade, com abertura direta para conteúdo base solitário em Regras e Comunidade.
- `croqui-uid-resolution`: Indexação O(1) de `PaginaTexto` em `paginas.<secao>.subpaginas` no `DatasetResolver`.

## Impact

- Submódulo `frontend/lib/aresta_api` atualizado para `017cbdd`.
- Arquivos afetados em `frontend/lib/`: `utils/paginas_croqui.dart`, `view/view_models/pico_view_model.dart`, `view/view_models/subpaginas_pico_view_model.dart`, `pages/pico_subpages/{regras_pico_page,explorar_local_page,comunidade_pico_page}.dart`, `navigation/construtor_view_arvore.dart`, `services/dataset/metadados/extrator_metadados_croqui.dart` e `README.md`s.
- Sem mudança em rotas de navegação (`AppNav` continua usando `TextNode`, `RegrasPicoNode`, `ExplorarLocalNode` e `ComunidadePicoNode`).
