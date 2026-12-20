# Tasks

## 1. Identificação unificada de contexto de croqui na árvore de navegação

- [x] 1.1 Adicionar testes unitários em `frontend/test/navigation/arvore/no_navegacao_test.dart` e `frontend/test/navigation/arvore/nos_modais_test.dart` verificando `cragIdAssociado` para nós sem croqui, `PicoContextNode`, `TextNode`, `MapasCarrosselNode` e `ControlesNode`, implementar o getter polimórfico `cragIdAssociado` em `no_navegacao.dart` e `nos_modais.dart`, simplificar `_sincronizarPicoAbertoId` em `wrapper_navegacao_arvore.dart` e validar passando `flutter test test/navigation/arvore/no_navegacao_test.dart test/navigation/arvore/nos_modais_test.dart test/navigation/wrapper_navegacao_arvore_test.dart`.

## 2. Controle de sessão por dia local em `ModalConfirmacaoSaida`

- [x] 2.1 Adicionar testes em `frontend/test/widgets/modal_confirmacao_saida_test.dart` cobrindo exibição única no mesmo dia local, reinício automático ao virar o dia local em memória (com relógio injetado) e `exibiuNoDiaAtual`, implementar o controle baseado em data local com relógio injetável em `frontend/lib/widgets/modal_confirmacao_saida.dart`, atualizar `frontend/lib/widgets/README.md` e validar passando `flutter test test/widgets/modal_confirmacao_saida_test.dart`.

## 3. Preservação do interceptador e proteção da rota em `PicoDetailsPage` e `SobreTimePage`

- [x] 3.1 Adicionar testes em `frontend/test/pages/pico_test.dart` e `frontend/test/pages/sobre_time_test.dart` cobrindo: (a) preservação de `onBackInterceptor` após retorno de subpágina/modal do mesmo croqui (`ExplorarLocalNode`, `SetorNode`, `MapasCarrosselNode`, `TextNode`), seguido de interceptação na saída do `PicoNode`; (b) `PopScope` reativo em `PicoDetailsPage` bloqueando `maybePop` no `Navigator` interno em modo online e liberando em modo offline (`isDownloaded == true`); e (c) restauração do `onBackInterceptor` anterior no `dispose()` de `SobreTimePage`. Implementar as correções em `frontend/lib/pages/pico.dart` e `frontend/lib/pages/sobre_time.dart`, atualizar `frontend/lib/pages/README.md` e validar passando `flutter test test/pages/pico_test.dart test/pages/sobre_time_test.dart`.

## 4. Integração ponta a ponta do back nativo, cobertura LCOV e verificação global

- [x] 4.1 Adicionar teste de integração em `frontend/test/navigation/wrapper_navegacao_arvore_test.dart` reproduzindo o fluxo completo `BrowseNode -> PicoNode (online) -> ExplorarLocalNode -> volta para PicoNode -> handlePopRoute() (back nativo)` e verificando que `ModalConfirmacaoSaida` abre mantendo `PicoDetailsPage` montada, e validar também o reinício no dia local seguinte e saída sem modal no mesmo dia via `flutter test test/navigation/wrapper_navegacao_arvore_test.dart`.
- [x] 4.2 Verificar 100% de cobertura comportamental LCOV nos arquivos Dart modificados (`no_navegacao.dart`, `nos_modais.dart`, `wrapper_navegacao_arvore.dart`, `modal_confirmacao_saida.dart`, `pico.dart`, `sobre_time.dart`), executar `flutter analyze --fatal-infos --fatal-warnings` e executar a suíte completa `flutter test` sem falhas ou avisos.

## Workflow follow-up

- Sincronizar delta spec em `openspec/specs/guardiao-navegacao-online/spec.md`, validar com `openspec validate --specs` e arquivar a mudança em `openspec/changes/archive/`.
- Commitar com assinatura DCO (`git commit -s`), publicar a branch `fix/guardiao-saida-back-nativo`, abrir Pull Request no GitHub, aguardar validação do CI e realizar o merge na `main`.
