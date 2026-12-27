# Tasks

## 1. Componente Compartilhado `CabecalhoModalAresta`

- [x] 1.1 Criar em TDD `frontend/lib/widgets/bottom_sheets/cabecalho_modal_aresta.dart` e `frontend/test/widgets/bottom_sheets/cabecalho_modal_aresta_test.dart` (alça `36x4 dp`, `leading` opcional, `titulo`/`subtitulo` com `Expanded` e truncamento seguro, `acoes` opcionais e botão de voltar/fechar com alvo mínimo `48x48 dp`, dica localizada e suporte RTL), atualizando `frontend/lib/widgets/README.md` e validando com `flutter test test/widgets/bottom_sheets/cabecalho_modal_aresta_test.dart`.

## 2. Padronização dos 16 Painéis Modais Deslizantes e dos 14 `TextField`s no iOS

- [x] 2.1 Integrar `CabecalhoModalAresta` fixo fora do `SingleChildScrollView` em `ModalRegistroCadena` (`Key('btn_fechar_modal_registro_cadena')`) e `onTapOutside` de desfoco sem perda de rascunho em `CampoNotasPrivadasAscensao` e `SecaoContribuicaoPublicaAscensao`, validando com `flutter test test/widgets/caderneta/`.
- [x] 2.2 Integrar `CabecalhoModalAresta` fixo fora do scroll e desfoco `onTapOutside` nos modais de via (`exibirModalConfirmacaoAlertaVia` com `Key('btn_fechar_modal_inspecao_alerta')`, `_FormularioAlertaViaSheet` com `Key('btn_fechar_modal_alerta_via')` e `_FormularioEditarComentarioVia` com `Key('btn_fechar_modal_editar_comentario_via')`), validando com `flutter test test/widgets/via/bolha_alerta_seguranca_via_test.dart test/widgets/via/modais_edicao_interacao_via_test.dart`.
- [x] 2.3 Extrair `ModalDadosPrivacidade` para `frontend/lib/widgets/perfil/modal_dados_privacidade.dart` + `frontend/test/widgets/perfil/modal_dados_privacidade_test.dart` (mantendo `dialogos_hub_perfil.dart` `<= 650` linhas com re-export) com `CabecalhoModalAresta` (`Key('btn_fechar_modal_dados_privacidade')`), e integrar `CabecalhoModalAresta` (`Key('btn_fechar_seletor_clube_perfil')`), `useRootNavigator: true` e `onTapOutside` nos 3 `TextField`s de `dialogos_hub_perfil.dart`, validando com `flutter test test/widgets/perfil/`.
- [x] 2.4 Padronizar cabeçalho fixo fora do scroll com botão explícito de fechar (`>= 48x48 dp` e tooltip localizado) nos demais painéis modais do aplicativo (`TextNode` em `construtor_view_arvore.dart` com `Key('btn_fechar_modal_texto_arvore')`, `ModalCroquiSemConexao`, `ModalBetaAberto`, `ModalCompartilhamentoEntidade`, `ModalDocumentoLegalMarkdown`, `ModalConfirmacaoSaida`, `PainelFiltrosIndice`, `_showPrivacyPolicy` em `termos_de_uso.dart`, `exibirModalPicoMapa` em `funcoes_mapa_global.dart`, `FolhaEstimativaViagemPico` e `showLinkOverlay` em `comunidade_functions.dart`), além de `onTapOutside` em `dialogo_conexao_editor.dart`, validando com os respectivos `_test.dart` espelhados.

## 3. Restauração Contextual e Isolamento Neutro do Botão de Feedback

- [x] 3.1 Isolar a resolução de `cragId` ativo pelo `cragIdAssociado` do nó folha atual sem atravessar nós globais neutros (`LoginNode`, `PerfilNode`, etc.), remover `catch (_) {}` silenciosos e adicionar suporte a `forcarModoNeutroApp` + `onTapOutside` em `construtor_feedback_usuario.dart`, `feedback_metadata_collector.dart` e `biblioteca_funcoes_comuns.dart`, validando com `flutter test test/widgets/feedback/ test/services/feedback/ test/view/function_library/biblioteca_funcoes_comuns_test.dart`.
- [x] 3.2 Adicionar `buildFeedbackButton` em `ViaPage` (`centerTitle: false`, `titleSpacing: 4` em `lib/pages/via.dart`), cobrindo em `test/pages/via_test.dart` a jornada E2E real com `TreeNavigationWrapper` + `BetterFeedback` (modo contextual `"Sobre o Croqui"` vs `"Sobre o App"` e fila offline) e ausência de overflow em `320 px` nos idiomas `pt-BR`, `de`, `ar` (RTL) e `ja`, validando com `flutter test test/pages/via_test.dart`.
- [x] 3.3 Adicionar `buildFeedbackButton` e `onTapOutside` em `BarraTopoLogin`/`CartaoCodigoEmailLogin` (`componentes_login.dart`), na rota de Busca Global (`funcoes_home.dart` + `busca_global.dart`), em `PaginaExcluirConta` (`excluir_conta.dart` mantendo `<= 650` linhas) e no `CabecalhoModalAresta` de `ModalFiltrosOrdenacaoExplorar` (`Key('btn_fechar_filtros_explorar')`), cobrindo também a jornada `ViaNode -> LoginNode -> buildFeedbackButton` em modo neutro sem `SegmentedButton`, validando com `flutter test test/widgets/autenticacao/componentes_login_test.dart test/pages/login_test.dart test/view/function_library/funcoes_home_test.dart test/widgets/busca_global_test.dart test/pages/excluir_conta_test.dart test/widgets/explorar/modal_filtros_ordenacao_explorar_test.dart`.

## 4. Guarda Arquitetural em CI e Verificação Integrada de Harnesses

- [x] 4.1 Criar `frontend/test/architecture/conformidade_feedback_e_fechamento_ios_test.dart` auditando transitivamente 100% de `lib/pages/**/*.dart` e toda `MaterialPageRoute` fora de `lib/pages/` quanto a `buildFeedbackButton`, e auditando por invocação 100% dos `showModalBottomSheet` (`useRootNavigator: true`), proibindo `showBottomSheet`/`showCupertinoModalPopup` avulsos e exigindo `CabecalhoModalAresta` ou `IconButton` explícito de fechar em 100% dos 16 painéis modais (`showModalBottomSheet` + `ModalBottomSheetPage`, sem aceitar `Navigator.pop` genérico), validando com `flutter test test/architecture/`.
- [x] 4.2 Validar integração completa com os harnesses de Smoke CI e Robô Caótico (`test/services/smoke_ci/`, `test/caos/` e suíte completa `flutter test --coverage`), `flutter analyze --fatal-infos --fatal-warnings` com zero avisos e 100% de cobertura LCOV no diff da branch.

## Workflow follow-up

- Submeter implementação ao Portão 2 de revisão adversarial via Swarm conforme `implementar-pea`.
- Arquivar a mudança OpenSpec sincronizando as delta specs em `openspec/specs/`.
- Realizar commits atômicos assinados com DCO (`git commit -s`) e abrir Pull Request referenciando `PEA-0029`.
