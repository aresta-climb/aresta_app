# Design

## Context

Veja `proposal.md` para motivação e contexto do problema.

Na árvore atual da `main`:
- A aba `Explorar` (`frontend/lib/pages/explorar.dart`) observa `ExplorarViewModel.globoClimaBetaAtivo` (derivado de `ControladorExploracaoClimaBeta`, padrão `false`).
- Quando `globoClimaBetaAtivo == false`, renderiza `ListaCatalogoExplorarClassica`, que já conta com `BarraBuscaFiltrosExplorar` (busca difusa, modal de filtros de grau/modalidade/distância/offline) e pílulas rápidas de modalidade, mas não possui acesso a nenhum mapa.
- A última versão íntegra do Mapa Global clássico baseado em `google_maps_flutter` encontra-se no commit `4f1ceddb` (logo após `v0.7.0+108`), contendo:
  - Dependências `google_maps_flutter` e `google_maps_flutter_ios_sdk9` (SPM iOS 15+).
  - Chaves oficiais do Google Maps já presentes em `frontend/android/app/google-services.json` e `frontend/ios/Runner/GoogleService-Info.plist`.
  - Módulos `mapa_global.dart`, `mapa_global_view_model.dart`, `mapa_pico_view_model.dart`, `mapa_global_functions.dart` e `mapa_marker.dart`, além de `MapaGlobalNode` e `AppNav.toMapaGlobal`.
- Desde `v0.7.0+108`, o projeto consolidou internacionalização em 5 idiomas (`pt`, `en`, `es`, `de`, `nl`), `LocalizadorGpsUsuario`, e testes arquiteturais estritos (`isolamento_mvvm_modulos_test.dart`, `android_manifest_test.dart`, etc.).

## Goals / Non-Goals

**Goals:**
- Restaurar o Mapa Global clássico (Google Maps) com 100% de fidelidade comportamental à `v0.7.0+108` (3 faixas de zoom `macro`/`regional`/`local`, rótulo flutuante desacoplado sem bloqueio de toque, `BottomSheet` com `CragCard`, recuo *edge-to-edge*, registro de erros no Sentry via `AppLogger` e fallback para o catálogo completo).
- Garantir exclusividade mútua com `ControladorExploracaoClimaBeta` (`globoClimaBetaAtivo`): ativo apenas quando `false`, oculto/bloqueado/podado quando `true`.
- Alinhar integralmente os módulos restaurados ao `AGENTS.md` (MVVM estrito sem serviços ou `static` mutável em páginas, nomenclatura PT-BR, 5 idiomas via `ChaveTexto`, espelhamento 1:1 com 100% de cobertura comportamental sem `mocktail`).
- Manter compatibilidade nativa com Android (AGP 9.3.1 / compileSdk 37 / Kotlin 2.4.20) e iOS (Xcode 27 / SPM `google_maps_flutter_ios_sdk9`).

**Non-Goals:**
- Substituir o `SuperficieGloboExplorar` por um `GoogleMap` embutido atrás da `GavetaDeslizanteExplorar`.
- Alterar contratos de `aresta_api`, backend em `aresta_backend` ou lógica do novo Globo 3D / camada de clima.
- Manter suporte legado a mapas `Map<String, dynamic>` ou parâmetros `List<dynamic> crags` no `MapaGlobalNode` / `MapaGlobalViewModel`.

## Decisions

### 1. Ponto de entrada na `ListaCatalogoExplorarClassica` (Modelo 1)
- **Decisão**: Inserir uma linha de cabeçalho logo abaixo das pílulas rápidas de modalidade em `ListaCatalogoExplorarClassica`, exibindo a contagem de picos filtrados (`ChaveTexto.explorarContagemPicos`) à esquerda e o botão animado `"VER NO MAPA"` à direita, recebendo callback `aoAbrirMapaGlobal`.
- **Alternativa descartada**: Colocar o botão dentro de `BarraBuscaFiltrosExplorar` (já possui campo de busca, botão de filtros, sincronizar, trocar serving opcional e feedback — apertaria em telas de 320px) ou embutir `GoogleMap` atrás da gaveta deslizante (alto custo de gesto/câmera para um mapa transitório).

### 2. Exclusividade mútua em três camadas sobre `ControladorExploracaoClimaBeta`
- **Decisão**:
  1. **UI (`ExplorarPage`)**: `ListaCatalogoExplorarClassica` só existe no ramo `!viewModel.globoClimaBetaAtivo`, repassando `aoAbrirMapaGlobal: () => AppNav.toMapaGlobal(context, picoIds: ...)`.
  2. **Guarda de navegação (`AppNav.toMapaGlobal`)**: Verifica `ControladorExploracaoClimaBeta.instancia.ativo` (com parâmetro opcional injetável `preferenciaBeta` para testes determinísticos) e retorna sem navegar quando `true`.
  3. **Poda reativa na árvore (`ArvoreNavegacao.podarNosMapaGlobal` + `NavegadorArvore.podarNosMapaGlobal` + listener em `TreeNavigationWrapper`)**: Quando `ControladorExploracaoClimaBeta.instancia.notificadorAtivo` transita para `true`, qualquer `MapaGlobalNode` na cadeia ativa é podado, preservando o ancestral válido anterior.

