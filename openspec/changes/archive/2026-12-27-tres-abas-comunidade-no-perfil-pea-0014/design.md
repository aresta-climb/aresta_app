# Design

## Context

Conforme motivação estabelecida em `proposal.md` e aprovada na `PEA-0014` (`peas/PEA-0014-navegacao-quatro-abas-croquis-offline.md` e `peas/anexos/PEA-0014-anexo-tecnico.md`), o aplicativo ainda opera com 4 abas na barra inferior (`Início`, `Explorar`, `Comunidade`, `Perfil`), mantendo `ComunidadePage` como aba isolada de primeiro nível e desviando usuários desautenticados que tocam na aba `Perfil` para `LoginPage` via `AppNav.abrirPerfilOuLogin` (com `pularPerfil: true` em `ArvoreNavegacao.voltar`).

A conclusão da `PEA-0014` consolida a barra principal em **3 abas (`0: Início`, `1: Explorar`, `2: Perfil`)**, abre `HubPerfilCadernetaPage` para todos os usuários (com ou sem conta e 100% offline) dividida em duas seções declarativas e absorve os cartões institucionais e sociais de `ComunidadeViewModel` na segunda seção do `Perfil`.

## Goals / Non-Goals

**Goals:**
- Reduzir o `IndexedStack` de `TreeNavigationWrapper` e `buildPrimaryBottomNav` para 3 abas (`HomeNode`, `BrowseNode`, `PerfilNode`), eliminando `ComunidadeNode` e `ComunidadePage` sem deixar código órfão.
- Remover o muro de login e os saltos artificiais de `PerfilNode` desautenticado na árvore (`AppNav.abrirPerfilOuLogin`, `pularPerfil`, saltos em `toSettings`/`toMeusCroquis`/`toLogin`), tornando o retorno (`AppNav.back`) simétrico e previsível.
- Organizar `HubPerfilCadernetaPage` em duas seções Dumb UI (`Seção 1 — Conta e Escaladas` e `Seção 2 — Aplicativo e Comunidade`) alimentadas por `HubPerfilCadernetaViewModel` e `ComunidadeViewModel`, sem importar `lib/services/` na camada visual.
- Rastrear `navegar_aba` (`inicio`, `explorar`, `perfil`) e as origens de abertura de croquis offline (`home_salvos_offline`, `perfil_meus_croquis`, `login_offline`).
- Sincronizar todos os 9 idiomas (`slang`), os testes arquiteturais, os testes de overflow RTL/i18n, o Robô Caótico e a jornada de smoke pós-build (`ExecutorJornadaSmoke` / `VerificadorInvariantesServidorSmoke`).

**Non-Goals:**
- Alterar contratos em `aresta_api` ou serviços de backend (`aresta_backend`).
- Sincronizar na nuvem a lista de croquis baixados localmente.
- Criar feed social dinâmico global fora das páginas de pico e de via.

## Decisions

### 1. Eliminação Completa de `ComunidadeNode` e `ComunidadePage` (Corte Limpo — Princípio VIII)
- **Escolha:** Remover `ComunidadeNode` de `nos_globais.dart`, `modelo_arvore_navegacao.dart`, `funcoes_navegacao.dart` e `wrapper_navegacao_arvore.dart`, bem como remover `lib/pages/comunidade.dart` e `test/pages/comunidade_test.dart`, preservando e reutilizando `ComunidadeViewModel` (`lib/view/view_models/comunidade_view_model.dart`) e os construtores modulares de `comunidade_functions.dart` (`buildActionCard`, `buildTermsCard`, `buildFooter`, `navegarParaSobreTime`, `acionarLinkComunidade`).
- **Racional:** Nenhum deep link (`analisador_rotas_deep_link.dart`) ou botão secundário aponta para `ComunidadeNode`. Mantê-lo violaria o Princípio VIII (*Proibição de Fallbacks Legados*) e a especificação de `Ausência de Nós e Rotas Órfãs na Árvore Declarativa`, além de deixar ramificações inalcançáveis na cobertura comportamental (Princípio IV).
- **Alternativa descartada:** Manter `ComunidadeNode` oculto fora da barra inferior para eventual uso futuro. Descartada por gerar código morto sem consumidor real.

