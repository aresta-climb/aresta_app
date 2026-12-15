# Tasks

## 1. Internacionalização nos 5 Idiomas

- [x] 1.1 Adicionar via TDD as novas chaves de localização (`authAbrirCroquisOffline`, `perfilMeusCroquisOffline`, `homeSalvosOfflineTitulo`, `homeVerTodosCroquis`, `meusCroquisExplorarBtn`) em `frontend/lib/idioma/modelo_idioma_app.dart` e nos 5 dicionários (`dicionario_pt.dart`, `dicionario_en.dart`, `dicionario_es.dart`, `dicionario_de.dart`, `dicionario_nl.dart`), verificando com `flutter test test/idioma/` a presença e não-vacuidade em todos os idiomas

## 2. Barra Inferior de 4 Abas e `MeusCroquisNode` Empilhado na Árvore Declarativa

- [x] 2.1 Atualizar via TDD `AppNav.toMeusCroquis` (`funcoes_navegacao.dart`), `construtor_view_arvore.dart`, `buildPrimaryBottomNav` (`biblioteca_funcoes_comuns.dart`) e `TreeNavigationWrapper` (`wrapper_navegacao_arvore.dart`) para operar com 4 abas base (`0: Início`, `1: Explorar`, `2: Comunidade`, `3: Perfil`) e empilhar `MeusCroquisNode` com salto de `PerfilNode` desautenticado, verificando com `flutter test test/navigation/ test/view/function_library/biblioteca_funcoes_comuns_test.dart`
- [x] 2.2 Converter via TDD `MeusCroquisPage` (`frontend/lib/pages/meus_croquis.dart`) para gerenciar `construtorViewModel` com `dispose()` seguro, adicionar `BotaoVoltarComRetornoInicio` (`btn_voltar_meus_croquis`) no cabeçalho e botão de ação `"Explorar croquis"` (`btn_meus_croquis_ir_explorar`) no estado vazio, atualizando `frontend/lib/navigation/README.md` e `frontend/lib/pages/README.md` e verificando com `flutter test test/pages/meus_croquis_test.dart`

## 3. Pontos de Acesso 100% Offline em `LoginPage`, `HubPerfilCadernetaPage` e `HomePage`

- [x] 3.1 Adicionar via TDD `abrirCroquisOffline()` em `LoginViewModel` (`login_view_model.dart`), `BotaoAbrirCroquisOfflineLogin` (`btn_abrir_croquis_offline_login`) em `componentes_login.dart` e sua conexão em `LoginPage` (`login.dart`), verificando com `flutter test test/view/view_models/login_view_model_test.dart test/widgets/autenticacao/componentes_login_test.dart test/pages/login_test.dart`
- [x] 3.2 Adicionar via TDD a contagem reativa `totalCroquisSalvos` em `HubPerfilCadernetaViewModel` (`hub_perfil_caderneta_view_model.dart`) e o cartão `item_menu_meus_croquis_offline` em `funcoes_hub_perfil_caderneta.dart` e `HubPerfilCadernetaPage` (`hub_perfil_caderneta.dart`), verificando com `flutter test test/view/view_models/hub_perfil_caderneta_view_model_test.dart test/view/function_library/funcoes_hub_perfil_caderneta_test.dart test/pages/hub_perfil_caderneta_test.dart`
- [x] 3.3 Expor `croquisSalvos` e `possuiCroquisSalvos` em `HomeViewModel` (`home_view_model.dart`), criar via TDD o widget Dumb UI espelhado 1:1 `frontend/lib/widgets/home/secao_croquis_salvos_home.dart` + `frontend/test/widgets/home/secao_croquis_salvos_home_test.dart`, integrá-lo em `buildHomeBody` (`funcoes_home.dart`, omitindo quando `0` croquis salvos) e atualizar `frontend/README.md` e `frontend/lib/view/README.md`, verificando com `flutter test test/widgets/home/secao_croquis_salvos_home_test.dart test/view/view_models/home_view_model_test.dart test/view/function_library/funcoes_home_test.dart`

## 4. Integração, Cobertura 100% LCOV e Conformidade Estática

- [x] 4.1 Executar `flutter analyze --fatal-infos --fatal-warnings` e `flutter test --coverage` em toda a suíte impactada (incluindo `widget_test.dart` e testes de integração de navegação), confirmando zero alertas estáticos e 100.0% de cobertura comportamental LCOV em todos os arquivos `.dart` criados ou alterados
