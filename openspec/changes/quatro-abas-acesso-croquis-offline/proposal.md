# Proposal

## Why

A barra de navegação inferior principal do aplicativo possui atualmente 5 abas simultâneas (`Início`, `Explorar`, `Croquis`, `Comunidade` e `Perfil`), o que comprime os alvos de toque do polegar em telas estreitas e aperta os rótulos traduzidos nos 5 idiomas suportados (especialmente em alemão e holandês). Reduzir a barra inferior para 4 abas principais (`Início`, `Explorar`, `Comunidade` e `Perfil`) melhora a ergonomia e a clareza visual, enquanto distribuir o acesso a `Meus Croquis` em três pontos complementares e 100% offline (seção condicional na tela `Início`, cartão no menu do `Perfil` e botão direto na tela de `Login`) garante descoberta imediata de guias salvos no pé da via com ou sem conta autenticada.

> **Governança PEA**: `PEA-0014` (`Status: Aprovada` em `frontend/lib/aresta_api/peas/PEA-0014-navegacao-quatro-abas-croquis-offline.md`).

## What Changes

- **BREAKING (Navegação Principal) — Barra Inferior Reduzida para 4 Abas (`buildPrimaryBottomNav` e `TreeNavigationWrapper`)**:
  - Reduzir `buildPrimaryBottomNav` de 5 para 4 destinos fixos: `Início` (índice 0), `Explorar` (índice 1), `Comunidade` (índice 2) e `Perfil` (índice 3, mantendo `IconeAbaPerfil` com avatar/ícone dinâmico e toque longo para `SettingsNode`).
  - Remover `MeusCroquisNode` da lista de abas base do `IndexedStack` em `TreeNavigationWrapper` (`_ehAbaPrimariaSemPerfil`), tratando `MeusCroquisNode` como página declarativa empilhada (`pushedNodes`) construída em `construtor_view_arvore.dart` via `AppNav.toMeusCroquis(context)`.
- **Três Pontos de Acesso 100% Offline para `Meus Croquis`**:
  1. **Seção Condicional `"Croquis salvos offline"` na `HomePage` (`SecaoCroquisSalvosHome` + `HomeViewModel`)**:
     - Exibir na tela `Início`, logo acima ou abaixo da busca principal, uma seção horizontal enxuta com os croquis salvos localmente (`downloadedPicos`) e cabeçalho com contador real e atalho `"Ver todos"` (`Key('btn_home_ver_todos_croquis_salvos')` -> `AppNav.toMeusCroquis(context)`).
     - Omitir integralmente a seção quando `downloadedPicos` estiver vazio (`0` croquis baixados), respeitando a proibição absoluta de dados mockados ou placeholders fictícios (Princípio XI do `AGENTS.md`).
  2. **Cartão `"Meus croquis offline"` no Hub de `Perfil` (`HubPerfilCadernetaPage` + `HubPerfilCadernetaViewModel`)**:
     - Adicionar o item de menu `Key('item_menu_meus_croquis_offline')` em `buildMenuOpcoesHub` (posicionado junto a `"Minha caderneta"`), exibindo a contagem real reativa de croquis baixados e navegando via `AppNav.toMeusCroquis(context)`.
  3. **Botão `"Meus croquis offline"` na `LoginPage` (`BotaoAbrirCroquisOfflineLogin` + `LoginViewModel`)**:
     - Adicionar o botão declarativo `Key('btn_abrir_croquis_offline_login')` acima de `BotaoAbrirConfiguracoesLogin` na tela de login sem senha, permitindo que escaladores desautenticados que tocarem na aba `Perfil` acessem `MeusCroquisPage` em 1 toque sem exigir conta ou internet, saltando `PerfilNode` na ida e no retorno (`ArvoreNavegacao.voltar(pularPerfil: true)`).
- **Cabeçalho de Retorno e Estado Vazio Acionável em `MeusCroquisPage`**:
  - Adicionar `BotaoVoltarComRetornoInicio` (`Key('btn_voltar_meus_croquis')`) no cabeçalho de `MeusCroquisPage` para retorno natural na árvore declarativa (toque simples volta um nível; toque longo retorna à `HomeNode`).
  - No estado vazio de `MeusCroquisPage` (`0` guias salvos), incluir botão de ação `"Explorar croquis"` (`Key('btn_meus_croquis_ir_explorar')`) que navega para `BrowseNode(const HomeNode())`.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capability isolada necessária; os comportamentos estendem capabilities existentes -->

### Modified Capabilities
- `navigation`: Reduz a barra de navegação inferior principal de 5 para 4 abas (`Início`, `Explorar`, `Comunidade`, `Perfil`), converte `MeusCroquisNode` em rota empilhada via `AppNav.toMeusCroquis` com `BotaoVoltarComRetornoInicio` e ação de estado vazio, e adiciona os pontos de entrada em `HomePage` (seção condicional quando houver downloads) e `HubPerfilCadernetaPage`.
- `autenticacao-escalador`: Adiciona na `LoginPage` o atalho direto `"Meus croquis offline"` (`btn_abrir_croquis_offline_login`) ao lado de `"Abrir configurações do app"`, garantindo acesso offline aos guias baixados sem conta e saltando `PerfilNode` na árvore.

## Impact

- **Submódulo `aresta_api`**: Atualizado para incluir `peas/PEA-0014-navegacao-quatro-abas-croquis-offline.md` (`Status: Aprovada`).
- **Código Frontend Afetado (`frontend/lib/`)**:
  - `idioma/modelo_idioma_app.dart` e dicionários (`dicionario_pt.dart`, `dicionario_en.dart`, `dicionario_es.dart`, `dicionario_de.dart`, `dicionario_nl.dart`)
  - `navigation/funcoes_navegacao.dart`, `navigation/construtor_view_arvore.dart`, `navigation/wrapper_navegacao_arvore.dart`
  - `view/function_library/biblioteca_funcoes_comuns.dart`, `view/function_library/funcoes_home.dart`, `view/function_library/funcoes_hub_perfil_caderneta.dart`
  - `view/view_models/home_view_model.dart`, `view/view_models/hub_perfil_caderneta_view_model.dart`, `view/view_models/login_view_model.dart`
  - `widgets/home/secao_croquis_salvos_home.dart` (novo widget Dumb UI com teste espelhado 1:1)
  - `widgets/autenticacao/componentes_login.dart`
  - `pages/meus_croquis.dart`, `pages/login.dart`, `pages/hub_perfil_caderneta.dart`
  - Documentação interna (`frontend/README.md`, `frontend/lib/navigation/README.md`, `frontend/lib/pages/README.md`, `frontend/lib/view/README.md`)
- **Suíte de Testes (`frontend/test/`)**: Criação de `test/widgets/home/secao_croquis_salvos_home_test.dart` (1:1) e atualização via TDD com 100% de cobertura comportamental LCOV nos testes de navegação, abas, Home, Login, Perfil, Meus Croquis e idiomas.