### 2. `PerfilNode` como 3ª Aba Base Universal e Remoção de `pularPerfil`
- **Escolha:**
  - Em `TreeNavigationWrapper._onItemTapped(2)`: navegar diretamente para `const PerfilNode(HomeNode())` quando `currentNode is! PerfilNode`, sem checar `estaAutenticado`.
  - Em `TreeNavigationWrapper._buildTabsWidget`: mapear `node is PerfilNode` para `tabIndex = 2` e manter `PerfilPage` montada sob demanda (`_abasVisitadas.contains(2)`) no `IndexedStack` tanto autenticada quanto desautenticada (removendo `if (tabIndex != 3 && !estaAutenticado) _abasVisitadas.remove(3)`).
  - Em `TreeNavigationWrapper._ehAbaBase`: considerar `HomeNode`, `BrowseNode` e `PerfilNode` ancorado em aba primária (`n is PerfilNode && _ehAbaPrimariaSemPerfil(n.parent)`).
  - Remover `AppNav.abrirPerfilOuLogin`, remover o parâmetro `pularPerfil` de `ArvoreNavegacao.voltar()` e a dependência `_verificarUsuarioAutenticado` de `NavegadorArvore`, remover o salto `if (!estaAutenticado && ancestral is PerfilNode)` em `AppNav.toMeusCroquis` e `AppNav.toSettings`, e fazer `AppNav.toLogin` empilhar `LoginNode(ctrl.currentNode)` sobre o nó atual (incluindo `PerfilNode`).
- **Racional:** Como `PerfilNode` agora é uma tela aberta e útil sem login, qualquer subpágina aberta a partir dela (`Configurações`, `Minha caderneta`, `Meus croquis offline`, `Sobre o Time` ou `Login`) DEVE ter `PerfilNode` como `parent` para que `AppNav.back` devolva o escalador à aba `Perfil` em vez de teletransportá-lo para `Início`. Quando o usuário conclui o login em `LoginNode(PerfilNode(HomeNode()))`, `AppNav.concluirPosAutenticacao` identifica `pai is PerfilNode` (`veioDeAbaBase == true`) e chama `AppNav.toPerfil`, onde `ArvoreNavegacao.navegarPara` encontra `PerfilNode(HomeNode())` na cadeia ancestral e poda `LoginNode` sem ciclos.
- **Alternativa descartada:** Substituir `PerfilNode` por `LoginNode(HomeNode())` ao tocar em `"Entrar na conta"`. Descartada porque cancelar o login com Voltar jogaria o usuário na aba `Início` em vez de devolvê-lo à aba `Perfil` onde estava.

