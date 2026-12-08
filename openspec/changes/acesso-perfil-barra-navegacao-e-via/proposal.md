# Proposal

## Why

Atualmente, o único ponto de entrada para o Hub de Perfil, Caderneta Esportiva e Configurações do aplicativo é o botão `Icons.person_outline` (`btn_home_perfil`) no canto superior direito da `HomePage` (`ArestaHomeAppBar`). Quando o escalador está navegando nas abas `Explorar`, `Meus Croquis` ou `Comunidade`, ou quando acaba de registrar uma ascensão na `ViaPage`, não há acesso ergonômico direto ao Perfil, à Caderneta ou às Configurações sem retornar à aba inicial e alcançar o topo direito da tela.

> **Governança PEA**: Dispensa PEA (refatoração/reorganização de pontos de entrada de navegação existentes no cliente sem alteração de contratos compartilhados `.proto`/`.sql`, conforme orientação explícita do mantenedor).

## What Changes

- **5ª Aba `Perfil` na Barra de Navegação Inferior (`buildPrimaryBottomNav` e `TreeNavigationWrapper`)**:
  - Expandir a barra inferior principal de 4 para 5 destinos fixos: `Início`, `Explorar`, `Croquis`, `Comunidade` e `Perfil`.
  - Encurtar o rótulo da 3ª aba (`ChaveTexto.navMeusCroquis`) nos cinco idiomas (`PT: 'CROQUIS'`, `EN: 'TOPOS'`, `ES: 'CROQUIS'`, `DE: 'TOPOS'`, `NL: "TOPO'S"`) para evitar truncamento em telas estreitas de 360dp com 5 abas.
  - Exibir ícone dinâmico na 5ª aba (`Key('btn_nav_perfil')`): avatar circular `24×24` do escalador autenticado quando houver foto válida (com anel de destaque terracota quando selecionado) ou ícone `person_outline` / `person_rounded` quando sem foto ou desautenticado.
  - Quando o escalador estiver **autenticado**, selecionar a 5ª aba exibe `HubPerfilCadernetaPage` integrada ao `IndexedStack` raiz (`PerfilNode`) mantendo a barra inferior visível e destacada.
  - Quando o escalador estiver **desautenticado**, tocar na 5ª aba aciona `AppNav.abrirPerfilOuLogin`, empilhando `LoginNode` sobre a aba base ativa (preservando o botão já existente *"Abrir configurações do app"* na tela de login para acesso direto às Configurações sem conta).
  - Adicionar atalho por **toque longo (`onLongPress`)** no ícone da 5ª aba (`Perfil`) para abrir diretamente `SettingsNode` (`Configurações`), independentemente do estado de autenticação.
- **Remoção do Botão Redundante no Topo Direito da `HomePage`**:
  - Remover `btn_home_perfil`, `onProfile` e `_executarPerfil` de `ArestaHomeAppBar` (`frontend/lib/widgets/app_bar_home_aresta.dart`), uniformizando os cabeçalhos das abas principais (`Sincronizar` + `Feedback`) e migrando a jornada automatizada de Smoke CI (`executor_jornada_smoke.dart`) para `btn_nav_perfil`.
- **Atalho Contextual `"Ver na Caderneta"` na `ViaPage`**:
  - Exibir atalho clicável `"Ver na caderneta"` (`Key('btn_ver_caderneta_via')`) no cartão de resumo de ascensão pessoal na `ViaPage` (`CorpoDetalhesVia` em `via_functions.dart` e `SecaoCadernetaVia` em `secao_caderneta_via.dart`, além de `SnackBarAction` no toast de `SecaoCadernetaVia`), navegando diretamente para `CadernetaNode` via `AppNav.toCaderneta(context)`.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capability necessária -->

### Modified Capabilities
- `navigation`: Atualiza a barra inferior primária para 5 destinos (`Início`, `Explorar`, `Croquis`, `Comunidade`, `Perfil`) com roteamento condicional autenticado/desautenticado, atalho de toque longo para Configurações, remoção do botão redundante no topo da Home e atalho contextual para a Caderneta na `ViaPage`.
- `autenticacao-escalador`: Atualiza o ponto de entrada principal de autenticação/perfil do topo da tela inicial (`btn_home_perfil`) para a 5ª aba da barra de navegação inferior (`btn_nav_perfil`).

## Impact

- **Código Frontend Afetado**:
  - `frontend/lib/idioma/modelo_idioma_app.dart` e dicionários (`dicionario_pt.dart`, `dicionario_en.dart`, `dicionario_es.dart`, `dicionario_de.dart`, `dicionario_nl.dart`)
  - `frontend/lib/widgets/navegacao/icone_aba_perfil.dart` (novo componente Dumb UI modular para avatar/ícone e toque longo da aba Perfil)
  - `frontend/lib/view/function_library/biblioteca_funcoes_comuns.dart`
  - `frontend/lib/navigation/wrapper_navegacao_arvore.dart`
  - `frontend/lib/widgets/app_bar_home_aresta.dart`
  - `frontend/lib/view/function_library/via_functions.dart` e `frontend/lib/widgets/caderneta/secao_caderneta_via.dart`
  - `frontend/lib/services/smoke_ci/executor_jornada_smoke.dart`
- **Suíte de Testes (`frontend/test/`)**: Criação do teste espelhado `icone_aba_perfil_test.dart` e atualização via TDD dos testes de idiomas, `app_bar_home_aresta_test.dart`, `home_test.dart`, `funcoes_home_test.dart`, `widget_test.dart`, `wrapper_navegacao_arvore_test.dart`, `secao_caderneta_via_test.dart` e `via_test.dart` mantendo 100% de cobertura comportamental.
