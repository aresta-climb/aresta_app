# Design

## Context

Conforme aprovado na `PEA-0014` (`peas/PEA-0014-navegacao-quatro-abas-croquis-offline.md`), `TreeNavigationWrapper` mantém atualmente 5 abas primárias em seu `IndexedStack` raiz (`HomeNode`, `BrowseNode`, `MeusCroquisNode`, `ComunidadeNode` e `PerfilNode`). Ao reduzir a barra inferior para 4 abas (`Início`, `Explorar`, `Comunidade` e `Perfil`), `MeusCroquisNode` deixa de ser uma aba base do `IndexedStack` e passa a operar como página empilhada na árvore declarativa (`pushedNodes`), exigindo pontos de entrada ergonômicos e 100% offline tanto para usuários autenticados quanto desautenticados (ver `proposal.md` — *Why*).

## Goals / Non-Goals

**Goals:**
- Reduzir `buildPrimaryBottomNav` e o `IndexedStack` de `TreeNavigationWrapper` para 4 abas (`0: Início`, `1: Explorar`, `2: Comunidade`, `3: Perfil`), mantendo `TickerMode` pausado nas abas inativas/cobertas.
- Renderizar `MeusCroquisPage` declarativamente em `construtor_view_arvore.dart` para qualquer `MeusCroquisNode` empilhado via `AppNav.toMeusCroquis(context)`.
- Garantir descoberta em 1 toque na `HomePage` via `SecaoCroquisSalvosHome` (somente quando `downloadedPicos.isNotEmpty`), além dos atalhos permanentes em `HubPerfilCadernetaPage` e `LoginPage`.
- Preservar arquitetura estrita MVVM / Dumb UI (widgets em `lib/widgets/` e `lib/pages/` sem lógica de domínio ou acesso direto a `services/`), orçamento de meio frame (`< 4ms` a 120fps) e 100% de cobertura comportamental LCOV com espelhamento 1:1.

**Non-Goals:**
- Alterar contratos em `aresta_api` (`proto/`, `sql/`, `openapi/`) ou lógica de persistência/sincronização em disco (`SyncService` / `DatasetRepository`).
- Exibir dados mockados, placeholders vazios na `HomePage` quando não houver croquis salvos ou exigir autenticação para abrir croquis offline.

## Decisions

### 1. Reclassificação de `MeusCroquisNode` de Aba Base para Nó Empilhado
- **Decisão**:
  - Em `TreeNavigationWrapper`:
    - `_ehAbaPrimariaSemPerfil(NavNode? n)` passa a aceitar apenas `HomeNode`, `BrowseNode` e `ComunidadeNode`.
    - Os índices de aba passam a ser: `0` (`HomeNode`), `1` (`BrowseNode`), `2` (`ComunidadeNode`) e `3` (`PerfilNode` autenticado; ou `AppNav.abrirPerfilOuLogin(context)` quando desautenticado).
    - Remover `_meusCroquisViewModel` fixo do `IndexedStack` e construir `MeusCroquisPage` sob demanda em `construtor_view_arvore.dart` (convertendo `MeusCroquisPage` para `StatefulWidget` com `construtorViewModel` + `dispose()` próprio de `MeusCroquisViewModel`, igual a `SettingsPage`, evitando vazamento de listeners em `DatasetRepository.activeDataset`).
  - Em `AppNav` (`funcoes_navegacao.dart`):
    - Adicionar `AppNav.toMeusCroquis(BuildContext context)` que empilha `MeusCroquisNode(ancestral)` sobre o nó atual da árvore (aplicando a mesma regra de salto de `PerfilNode` desautenticado usada em `AppNav.toSettings`).
  ```mermaid
  flowchart TD
      Barra["Barra Inferior (0: Início, 1: Explorar, 2: Comunidade, 3: Perfil)"] --> Home["HomePage (SecaoCroquisSalvosHome condicional)"]
      Barra --> Aba3{"Toque na Aba 3 (Perfil)"}
      Aba3 -- "Autenticado" --> Hub["HubPerfilCadernetaPage (item_menu_meus_croquis_offline)"]
      Aba3 -- "Desautenticado" --> Login["LoginPage (btn_abrir_croquis_offline_login)"]
      Home --> ToCroquis["AppNav.toMeusCroquis(context)"]
      Hub --> ToCroquis
      Login --> ToCroquis
      ToCroquis --> No["MeusCroquisNode(parent) empilhado em Navigator(pages)"]
  ```
