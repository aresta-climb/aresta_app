# Proposal

## Why

Manter quatro abas na barra inferior principal (`Início`, `Explorar`, `Comunidade` e `Perfil`) reserva um quarto da navegação primária do aplicativo para uma página de cartões institucionais e links externos estáticos (`Comunidade`) que o escalador raramente revisita, além de bloquear o acesso à aba `Perfil` atrás da tela de `Login` quando o usuário está desconectado ou usa o guia sem conta. Concluir a arquitetura aprovada na **`PEA-0014`** simplifica a barra inferior para **três pilares claros e ergonômicos** (`Início`, `Explorar` e `Perfil`) com folga visual nos 9 idiomas suportados (incluindo alemão, holandês e árabe RTL), mantém o carrossel condicional de croquis offline em destaque no `Início` e transforma a aba `Perfil` em uma central 100% acessível sem login e sem internet, organizada em duas seções (`Conta e Escaladas` e `Aplicativo e Comunidade`).

> **Governança PEA**: `PEA-0014` aprovada e integrada na branch `main` em `frontend/lib/aresta_api/peas/PEA-0014-navegacao-quatro-abas-croquis-offline.md` e `frontend/lib/aresta_api/peas/anexos/PEA-0014-anexo-tecnico.md`.

## What Changes

- **BREAKING (Navegação Principal) — Barra Inferior de 3 Abas e Remoção da Aba Isolada `Comunidade` (`TreeNavigationWrapper` e `buildPrimaryBottomNav`)**:
  - Reduzir `buildPrimaryBottomNav` e o `IndexedStack` de `TreeNavigationWrapper` de 4 para **3 posições fixas**:
    - Índice `0`: `HomeNode` (`Início` — recomendações e carrossel horizontal condicional `SecaoCroquisSalvosHome`);
    - Índice `1`: `BrowseNode` (`Explorar` — busca, filtros e globo/mapa fora das recomendações);
    - Índice `2`: `PerfilNode` (`Perfil` — `HubPerfilCadernetaPage`, acessível tanto autenticado quanto desautenticado, mantendo `IconeAbaPerfil` com avatar/ícone dinâmico e toque longo para `AppNav.toSettings(context)`).
  - Remover `ComunidadeNode` e `ComunidadePage` (`lib/pages/comunidade.dart` e `test/pages/comunidade_test.dart`) da árvore declarativa para não deixar nós ou páginas órfãs sem ponto de entrada (Princípio VIII do `AGENTS.md`).
- **BREAKING (Fluxo Desautenticado) — Aba `Perfil` Aberta sem Muro de Login e Retorno Natural na Árvore (`AppNav`, `ArvoreNavegacao` e `NavegadorArvore`)**:
  - Ao tocar na aba `Perfil` (índice `2`), navegar diretamente para `PerfilNode(const HomeNode())` independentemente do estado de autenticação, preservando a aba montada no `IndexedStack` com `TickerMode` pausado e foco isolado (`ExcludeFocus`) quando oculta ou coberta por páginas empilhadas.
  - Remover o desvio obrigatório `AppNav.abrirPerfilOuLogin`, o parâmetro legado `pularPerfil` em `ArvoreNavegacao.voltar` / `NavegadorArvore.goBack` e o salto de `PerfilNode` desautenticado em `AppNav.toSettings`, `AppNav.toMeusCroquis` e `AppNav.toLogin`, garantindo que abrir `Configurações`, `Minha caderneta`, `Meus croquis offline`, `Sobre o Time` ou `Login` a partir da aba `Perfil` deslogada retorne naturalmente para `PerfilNode` ao acionar Voltar.