### 3. Composição MVVM de `HubPerfilCadernetaPage` em Duas Seções e Regra do Escoteiro
- **Escolha:**
  - `HubPerfilCadernetaPage` gerencia o ciclo de vida determinístico tanto de `HubPerfilCadernetaViewModel` quanto de `ComunidadeViewModel` (aceitando injeção opcional `comunidadeViewModel` / `construtorComunidadeViewModel` para testes e descartando apenas instâncias próprias em `dispose()`, inclusive ao trocar instâncias em `didUpdateWidget`), escutando ambos via `Listenable.merge`.
  - **Conformidade estrita com `AGENTS.md` Princípios VII e X (Regra do Escoteiro):** substituir todas as 3 ocorrências legadas de `context.mounted` dentro de `_HubPerfilCadernetaPageState` (`hub_perfil_caderneta.dart:110, 128, 148` em `_abrirDadosPrivacidade`, `_confirmarSaida` e `_confirmarExclusaoConta`) por `mounted` diretamente, e substituir `Positioned(right: -2, bottom: -2)` por `PositionedDirectional(end: -2, bottom: -2)` em `funcoes_hub_perfil_caderneta.dart:82-85`.
  - **Seção 1 — Conta e Escaladas (`t.perfil.secaoContaEscaladas`)**:
    - Se `_viewModel.estaAutenticado`: renderiza `buildCabecalhoHubPerfil` + `buildBarraMetricasHub`.
    - Se `!_viewModel.estaAutenticado`: renderiza `buildCartaoConviteLoginPerfil` (`Key('item_menu_entrar_conta')`), com ícone, título `t.perfil.entrarConta`, subtítulo `t.perfil.conviteLoginSubtitulo` e chevron acionando `AppNav.toLogin(context)`.
    - Em seguida, renderiza os cartões esportivos/offline da conta: `"Minha caderneta"` (`item_menu_minha_caderneta`), `"Meus croquis offline"` (`item_menu_meus_croquis_offline` com contagem reativa), `"Dados e privacidade"` (`item_menu_dados_privacidade`) e — **somente quando `_viewModel.estaAutenticado == true`** — `"Sair"` (`item_menu_sair`).
  - **Seção 2 — Aplicativo e Comunidade (`t.perfil.secaoAplicativoComunidade`)**:
    - Adicionar parâmetro opcional `Key? key` em `buildActionCard` e `buildTermsCard` (`comunidade_functions.dart`) para expor chaves semânticas determinísticas ao `MotorRoboCaotico`, ao Smoke CI e aos testes de widget.
    - Renderiza `"Configurações"` (`item_menu_configuracoes`), `"Sobre o Time"` (`item_comunidade_sobre_time`), os 5 canais externos reativos de `ComunidadeViewModel` (`item_comunidade_whatsapp`, `item_comunidade_instagram`, `item_comunidade_linkedin`, `item_comunidade_discord`, `item_comunidade_github` via `acionarLinkComunidade`), `"Termos de Uso e Privacidade"` (`item_comunidade_termos` via `buildTermsCard`) e `buildFooter`.
- **Racional:** Mantém 100% de separação MVVM (`isolamento_mvvm_modulos_test.dart`: zero `import '...services/...'` em `lib/pages/` e `lib/view/function_library/`, zero `material.dart` nos ViewModels), elimina o antipadrão anterior onde `"Editar perfil"` e `"Sair"` apareciam para usuários deslogados, corrige `context.mounted` em `State<T>` e reaproveita integralmente os componentes visuais já testados em `comunidade_functions.dart`.

### 4. Telemetria de Abas, Origem de Abertura Offline e Observabilidade Sentry sem Silenciamento
- **Escolha:**
  - Atualizar `TelemetriaUiViewModel._nomesAbasPrincipais` para `['inicio', 'explorar', 'perfil']`.
  - Adicionar o campo imutável `origemEntrada` (padrão `'meus_croquis'`) em `MeusCroquisNode` — incluindo `origemEntrada` em `toString()` (`'MeusCroquisNode($origemEntrada)'`) e propagando-o em `copyWithMergedAncestor` e `_reancorarNoGlobal` para nunca reter `origemAbertura` obsoleta no cache de páginas `_paginasDaPilhaCache` — e `origemAbertura` (padrão `'meus_croquis'`) em `MeusCroquisViewModel`.
  - Em `AppNav.toMeusCroquis(context)`: inferir `origemEntrada` a partir de `ctrl.currentNode`:
    - `PerfilNode` → `'perfil_meus_croquis'`;
    - `LoginNode` → `'login_offline'`;
    - `HomeNode` → `'home_salvos_offline'`;
    - demais nós → `'meus_croquis'`.
  - **Correção de Observabilidade Sentry em Falha de Integridade Offline (`PEA-0014` §6 e Anexo Técnico §3):** em `orquestrador_sincronizacao_abertura_view_model.dart:396-409`, remover a guarda `if (detalheModoAcessoForcado == null)` que silenciava `AppLogger.instance.logError` quando `MeusCroquisViewModel.abrirCroqui` passava `detalheModoAcessoForcado: 'offline'`. Coordenar com `GerenciadorArquivosLocais` para que qualquer falha offline — arquivo ausente em disco apesar de listado como baixado, binário desserializado sem picos (`croqui.picos.isEmpty`) ou exceção de desserialização Protobuf — emita `AppLogger.instance.logError` com `StackTrace` completo exatamente uma vez (evitando duplo registro quando `GerenciadorArquivosLocais.carregarCroqui` já capturou e reportou exceção de I/O ou Protobuf).
