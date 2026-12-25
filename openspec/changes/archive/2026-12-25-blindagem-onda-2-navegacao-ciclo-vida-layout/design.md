# Design: Blindagem da Árvore de Navegação, Ciclos de Vida e Guardas de Layout — Onda 2 (PEA-0018)

## Context

Este design detalha a **Onda 2** da `PEA-0018` (`frontend/lib/aresta_api/peas/PEA-0018-blindagem-seguranca-estabilidade-arquitetura-app.md` e `peas/anexos/PEA-0018-anexo-tecnico.md` Seção 3; ver `proposal.md` para motivação). Após a mesclagem da `main` recente (incluindo a Onda 1 e o `PR #87` de `cragIdAssociado`), a auditoria do código atual identificou o estado exato de partida:

- **Já presentes na `main`:** reutilização do singleton `SyncService` em `DeepLinkNavigatorService._conectarSessaoPreviaPadrao` (Onda 1) e propriedade `cragIdAssociado` nos nós com preservação de `onBackInterceptor` durante `AppNav.back` interno ao mesmo croqui (`PR #87`).
- **Lacunas ativas na `main`:**
  1. `main()` executa `setupAppServices` (disparando rede) e `resolverDestinoInicialColdStart` antes de checar `acceptedLegalVersion >= kLegalVersion`, e links de prévia (`previa.arestaclimb.com` / `aresta://previa`) ou QR Codes de servidor ativam `EditorDeCroqui.activateExperimental` sem confirmação do usuário; além disso, `QRScannerPage` não testa `DeepLinkRouteParser.parse` para links `aresta.cc` / `arestaclimb.com`.
  2. `handlePicoSelection` (`funcoes_home.dart:195-210`) empilha um diálogo sem `PopScope(canPop: false)` e faz `Navigator.of(context, rootNavigator: true).pop()` fora de `try/finally` — desempilhando a rota raiz `'/'` (`TreeNavigationWrapper`) se o usuário apertar Voltar durante o download, ou deixando o spinner eterno se `GlobalSearch` fechar sua rota antes (`busca_global.dart:254`). Em `_abrirDestinoPorUid` (`busca_global.dart:277-349`), `timerCarregamento` não é cancelado no `dispose()` e o `finally` condiciona `navegadorRaiz.pop()` a `&& mounted`.
  3. `NavegadorArvore` ainda mantém um único `bool Function()? onBackInterceptor` global ignorado por `goHome()` / `AppNav.home`; `MapasCarrosselNode.toString()` trunca o caminho para `split('/').last` e `isSameNode` poda `ViaNode` intermediário; `BetterFeedback` acima do `MaterialApp` só intercepta Voltar dentro de `TreeNavigationWrapper` (falhando quando há `DialogRoute` ou `ModalBottomSheetRoute` aberta no `appNavigatorKey`); `PageListenableBuilder` dispara múltiplos `getCroqui` simultâneos e usa `AppNav.back` em erro; `LocalizadorDestinoUid` retorna vazio (virando *"link não encontrado"*) quando offline para UID inédito; `DatasetResolver.resolve` falha quando `ViaNode.setorNome == null`; e `LoginPage._concluirFluxoPosAutenticacao` força `AppNav.toPerfil` mesmo quando o pai é `ViaNode`.
  4. Faltam guardas de ciclo de vida (`mounted`, `_descartado`, `_possuiViewModelProprio`, `didUpdateWidget`, descarte de `urlController` e pureza de `build()`), helpers de aritmética finita (`clampSeguro` / `.isFinite` / `scale > 0`) e captura `AppLogger` em chamadas `unawaited(...)`.

## Goals / Non-Goals

**Goals:**
- Garantir zero I/O remoto antes do aceite dos Termos de Uso e exigir consentimento explícito do escalador antes de qualquer conexão ao Modo Experimental.
- Tornar impossível que um diálogo de carregamento trave na tela ou desempilhe a rota raiz `'/'`, e garantir prioridade correta do botão Voltar (`BetterFeedback` $\rightarrow$ modais imperativos $\rightarrow$ interceptador vinculado ao `NavNode` proprietário $\rightarrow$ pilha declarativa).
- Eliminar crashes de ciclo de vida (`setState` / `notifyListeners` / `TextEditingController` após `dispose` e alocações em `build()`) e crashes aritméticos (`ArgumentError` em `.clamp`, `UnsupportedError` em `.round()` com `NaN`/`Infinity`) com 100% de cobertura LCOV nos módulos alterados.

