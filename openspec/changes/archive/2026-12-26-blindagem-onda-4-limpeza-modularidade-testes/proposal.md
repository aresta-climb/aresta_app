# Proposta: Limpeza de Código Morto, Modularidade MVVM (`<= 650` Linhas) e Suíte Determinística Sem Mocks — Onda 4 (PEA-0018)

## Why

Com a `PEA-0018` aprovada e integrada na `main` (`frontend/lib/aresta_api/peas/PEA-0018-blindagem-seguranca-estabilidade-arquitetura-app.md`) e as **Ondas 1, 2 e 3** concluídas (`aresta_app#80`, `aresta_app#95` e `aresta_app#96`), resta concluir a **Onda 4** para eliminar mais de `1.450` linhas de código morto e modos legados inertes (Princípios VI e VIII), impor isolamento MVVM ("Dumb UI") e limite modular de `<= 650` linhas com espelhamento 1:1 de testes em 100% do código não gerado sem isenções `continue` (Princípios II e III), erradicar `mocktail` em favor de bibliotecas `*_fake.dart` testadas (Princípio V) e eliminar a única intermitência por temporizador em `explorar_view_model_test.dart` mantendo 100% de cobertura comportamental LCOV (Princípio IV).

## What Changes

- **Remoção Integral de Código Morto e Caminhos Legados Sem Chamadores (Princípios VI e VIII)**:
  - Exclusão completa dos módulos órfãos `lib/view/function_library/grupo_functions.dart` (e seu teste), `lib/pages/gps.dart`, `lib/view/function_library/gps_functions.dart`, bem como do nó inerte `GPSNode` (`lib/navigation/arvore/nos_pico.dart`), `AppNav.toGPS` (`lib/navigation/funcoes_navegacao.dart`) e sua ramificação em `lib/navigation/construtor_view_arvore.dart`.
  - Remoção de `EstadoFiltrosIndice`, `filtrarEscaladasIndice` e da ramificação legada dual (`estado` / `onFiltrosChanged` / `!_isUnificado`) em `lib/utils/filtro_grau_escalada.dart` e `lib/widgets/painel_filtros_indice.dart`.
  - Remoção de `buildSetorBody` sem chamadores em `lib/view/function_library/setor_functions.dart`, dos 8 builders/helpers mortos em `lib/view/function_library/biblioteca_funcoes_comuns.dart` (`buildOutlineStatCard`, `buildInfoCard`, `buildSearchBar`, `safeString`, `formatDataUpdate`, `formatTimeAgo`, `buildSecondaryBottomNav`, `buildSortMenu`), da estrutura inerte `_pendenciasAtomicas` em `lib/services/http/sync_service.dart` e dos métodos duplicados `@visibleForTesting` em `lib/widgets/carrossel_picos_proximos.dart`.
- **Isolamento MVVM Estrito ("Dumb UI"), Realocação de Serviços e Ciclo de Vida de ViewModels (Princípios II e X)**:
  - Realocação dos serviços de mídia `provedor_imagem_aresta.dart` e `imagem_arquivo_aresta.dart` de `lib/widgets/` para `lib/services/midia/`, separação da resolução acoplada a serviços em `dados_cartao_compartilhamento.dart` (mantendo apenas modelos puros em `lib/data/modelos/`) e remoção do campo estático mutável `_cacheMemoria` de `lib/widgets/explorar/malha_relevo_lod.dart`.
  - Remoção de `package:flutter/material.dart` e `BuildContext` de `meus_croquis_view_model.dart`, `home_view_model.dart` e `configuracoes_view_model.dart`, garantindo que 100% de `lib/view/view_models/` opere sem acoplamento à árvore de widgets.
  - Encapsulamento via ViewModels/abstrações injetáveis dos acessos diretos a `services/` restantes em `lib/pages/`, `lib/widgets/` e `lib/view/function_library/`, e migração para `StatefulWidget` com `initState`/`didUpdateWidget`/`dispose` das páginas que instanciavam ViewModels dentro de `build()` (`comunidade.dart`, `explorar_local_page.dart`, `regras_pico_page.dart`, `comunidade_pico_page.dart` e `apoie_pico_page.dart`).
  - Expansão de `test/architecture/isolamento_mvvm_modulos_test.dart` para auditar **100%** dos arquivos de `lib/pages/`, `lib/widgets/`, `lib/view/function_library/` e `lib/view/view_models/` (e limite `<= 650` linhas / espelhamento 1:1 em todo `frontend/lib/` não gerado) **sem nenhuma isenção `continue`**.