- **Hub de `Perfil` Estruturado em 2 Seções Declarativas (`HubPerfilCadernetaPage`, `funcoes_hub_perfil_caderneta.dart` e `HubPerfilCadernetaViewModel`)**:
  1. **Seção 1 — Conta e Escaladas**:
     - Quando autenticado: cabeçalho do atleta (`buildCabecalhoHubPerfil` com avatar, nome, clube/associação e edição) + barra de 4 métricas esportivas (`CADENAS`, `TENTATIVAS`, `PICOS`, `VIAS`).
     - Quando desautenticado: cartão convidando a entrar na conta para sincronizar na nuvem (`Key('item_menu_entrar_conta')` -> `AppNav.toLogin(context)`), ocultando edição remota de perfil e o botão `"Sair"`.
     - Cartões esportivos/offline sempre disponíveis: `"Minha caderneta"` (`AppNav.toCaderneta`), `"Meus croquis offline"` (`AppNav.toMeusCroquis`, com contador reativo `downloadedPicos.length` em memória `< 1 ms`), `"Dados e privacidade"` (NanoID 14c + rodapé resguardado de exclusão de conta quando autenticado) e `"Sair"` (exibido exclusivamente quando autenticado).
  2. **Seção 2 — Aplicativo e Comunidade**:
     - Cartão `"Configurações"` (`AppNav.toSettings(context)`).
     - Cartões institucionais e canais oficiais providos reativamente por `ComunidadeViewModel`: `"Sobre o Time"` (`SobreTimeNode`), *WhatsApp*, *Instagram*, *LinkedIn*, *Discord* e *GitHub* (via `acionarLinkComunidade` com `LaunchMode.platformDefault` e `SnackBar` de contingência), `"Termos de Uso e Privacidade"` (`buildTermsCard` -> `showTermsBottomSheet`) e rodapé de versão (`buildFooter`).
- **Telemetria de Abas e Origens de Abertura Offline (`TelemetriaUiViewModel`, `MeusCroquisNode` e `MeusCroquisViewModel`)**:
  - Padronizar o evento `navegar_aba` para os 3 identificadores canônicos da `PEA-0014` (`inicio`, `explorar`, `perfil`).
  - Propagar a origem de entrada em `MeusCroquisNode` / `MeusCroquisViewModel` para distinguir empiricamente `home_salvos_offline`, `perfil_meus_croquis` e `login_offline` no evento `acao_croqui` (`abrir_croqui`).
- **Internacionalização nos 9 Idiomas (`lib/i18n/<locale>/perfil.i18n.yaml` + `slang`) e Harnesses de Smoke/Overflow**:
  - Adicionar os cabeçalhos das duas seções e o subtítulo do convite de login nos 9 idiomas suportados (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), regenerando `strings*.g.dart`.
  - Atualizar a jornada de smoke pós-build (`ExecutorJornadaSmoke` e `VerificadorInvariantesServidorSmoke`) e o teste de estresse de layout multilíngue/RTL (`i18n_layout_overflow_smoke_test.dart`) para exercitar a barra de 3 abas e a central `Perfil` aberta sem login.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capability isolada; a evolução atualiza as capabilities existentes -->

