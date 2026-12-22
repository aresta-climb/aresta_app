# Design

## Context

Veja `proposal.md` para a motivação completa. Na arquitetura atual, `TreeNavigationWrapper` mantém as 4 abas principais dentro de um `IndexedStack` numa única rota base (`MaterialPage(key: ValueKey('TabsPage'))`), enquanto `BarraBuscaFiltrosExplorar` renderiza o `TextField` da busca tanto no modo clássico (`ListaCatalogoExplorarClassica`) quanto no modo Globo 3D beta (`ExplorarPage` + `SuperficieGloboExplorar` + `GavetaDeslizanteExplorar`).

No Flutter em dispositivos móveis (Android/iOS), `EditableText` intencionalmente não remove o foco em toques externos por padrão, `Offstage` (usado pelo `IndexedStack`) mantém `FocusNode`s ocultos ativos na árvore de foco, e `ModalRoute` restaura automaticamente o `focusedChild` da rota `TabsPage` ao fazer `pop` de páginas ou modais empilhados.

## Goals / Non-Goals

**Goals:**
- Remover o foco do campo de busca da aba `Explorar` de forma determinística em qualquer toque externo, arrasto de lista/gaveta/globo, submissão pelo teclado, troca de aba ou empilhamento de rota, sem perder o texto digitado.
- Preservar o estado de foco (focado → continua focado; des-selecionado → continua des-selecionado) quando o usuário acionar o botão limpar (`X`) dentro da pílula de busca.
- Manter a solução puramente declarativa, sem gambiarras de `Timer`/`Future.delayed`, respeitando 100% de cobertura comportamental e espelhamento 1:1 do `AGENTS.md`.

**Non-Goals:**
- Alterar o comportamento de foco da Busca Global (`GlobalSearch`), que vive em rota imperativa própria com `autoFocus` intencional.
- Limpar o termo digitado ao navegar para fora da aba `Explorar` (a preservação do texto continua garantida pelo requisito *Preservação de Estado da Navegação*).
- Alterar contratos de rede, modelos Protobuf ou persistência local.

## Decisions

### Decisão 1: `FocusNode` dedicado + `onTapUpOutside` + `TextFieldTapRegion` em `BarraBuscaFiltrosExplorar`
- **Escolha:** Criar um `FocusNode _focoBusca` gerenciado pelo `_BarraBuscaFiltrosExplorarState`, configurar `onTapUpOutside: (_) => _focoBusca.unfocus()`, `textInputAction: TextInputAction.search`, `onSubmitted: (_) => _focoBusca.unfocus()` e envolver a pílula de busca (`Container` contendo ícone de lupa, `TextField` e botão limpar `X`) em `TextFieldTapRegion`.
- **Justificativa:**
  - `onTapUpOutside` (disparado no `PointerUpEvent` pela `RenderTapRegionSurface` **antes** dos `GestureRecognizer`s do botão alvo) des-seleciona o campo antes de qualquer modal/rota abrir, sem causar encolhimento prematuro do `Scaffold` entre `PointerDown` e `PointerUp` (o que ocorreria com `onTapOutside` e poderia deslocar a `BottomNavigationBar` sob o dedo).
  - Envolver a pílula com `TextFieldTapRegion` (mesmo `groupId = EditableText` do `TextField`) faz o toque no botão limpar `X` ser considerado "interno" à região de edição sem solicitar foco: se o campo já estava focado, `onTapUpOutside` não dispara e o campo permanece focado; se já estava des-selecionado, limpar o texto não abre o teclado.
- **Alternativas consideradas:**
  - `onTapOutside` (`PointerDown`): descartado pelo risco de deslocar a `BottomNavigationBar` ou cards inferiores antes do `PointerUp` quando `resizeToAvoidBottomInset: true`.
  - `GestureDetector` global envolvendo toda a tela: descartado porque compete com a arena de gestos de botões, listas e mapa 3D.

### Decisão 2: Desfoco imediato ao iniciar rolagem e gestos no mapa/gaveta
- **Escolha:** Adicionar `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag` nos `SingleChildScrollView` de `ListaCatalogoExplorarClassica` e `GavetaDeslizanteExplorar`, além de `FocusManager.instance.primaryFocus?.unfocus()` em `onVerticalDragStart` da alça da gaveta (`alca_gaveta_explorar`) e em `onScaleStart` de `SuperficieGloboExplorar`.
- **Justificativa:** Permite recolher o teclado imediatamente no início do arrasto da lista, da gaveta ou do globo 3D (antes mesmo de soltar o dedo), ampliando a área útil de visualização.

### Decisão 3: `ExcludeFocus(excluding: !abaVisivel)` em `TreeNavigationWrapper._buildTabsWidget`
- **Escolha:** Em `envolverAba` de `TreeNavigationWrapperState`, envolver cada aba do `IndexedStack` em `ExcludeFocus(excluding: !abaVisivel)` junto ao `TickerMode(enabled: abaVisivel)` já existente (onde `abaVisivel = tabIndex == indiceAba && !cobertaPorPilha`).
- **Justificativa:** Conforme o contrato nativo do Flutter, quando `ExcludeFocus.excluding` muda para `true`, qualquer descendente focado é imediatamente des-focado (removendo-o de `ModalRoute.focusScopeNode.focusedChild`); quando volta para `false` ao retornar para a aba, o descendente **não é re-focado automaticamente**, mas volta a aceitar foco normalmente quando o usuário tocar nele. Isso fecha inclusive o caso em que o usuário recolhe o teclado pelo botão voltar do Android (mantendo `FocusNode.hasFocus == true`) e depois muda de aba ou abre um pico.
- **Alternativas consideradas:**
  - Chamar `FocusManager.instance.primaryFocus?.unfocus()` apenas em `_onItemTapped`: insuficiente porque não cobre navegação via `AppNav.toPico`, deep links, gesto/botão Voltar do hardware (`BrowseNode -> HomeNode`) nem impede que uma aba `Offstage` mantenha foco.

## Risks / Trade-offs

- **Risco:** Algum teste existente esperar que o campo permaneça focado após tocar fora em `BarraBuscaFiltrosExplorar` ou em abas inativas → **Mitigação:** Revisar e executar toda a suíte `flutter test`, ajustando apenas se algum teste assumia o comportamento defeituoso (espera-se zero regressões nos testes atuais).
- **Risco:** Cobertura LCOV abaixo de 100% em qualquer callback novo (`onTapUpOutside`, `onSubmitted`, `onVerticalDragStart`, `onScaleStart`, `ExcludeFocus`) → **Mitigação:** Escrever testes comportamentais explícitos (TDD Red-Green) exercitando cada um desses caminhos via interação real de widget.