- **Racional:** Cumpre literalmente o Anexo Técnico da `PEA-0014` §§2–3 e o Princípio VIII do `AGENTS.md`.

## Matriz de Integração Transversal

### 1. Ciclo de Vida Completo de Dados, Sessão e Artefatos
- **Inicialização a frio (*Cold Start*) e carregamento preguiçoso (*lazy*):** `TreeNavigationWrapper` monta inicialmente apenas `HomePage` (`_abasVisitadas = {0}`). `ExplorarPage` (`1`) e `HubPerfilCadernetaPage` (`2`) só instanciam seus widgets e ViewModels no primeiro acesso à respectiva aba, preservando memória e tempo de startup.
- **Hidratação e mutação reativa de croquis offline:** `SecaoCroquisSalvosHome` (via `HomeViewModel`) e `rotuloMenuCroquisOffline` (via `HubPerfilCadernetaViewModel`) observam `DatasetRepository.activeDataset` já carregado em memória pelo `SyncIsolate`. Ao baixar ou excluir um croqui em `MeusCroquisPage` ou `PicoDetailsPage`, ambos os pontos atualizam atomicamente no mesmo quadro sem leitura síncrona de disco.
- **Transições de sessão (Login, Onboarding, Logout e Carência de Exclusão PEA-0036):**
  - *Login a partir de `Perfil`*: `HomeNode -> PerfilNode -> LoginNode` → sucesso autenticado poda de volta para `PerfilNode(HomeNode())`, trocando reativamente o cartão de convite pelo cabeçalho do atleta + métricas + botão `"Sair"`.
  - *Login contextual a partir de `ViaNode`*: `... -> ViaNode -> LoginNode` → `concluirPosAutenticacao` faz `goBack()` direto para `ViaNode`.
  - *Onboarding cancelado / Logout / Agendamento de exclusão*: encerram a sessão limpando credenciais/fila privada, preservam `<docs>/downloads/` e `<docs>/dinamico/`, ocultam `"Sair"` imediatamente e acionam `AppNav.back(context)` retornando de `PerfilNode(HomeNode())` para `HomeNode()` (ou desempilhando rota imperativa em testes isolados).
  - *Portão `PortaoContaExclusaoAgendada`*: continua cobrindo a rota raiz `'/'` via `Offstage` sem desmontar `TreeNavigationWrapper` nem corromper o `IndexedStack` de 3 abas.
- **Coleta de metadados de feedback e deep links:**
  - `buildFeedbackButton` permanece presente no topo de `HubPerfilCadernetaPage` (`conformidade_feedback_e_fechamento_ios_test.dart` verde) e opera em modo neutro (`resolverCragIdFolhaAtivaNaArvore() == null` em `PerfilNode`).
  - `FeedbackMetadataCollector` usa `PerfilNode.obterCaminhoCurto()` (`'Início -> Perfil'`) e `SobreTimeNode` / `SettingsNode` / `MeusCroquisNode` ancorados em `PerfilNode` sem referências residuais a `ComunidadeNode`.

### 2. Ergonomia, Internacionalização/RTL e Orçamento de Meio Frame (`< 4 ms`)
- **Isolamento de foco e tickers no `IndexedStack`:** alternar entre `Início` (`0`), `Explorar` (`1`) e `Perfil` (`2`) ou empilhar subpáginas envolve cada aba em `TickerMode(enabled: abaVisivel)` e `ExcludeFocus(excluding: !abaVisivel)`, impedindo que a caixa de busca de `Explorar` reabra o teclado ao retornar de `Perfil`.
- **Preservação de scroll:** como `PerfilPage` permanece montada no índice `2` do `IndexedStack` após visitada (mesmo sem login), rolar até a Seção 2 (`Aplicativo e Comunidade`), abrir `"Sobre o Time"` ou `"Configurações"` e voltar preserva o offset exato de rolagem.
- **9 Idiomas, RTL (Árabe) e Acessibilidade em Telas Compactas:**
  - Novas chaves `secaoContaEscaladas`, `secaoAplicativoComunidade` e `conviteLoginSubtitulo` adicionadas nos 9 arquivos `lib/i18n/<locale>/perfil.i18n.yaml` sem setas literais (`->`, `←`, `→`), corte limpo das chaves órfãs sem consumidores residuais `navegacao.comunidade` e `comunidade.header` nos 9 idiomas, e compilação via `dart run slang`.
  - Uso estrito de `EdgeInsetsDirectional` / `AlignmentDirectional` / `PositionedDirectional` e zero `letterSpacing > 0` (`proibicao_letter_spacing_test.dart`, `rtl_direcionalidade_test.dart` e `paridade_i18n_test.dart`).
  - Validação sem overflow em `320x568` com `TextScaler.linear(1.5)` e em `360x800` nos idiomas de estresse (`ar` RTL, `de`, `ja`).
