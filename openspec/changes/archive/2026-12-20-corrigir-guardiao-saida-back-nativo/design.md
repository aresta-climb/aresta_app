# Design

## Context

Veja `proposal.md` (seção *Why*) para o diagnóstico completo do defeito reproduzido no fluxo `Explorar -> Pico (online) -> Explorar Local (Google Maps) -> Voltar -> Back nativo`.

Na arquitetura atual do `aresta_app`:
- O `TreeNavigationWrapper` ([wrapper_navegacao_arvore.dart](file:///c:/Renato/Devel/aresta-climb/aresta_app/frontend/lib/navigation/wrapper_navegacao_arvore.dart)) mantém um `PopScope(canPop: false)` na rota `'/'` do Root `Navigator` (delegando o back nativo legado para `treeController.goBack()`) e renderiza as páginas empilhadas em um `Navigator(pages: ...)` interno com cache de `Page` em `_paginasDaPilhaCache`.
- A `PicoDetailsPage` ([pico.dart](file:///c:/Renato/Devel/aresta-climb/aresta_app/frontend/lib/pages/pico.dart)) registra `tree.onBackInterceptor` para interceptar saídas de croquis online, mas o condicional atual zera `tree.onBackInterceptor = null` sempre que `!_viewModel.deveInterceptarSaida(...)`, incluindo o caso legítimo `staysInSameCroqui == true`.
- A `MainActivity.kt` minimiza a tarefa via `moveTaskToBack(true)`, preservando a `FlutterEngine` viva em RAM por dias e tornando um `static bool exibiuNestaSessao` efetivamente permanente.

## Goals / Non-Goals

**Goals:**
- Garantir que navegar para qualquer subpágina/modal interno do mesmo croqui (`ExplorarLocalNode`, `SetoresNode`, `SetorNode`, `GrupoNode`, `ViaNode`, `RegrasPicoNode`, `ComunidadePicoNode`, `ApoiePicoNode`, `MapasCarrosselNode`, `TextNode`, `ControlesNode`) e voltar jamais destrua `tree.onBackInterceptor` da `PicoDetailsPage`.
- Impedir que a `MaterialPage` da `PicoDetailsPage` no `Navigator` interno seja removida visualmente antes do Guardião por gestos nativos (*predictive back* / *swipe-back*) ou `maybePop`, mantendo gestos nativos livres em croquis já salvos offline (`isDownloaded == true`).
- Restaurar o `onBackInterceptor` anterior no `dispose()` de `SobreTimePage`.
- Evoluir `ModalConfirmacaoSaida` para registrar a data local da última exibição em memória, permitindo nova exibição ao mudar o dia local (com relógio injetável para testes determinísticos).
- Manter 100% de cobertura comportamental LCOV nos módulos tocados (TDD estrito conforme `AGENTS.md`).

**Non-Goals:**
- Não persistir a data da última exibição em `SharedPreferences` ou SQLite (o controle permanece leve e em memória, respeitando a semântica de sessão em RAM com reinício por dia local).
- Não alterar a política para "1x por croqui" (decisão explícita de produto: manter 1x por sessão global com reset ao virar o dia local para minimizar fricção).
- Não modificar `AndroidManifest.xml` (`android:enableOnBackInvokedCallback="false"` continua obrigatório para compatibilidade com `BetterFeedback`).

## Decisions

### 1. Preservação do interceptor em retornos intra-croqui e identificação polimórfica de `cragId`
- **Decisão:** Em `NavNode` (`no_navegacao.dart`), adicionar getter polimórfico `String? get cragIdAssociado => null;` sobrescrito por `PicoContextNode`, `TextNode`, `MapasCarrosselNode` e `ControlesNode`. Em `PicoDetailsPage`, separar o branch `if (staysInSameCroqui) return false;` (preservando `tree.onBackInterceptor`) do branch de limpeza (`if (!mounted || _viewModel.isDownloaded)`), onde o interceptor é removido. Em `TreeNavigationWrapper._sincronizarPicoAbertoId`, reutilizar `node.cragIdAssociado`.
- **Alternativa considerada:** Re-registrar o interceptor via `RouteAware.didPopNext` no `Navigator` interno. Rejeitada por exigir `RouteObserver` adicional, acoplamento com o ciclo de rotas do Flutter e ainda deixar a falha de reconhecimento de `TextNode`/`MapasCarrosselNode`/`ControlesNode` espalhada.

### 2. `PopScope` reativo na `PicoDetailsPage` (`canPop: _viewModel.isDownloaded`)
- **Decisão:** Envolver o `Scaffold` de `PicoDetailsPage` em `PopScope(canPop: _viewModel.isDownloaded, onPopInvokedWithResult: (didPop, _) { if (!didPop) AppNav.back(context); })`.
- **Racional:**
  - Quando `isDownloaded == true`: `canPop` é `true`, preservando integralmente o *swipe-back* do iOS e o *predictive back* do Android em guias offline.
  - Quando `isDownloaded == false` (modo online): `canPop` é `false` na rota do `Navigator` interno, desabilitando `route.popGestureEnabled`. Com isso, tanto o back preditivo (que cai no fallback `handlePopRoute()` quando nenhum detector de gesto assume a rota) quanto um `maybePop()` no `Navigator` interno passam obrigatoriamente por `treeController.goBack()` → `onBackInterceptor` → `ModalConfirmacaoSaida` **antes** de remover a tela.
  - Quando o `TreeNavigationWrapper` remove a `PicoDetailsPage` declarativamente (após o usuário confirmar saída ou quando o modal já foi exibido no dia atual), a remoção ocorre via `pages` diff com `didPop == true`, encerrando imediatamente no `if (didPop) return;` sem recursão.
- **Alternativa considerada:** Ligar `canPop` também a `ModalConfirmacaoSaida.exibiuNoDiaAtual` via `ValueNotifier` global. Rejeitada por introduzir estado reativo global desnecessário (Princípio VI) e poder ficar desatualizada caso o usuário permaneça com a tela aberta na virada da meia-noite.

### 3. Controle de sessão por dia local em memória em `ModalConfirmacaoSaida`
- **Decisão:** Substituir `static bool exibiuNestaSessao = false` por:
  - `static DateTime? _ultimaExibicaoLocal;`
  - `static DateTime Function() _relogio = DateTime.now;`
  - `static bool get exibiuNoDiaAtual` (compara `year`, `month` e `day` de `_ultimaExibicaoLocal` com `_relogio()`).
  - `static void resetarSessaoParaTestes({DateTime Function()? relogio})` para reinício determinístico em testes.
- **Alternativa considerada:** Janela deslizante de horas (`Duration(hours: 6)`) ou persistência em `SharedPreferences`. Descartadas conforme decisão do produto: virada do dia local em memória entrega comportamento previsível, simples e zero I/O.

### 4. Restauração do interceptor em `SobreTimePage`
- **Decisão:** Em `SobreTimePage.initState()`, capturar o controlador (`TreeNavigationWrapper.maybeOf(context)?.treeController ?? TreeNavigationWrapper.currentTreeController`) e o `onBackInterceptor` anterior, restaurando-o no `dispose()` quando o interceptor ativo ainda for `_viewModel.fecharLinhaTempo`.

## Risks / Trade-offs

- **[Risco] Regressão no fechamento de `PicoDetailsPage` quando `canPop: false` e o modal já foi exibido no dia atual** → **Mitigação:** `ModalConfirmacaoSaida.mostrar` chama `onSairSemSalvar()` sincronamente quando `exibiuNoDiaAtual == true`, limpando `tree.onBackInterceptor` e acionando `tree.goBack()`, que remove a página declarativamente via `Navigator(pages: ...)` (não bloqueada por `PopScope`). Validado com teste de widget dedicado.
- **[Risco] Chamada duplicada de `goBack()` em testes ou em back nativo com `PopScope` em dois níveis (Root + `PicoDetailsPage`)** → **Mitigação:** `WidgetsApp.didPopRoute()` invoca `maybePop()` exclusivamente no Root `Navigator` (acionando apenas o `PopScope` do `TreeNavigationWrapper`), enquanto o `PopScope` da `PicoDetailsPage` atua apenas sobre a rota do `Navigator` interno (bloqueando `popGestureEnabled` e `innerNavigator.maybePop`). Validado por testes de widget cobrindo ambos os caminhos.
- **[Risco] Quebra de testes existentes que acessam `ModalConfirmacaoSaida.exibiuNestaSessao`** → **Mitigação:** Auditoria prévia confirmou que nenhum teste referencia diretamente `exibiuNestaSessao` (apenas `resetarSessaoParaTestes()`, cuja assinatura opcional preserva compatibilidade com todas as chamadas existentes).
