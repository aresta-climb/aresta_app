# Proposal

## Why

Ao colocar o novo Globo 3D + Clima atrás da preferência experimental `ControladorExploracaoClimaBeta` (`globoClimaBetaAtivo`, desligada por padrão), a aba `Explorar` passou a renderizar apenas a listagem clássica sem nenhum acesso ao mapa, pois o antigo `MapaGlobalPage` (baseado em Google Maps, presente até a `v0.7.0+108`) já havia sido removido anteriormente. Como resultado, todos os escaladores com a flag experimental desligada ficaram sem mapa global de picos.

Esta mudança corrige essa regressão restaurando a última versão íntegra do Mapa Global (`4f1ceddb` / `v0.7.0+108`) atrás do inverso da flag `globoClimaBetaAtivo`: quando o novo mapa estiver desligado (`false`), o aplicativo oferece o botão `"VER NO MAPA"` na listagem clássica abrindo o Mapa Global clássico; quando o novo mapa estiver ligado (`true`), o mapa antigo fica completamente desabilitado e inacessível.

**Governança PEA (Dispensa Explícita):** Dispensa nova `PEA-NNNN` por tratar-se de correção de regressão em funcionalidade já entregue em produção (`v0.6.2`–`v0.7.0`), sem alteração de contratos em `aresta_api` ou de infraestrutura em `aresta_backend`.

## What Changes

- **Restauração de dependências e configuração nativa Google Maps**:
  - Re-adicionar `google_maps_flutter` e `google_maps_flutter_ios_sdk9` em `frontend/pubspec.yaml`.
  - Restaurar `<meta-data android:name="com.google.android.geo.API_KEY" .../>` em `frontend/android/app/src/main/AndroidManifest.xml` e `import GoogleMaps` + `GMSServices.provideAPIKey(...)` em `frontend/ios/Runner/AppDelegate.swift` com as chaves oficiais do projeto (`app-escalada-croquis`).
- **Restauração modernizada do módulo Mapa Global (Padrão `AGENTS.md`)**:
  - Restaurar `MapaGlobalPage`, `MapaGlobalViewModel`, `MapaPicoViewModel`, utilitários de marcadores/faixas de zoom e geração de bitmaps no `Canvas` a partir de `4f1ceddb`, já higienizados para MVVM estrito (GPS via `LocalizadorGpsUsuario`, sem estado estático mutável na Page, nomenclatura em português brasileiro, strings localizadas nos 5 idiomas e cobertura 100% sem `mocktail`).
- **Integração com a árvore de navegação e exclusividade mútua via `globoClimaBetaAtivo`**:
  - Restaurar `MapaGlobalNode` tipado exclusivamente com `picoIds` (`List<String>`), suporte em `construirPaginaParaNo` e `AppNav.toMapaGlobal`.
  - Exibir o cabeçalho com contagem de picos e botão `"VER NO MAPA"` em `ListaCatalogoExplorarClassica` (que só renderiza quando `globoClimaBetaAtivo == false`), passando os IDs dos picos atualmente filtrados.
  - Garantir exclusividade mútua: com `globoClimaBetaAtivo == true`, `AppNav.toMapaGlobal` não abre o mapa antigo e `ArvoreNavegacao` / `TreeNavigationWrapper` poda eventual `MapaGlobalNode` ativo na pilha.
  - Atualizar o texto explicativo do cartão `CartaoExploracaoClimaBeta` nos 5 idiomas indicando a alternância entre o mapa clássico e o novo Mapa 3D.

## Capabilities

### New Capabilities

### Modified Capabilities
- `estabilidade-mapa-marcadores`: Adicionar o requisito de controle por flag de alternância exclusiva (`globoClimaBetaAtivo`), garantindo que o Mapa Global clássico seja exibido somente com o mapa 3D experimental desativado e desabilitado/podado quando o mapa 3D estiver ativado, além de formalizar o uso tipado de `picoIds` na resolução de marcadores.

## Impact

- **Dependências e Nativo (`frontend/pubspec.yaml`, `AndroidManifest.xml`, `AppDelegate.swift`)**: reintrodução do SDK Google Maps (Android e iOS via SPM `google_maps_flutter_ios_sdk9`).
- **Apresentação e ViewModels (`frontend/lib/pages/`, `widgets/explorar/`, `view/view_models/`, `view/function_library/mapa/`)**: restauração dos 5 módulos do Mapa Global e integração do botão `"VER NO MAPA"` na `ListaCatalogoExplorarClassica`.
- **Navegação (`frontend/lib/navigation/`)**: `MapaGlobalNode`, `ArvoreNavegacao.podarNosMapaGlobal()`, `TreeNavigationWrapper`, `construtor_view_arvore.dart` e `AppNav.toMapaGlobal`.
- **Idiomas (`frontend/lib/idioma/`)**: novas chaves de tradução nos 5 dicionários (`pt`, `en`, `es`, `de`, `nl`).
- **Testes (`frontend/test/`)**: suíte 1:1 espelhada para todos os módulos restaurados e atualizações em testes de navegação, `ExplorarPage`, `ListaCatalogoExplorarClassica`, `AndroidManifest` e arquitetura MVVM.