**Non-Goals:**
- Remoção da altitude sintética `"920 m"`, colinas procedurais do Globo 3D e migração de `ExtratorCurvasNivelMundo` / `readAsBytesSync` para `Isolate.run` (escopo exclusivo da **Onda 3**).
- Remoção dos ~1.450 linhas de código morto legado e quebra dos 13 arquivos `> 650` linhas (escopo exclusivo da **Onda 4**).
- Mudanças nos textos ou fluxos de *bottom sheets* do iOS cobertos pela `PEA-0029`.

## Decisions

1. **Retenção de Cold Start Pré-Termos e Adiamento Pós-Frame para Confirmação de Prévia**:
   - *Decisão:* Em `main()`, se `(acceptedLegalVersion ?? 0) < kLegalVersion`, inicializamos apenas os repositórios locais em disco (sem disparar `syncIndex()`, `syncDinamicoService.sincronizar()` nem `resolverDestinoInicialColdStart()`). Quando `_MyAppState._onTermsAccepted()` persiste o aceite (com guarda `if (!mounted) return;`), ele aciona o bootstrap de rede e permite que `GerenciadorDeepLinks` processe `getInitialLink()` normalmente.
   - Para links de prévia (`EditorDeCroqui.extrairCodigoPreviaDeLink(uri) != null`) detectados em `resolverDestinoInicialColdStart`, **não** conectamos antes de `runApp`: retornamos o `initialUri` como `linkPreviaPendenteConfirmacao` em `ResultadoResolucaoColdStart` para que `TreeNavigationWrapper` exiba `ModalConfirmacaoPreviaExperimental` no primeiro pós-frame com `BuildContext` válido (mesmo modal reutilizado em *Warm Start* e em `mostrarDialogConexao` / `QRScannerPage`).
   - *Alternativa descartada:* Conectar em background no cold start e perguntar depois — violaria o consentimento prévio definido na `PEA-0018` ao já ter baixado `indice.binarypb` de servidor de prévia.

2. **Remoção Cirúrgica de `DialogRoute` (`NavigatorState.removeRoute`) em vez de `Navigator.pop()` Cego**:
   - *Decisão:* Criar um helper reutilizável de carregamento bloqueante (ou encapsular em `handlePicoSelection` e `GlobalSearch._abrirDestinoPorUid`) que instancia explicitamente uma `DialogRoute<void>` com `barrierDismissible: false` e `PopScope(canPop: false)`, empilha via `navegadorRaiz.push(rotaDialogo)` e, no bloco `finally`, executa `if (rotaDialogo.isActive) navegadorRaiz.removeRoute(rotaDialogo)` **sem** depender de `context.mounted` do chamador.
   - Na `GlobalSearch`, ao tocar em um `ResumoPico`, capturamos o contexto estável do `appNavigatorKey.currentContext` / `TreeNavigationWrapper.navKey.currentContext` *antes* de fechar a `GlobalSearch`, eliminando a corrida com `_fecharModalSePossivel()`.
   - *Alternativa descartada:* Usar `navegadorRaiz.maybePop()` no `finally` — se outra rota modal (ex.: aviso de sessão expirada ou deep link concorrente) tiver sido empilhada por cima durante o `await`, `maybePop()` fecharia a rota errada; `removeRoute(rotaDialogo)` remove estritamente a rota do spinner criado.

3. **Interceptadores Indexados por `NavNode` Proprietário com Callback de Transição Alvo**:
   - *Decisão:* Substituir o campo escalar `onBackInterceptor` em `NavegadorArvore` por um registro associado ao `NavNode` proprietário (ex.: chaveado pela identidade canônica do `PicoNode` / `cragIdAssociado`), invocado por um método unificado de verificação antes de `goBack()`, `goHome()` e `navigateTo(destino)` sempre que o nó proprietário estiver presente na linhagem atual e **ausente** na linhagem do nó de destino. O interceptador recebe a ação `VoidCallback prosseguirTransicao` para que, ao escolher `"Salvar Offline"` ou `"Sair sem Salvar"`, o Guardião execute exatamente `goBack()` ou `goHome()` conforme solicitado pelo usuário.
   - *Alternativa descartada:* Checar `onBackInterceptor` manualmente dentro de `AppNav.home` chamando `tree.goBack()` — como demonstrado na auditoria, se o usuário estiver em `ViaNode` e segurar Voltar para ir ao Início, `tree.goBack()` voltaria apenas para `SetorNode` em vez de `HomeNode`.

