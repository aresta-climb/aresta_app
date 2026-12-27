# Proposal

## Why

Na experiência real em dispositivos iOS — onde o sistema operacional não oferece botão físico nem barra fixa universal de "Voltar" — escaladores ficam presos em painéis deslizantes com rolagem interna e teclado virtual aberto (como o formulário de **Registrar Ascensão**, formulários de alerta/comentário na via, busca de clube no perfil, modais textuais da árvore `TextNode` e filtros do `Explorar`), pois a lista interna consome o arraste vertical e faltam cabeçalhos fixos fora da área rolável com controle visível de fechamento (`48x48 dp`) e recolhimento natural do teclado ao tocar fora dos campos. Paralelamente, telas críticas que adotaram barras superiores personalizadas — especialmente **`ViaPage`**, **`LoginPage`**, a rota de **Busca Global**, **`PaginaExcluirConta`** e **`ModalFiltrosOrdenacaoExplorar`** — perderam o botão de feedback (`buildFeedbackButton`), além de a resolução atual de `cragId` atravessar nós globais neutros (`LoginNode`, `PerfilNode`) quando empilhados sobre um croqui. Esta mudança implementa integralmente a **`PEA-0029`** aprovada na `main` do `aresta_api`.

## What Changes

- **Novo componente declarativo `CabecalhoModalAresta` (`lib/widgets/bottom_sheets/cabecalho_modal_aresta.dart`)**:
  - Componente puramente visual (Dumb UI, 100% compatível com RTL e sem `letterSpacing`) renderizado fora da área de rolagem (`SingleChildScrollView` / `ListView`) dos painéis modais, contendo alça superior (`36x4 dp`), ícone/elemento líder opcional, título e subtítulo flexíveis com truncamento seguro, ações opcionais à direita (ex.: `"Limpar"` e `buildFeedbackButton`) e botão explícito de voltar/fechar com alvo mínimo `48x48 dp` e dica localizada (`slang`).
- **Padronização integral dos 16 painéis modais deslizantes (`15` `showModalBottomSheet` + `1` `ModalBottomSheetPage` de `TextNode`) e 100% dos `TextField`s no iOS**:
  - Aplicação de `CabecalhoModalAresta` fixo fora da área rolável em:
    - `ModalRegistroCadena` (`Key('btn_fechar_modal_registro_cadena')`),
    - `exibirModalConfirmacaoAlertaVia` (`Key('btn_fechar_modal_inspecao_alerta')`),
    - `_FormularioAlertaViaSheet` (`Key('btn_fechar_modal_alerta_via')`) e `_FormularioEditarComentarioVia` (`Key('btn_fechar_modal_editar_comentario_via')`),
    - Seletor pesquisável de clubes (`Key('btn_fechar_seletor_clube_perfil')`, adicionando `useRootNavigator: true`) em `dialogos_hub_perfil.dart`,
    - `ModalDadosPrivacidade` (`Key('btn_fechar_modal_dados_privacidade')`), extraído modularmente para `lib/widgets/perfil/modal_dados_privacidade.dart` (re-exportado por `dialogos_hub_perfil.dart`) respeitando o teto de `650` linhas,
    - `ModalFiltrosOrdenacaoExplorar` (`Key('btn_fechar_filtros_explorar')`),
    - `TextNode` / `construirPaginaModalParaNo` em `lib/navigation/construtor_view_arvore.dart` (`Key('btn_fechar_modal_texto_arvore')` acima do `ListView` do `DraggableScrollableSheet`),
    - `ModalCroquiSemConexao`, `ModalBetaAberto` (corrigindo também o título sem `Expanded`), `ModalCompartilhamentoEntidade`, `ModalDocumentoLegalMarkdown` e `ModalConfirmacaoSaida` (permitindo cancelar um "Voltar" acidental no iOS permanecendo no croqui).
  - Alinhamento de alvo mínimo `48x48 dp` e dica localizada nos controles de fechar de `PainelFiltrosIndice`, `_showPrivacyPolicy` em `termos_de_uso.dart`, `exibirModalPicoMapa` (`funcoes_mapa_global.dart`), `FolhaEstimativaViagemPico` e `showLinkOverlay` (`comunidade_functions.dart`).
  - Recolhimento ergonômico do teclado ao tocar fora (`onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus()`) em **100% dos 14 `TextField`s** de `frontend/lib/`, preservando integralmente o rascunho digitado.
