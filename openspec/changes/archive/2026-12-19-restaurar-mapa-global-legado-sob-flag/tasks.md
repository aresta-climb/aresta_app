# Tasks

## 1. Dependências e Configuração Nativa (Google Maps)

- [x] 1.1 Adicionar `google_maps_flutter` e `google_maps_flutter_ios_sdk9` em `frontend/pubspec.yaml`, executar `flutter pub get` e verificar resolução limpa do `pubspec.lock`.
- [x] 1.2 Restaurar a chave oficial do Google Maps em `frontend/android/app/src/main/AndroidManifest.xml` e `frontend/ios/Runner/AppDelegate.swift`, adicionar asserção da meta-data no `frontend/test/architecture/android_manifest_test.dart` e verificar `flutter test test/architecture/android_manifest_test.dart`.

## 2. Traduções (5 Idiomas)

- [x] 2.1 Adicionar as chaves de tradução do Mapa Global (`explorarVerNoMapa`, `mapaGlobalTitulo`) e atualizar o subtítulo de `configExploracaoClimaBetaSub` em `modelo_idioma_app.dart` e nos 5 dicionários (`pt`, `en`, `es`, `de`, `nl`), verificando com `flutter test test/idioma/`.

## 3. Modelos e Utilitários do Mapa Global (TDD)

- [x] 3.1 Criar em TDD `frontend/lib/view/view_models/mapa_pico_view_model.dart` e `frontend/test/view/view_models/mapa_pico_view_model_test.dart` (encapsulando `MetadadosIndice` e fábrica explícita `deValores`, sem mapas legados) e verificar 100% de passagem nos testes.
- [x] 3.2 Criar em TDD `frontend/lib/view/view_models/mapa_global_view_model.dart` e `frontend/test/view/view_models/mapa_global_view_model_test.dart` (resolução por `picoIds`, fallback para catálogo completo, download, localização via `LocalizadorGpsUsuario` e registro de erros via `AppLogger` sem importar `material.dart`) e verificar os testes.
- [x] 3.3 Criar em TDD `frontend/lib/view/function_library/mapa/marcador_mapa.dart` e `frontend/test/view/function_library/mapa/marcador_mapa_test.dart` (conversão segura de `ByteData`, cálculo de dimensões, bitmaps de pino e balão de texto truncado sem force-unwrap) e verificar os testes.
- [x] 3.4 Criar em TDD `frontend/lib/view/function_library/mapa/funcoes_mapa_global.dart` e `frontend/test/view/function_library/mapa/funcoes_mapa_global_test.dart` (`FaixaZoomMapa`, `obterFaixaZoom`, `construirMarcadoresMapaGlobal` com pino e rótulo desacoplado, e `exibirModalPicoMapa`) e verificar os testes.

## 4. Tela do Mapa Global, Navegação e Exclusividade sob Flag (TDD)

- [x] 4.1 Restaurar em TDD `MapaGlobalNode` (`nos_globais.dart`), poda reativa `podarNosMapaGlobal()` (`modelo_arvore_navegacao.dart`, `navegador_arvore.dart`, `wrapper_navegacao_arvore.dart`), construção em `construtor_view_arvore.dart` e guarda `AppNav.toMapaGlobal` (`funcoes_navegacao.dart`) bloqueando abertura quando `globoClimaBetaAtivo == true`, atualizando testes de navegação e verificando `flutter test test/navigation/`.
- [x] 4.2 Criar em TDD `frontend/lib/pages/mapa_global.dart` e `frontend/test/pages/mapa_global_test.dart` (Dumb UI com `GoogleMap`, 3 faixas de zoom, padding *edge-to-edge*, 1 botão de feedback na AppBar, FAB de localização via ViewModel e abertura de pico via `handlePicoSelection`) e verificar os testes.
- [x] 4.3 Integrar o cabeçalho com contagem e botão `"VER NO MAPA"` em `ListaCatalogoExplorarClassica` e conectar `aoAbrirMapaGlobal` em `ExplorarPage` somente no ramo `!globoClimaBetaAtivo`, atualizando `lista_catalogo_explorar_classica_test.dart`, `explorar_test.dart` e READMEs pertinentes (`lib/pages/README.md`, `lib/navigation/README.md`, `lib/view/README.md`), verificando os testes de página e widgets.

## 5. Validação Integrada, Arquitetura e Cobertura

- [x] 5.1 Atualizar `frontend/test/architecture/isolamento_mvvm_modulos_test.dart` para incluir os módulos do Mapa Global nas verificações de isolamento MVVM, espelhamento 1:1 e pureza do ViewModel, e verificar `flutter test test/architecture/`.
- [x] 5.2 Executar `flutter analyze --fatal-infos --fatal-warnings`, suíte completa `flutter test` e conferência de cobertura nos arquivos do Mapa Global, confirmando 0 erros/avisos e 100% de passagem.

## Workflow follow-up

- Arquivar a mudança `restaurar-mapa-global-legado-sob-flag` via `/openspec-archive-change` com sincronização da spec `estabilidade-mapa-marcadores`.
- Commitar (com DCO `git commit -s`), publicar branch, abrir Pull Request com dispensa explícita de PEA, aguardar CI verde e realizar merge na `main`.
