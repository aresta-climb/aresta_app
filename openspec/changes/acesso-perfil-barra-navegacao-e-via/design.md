# Design

## Context

Com a evolução do `HubPerfilCadernetaPage` como central de identidade esportiva, Caderneta pessoal e Configurações (incluindo idioma, tema, modo experimental do mapa 3D/clima e conexão com o Editor Desktop), restringir sua entrada ao ícone superior direito da `HomePage` cria atrito de navegação e exige múltiplos toques a partir de qualquer outra aba.

## Goals / Non-Goals

**Goals:**
- Disponibilizar acesso de 1 toque ao Perfil/Login na zona do polegar (5ª aba da barra inferior) a partir de todas as telas principais, com suporte a avatar dinâmico e toque longo direto para Configurações.
- Eliminar a duplicidade visual removendo `btn_home_perfil` da `ArestaHomeAppBar` (corte limpo conforme Princípio VIII do `AGENTS.md`).
- Oferecer ponte contextual direta (`btn_ver_caderneta_via`) da `ViaPage` para `CadernetaPage` logo após ou sempre que houver ascensão/tentativa registrada na via.
- Manter separação rigorosa Dumb UI / MVVM (nenhum widget em `lib/widgets/` importando `lib/services/`).

**Non-Goals:**
- Alterar o fluxo de autenticação sem senha (OTP / Google / Apple) ou remover o botão *"Abrir configurações do app"* já existente em `LoginPage`.
- Introduzir estado sintético/mockado de conta local para usuários desautenticados.

## Decisions

### 1. Comportamento da 5ª Aba (`Perfil`) Autenticado vs. Desautenticado
- **Decisão**:
  ```mermaid
  flowchart TD
      Toque["Toque na 5ª aba (btn_nav_perfil)"] --> Autenticado{"Usuário autenticado?"}
      Autenticado -->|"Sim"| AbaPerfil["Navega para PerfilNode(HomeNode) no IndexedStack (selectedIndex = 4)"]
      Autenticado -->|"Não"| TelaLogin["Empilha LoginNode(baseNode) via AppNav.abrirPerfilOuLogin"]
      ToqueLongo["Toque longo em btn_nav_perfil"] --> Config["Abre SettingsNode(baseNode) direto via AppNav.toSettings"]
  ```
- **Racional**: Quando autenticado, manter `HubPerfilCadernetaPage` como 5ª aba do `IndexedStack` preserva a barra inferior visível e a posição de rolagem entre trocas de aba (`Explorar` ↔ `Perfil`), enquanto `PerfilNode` com ancestral raiz permite retorno determinístico ao `HomeNode`. Quando desautenticado, empilhar `LoginNode(baseNode)` abre imediatamente a tela de login conforme solicitado, preservando a aba anterior no botão Voltar e o atalho direto *"Abrir configurações do app"*.

### 2. Componente Modular Dumb UI `IconeAbaPerfil` (`lib/widgets/navegacao/icone_aba_perfil.dart`)
- **Decisão**: Extrair `IconeAbaPerfil` recebendo apenas tipos primitivos/visuais (`bool ativo`, `bool estaAutenticado`, `String? avatarUrl`, `VoidCallback? aoPressionarLongo`), reutilizando `construirProvedorAvatarPerfil` e tratando falhas de carregamento de imagem com fallback limpo para `Icon(ativo ? Icons.person_rounded : Icons.person_outline)`.
- **Racional**: Garante espelhamento 1:1 (`icone_aba_perfil_test.dart`), 100% de cobertura comportamental e isolamento completo contra importação de `services/` na camada de widgets. `TreeNavigationWrapperState` escuta `RepositorioCadernetaLocal.instancia` para reconstruir reativamente o avatar na barra inferior quando a foto ou sessão mudar.

### 3. Rótulos Curtos na Barra Inferior com 5 Itens
- **Decisão**: Atualizar `ChaveTexto.navMeusCroquis` para `'CROQUIS'` (PT/ES), `'TOPOS'` (EN/DE) e `"TOPO'S"` (NL), e adicionar `ChaveTexto.navPerfil` (`'PERFIL'`, `'PROFILE'`, `'PERFIL'`, `'PROFIL'`, `'PROFIEL'`).
- **Racional**: Evita quebra de linha ou reticências em aparelhos compactos (`320dp–360dp`) mantendo legibilidade imediata junto ao ícone `bookmark`.

### 4. Ponte Contextual `btn_ver_caderneta_via` na `ViaPage`
- **Decisão**: No bloco de resumo pessoal de ascensão dentro do cartão Passaporte (`CorpoDetalhesVia`) e em `SecaoCadernetaVia` (além de `SnackBarAction` no toast de `SecaoCadernetaVia`), exibir o botão textual compacto `"Ver na caderneta"` (`Key('btn_ver_caderneta_via')`) acionando `AppNav.toCaderneta(context)`.
- **Racional**: Preserva a ação `"Compartilhar"` já existente no toast de `CorpoDetalhesVia` enquanto oferece um atalho permanente e visível para abrir a `CadernetaPage` empilhada sobre a `ViaPage` (permitindo voltar à via em 1 toque).

## Risks / Trade-offs

- **[Risco] Testes e jornada `SmokeCI` acoplados à chave removida `btn_home_perfil`** → Mitigação: Migrar atomicamente todas as ocorrências em `executor_jornada_smoke.dart` e nos arquivos de teste para `btn_nav_perfil`.