### 3. Modernização MVVM, PT-BR e i18n dos módulos restaurados
- **Decisão**:
  - `MapaGlobalNode`: recebe apenas `List<String> picoIds` (corte limpo sem campo legado `crags`).
  - `MapaPicoViewModel`: encapsula `MetadadosIndice` (`ResumoCroqui`) e fábrica explícita `MapaPicoViewModel.deValores(...)` sem `deMapa` legado.
  - `MapaGlobalViewModel`: puro (sem importar `material.dart` nem receber `BuildContext` — compatível com o teste de pureza MVVM), recebe `DatasetRepository`, `SyncService`, `LocalizadorGpsUsuario` e `List<String>? picoIdsIniciais`. Encapsula `obterLocalizacaoUsuario()`, controle de aviso inicial de localização na instância do ViewModel (eliminando o antigo `static bool hasShownLocationWarning` da Page), `baixarPico(String picoId)` e `picosNoMapa`.
  - `MapaGlobalPage`: widget *Dumb UI* recebendo `MapaGlobalViewModel` e opcionalmente um construtor de widget de mapa / carregador de ícones injetável (ou uso real do `GoogleMap`), delegando abertura de pico para `handlePicoSelection` no callback da UI, localização para `viewModel.obterLocalizacaoUsuario()`, e todas as strings para `ChaveTexto` nos 5 idiomas.
  - Utilitários em `lib/view/function_library/mapa/`: `funcoes_mapa_global.dart` (`FaixaZoomMapa`, `obterFaixaZoom`, `construirMarcadoresMapaGlobal`, `exibirModalPicoMapa`) e `marcador_mapa.dart` (`converterByteDataEmBitmap`, `calcularDimensoesMarcadorTexto`, `criarBitmapMarcadorPino`, `criarBitmapRotuloMarcador`), todos 100% em PT-BR, com logging de erros no `AppLogger` (Sentry) e espelhamento 1:1 em `test/`.
  - `isolamento_mvvm_modulos_test.dart`: incluir `lib/pages/mapa_global.dart`, `lib/view/function_library/mapa` e `lib/view/view_models/mapa_global_view_model.dart` nos guardiões arquiteturais (exceto `marcador_mapa.dart` quanto ao `AppLogger` — ou delegar logging ao ViewModel/callback para manter zero `services/` em `function_library/mapa`!).
    - *Refinamento*: para manter `lib/pages/mapa_global.dart` e `lib/view/function_library/mapa/` 100% livres de importações de `services/`, o carregamento de ícones pode capturar e repassar falhas via `MapaGlobalViewModel.registrarErro(mensagem, erro, stackTrace)` (que chama `AppLogger.instance.logError`) ou lançar para o chamador no ViewModel! Assim a fronteira MVVM fica imaculada.

### 4. Configuração Nativa Google Maps (Android e iOS)
- **Decisão**:
  - `frontend/pubspec.yaml`: adicionar `google_maps_flutter: ^2.19.0` e `google_maps_flutter_ios_sdk9: ^2.19.0` (ou versão compatível mais recente resolvida pelo `flutter pub get`).
  - `frontend/android/app/src/main/AndroidManifest.xml`: restaurar `<meta-data android:name="com.google.android.geo.API_KEY" android:value="AIzaSyCjd3zB7EP0VR5G5RXb3s6u0GKRXlTs9i8"/>` (chave oficial já existente em `google-services.json`), coberta por asserção em `android_manifest_test.dart`.
  - `frontend/ios/Runner/AppDelegate.swift`: restaurar `import GoogleMaps` e `GMSServices.provideAPIKey("AIzaSyBEN0WNF_d3mo1NSNyz1INq_YDedDDIhpo")` (chave oficial já existente em `GoogleService-Info.plist`) em `application(_:didFinishLaunchingWithOptions:)`.

## Risks / Trade-offs

- **Tamanho do binário com SDK embarcado** → O SDK nativo do Google Maps volta a fazer parte do APK/IPA mesmo com a flag `globoClimaBetaAtivo` ligada; aceito como trade-off temporário até a promoção definitiva do Mapa 3D, quando será feito novo corte limpo.
- **Compatibilidade de versão do `google_maps_flutter` com Flutter 3.50 / AGP 9.3.1 / Xcode 27** → Executar `flutter pub get`, `flutter analyze --fatal-infos --fatal-warnings`, suíte completa `flutter test` e validar os workflows de CI (`pr-code-validator`, `build_android`, `build_ios` se aplicável).
- **Chaves de API em `AndroidManifest.xml` / `AppDelegate.swift`** → São as mesmas chaves públicas de cliente restritas por bundle/assinatura já versionadas em `google-services.json` e `GoogleService-Info.plist` (commit `96f08252`).
