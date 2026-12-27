# Design

## Context

Conforme detalhado em `proposal.md` e na **`PEA-0029`** (`frontend/lib/aresta_api/peas/PEA-0029-padronizacao-feedback-e-fechamento-ios.md` e `peas/anexos/PEA-0029-anexo-tecnico.md`), o aplicativo possui:
- **29 arquivos** em `frontend/lib/pages/`, além de rotas imperativas `MaterialPageRoute` fora de `lib/pages/` (como a rota de **Busca Global** em `lib/view/function_library/funcoes_home.dart:369-388`);
- **16 superfícies de painel modal deslizante**: 15 módulos invocando `showModalBottomSheet` (3 deles com 2 chamadas no mesmo arquivo: `dialogos_hub_perfil.dart`, `modais_edicao_interacao_via.dart` e `modais_documentos_legais.dart`) + 1 rota declarativa `ModalBottomSheetPage` (`TextNode` em `lib/navigation/construtor_view_arvore.dart:261-433`);
- **14 `TextField`s** distribuídos em `frontend/lib/`.

Restrições arquiteturais inegociáveis (`AGENTS.md` + `isolamento_mvvm_modulos_test.dart`):
- **Teto modular de `650` linhas e espelhamento 1:1**: `dialogos_hub_perfil.dart` já possui `646` linhas e `excluir_conta.dart` possui `625` linhas; toda adição deve respeitar `<= 650` linhas e criar `_test.dart` espelhado para qualquer novo módulo em `lib/`.
- **Dumb UI / MVVM, zero `services/` em UI, zero `static` mutável em UI e zero `catch (_) {}` silenciosos**.
- **`useRootNavigator: true` em 100% dos `showModalBottomSheet`**, uso exclusivo de `mounted` dentro de `State<T>`, fallback `appNavigatorKey.currentContext` em callbacks assíncronos pós-modal e conformidade estrita RTL/`slang` sem `letterSpacing`.

## Goals / Non-Goals

**Goals:**
- Extrair `CabecalhoModalAresta` (`lib/widgets/bottom_sheets/cabecalho_modal_aresta.dart`) fora da área rolável com botão de voltar/fechar `>= 48x48 dp` e dica localizada.
- Garantir cabeçalho fixo fora do scroll e controle explícito de saída (`>= 48x48 dp`) em **100% dos 16 painéis modais deslizantes** (incluindo `TextNode` / `ModalBottomSheetPage` e os modais existentes cujo cabeçalho hoje rola junto com o conteúdo).
- Configurar `onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus()` em **100% dos 14 `TextField`s** do aplicativo sem perda de rascunho.
- Restaurar `buildFeedbackButton` em `ViaPage`, `BarraTopoLogin`, rota de Busca Global (`funcoes_home.dart`), `PaginaExcluirConta` e `ModalFiltrosOrdenacaoExplorar`, garantindo isolamento estrito do modo neutro `"app"` mesmo quando navegados a partir de um `ViaNode`/`PicoNode`.
- Blindar permanentemente todas as páginas, rotas `MaterialPageRoute` e invocações individuais de `showModalBottomSheet` / `ModalBottomSheetPage` em `conformidade_feedback_e_fechamento_ios_test.dart` sem brechas de `Navigator.pop` genérico.

**Non-Goals:**
- Alterar o servidor de recebimento de feedbacks, o contrato `openapi/feedback.yaml` ou a organização das abas principais (`PEA-0014`).

## Decisions

