# Tasks

## 1. Contrato Protobuf e Utilitário de Páginas Estruturadas

- [x] 1.1 Confirmar o submódulo `frontend/lib/aresta_api` em `dd87e5b`, atualizar `frontend/test/protobuf/protobuf_test.dart` e `frontend/test/services/dataset/normalizador_croqui_test.dart` para `PaginasCroqui`/`PaginaTexto` e verificar que `flutter test test/protobuf/protobuf_test.dart test/services/dataset/normalizador_croqui_test.dart` passa.
- [x] 1.2 Implementar em TDD o módulo `frontend/lib/utils/paginas_croqui.dart` com espelhamento 1:1 em `frontend/test/utils/paginas_croqui_test.dart` (resolução de Google Maps, leitura de `capa`, `regras`, `explorar`, `comunidade` e predicados de visibilidade), removendo `frontend/lib/utils/categorizacao_pico.dart` e `frontend/test/utils/categorizacao_pico_test.dart`, verificando que `flutter test test/utils/paginas_croqui_test.dart` passa.

## 2. Resolução de UIDs, Metadados e Limpeza de Helpers Legados

- [x] 2.1 Migrar em TDD `DatasetResolver` (`frontend/lib/utils/consulta_dataset.dart`) e `LocalizadorDestinoUid` (`frontend/lib/navigation/localizador_destino_uid.dart`) de `Botao`/`TipoEntidadeResolved.botao` para `PaginaTexto`/`TipoEntidadeResolved.pagina`, atualizando os testes espelhados (`consulta_dataset_test.dart`, `localizador_destino_uid_test.dart`, `construtor_reativo_pagina_test.dart`, `mapa_interativo_test.dart`, `alertas_mapa_interativo_view_model_test.dart`) e verificando que todos passam.
- [x] 2.2 Migrar `ExtratorMetadadosCroqui.extrairCapaPathFromMarkdown` (`frontend/lib/services/dataset/metadados/extrator_metadados_croqui.dart`) para ler exclusivamente `croqui.paginas.capa`, atualizar `extrator_metadados_croqui_test.dart`, remover helpers mortos baseados em `Botao` de `pico_functions.dart` e atualizar `pico_functions_widget_test.dart`, verificando que os respectivos testes passam.

## 3. Árvore de Navegação e Remoção do Carrossel Multi-Página de Textos

- [x] 3.1 Adicionar `RegrasPicoNode` em `frontend/lib/navigation/arvore/nos_pico.dart`, remover `TextCarouselData`, `TextCarouselNode` (`nos_modais.dart`) e `TextCarouselModalContent` (`frontend/lib/widgets/conteudo_modal_carrossel.dart`), atualizar `construtor_view_arvore.dart` e `wrapper_navegacao_arvore.dart`, atualizar os testes de navegação (`no_navegacao_test.dart`, `construtor_view_arvore_test.dart`, `wrapper_navegacao_arvore_test.dart`) e verificar que `flutter test test/navigation/` passa.

## 4. Hub do Pico, Subpáginas e `PicoMenuCard`

- [x] 4.1 Atualizar `PicoMenuCard` (`frontend/lib/widgets/pico_menu_card.dart`) para omitir o subtítulo quando vazio com teste espelhado `frontend/test/widgets/pico_menu_card_test.dart`, e verificar que `flutter test test/widgets/pico_menu_card_test.dart` passa.
- [x] 4.2 Implementar em TDD `RegrasPicoPage` (`frontend/lib/pages/pico_subpages/regras_pico_page.dart` + `regras_pico_page_test.dart`) e atualizar `ExplorarLocalPage` (`explorar_local_page.dart` + `explorar_local_page_test.dart` + `cache_imagens_online_test.dart`), `ComunidadePicoPage` (`comunidade_pico_page.dart` + `comunidade_pico_page_test.dart`), `ApoiePicoPage` (`apoie_pico_page.dart` + `apoie_pico_page_test.dart`) e `frontend/lib/pages/pico_subpages/README.md`, verificando que `flutter test test/pages/pico_subpages/ test/integration/cache_imagens_online_test.dart` passa.
- [x] 4.3 Atualizar `PicoViewModel` (`pico_view_model.dart` + `pico_view_model_test.dart`) e `PicoDetailsPage` (`pico.dart` + `pico_test.dart`) para renderizar a ordem canônica (`Regras` → `Setores & Escaladas` → `Explorar Local` → `Comunidade`), ocultar seções vazias, abrir `TextNode` direto quando `Regras` ou `Comunidade` tiver 1 item único e remover `RegrasBottomSheet` (`regras_bottom_sheet.dart`), verificando que `flutter test test/view/view_models/pico_view_model_test.dart test/pages/pico_test.dart` passa.

## 5. Blindagem Arquitetural e Verificação Completa

- [x] 5.1 Criar teste arquitetural `frontend/test/architecture/contratos_protobuf_deprecados_test.dart` proibindo o uso de `.botoes`, `Botao` e `DestinoBotao` em `frontend/lib/` fora de `lib/aresta_api/`, verificando que `flutter test test/architecture/` passa.
- [x] 5.2 Executar `flutter pub get`, `flutter analyze --fatal-infos --fatal-warnings` e a suíte integral `flutter test` em `frontend/`, confirmando zero avisos, zero erros e 100% dos testes passando (incluindo conformidade SPDX).

## Workflow follow-up

- Sincronizar os delta specs em `openspec/specs/` e arquivar a change `paginas-estruturadas-croqui` em `openspec/changes/archive/`.
- Criar commit assinado com DCO (`git commit -s`), fazer push da branch, abrir PR no `aresta-climb/aresta_app`, aguardar CI verde e realizar merge na `main`.