- **Restauração contextual e isolamento neutro do botão de feedback (`buildFeedbackButton`)**:
  - `ViaPage` (`lib/pages/via.dart`): inclusão de `buildFeedbackButton` em `AppBar.actions` (`centerTitle: false`, `titleSpacing: 4`) ao lado de alerta e compartilhamento, sem overflow em `320 px` nos 9 idiomas (incluindo RTL).
  - `LoginPage` (`BarraTopoLogin`), rota de Busca Global (`funcoes_home.dart`), `PaginaExcluirConta` (`excluir_conta.dart`, mantendo `<= 650` linhas) e `ModalFiltrosOrdenacaoExplorar`: inclusão de `buildFeedbackButton` abrindo garantidamente em modo neutro (`"app"`).
  - Isolamento estrito de `cragId` ativo em `construtor_feedback_usuario.dart` e `feedback_metadata_collector.dart`: resolução direta pelo `cragIdAssociado` do nó folha ativo (sem atravessar ancestrais quando o nó atual for global/neutro como `LoginNode` ou `PerfilNode`, eliminando também `catch (_) {}` silenciosos) + suporte a `forcarModoNeutroApp: true` para rotas/modais imperativos neutros sobrepostos no `rootNavigator`.
- **Guarda arquitetural sem brechas em CI (`test/architecture/conformidade_feedback_e_fechamento_ios_test.dart`)**:
  - Audita transitivamente 100% de `lib/pages/**/*.dart` e toda `MaterialPageRoute` fora de `lib/pages/` quanto à presença real de `buildFeedbackButton`.
  - Audita **cada invocação individual** de `showModalBottomSheet` (exigindo `useRootNavigator: true`), proíbe `showBottomSheet`/`showCupertinoModalPopup` não padronizados, audita `ModalBottomSheetPage` e exige `CabecalhoModalAresta` ou controle explícito de fechar (`Icons.close` / `Icons.close_rounded` / `BotaoVoltarComRetornoInicio`), sem aceitar `Navigator.pop` genérico.

## Capabilities

### New Capabilities
- `ergonomia-modais-e-fechamento-ios`: Cabeçalho fixo padronizado fora da rolagem com botão explícito de voltar/fechar (`48x48 dp`) em todos os painéis modais deslizantes (imperativos e declarativos), recolhimento natural do teclado ao tocar fora em 100% dos campos editáveis e auditoria arquitetural por invocação em CI.

### Modified Capabilities
- `in-app-feedback-categorizacao`: Cobertura obrigatória de `buildFeedbackButton` em páginas e rotas personalizadas (`ViaPage`, `LoginPage`, Busca Global, `PaginaExcluirConta` e `ModalFiltrosOrdenacaoExplorar`) e isolamento estrito de contexto neutro quando nós globais (`LoginNode`, `PerfilNode`) ou rotas imperativas neutras são abertos a partir de um croqui.
- `detalhes-via`: Inclusão do botão contextual de feedback na barra de ações da `ViaPage` com preservação de layout sem estouro horizontal em telas compactas (`320 px`).

## Impact

- **Governança PEA**: Implementa a **`PEA-0029`** aprovada na `main` de `aresta_api` (`peas/PEA-0029-padronizacao-feedback-e-fechamento-ios.md` e `peas/anexos/PEA-0029-anexo-tecnico.md`), sem impacto em contratos Protobuf, OpenAPI ou SQL.
- **Código de Produção (`frontend/lib/`)**:
  - Novos módulos `lib/widgets/bottom_sheets/cabecalho_modal_aresta.dart` e `lib/widgets/perfil/modal_dados_privacidade.dart` (extraído de `dialogos_hub_perfil.dart` para manter todos os arquivos `<= 650` linhas).
  - Atualização de `lib/pages/{via,excluir_conta,termos_de_uso}.dart`, `lib/navigation/construtor_view_arvore.dart`, `lib/view/function_library/{biblioteca_funcoes_comuns,comunidade_functions,funcoes_home}.dart`, `lib/view/function_library/mapa/funcoes_mapa_global.dart`, `lib/services/feedback/feedback_metadata_collector.dart` e `lib/widgets/{busca_global,folha_estimativa_viagem_pico,modal_beta_aberto,modal_confirmacao_saida,painel_filtros_indice,autenticacao/componentes_login,bottom_sheets/modal_croqui_sem_conexao,caderneta/modal_registro_cadena,caderneta/controles_formulario_cadena,caderneta/secao_contribuicao_publica_cadena,compartilhamento/modal_compartilhamento_entidade,comunidade/modais_documentos_legais,configuracoes/dialogo_conexao_editor,explorar/modal_filtros_ordenacao_explorar,feedback/construtor_feedback_usuario,perfil/dialogos_hub_perfil,via/bolha_alerta_seguranca_via,via/modais_edicao_interacao_via}.dart`.
- **Testes e Harnesses (`frontend/test/`)**:
  - Novos testes espelhados 1:1 (`cabecalho_modal_aresta_test.dart`, `modal_dados_privacidade_test.dart`), nova guarda `conformidade_feedback_e_fechamento_ios_test.dart` e cobertura de jornada E2E (`ViaNode -> BetterFeedback`, `ViaNode -> LoginNode -> BetterFeedback` neutro e fechamento/desfoco iOS), além de verificação integral de `Smoke CI` e `Robô Caótico`.