- **Orçamento de Meio Frame (`< 4 ms` a 120 fps):** projeção em memória `O(N)` leve sobre `downloadedPicos` já hidratados e `RemoteConfigService` em memória, sem `File` I/O nem decodificação Protobuf na UI thread.

### 3. Verificação Ponta a Ponta, Escala Anti-Flaky e Harnesses do Repositório
- **Teste de Jornada Ponta a Ponta pelo Caminho Real:** novo teste de integração em `wrapper_navegacao_arvore_test.dart` montando `TreeNavigationWrapper` completo (sem `child` de bypass) e percorrendo:
  1. Barra inferior com exatamente 3 abas (`INÍCIO`, `EXPLORAR`, `PERFIL`, sem `COMUNIDADE` nem `CROQUIS`) e carrossel `SecaoCroquisSalvosHome` na `HomePage`;
  2. Toque na 3ª aba (`Perfil`) desautenticado → abre `HubPerfilCadernetaPage` diretamente exibindo Seção 1 (convite `Entrar na conta`, `Minha caderneta`, `Meus croquis offline (N)`, `Dados e privacidade`, sem `Sair`) e Seção 2 (`Configurações`, `Sobre o Time`, canais da comunidade, `Termos`, rodapé);
  3. Navegação de `Perfil` deslogado para `Configurações`, `Meus croquis offline` e `Sobre o Time` com retorno via `AppNav.back` preservando `PerfilNode` e posição de scroll;
  4. Toque em `Entrar na conta` → `LoginPage` → cancelar com Voltar retorna a `PerfilNode`; novo toque em `Entrar na conta` → login concluído retorna a `PerfilNode` autenticado (exibindo cabeçalho do atleta, métricas e `Sair`); logout retorna limpo para modo desautenticado.