1. **Contrato declarativo de `CabecalhoModalAresta` fixo fora da área rolável**:
   - Renderiza alça superior opcional (`36x4 dp`, `ashGrey` 40%) e `Row` direcional com `leading` opcional, `Expanded` (`titulo` + `subtitulo` opcional com `TextOverflow.ellipsis`), `acoes` opcionais e `IconButton` explícito de voltar/fechar (`Icons.close_rounded` ou `Icons.arrow_back_rounded`), `constraints: const BoxConstraints(minWidth: 48, minHeight: 48)`, `key: chaveBotaoFechar`, `tooltip` localizado (`context.textos.comum.voltar` / `context.textos.comum.fechar`) e `onPressed: aoFechar ?? () => Navigator.of(context).maybePop()`.
   - Aplicado fora do `SingleChildScrollView` / `ListView` tanto nos formulários e modais da `PEA-0029` (`ModalRegistroCadena`, `exibirModalConfirmacaoAlertaVia`, `_FormularioAlertaViaSheet`, `_FormularioEditarComentarioVia`, seletor de clubes, `ModalDadosPrivacidade`, `ModalFiltrosOrdenacaoExplorar`) quanto nos painéis existentes cujo cabeçalho antes rolava junto com o corpo:
     - `TextNode` em `construtor_view_arvore.dart:261-433`: `DraggableScrollableSheet` passa a retornar `Column` com `CabecalhoModalAresta` fixo no topo (`aoFechar: () => AppNav.back(context)`, `acoes: [buildFeedbackButton(...)]`) + `Expanded(child: ListView(controller: scrollController, ...))`;
     - `ModalCroquiSemConexao`, `ModalBetaAberto` (eliminando também o `Text` sem `Expanded` na `Row`), `ModalCompartilhamentoEntidade`, `ModalDocumentoLegalMarkdown` e `ModalConfirmacaoSaida` (onde o botão `X` permite cancelar um gesto Voltar acidental mantendo o escalador dentro do croqui online).
   - Nos demais modais compactos (`PainelFiltrosIndice`, `_showPrivacyPolicy` em `termos_de_uso.dart`, `exibirModalPicoMapa`, `FolhaEstimativaViagemPico` e `showLinkOverlay`), garantimos `IconButton(Icons.close_rounded)` no topo com `BoxConstraints(minWidth: 48, minHeight: 48)` e `tooltip: context.textos.comum.fechar`, eliminando qualquer necessidade de allowlist de exceção para *bottom sheets*.

2. **Fatiamento modular para respeitar o limite rígido de `650` linhas (`BLOQUEANTE 1`)**:
   - Extrair `exibirModalDadosPrivacidade` e `ModalDadosPrivacidade` de `lib/widgets/perfil/dialogos_hub_perfil.dart` (`646` linhas atuais) para `lib/widgets/perfil/modal_dados_privacidade.dart` (~165 linhas) com re-export em `dialogos_hub_perfil.dart` e novo teste espelhado 1:1 `test/widgets/perfil/modal_dados_privacidade_test.dart`. Assim `dialogos_hub_perfil.dart` cai para ~500 linhas mesmo após receber `CabecalhoModalAresta`, `useRootNavigator: true` e `onTapOutside`.
   - Em `lib/pages/excluir_conta.dart` (`625` linhas atuais), manter a adição enxuta (`actions` na `AppBar` + `onTapOutside` no `TextField`, ~6 linhas líquidas -> ~631 linhas, com margem segura abaixo de `650`).

3. **Resolução contextual vs neutra de `cragId` sem atravessar nós globais (`BLOQUEANTE 2` + `SUGESTÃO 4`)**:
   - Em `NavNode` (`no_navegacao.dart:55`), todos os nós contextualizados a um pico (`PicoContextNode`, `TextNode`, `MapasCarrosselNode`, `ControlesNode`) já expõem `cragIdAssociado`, enquanto todos os nós globais neutros (`LoginNode`, `PerfilNode`, `SettingsNode`, `CadernetaNode`, `MeusCroquisNode`, `ComunidadeNode`, `SobreTimeNode`, `BrowseNode`, `HomeNode`, `MapaGlobalNode`, `EstatisticasClimaNode`) retornam `cragIdAssociado == null`.
   - Refatorar `obterCragIdAtivoNaArvore` / `CustomStringFeedback._obterCragIdAtivo` (`lib/widgets/feedback/construtor_feedback_usuario.dart`) e `FeedbackMetadataCollector.collect` (`lib/services/feedback/feedback_metadata_collector.dart`) para:
     1. Remover os blocos `try { ... } catch (_) {}` silenciosos (Regra do Escoteiro, Princípios VII e VIII);
     2. Verificar primeiro se há override de superfície imperativa neutra ativa (`GerenciadorFeedbackSheet.modoNeutroForcado`, acionado por `buildFeedbackButton(context, forcarModoNeutroApp: true)` em rotas/modais neutros empilhados no `rootNavigator` — `PaginaExcluirConta`, `ModalFiltrosOrdenacaoExplorar`, rota de Busca Global, `ModalDocumentoLegalMarkdown` e modal de privacidade de `TermsOfUsePage` — e limpo automaticamente ao ocultar/submeter/descartar a folha de feedback);
     3. Caso não esteja em modo neutro forçado, ler diretamente o nó folha ativo `atual = treeController.currentNode`: resolver `atual is ControlesNode ? (atual.cragId ?? atual.parent?.cragIdAssociado) : atual.cragIdAssociado`, **jamais** subindo para `parent` quando `atual` for um nó global neutro como `LoginNode` ou `PerfilNode`.