### Modified Capabilities
- `navigation`: Reduz a barra inferior e o `IndexedStack` raiz para 3 abas (`Início`, `Explorar`, `Perfil`), remove `ComunidadeNode`/`ComunidadePage` sem deixar nós órfãos, abre `PerfilNode` sem bloqueio de login com retorno natural de subpáginas e estrutura `HubPerfilCadernetaPage` em duas seções (`Conta e Escaladas` e `Aplicativo e Comunidade`).
- `autenticacao-escalador`: Remove o redirecionamento automático da aba `Perfil` deslogada para `LoginPage` e o salto de `PerfilNode` desautenticado, acionando `LoginNode` apenas sob ação explícita (`"Entrar na conta"` ou interação autenticada na via) e preservando os atalhos offline na `LoginPage`.
- `comunidade-links-externos`: Reposiciona os cartões dos canais externos oficiais (`WhatsApp`, `Instagram`, `LinkedIn`, `Discord`, `GitHub`) para a Seção 2 (`Aplicativo e Comunidade`) de `HubPerfilCadernetaPage`, mantendo resolução via `RemoteConfigService`, `LaunchMode.platformDefault` e `SnackBar` em recusa do SO.
- `telemetria-interacoes-usuario`: Atualiza os valores de `navegar_aba` para `inicio`, `explorar` e `perfil`, rastreia as origens de abertura offline (`home_salvos_offline`, `perfil_meus_croquis`, `login_offline`) e mantém os eventos de links/termos/sobre o time disparados a partir da seção comunitária integrada ao `Perfil`.
- `smoke-test-pos-build`: Atualiza a jornada E2E pós-build em loopback para acessar `HubPerfilCadernetaPage` diretamente ao tocar em `btn_nav_perfil` desautenticado e abrir `LoginPage` via `item_menu_entrar_conta`.
- `offline-first-initialization`: Atualiza a montagem sob demanda (*lazy*) das abas secundárias no `IndexedStack` da navegação principal para refletir as 3 abas (`HomePage` no primeiro frame; `ExplorarPage` e `HubPerfilCadernetaPage` sob demanda no primeiro acesso).

## Impact

- **Contratos `aresta_api`**: Nenhum (mudança estritamente local ao cliente móvel `aresta_app`, conforme `PEA-0014` §5).
- **Código de Produção (`frontend/lib/`)**:
  - `i18n/<9 idiomas>/perfil.i18n.yaml`, `navegacao.i18n.yaml`, `comunidade.i18n.yaml` e `i18n/generated/strings*.g.dart`
  - `navigation/arvore/nos_globais.dart`, `navigation/arvore/modelo_arvore_navegacao.dart`, `navigation/arvore/navegador_arvore.dart`, `navigation/funcoes_navegacao.dart`, `navigation/construtor_view_arvore.dart`, `navigation/wrapper_navegacao_arvore.dart`
  - `pages/hub_perfil_caderneta.dart` e remoção de `pages/comunidade.dart`
  - `widgets/navegacao/icone_aba_perfil.dart`
  - `view/function_library/biblioteca_funcoes_comuns.dart`, `view/function_library/funcoes_hub_perfil_caderneta.dart`, `view/function_library/comunidade_functions.dart`
  - `view/view_models/hub_perfil_caderneta_view_model.dart`, `view/view_models/comunidade_view_model.dart`, `view/view_models/meus_croquis_view_model.dart`, `view/view_models/orquestrador_sincronizacao_abertura_view_model.dart`, `view/view_models/telemetria_ui_view_model.dart`
  - `services/dataset/armazenamento/gerenciador_arquivos_locais.dart` (coordenação sem duplicidade de `AppLogger.logError` em falhas offline)
  - `services/smoke_ci/executor_jornada_smoke.dart`, `services/smoke_ci/verificador_invariantes_servidor_smoke.dart`
  - Documentação (`frontend/README.md`, `frontend/lib/README.md`, `frontend/lib/navigation/README.md`, `frontend/lib/pages/README.md`, `frontend/lib/view/README.md`, `frontend/test/navigation/README.md`)
- **Testes (`frontend/test/`)**: Extração de bibliotecas `test-only` de Fakes determinísticos (`test/fakes/url_launcher_platform_fake.dart` + `*_fake_test.dart` e `test/fakes/remote_config_service_fake.dart` + `*_fake_test.dart`) desacoplando `test/view/view_models/comunidade_view_model_test.dart` antes da remoção de `test/pages/comunidade_test.dart`, migração da cobertura comportamental dos cartões comunitários para `test/pages/hub_perfil_caderneta_test.dart`, e atualização via TDD com 100% de cobertura LCOV de `test/pages/sobre_time_test.dart`, `test/pages/perfil_test.dart`, `test/navigation/construtor_view_arvore_test.dart`, `test/view/view_models/orquestrador_sincronizacao_abertura_view_model_test.dart`, navegação, ViewModels, funções visuais, smoke CI e overflow i18n/RTL.