- **Validação Determinística de Escala sobre Fixture Sintética Fixa (Anti-Flaky):** teste determinístico sobre fixture sintética fixa de `120` croquis salvos offline validando que `HomeViewModel.croquisSalvos`, `SecaoCroquisSalvosHome` (virtualização horizontal via `ListView.separated`, construindo apenas os cartões visíveis na viewport) e `HubPerfilCadernetaViewModel.totalCroquisSalvos` operam sem instanciar todos os 120 widgets fora da tela e sem depender de limiares frágeis de relógio de parede no CI.
- **Integração nos Consumidores Existentes da Suíte e nos Harnesses de Caos e Smoke Pós-Build:**
  - *Desacoplamento de Fakes e Consumidores de Testes (`AGENTS.md` Princípio V)*: extrair `test/fakes/url_launcher_platform_fake.dart` (+ `url_launcher_platform_fake_test.dart`) e `test/fakes/remote_config_service_fake.dart` (+ `remote_config_service_fake_test.dart`) antes de remover `test/pages/comunidade_test.dart` (eliminando o import cruzado em `test/view/view_models/comunidade_view_model_test.dart`), migrar `SobreTimeNode(ComunidadeNode(HomeNode()))` para `SobreTimeNode(PerfilNode(HomeNode()))` em `test/pages/sobre_time_test.dart:247`, e atualizar `test/navigation/construtor_view_arvore_test.dart:257-262` e `test/pages/perfil_test.dart:33-46` para refletir o layout desautenticado/autenticado de 2 seções.
  - *Smoke pós-build (`ExecutorJornadaSmoke` e `VerificadorInvariantesServidorSmoke`)*: atualizar todos os **4 pontos desautenticados** onde o piloto toca `btn_nav_perfil` (`executor_jornada_smoke.dart:200`, `:250`, `:271` ramo iOS e `verificador_invariantes_servidor_smoke.dart:329`) para validar a abertura direta do Hub de Perfil e tocar `item_menu_entrar_conta` para entrar na `LoginPage` (mantendo intacta toda a bateria de idioma pré-login, OTP, Apple/Google OIDC, upload de foto R2, cadenas, alertas Waze e carência de exclusão de 7 dias), validado por `executor_jornada_smoke_test.dart`, `verificador_invariantes_servidor_smoke_test.dart` e `main_smoke_ci_test.dart`.
  - *Overflow Multilíngue/RTL (`i18n_layout_overflow_smoke_test.dart`)*: incluir a barra inferior de 3 abas (`buildPrimaryBottomNav`) e `HubPerfilCadernetaPage` (desautenticada e autenticada com as 2 seções) na varredura `360x800` em `ar`, `de` e `ja`.
  - *Robô Caótico (`regressao_caminhos_test.dart` e `motor_robo_caotico_test.dart`)*: inspecionar e executar integralmente as receitas de regressão salvas; `MotorRoboCaotico` descobre abas e botões (incluindo os novos `Key`s de `buildActionCard` e `buildTermsCard`) dinamicamente na árvore visível.
  - *Documentação sincronizada*: atualizar `frontend/README.md`, `frontend/lib/README.md`, `frontend/lib/navigation/README.md`, `frontend/lib/pages/README.md`, `frontend/lib/view/README.md`, `frontend/test/navigation/README.md` e as docstrings de `icone_aba_perfil.dart` (`3ª aba`) e `comunidade_view_model.dart`.

## Risks / Trade-offs

- **[Risco] Quebra na jornada do Smoke CI pós-build que esperava `LoginPage` imediata ao tocar em `btn_nav_perfil` deslogado** → Mitigação: atualizar sincronizadamente `ExecutorJornadaSmoke` e `VerificadorInvariantesServidorSmoke` (e seus testes espelhados 1:1) para validar a central `Perfil` aberta e acionar `item_menu_entrar_conta` rumo à `LoginPage`.
- **[Risco] Vazamento de listener de `ComunidadeViewModel` dentro de `HubPerfilCadernetaPage`** → Mitigação: gerenciar criação e `dispose()` determinístico em `_HubPerfilCadernetaPageState` (incluindo troca em `didUpdateWidget` quando injetado externamente), coberto por teste específico de ciclo de vida.
- **[Risco] Overflow de rótulos longos ou quebra RTL nos cartões das duas seções em telas pequenas (`320px`)** → Mitigação: usar `EdgeInsetsDirectional`, `Expanded`/`Flexible` nos textos dos cartões e validar em `320x568` (`TextScaler 1.5x`) e em `i18n_layout_overflow_smoke_test.dart` (`ar`, `de`, `ja`).

## Migration Plan

1. Adicionar chaves i18n nos 9 idiomas e regenerar bindings `slang`.
2. Atualizar árvore de navegação (`3 abas`, remoção de `ComunidadeNode`, remoção de `pularPerfil` / `abrirPerfilOuLogin`, propagação de `origemEntrada` em `MeusCroquisNode`) e telemetria (`navegar_aba` e origens offline) via TDD.
3. Reestruturar `HubPerfilCadernetaPage` e `funcoes_hub_perfil_caderneta.dart` em 2 seções integrando `ComunidadeViewModel`, removendo `ComunidadePage` (`lib/pages/comunidade.dart` e `test/pages/comunidade_test.dart`) via TDD.
4. Atualizar `ExecutorJornadaSmoke`, `VerificadorInvariantesServidorSmoke`, `i18n_layout_overflow_smoke_test.dart` e `README.md`s pertinentes, validando 100% de cobertura LCOV e suíte arquitetural completa.
