# Proposal

## Why

Na aba `Explorar`, após o usuário tocar na caixa de texto de busca (`BarraBuscaFiltrosExplorar`), interagir com qualquer outro elemento da tela (abrir um pico, abrir filtros, tocar em pílulas de modalidade, interagir com o mapa ou trocar de aba) não remove o foco do `TextField` em dispositivos móveis. Como resultado, ao retornar para a aba `Explorar`, o `ModalRoute` da base de abas (`TabsPage`) restaura automaticamente o foco no campo de busca e reabre o teclado virtual de forma inesperada.

> **Governança PEA**: **Dispensa explícita de PEA** (Princípio XII do `AGENTS.md`) — trata-se de correção de bug de usabilidade e gerenciamento de foco na navegação existente, sem criação de nova funcionalidade de produto nem alteração de contratos em `aresta_api`.

## What Changes

- **Desfoco automático ao interagir fora da caixa de busca (`BarraBuscaFiltrosExplorar`)**:
  - Atribuir um `FocusNode` dedicado ao `TextField` de busca da aba `Explorar`, removendo o foco ao concluir um toque fora da pílula de busca (`onTapUpOutside`, evitando salto prematuro de layout no `PointerDown`) e ao submeter a pesquisa pelo teclado (`TextInputAction.search` + `onSubmitted`), **preservando intacto o termo digitado**.
  - Envolver a pílula da barra de busca (incluindo o botão limpar `X`) em `TextFieldTapRegion` para que limpar o termo preserve o estado atual de foco da caixa: se estava aberta/focada, continua aberta para nova digitação; se estava fechada/des-selecionada, limpa o texto permanecendo fechada.
- **Desfoco ao iniciar gestos de rolagem e exploração visual (`ListaCatalogoExplorarClassica`, `GavetaDeslizanteExplorar` e `SuperficieGloboExplorar`)**:
  - Configurar `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag` nas listas roláveis da aba `Explorar` (modo clássico e gaveta do modo Globo 3D).
  - Desfocar o campo ativo ao iniciar arrasto da alça da gaveta (`alca_gaveta_explorar`) ou gestos de manipulação do globo 3D (`SuperficieGloboExplorar`).
- **Isolamento de foco entre abas do `IndexedStack` e páginas empilhadas (`TreeNavigationWrapper`)**:
  - Envolver cada aba construída em `_buildTabsWidget` com `ExcludeFocus(excluding: !abaVisivel)` em conjunto com `TickerMode`, garantindo que abas ocultas ou cobertas por páginas empilhadas (`PicoPage`, `MapaGlobalPage`, `LoginPage`, `MeusCroquisPage`, etc.) percam imediatamente qualquer foco pendente e nunca restaurem o teclado automaticamente ao retornar para a aba `Explorar`.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capability necessária; o comportamento pertence à capability de navegação existente -->

### Modified Capabilities
- `navigation`: Adiciona o requisito de desfoco automático da caixa de busca da aba `Explorar` em interações externas, gestos de rolagem/mapa e transições entre abas ou páginas empilhadas, preservando o texto buscado e respeitando o estado de foco atual ao acionar o botão limpar (`X`).

## Impact

- **Código Frontend Afetado (`frontend/lib/`)**:
  - `widgets/explorar/barra_busca_filtros_explorar.dart`
  - `widgets/explorar/lista_catalogo_explorar_classica.dart`
  - `widgets/explorar/gaveta_deslizante_explorar.dart`
  - `widgets/explorar/superficie_globo_explorar.dart`
  - `navigation/wrapper_navegacao_arvore.dart`
- **Suíte de Testes (`frontend/test/`)**:
  - Testes comportamentais em TDD (espelhamento 1:1 e 100% de cobertura LCOV) em `test/widgets/explorar/barra_busca_filtros_explorar_test.dart`, `test/widgets/explorar/lista_catalogo_explorar_classica_test.dart`, `test/widgets/explorar/gaveta_deslizante_explorar_test.dart`, `test/widgets/explorar/superficie_globo_explorar_test.dart`, `test/pages/explorar_test.dart` e `test/navigation/wrapper_navegacao_arvore_test.dart`.
- **Contratos e Backend**: Nenhum impacto em `aresta_api` ou `aresta_backend`.
