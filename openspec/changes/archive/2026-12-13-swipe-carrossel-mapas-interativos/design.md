# Design

## Context

Veja `proposal.md` para a motivação. Hoje, `MapasCarrosselPage` ([mapas_carrossel.dart](file:///c:/Renato/Devel/aresta-climb/aresta_app/frontend/lib/pages/mapas_carrossel.dart)) encapsula páginas de `MapaInterativoPage` ([mapa_interativo.dart](file:///c:/Renato/Devel/aresta-climb/aresta_app/frontend/lib/pages/mapa_interativo.dart)) dentro de um `PageView.builder` configurado com `NeverScrollableScrollPhysics()`, trocando de página apenas via `_pageController.jumpToPage` nos botões `<` e `>`.

Internamente, `MapaInterativoPage` renderiza cada foto em um `InteractiveViewer` (`minScale: 1.0`, `maxScale: 10.0`, `boundaryMargin: EdgeInsets.zero`, `constrained: true`) com `AutomaticKeepAliveClientMixin` (`wantKeepAlive => true`), preservando a matriz de transformação de cada página em memória. No Flutter, o `InteractiveViewer` sempre instancia um `GestureDetector` com `ScaleGestureRecognizer` (mesmo quando `panEnabled: false`), que vence o `HorizontalDragGestureRecognizer` do `PageView` pai na arena de gestos.

## Goals / Non-Goals

**Goals:**
- Permitir swipe horizontal nativo com 1 dedo entre fotos no `MapasCarrosselPage` quando o mapa ativo estiver em visão panorâmica (`scale <= 1.01`).
- Garantir pan livre e sem trocas acidentais de foto quando o mapa ativo estiver ampliado (`scale > 1.01`), mantendo o estado de zoom independente por índice de página.
- Manter pinça com 2 dedos, duplo toque, autozoom, botão de recentralizar e arrasto do card flutuante de múltiplas vias funcionando sem regressões.
- Animar suavemente as trocas pelas setas `<` e `>` (`animateToPage`) mantendo o indicador `01 de N` sincronizado via `onPageChanged`.
- Evitar novas dependências externas e respeitar o orçamento de meio frame (rebuilds apenas na transição booleana `ampliado <-> panorâmico`).

**Non-Goals:**
- Não implementar troca de página ao arrastar além da borda da imagem enquanto o mapa ainda estiver ampliado (estilo galeria com overscroll em zoom).
- Não alterar comportamento do `MapaInterativoPage` quando exibido isoladamente (fora de `MapasCarrosselPage` ou com mapa único).
- Não introduzir alterações em contratos `aresta_api`, Protobuf ou backend.

## Decisions

### 1. Encaminhamento de arrasto de 1 dedo do `InteractiveViewer` para o `PageController` via delegado leve

**Decisão:** Criar um contrato coeso `DelegadoArrastoCarrossel` (definido em `mapa_interativo.dart` para manter o grafo de dependências acíclico: `mapas_carrossel.dart -> mapa_interativo.dart`) passado opcionalmente para `MapaInterativoPage` quando renderizado dentro de um carrossel multi-mapa.

- No `MapaInterativoPage`:
  - Um listener no `_transformationController` monitora `final ampliado = _transformationController.value.getMaxScaleOnAxis() > 1.01`. Somente quando o valor booleano muda (`ampliado != _estaAmpliado`), atualiza `_estaAmpliado` via `setState`.
  - O `InteractiveViewer` recebe `panEnabled: widget.delegadoArrastoCarrossel == null || _estaAmpliado`.
  - Em `onInteractionStart`: se houver delegado, `!_estaAmpliado` e `details.pointerCount == 1`, inicia o arrasto encaminhado.
  - Em `onInteractionUpdate`: se houver delegado e (`_estaAmpliado` ou `details.pointerCount != 1`), cancela qualquer arrasto encaminhado (permitindo pinça imediata); caso contrário, encaminha `focalPointDelta.dx`.
  - Em `onInteractionEnd`: finaliza o arrasto encaminhado passando a velocidade horizontal (`details.velocity.pixelsPerSecond.dx`).
  - No `dispose()`: cancela eventual arrasto ativo para não vazar `Drag`.

- No `MapasCarrosselPage`:
  - Mantém `PageView.builder` com `NeverScrollableScrollPhysics()` ao usar o `MapaInterativoPage` padrão (evitando disputa na arena de gestos entre o `HorizontalDragGestureRecognizer` do `PageView` e a pinça de dois dedos do `InteractiveViewer`) e `PageScrollPhysics()` quando um `mapBuilder` customizado é fornecido.
  - Escuta `onPageChanged` para atualizar `_currentIndex` (fonte única de verdade).
  - O `DelegadoArrastoCarrossel` desloca `_pageController.position.jumpTo(...)` 1:1 durante o arrasto — mantendo o `ScrollPosition` em `IdleScrollActivity` (`shouldIgnorePointer == false`) para que um segundo dedo sempre alcance o `InteractiveViewer` caso o usuário inicie uma pinça no meio do gesto — e, ao encerrar o gesto de 1 dedo (`pointerCount == 0`), calcula a página de destino por velocidade de fling ou proximidade (> 50%) e anima suavemente com `animateToPage`. Se interrompido por um segundo dedo (`pointerCount > 0`), restaura imediatamente a página inicial via `jumpToPage`.
  - Como cada `MapaInterativoPage` mantém seu próprio `_estaAmpliado` isolado via `AutomaticKeepAliveClientMixin`, o zoom em uma página nunca interfere no swipe das demais.

**Alternativas consideradas:**
- *Apenas trocar `NeverScrollableScrollPhysics()` + `panEnabled: false`*: descartada porque o `InteractiveViewer` do Flutter ainda anexa `ScaleGestureRecognizer`, que vence a arena de gestos contra `PageView` em arrastos de 1 dedo.
- *Adicionar pacote externo (`photo_view` / `extended_image`)*: descartada para evitar acoplamento com terceiros sobre toda a camada customizada de marcadores vetoriais, bolhas de alerta e autozoom já construída sobre `InteractiveViewer`.
- *Substituir `InteractiveViewer` por `GestureDetector` customizado*: complexidade desnecessária e risco alto de regressão em inércia de pan, zoom focalizado e suporte a trackpad/mouse.

### 2. Transição animada nas setas `<` e `>` sincronizada com `onPageChanged`

**Decisão:** `_goToPrevious()` e `_goToNext()` chamam `_pageController.animateToPage(alvo, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic)`. A atualização de `_currentIndex` ocorre exclusivamente em `onPageChanged`, evitando dessincronização entre o índice exibido no cabeçalho e a página visível durante swipes ou cliques nas setas. `animateToPage` funciona normalmente mesmo quando `PageView` está com `NeverScrollableScrollPhysics` (mapa ampliado).

**Alternativa considerada:** Atualizar `_currentIndex` manualmente em `_goToNext`/`_goToPrevious` além de `onPageChanged` — descartada por causar risco de estado duplicado ou flicker quando há gestos interrompendo animações.

## Risks / Trade-offs

- **[Auto-zoom inicial ao abrir via "Ver nos mapas (N)"]** → Quando o mapa abre já ampliado sobre a via selecionada, o swipe fica pausado até o usuário dar zoom-out ou tocar no botão de recentralizar, enquanto as setas `< >` permanecem sempre ativas. Esse comportamento é intencional para evitar trocas acidentais durante a inspeção da via.
- **[Interrupção de arrasto por pinça ou dispose]** → Se o usuário encostar um segundo dedo após iniciar um arrasto horizontal em `1.0x`, ou se a tela for descartada no meio do gesto, `cancelarArrasto()` encerra o `Drag` ativo no `ScrollPosition`, fazendo o `PageView` voltar suavemente para a página atual sem lançar exceções.
- **[Conflito com o swipe do card flutuante de múltiplas vias]** → Como o card flutuante reside em camada superior no `Stack` do `MapaInterativoPage` (fora da subárvore do `InteractiveViewer`), seu `GestureDetector(onHorizontalDragEnd)` intercepta o gesto diretamente; ainda assim, será validado em teste de widget dedicado para garantir isolamento total.