- **Decomposição Modular (`<= 650` Linhas) com Espelhamento 1:1 de Testes (Princípios II, III e VI)**:
  - Decomposição em submódulos coesos (`<= 650` linhas cada, com docstrings em PT-BR e `*_test.dart` espelhado 1:1) de todos os arquivos não gerados acima de `650` linhas em `frontend/lib/`: `pages/mapa_interativo.dart`, `widgets/painel_filtros_indice.dart`, `services/http/sync_service.dart`, `view/function_library/funcoes_configuracoes.dart`, `widgets/busca_global.dart`, `services/catalogo/repositorio_catalogo.dart`, `services/repositorio_dataset.dart`, `view/function_library/comunidade_functions.dart`, `services/http/sync_dinamico_service.dart`, `services/smoke_ci/executor_jornada_smoke.dart`, `utils/filtro_grau_escalada.dart`, `view/function_library/biblioteca_funcoes_comuns.dart`, `pages/grupo.dart`, `view/function_library/via_functions.dart`, `pages/setor.dart`, `pages/pico.dart`, `services/firebase/telemetria.dart`, `navigation/funcoes_navegacao.dart`, `services/editor_croqui.dart` e `widgets/carrossel_picos_proximos.dart`.
- **Suíte Determinística, Espelhamento 1:1 Integral e Erradicação de `mocktail` (Princípios III, IV e V)**:
  - Eliminação dos `Future.delayed` arbitrários em `test/view/view_models/explorar_view_model_test.dart` em favor de sincronização determinística de `Future`s do `ServicoClimaAltimetria`, relógio fixo injetado e reset isolado no `tearDown`.
  - Fechamento integral do espelhamento 1:1 entre `lib/` e `test/` (`pagina_modal_bottom_sheet_test.dart`, `cores_app_test.dart`, realocação de `gerenciador_prioridade_picos_test.dart` e `gerenciador_sessao_online_test.dart` e consolidação dos 3 pares duplicados `extrator_assets_preload_test.dart`, `sync_rede_test.dart` e `sync_service_test.dart`).
  - Remoção de `mocktail` do `frontend/pubspec.yaml`, migrando as 10 suítes restantes que usam `mocktail`/`extends Mock` e convertendo os 4 arquivos de `test/mocks/` para bibliotecas determinísticas `*_fake.dart` em `test/fakes/` com seus próprios `*_fake_test.dart`, protegidas por guarda arquitetural contra retorno de frameworks de mock.

## Capabilities

### New Capabilities
- `modularidade-mvvm-e-fidelidade-testes`: Governança arquitetural automatizada exigindo isolamento estrito Dumb UI / ViewModel puro em 100% da camada de apresentação sem isenções, teto modular de `<= 650` linhas por arquivo não gerado, espelhamento 1:1 integral `lib/` ↔ `test/` e proibição absoluta de `mocktail`/`mockito`/`extends Mock` em favor de Fakes determinísticos testados.

### Modified Capabilities
- `navigation`: Remoção definitiva do nó legado órfão `GPSNode`, da rota `AppNav.toGPS` e da página `GPSPage` sem consumidores na árvore reativa.
- `exploracao-setores-escaladas`: Remoção do modelo legado `EstadoFiltrosIndice` e consolidação exclusiva em `EstadoFiltrosUnificado` no `PainelFiltrosIndice` e utilitários de filtragem de graus.
- `subpaginas-hub-pico`: Gerenciamento determinístico do ciclo de vida de `SubpaginasPicoViewModel` em `StatefulWidget` (`initState`/`didUpdateWidget`/`dispose`) nas subpáginas do pico, eliminando instanciação e disparo de I/O dentro de `build()`.

## Impact

- Nenhum contrato externo em `aresta_api` ou serviço em `aresta_backend` é alterado nesta onda (escopo 100% interno a `aresta_app/frontend/` e `openspec/`).
- Remoção da dependência `mocktail` em `frontend/pubspec.yaml` e eliminação do diretório `frontend/test/mocks/` em favor de `frontend/test/fakes/` (`*_fake.dart` + `*_fake_test.dart`).
- Impacto transversal de organização modular, espelhamento 1:1 de testes e atualização de `README.md` nos diretórios `frontend/lib/{data,navigation,pages,services,theme,utils,view,widgets}/` e `frontend/test/`.