4. **Desfoco ergonômico em 100% dos 14 `TextField`s (`SUGESTÃO 1`)**:
   - Aplicar `onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus()` (ou manter `onTapUpOutside` já existente em `BarraBuscaFiltrosExplorar`) em todos os `TextField`s restantes de `lib/`: `CampoNotasPrivadasAscensao`, `SecaoContribuicaoPublicaAscensao`, `_FormularioAlertaViaSheet`, `_FormularioEditarComentarioVia`, seletor de clubes + `campo_editar_perfil_nome` + `campo_clube_outro_perfil` em `dialogos_hub_perfil.dart`, `campo_login_email` + `campo_login_codigo_otp` em `componentes_login.dart`, `campo_confirmacao_exclusao_conta` em `excluir_conta.dart`, `busca_global.dart`, `construtor_feedback_usuario.dart` e `dialogo_conexao_editor.dart`.

5. **Guarda arquitetural sem falsos-negativos em CI (`BLOQUEANTE 5`)**:
   - `test/architecture/conformidade_feedback_e_fechamento_ios_test.dart` implementará três auditorias estritas:
     1. **Cobertura transitiva de `buildFeedbackButton` em páginas e rotas `MaterialPageRoute`**:
        - Verifica primeiro que cada componente de barra compartilhada aceito (`buildCommonAppBar`, `CabecalhoSliverExploracaoCroqui`, `AppBarHomeAresta`, `BarraBuscaFiltrosExplorar`, `BarraTopoLogin`) realmente invoca `buildFeedbackButton(` em seu código-fonte (e, para `home.dart`, segue `buildHomeBody` em `funcoes_home.dart` até `AppBarHomeAresta`);
        - Exige `buildFeedbackButton` (direto ou via essas barras verificadas) em 100% de `lib/pages/**/*.dart` (allowlist restrita a `tela_splash_inicial.dart`, `tela_migracao_banco.dart`, `conta_exclusao_agendada.dart` e o typedef `perfil.dart`) e em toda rota `MaterialPageRoute` fora de `lib/pages/` (allowlist restrita apenas à tela de bloqueio forçado de debug `AppVersionHardBlockScreen` em `cartao_modo_editor_configuracoes.dart`).
     2. **Auditoria por invocação de `showModalBottomSheet` e proibição de sheets não padronizados**:
        - Extrai o bloco de argumentos de **cada chamada individual** a `showModalBottomSheet` em `lib/` e exige `useRootNavigator: true` em todas as chamadas (detectando violações mesmo em arquivos com 2 chamadas);
        - Proíbe `showBottomSheet(` e `showCupertinoModalPopup(` não padronizados.
     3. **Saída explícita de topo em 100% dos painéis modais (`showModalBottomSheet` + `ModalBottomSheetPage`)**:
        - Exige que todo arquivo que constrói `showModalBottomSheet` ou `ModalBottomSheetPage` (`construtor_view_arvore.dart`) utilize `CabecalhoModalAresta` ou `IconButton` explícito com `Icons.close` / `Icons.close_rounded` (sem aceitar `Navigator.pop` genérico de botões `"Salvar"`/`"Enviar"` e **sem allowlist de exceção**, já que 100% dos 16 painéis terão botão explícito de fechar no topo).

## Matriz de Integração Transversal