4. **Interceptação Global do Botão Voltar para `BetterFeedback` Acima do `appNavigatorKey`**:
   - *Decisão:* Registrar um `BackButtonListener` dentro da subárvore de `BetterFeedback` envolvendo o `MaterialApp` em `main.dart`: quando `SubmitFeedbackUseCase.isFeedbackOpen` for `true`, o listener chama `BetterFeedback.of(ctx).hide()` e retorna `Future.value(true)` (consumindo o evento na `RootBackButtonDispatcher` antes do `ChildBackButtonDispatcher` / `Navigator` de `appNavigatorKey`), mantendo qualquer `DialogRoute` ou `ModalBottomSheetRoute` aberta por baixo.

5. **Identidade Completa de `MapasCarrosselNode` e Poda Cirúrgica em `ArvoreNavegacao`**:
   - *Decisão:* `MapasCarrosselNode.toString()` passa a concatenar `m.mapaCaminhoImagem` completo e o UID/nome da via em foco quando presente; `isSameNode` passa a exigir igualdade também do contexto do `parent` imediato (ou `viaFoco`), impedindo que `Setor -> Mapa -> Via -> Mapa` colapse o `ViaNode` intermediário.
   - Em `ArvoreNavegacao`, adicionamos `podarNoInvalido(bool Function(NavNode) predicado)` que reconstrói a linhagem ativa removendo apenas os nós que satisfazem o predicado (ou recuando ao ancestral válido mais próximo sem tocar em nós globais independentes no topo), utilizado por `PageListenableBuilder` junto a um mapa estático/compartilhado de `Future<Croqui?>` em voo por `cragId`.

6. **Utilitário Puro `matematica_layout_segura.dart` + Despachante Supervisionado `dispararSemAguardar`**:
   - *Decisão:* Centralizar em `lib/utils/matematica_layout_segura.dart` as funções/extensões `clampSeguro(double min, double max)` e `clampInteiroSeguro(int min, int max)` (tratando `NaN`, `±Infinity` e `max < min` sem lançar `ArgumentError`) e `dispararSemAguardar(Future<Object?> futuro, {required String contexto, bool classificarRede = false})` (encaminhando falhas para `AppLogger.instance.logFalhaSyncOuDownload` ou `logError`). Isso mantém as views e ViewModels declarativos e permite testar 100% das bordas matemáticas isoladamente (Princípio II e VI).

## Risks / Trade-offs

- **[Conflito textual com a migração `slang` em rascunho (`aresta_app#92`)]** → Minimizar novas strings literais de interface: reutilizar chaves existentes em `ChaveTexto` (`tradutor_app.dart`) ou concentrar as poucas chaves novas do modal de confirmação de prévia em entradas atômicas e bem delimitadas nos 5 dicionários vigentes, mantendo os demais arquivos focados em lógica de navegação, ciclo de vida e matemática.
- **[Deduplicação excessiva em `GerenciadorDeepLinks` bloqueando reabertura legítima do mesmo link]** → Separar a flag booleana `_linkColdStartConsumido` (sem expiração de 2 segundos para impedir reprocessamento do `getInitialLink()` após tela de Termos demorada) da janela curta de 2 segundos usada apenas para eventos duplicados consecutivos do `uriLinkStream` do SO.
- **[Empilhamento da base Onda 2 sobre a branch da Onda 1 (`#80`)]** → A branch `feat/pea-0018-onda-2-navegacao-ciclo-vida-layout` parte do topo atualizado da `#80` (já mesclado com `origin/main`), permitindo desenvolver sem perder `ValidadorCaminhoConfinado` e `RedatorEventosSentry`, e fazer rebase/merge trivial sobre `main` assim que `#80` for integrada.

## Migration Plan

1. Validar todos os artefatos deste OpenSpec (`openspec validate "blindagem-onda-2-navegacao-ciclo-vida-layout" --strict`).
2. Implementar cada grupo funcional em TDD estrito (*Red-Green-Refactor*, espelhamento 1:1 `*_test.dart`, zero mocks internos e 100% de cobertura LCOV nos módulos novos/alterados).
3. Executar `flutter analyze --fatal-infos --fatal-warnings` e a suíte integral `flutter test` em `frontend/`.
4. Realizar commits atômicos em português com acentuação correta e assinatura DCO (`git commit -s`), e abrir o Pull Request da Onda 2 vinculado à `PEA-0018` após o merge da `#80`.
