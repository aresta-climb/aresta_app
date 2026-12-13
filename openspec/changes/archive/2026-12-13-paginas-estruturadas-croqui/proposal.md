# Proposal

## Why

O aplicativo `aresta_app` ainda interpreta `Croqui.botoes` por meio de uma heurística textual baseada em palavras-chave (`categorizeBotao` e `PicoCategorizedData`) para decidir onde cada documento Markdown aparece no Hub do Pico, além de agrupar páginas em carrosséis laterais (`TextCarouselNode`) fora do controle editorial do autor do croqui. Com a Fase 1 concluída e publicada em `aresta_api` (`dd87e5b`) e `aresta_db` (`035237c7`), todos os 44 croquis já fornecem `Croqui.paginas` (`PaginasCroqui` com `capa`, `regras`, `explorar` e `comunidade`), permitindo que o aplicativo renderize fielmente a estrutura e a ordem declaradas no Protobuf sem heurísticas nem fallbacks legados.

> **Governança PEA:** Dispensa explícita de PEA autorizada pelo mantenedor do projeto, pois o processo formal de PEAs ainda não entrou em atividade e esta entrega constitui a Fase 2 da evolução já alinhada e concluída em `aresta_api` (#10) e `aresta_db` (#123).

## What Changes

- **Sincronização do submódulo `frontend/lib/aresta_api`**: atualizar o ponteiro do submódulo para `dd87e5b`, incorporando os bindings Dart gerados de `PaginasCroqui`, `PaginaTexto` e `Croqui.paginas` (tag 33).
- **Renderização declarativa das seções do Hub do Pico (`PicoDetailsPage`)**:
  - Reordenar os cards do Hub do Pico para: **1. Regras e recomendações**, **2. Setores & Escaladas**, **3. Explorar Local**, **4. Comunidade**.
  - Ocultar qualquer seção textual vazia (`Regras`, `Explorar Local` ou `Comunidade`) no Hub do Pico, removendo a exibição permanente de `Regras` com mensagem padrão e o `RegrasBottomSheet`.
  - Abrir diretamente o modal `TextNode` único quando `paginas.regras` tiver exatamente 1 página, ou navegar para a nova subpágina `RegrasPicoPage` (`RegrasPicoNode`) quando tiver 2 ou mais páginas.
  - Abrir sempre a subpágina `ExplorarLocalPage` quando `Explorar Local` estiver visível, renderizando opcionalmente a capa inline (`paginas.capa`), o card **Abrir no Google Maps** em primeiro lugar (quando houver URL ou coordenadas válidas), seguido pelos cards de `paginas.explorar` na ordem exata do Protobuf (e mantendo o campo estruturado `pico.descricao` caso preenchido).
  - Abrir diretamente o modal `TextNode` único quando `paginas.comunidade` tiver exatamente 1 página e o pico não tiver associação local estruturada; caso contrário, abrir `ComunidadePicoPage` listando as páginas de `paginas.comunidade` na ordem exata do Protobuf e o card estruturado de associação local (quando configurado).
  - Remover os cards avulsos de créditos do Hub do Pico (créditos agora integram `paginas.comunidade`).
  - Ajustar `PicoMenuCard` para omitir a linha de subtítulo quando `subtitulo` estiver vazio.
- **BREAKING — Remoção da heurística legada e do carrossel multi-página de textos**:
  - Remover integralmente `categorizeBotao`, `TextCategory`, `PicoCategorizedData` (`lib/utils/categorizacao_pico.dart`), `RegrasBottomSheet` (`lib/widgets/bottom_sheets/regras_bottom_sheet.dart`), `TextCarouselNode`, `TextCarouselData`, `TextCarouselModalContent` (`lib/widgets/conteudo_modal_carrossel.dart`) e helpers mortos baseados em `Botao` (`buildPicoBody`, `getSecaoBotoes`, `getCapaBotoes`, `getOtherBotoes`, `buildBotaoTile` em `pico_functions.dart`).
  - Introduzir o módulo modular `lib/utils/paginas_croqui.dart` com funções puras de leitura de `Croqui.paginas` e `resolverUrlGoogleMapsPico`.
  - Migrar `ExtratorMetadadosCroqui.extrairCapaPathFromMarkdown` para ler exclusivamente `croqui.paginas.capa`.
  - Migrar `DatasetResolver` (`lib/utils/consulta_dataset.dart`) e `LocalizadorDestinoUid` (`lib/navigation/localizador_destino_uid.dart`) para indexar `PaginaTexto` (`TipoEntidadeResolved.pagina` / `ResolvedDataset.pagina`) no lugar do campo deprecado `Botao`.
  - Adicionar teste de contrato arquitetural garantindo que nenhum arquivo de produção em `frontend/lib/` (fora de `lib/aresta_api/`) volte a referenciar `.botoes`, `Botao` ou `DestinoBotao`.

## Capabilities

### New Capabilities

### Modified Capabilities
- `subpaginas-hub-pico`: substitui a categorização heurística de `Croqui.botoes` pela renderização declarativa de `Croqui.paginas` na ordem do Protobuf, reordena `Regras` antes de `Setores & Escaladas`, oculta seções vazias (incluindo `Regras`), introduz abertura direta para seções de item único (`Regras` e `Comunidade`), posiciona o card do Google Maps em primeiro lugar em `Explorar Local` após a capa opcional e remove o carrossel lateral multi-página de textos (`TextCarouselNode`).
- `croqui-uid-resolution`: substitui a indexação O(1) do campo deprecado `Botao` pela indexação de `PaginaTexto` em `Croqui.paginas` (`regras`, `explorar` e `comunidade`) sob `TipoEntidadeResolved.pagina`.

## Impact

- **Submódulo:** `frontend/lib/aresta_api` (`d6c1563` -> `dd87e5b`).
- **Produção (`frontend/lib/`):** `utils/paginas_croqui.dart` (novo, substitui `utils/categorizacao_pico.dart`), `utils/consulta_dataset.dart`, `navigation/arvore/nos_pico.dart`, `navigation/arvore/nos_modais.dart`, `navigation/construtor_view_arvore.dart`, `navigation/wrapper_navegacao_arvore.dart`, `navigation/localizador_destino_uid.dart`, `pages/pico.dart`, `pages/pico_subpages/regras_pico_page.dart` (novo), `pages/pico_subpages/explorar_local_page.dart`, `pages/pico_subpages/comunidade_pico_page.dart`, `pages/pico_subpages/apoie_pico_page.dart`, `pages/pico_subpages/README.md`, `view/view_models/pico_view_model.dart`, `view/function_library/pico_functions.dart`, `services/dataset/metadados/extrator_metadados_croqui.dart`, `widgets/pico_menu_card.dart`, além da remoção de `widgets/bottom_sheets/regras_bottom_sheet.dart` e `widgets/conteudo_modal_carrossel.dart`.
- **Testes (`frontend/test/`):** atualização e criação de testes comportamentais com espelhamento 1:1 (incluindo `paginas_croqui_test.dart`, `regras_pico_page_test.dart`, `comunidade_pico_page_test.dart`, `pico_menu_card_test.dart`, e guarda arquitetural contra campos Protobuf deprecados).