- **Racional**: Mantém `MeusCroquisPage` 100% integrada à árvore de navegação (breadcrumbs automáticos no Sentry/Feedback e suporte nativo ao gesto Voltar do Android via `PopScope`), além de liberar memória quando a tela de croquis salvos não está aberta.
- **Alternativa Descartada**: Abrir `MeusCroquisPage` como modal imperativo no `Root Navigator`. Descartado porque `MeusCroquisPage` navega para `PicoNode -> SetorNode -> ViaNode`; empilhá-la como `MeusCroquisNode` permite que o botão Voltar a partir de `PicoNode` retorne deterministicamente para `MeusCroquisPage`.

### 2. Seção Condicional `SecaoCroquisSalvosHome` na `HomePage`
- **Decisão**:
  - Em `HomeViewModel`: expor `List<CardCroquiViewModel> get croquisSalvos` (projetado em memória O(1) a partir de `datasetRepo.activeDataset.value?.downloadedPicos`, reaproveitando `CardCroquiViewModel`) e `bool get possuiCroquisSalvos => croquisSalvos.isNotEmpty`.
  - Criar `frontend/lib/widgets/home/secao_croquis_salvos_home.dart` (com teste 1:1 `secao_croquis_salvos_home_test.dart`): widget Dumb UI posicionado em `buildHomeBody` logo acima de `NearbyCragsCarousel`, exibindo cabeçalho com ícone `Icons.download_done_rounded`, título localizado com contagem (`"SALVOS OFFLINE (N)"`), botão `"VER TODOS ->"` (`Key('btn_home_ver_todos_croquis_salvos')`) e lista horizontal compacta de cartões clicáveis para abrir qualquer guia baixado em 1 toque. Quando `croquisSalvos.isEmpty`, retorna `SizedBox.shrink()`.
- **Racional**: Resolve a descoberta offline imediata no pé da via (inclusive sem GPS ou sem login) sem poluir a tela inicial de quem acabou de instalar o app.

### 3. Atalhos Permanentes em `HubPerfilCadernetaPage` e `LoginPage`
- **Decisão**:
  - Em `HubPerfilCadernetaViewModel`: observar opcionalmente `DatasetRepository.activeDataset` para expor `int get totalCroquisSalvos` de forma reativa, e adicionar em `buildMenuOpcoesHub` o cartão `Key('item_menu_meus_croquis_offline')` logo abaixo de `"Minha caderneta"` com rótulo localizado e badge/subtítulo opcional da quantidade salva.
  - Em `LoginViewModel` e `componentes_login.dart`: adicionar `abrirCroquisOffline()` / `aoAbrirCroquisOffline` e o widget `BotaoAbrirCroquisOfflineLogin` (`Key('btn_abrir_croquis_offline_login')`) imediatamente acima de `BotaoAbrirConfiguracoesLogin` em `LoginPage`.
- **Racional**: Espelha exatamente o padrão já consolidado e testado de `BotaoAbrirConfiguracoesLogin`, garantindo consistência visual e zero acoplamento da UI com repositórios.

### 4. Cabeçalho com `BotaoVoltarComRetornoInicio` e Estado Vazio em `MeusCroquisPage`
- **Decisão**: Adicionar `BotaoVoltarComRetornoInicio` (`Key('btn_voltar_meus_croquis')`) à esquerda do título em `MeusCroquisPage` (acionando `AppNav.back(context)` no toque simples e `AppNav.home(context)` no toque longo) e incluir no estado vazio um `OutlinedButton.icon` (`Key('btn_meus_croquis_ir_explorar')`) que navega para `AppNav.toBrowse(context)` (`BrowseNode(const HomeNode())`).
- **Racional**: Como `MeusCroquisPage` não possui mais a barra inferior visível abaixo dela, o botão Voltar no topo e o CTA de estado vazio evitam becos sem saída de navegação.

## Risks / Trade-offs

- **[Risco] Testes existentes assumindo 5 itens em `BottomNavigationBar` ou `switchTab(2/3/4)`** → Mitigação: Atualizar sistematicamente os índices (`Comunidade`: `3 -> 2`, `Perfil`: `4 -> 3`) em `biblioteca_funcoes_comuns_test.dart`, `wrapper_navegacao_arvore_test.dart`, `widget_test.dart` e `meus_croquis_test.dart` durante a fase Red do TDD.
- **[Risco] Vazamento de listener de `MeusCroquisViewModel` ao empilhar/desempilhar `MeusCroquisNode`** → Mitigação: Gerenciar ciclo de vida de `MeusCroquisViewModel` no `State.dispose()` de `MeusCroquisPage` quando instanciado via `construtorViewModel`, validado por teste dedicado de montagem/desmontagem.