### 1. Ciclo de Vida Completo de Dados, Navegação e Artefatos
- **Preservação de rascunho e saída segura na árvore**: tocar fora de qualquer um dos 14 `TextField`s apenas retira o foco sem mutar `TextEditingController`s nem ViewModels. Tocar no botão de fechar encerra apenas a rota modal (`Navigator.maybePop` nos sheets imperativos ou `AppNav.back` em `TextNode` declarativo) sem disparar regressão em cascata na página subjacente. Em `ModalConfirmacaoSaida`, o novo botão `X` fecha apenas o sheet mantendo o escalador no croqui online.
- **Isolamento de contexto na fila offline de feedback**:
  - `ViaNode('serra_cipo')` -> `buildFeedbackButton`: `obterCragIdAtivoNaArvore()` retorna `'serra_cipo'`, folha abre com `216 dp` e `SegmentedButton`, e `FeedbackMetadataCollector` grava `croquiId: 'serra_cipo'`.
  - `ViaNode('serra_cipo') -> LoginNode` (ou `PerfilNode -> PaginaExcluirConta`, ou `GlobalSearch`, ou `ModalFiltrosOrdenacaoExplorar`) -> `buildFeedbackButton`: `obterCragIdAtivoNaArvore()` e `FeedbackMetadataCollector` retornam `null`, folha abre com `168 dp` sem `SegmentedButton` e categoriza como `"app"`. Reset de `modoNeutroForcado` ocorre deterministicamente em `SubmitFeedbackUseCase.execute` e no listener de fechamento/descarte da folha em `FeedbackOrchestrator` / `MyApp`.

### 2. Ergonomia, RTL, Acessibilidade e Orçamento de Meio Frame (`< 4 ms`)
- **Orçamento de UI**: zero I/O síncrono, componentes `O(1)` (`< 0.2 ms`).
- **`ViaPage` em `320 px` e 9 idiomas (`SUGESTÃO 3`)**: `AppBar` com `centerTitle: false`, `titleSpacing: 4`, título com `maxLines: 1` + `TextOverflow.ellipsis` e 3 `IconButton`s de `48x48 dp` deixa `~112 dp` livres para o título em telas de `320 px` sem overflow em `pt-BR`, `de`, `ar` (RTL) e `ja`.
- **RTL e `State.mounted`**: `EdgeInsetsDirectional` / `AlignmentDirectional` em todos os novos widgets, zero `letterSpacing` e uso exclusivo de `mounted` em subclasses de `State<T>`.

### 3. Verificação Ponta a Ponta e Harnesses do Repositório (`Caos` e `Smoke CI`)
- **Jornadas E2E reais**:
  1. `TreeNavigationWrapper` em `ViaNode` + `BetterFeedback` real: abertura contextual com `SegmentedButton`, submissão offline na fila com `croquiId` correto, e abertura/desfoco/fechamento de `ModalRegistroCadena` via `btn_fechar_modal_registro_cadena`;
  2. `TreeNavigationWrapper` navegando `ViaNode -> LoginNode` + `BetterFeedback` real: abertura neutra sem `SegmentedButton` e submissão categorizada como `"app"`.
- **Harnesses `ExecutorJornadaSmoke` e `MotorRoboCaotico`**: preservação integral de todas as `Key`s consumidas pelo Smoke CI e execução completa de `test/services/smoke_ci/` e `test/caos/`.

## Risks / Trade-offs

- **[Risk] Estado `modoNeutroForcado` permanecer preso caso o usuário abra o feedback de uma rota imperativa neutra e descarte a folha pelo botão Voltar** → Mitigation: resetar `GerenciadorFeedbackSheet.definirModoNeutroForcado(false)` tanto em `SubmitFeedbackUseCase.execute` quanto no listener de fechamento/cancelamento do `BetterFeedback` (e ao iniciar cada clique em `buildFeedbackButton` com o valor explícito `forcarModoNeutroApp` daquele botão).
- **[Risk] Rolagem de `DraggableScrollableSheet` em `TextNode` perder acoplamento com o gesto de arraste ao separar `CabecalhoModalAresta` do `ListView`** → Mitigation: manter o `ListView(controller: scrollController)` dentro de `Expanded` abaixo do cabeçalho compacto, preservando a rolagem fluida do documento Markdown enquanto o botão `btn_fechar_modal_texto_arvore` oferece fechamento imediato em 1 toque no iOS.
