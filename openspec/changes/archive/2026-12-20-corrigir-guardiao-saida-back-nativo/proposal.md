# Proposal

## Why

Ao navegar em um croqui online, entrar em qualquer subpágina ou modal interno do mesmo pico (como `Explorar Local` para abrir o link do Google Maps, `Setores`, `Via`, `Regras`, `Comunidade`, `Mapa` ou `Filtros`) e retornar para a `PicoDetailsPage`, o interceptador de saída (`onBackInterceptor`) se autodestrói ao avaliar `staysInSameCroqui == true`. Como o `TreeNavigationWrapper` preserva a instância da página em cache (`_paginasDaPilhaCache`), a `PicoDetailsPage` não remonta e fica permanentemente sem interceptador, fazendo o botão voltar nativo do SO (e o da AppBar) sair direto para a tela anterior sem exibir o `ModalConfirmacaoSaida`.

Além disso, a rota da `PicoDetailsPage` no `Navigator` interno do `TreeNavigationWrapper` não possui `PopScope`, permitindo que gestos nativos (*predictive back* no Android ou *swipe-back* no iOS) removam a página visualmente antes da avaliação do Guardião, e a trava estática booleana `exibiuNestaSessao` nunca reinicia quando o Android mantém a `FlutterEngine` viva em memória por dias via `moveTaskToBack(true)`.

> **Governança PEA:** Dispensa PEA por se tratar de correção de bug (*bugfix*) no comportamento já especificado em `guardiao-navegacao-online`, sem introdução de nova funcionalidade ou alteração de contrato entre processos.

## What Changes

- Preservar `tree.onBackInterceptor` em `PicoDetailsPage` quando o retorno permanecer dentro do mesmo croqui (`staysInSameCroqui == true`), removendo-o apenas quando a página estiver desmontada ou o croqui tiver sido salvo offline (`isDownloaded`).
- Unificar a identificação do croqui associado aos nós da árvore de navegação (`NavNode.cragIdAssociado`) para incluir `PicoContextNode`, `TextNode`, `MapasCarrosselNode` e `ControlesNode` tanto na checagem de permanência no croqui quanto em `TreeNavigationWrapper._sincronizarPicoAbertoId`.
- Restaurar o `onBackInterceptor` anterior no `dispose()` de `SobreTimePage` para não invalidar interceptadores de telas abaixo na pilha.
- Proteger a rota declarativa da `PicoDetailsPage` no `Navigator` interno com `PopScope` reativo (`canPop: _viewModel.isDownloaded`), garantindo que gestos nativos e tentativas de pop direto no `Navigator` interno deleguem ao fluxo do Guardião antes de remover a tela visualmente.
- Evoluir o controle em memória de `ModalConfirmacaoSaida` de booleano permanente para registro de data local da última exibição (1 vez por sessão do aplicativo, com reinício automático ao mudar o dia local mesmo com o processo preservado em RAM via `moveTaskToBack`).
- Adicionar testes comportamentais de regressão em TDD cobrindo retorno de subpágina (`ExplorarLocalPage`) seguido de back nativo (`handlePopRoute`), proteção contra pop direto no `Navigator` interno, restauração de interceptor em `SobreTimePage` e reinício por mudança de dia local.

## Capabilities

### New Capabilities

_(Nenhuma nova capacidade introduzida.)_

### Modified Capabilities

- `guardiao-navegacao-online`: Refinar o requisito `Guardião de Saída (Confirmação ao Sair sem Salvar)` para explicitar a preservação da interceptação após navegação interna em subpáginas/modais do croqui (tanto via back nativo do SO quanto via AppBar e gestos no `Navigator` interno) e definir a frequência de exibição em memória como no máximo 1 vez por sessão do aplicativo com reinício automático ao mudar o dia local.

## Impact

- **Código de produção (`frontend/lib/`)**:
  - `navigation/arvore/no_navegacao.dart` e `navigation/arvore/nos_modais.dart`
  - `navigation/wrapper_navegacao_arvore.dart`
  - `pages/pico.dart` e `pages/sobre_time.dart`
  - `widgets/modal_confirmacao_saida.dart`
- **Testes (`frontend/test/`)**:
  - `navigation/arvore/no_navegacao_test.dart` e `navigation/arvore/nos_modais_test.dart`
  - `navigation/wrapper_navegacao_arvore_test.dart`
  - `pages/pico_test.dart` e `pages/sobre_time_test.dart`
  - `widgets/modal_confirmacao_saida_test.dart`
- **Documentação**:
  - `frontend/lib/pages/README.md` e `frontend/lib/widgets/README.md` (atualização de ciclo de vida do Guardião).
