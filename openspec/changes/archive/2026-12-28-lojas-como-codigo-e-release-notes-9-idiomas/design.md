# Design Técnico: Store Listings as Code, `release_notes` JSON Estrito e Sincronização de Lojas (`PMA-0055` — PR 5b)

## Arquitetura da Mudança

### 1. Estrutura Versionada `lojas/metadados/` (Somente Texto Puro)
- `lojas/metadados/fichas/{pt-BR,en,es,fr,de,it,nl,ja,ar}.yaml` (9 arquivos com cabeçalho SPDX MPL-2.0):
  - `idioma`: tag BCP 47 canônica idêntica ao nome do arquivo (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`).
  - `google_play`: `titulo` (≤ 30), `descricao_curta` (≤ 80), `descricao_completa` (≤ 4000).
  - `app_store`: `nome` (≤ 30), `subtitulo` (≤ 30), `palavras_chave` (≤ 100), `texto_promocional` (≤ 170), `descricao` (≤ 4000).
  - `urls`: `privacidade` (`https://arestaclimb.com<prefixoWeb>/politica-de-privacidade`), `suporte` (`https://arestaclimb.com<prefixoWeb>/contato`), `marketing` (`https://arestaclimb.com<prefixoWeb>/app`).
- `lojas/metadados/screenshots/roteiro.yaml` (SPDX MPL-2.0):
  - Declara o croqui real traduzido de referência (`croqui_referencia: br_mg_igarape_pedra_grande`), as resoluções oficiais (`google_play: 1080×1920`, `app_store_iphone_69: 1320×2868`) e as 5 telas canônicas (`home_catalogo`, `detalhes_pico`, `mapa_navegacao`, `croqui_via`, `caderneta_offline`), cada uma com `rota_chave`, `dispositivo_alvo`, `tema: dark` e `legendas` (`titulo` e `subtitulo`) nos 9 locales BCP 47.
- **Zero binários no Git**: o validador falha imediatamente se detectar qualquer `.png`, `.jpg`, `.jpeg`, `.webp`, `.gif` ou `.bmp` sob `lojas/`.

### 2. Biblioteca CLI Dart `validador_lojas_e_release_notes.dart` (Fonte Única via `aresta_api`)
- Localizada em `frontend/tool/release_tools/validador_lojas_e_release_notes.dart` (cabeçalho SPDX MPL-2.0, ≤ 650 linhas, espelho `frontend/test/tool/release_tools/validador_lojas_e_release_notes_test.dart`).
- Importa diretamente `catalogoIdiomasOficiaisAresta` de `package:frontend/aresta_api/openapi/generated/dart/idiomas_oficiais.dart`.
- **Contagem Unicode consistente**: todos os limites de caracteres são medidos após normalizar `\r\n` → `\n` usando Unicode code points (`texto.runes.length`), coincidindo 1:1 com `len()` do Python e com os contadores da Google Play e App Store Connect.
- Subcomandos determinísticos (com injeção de `ambiente`, `saida` e `erro`):
  1. `validar-fichas --dir-metadados <dir>`: valida 9 `.yaml`, zero extras/binários em `lojas/`, limites Google Play/App Store (`runes.length`), URLs localizadas com `prefixoWeb` e paridade 1:1 das 5 telas e legendas nos 9 idiomas em `screenshots/roteiro.yaml`.
  2. `validar-notas --json-env <VAR>` (ou `--json <str>`): exige JSON objeto com exatamente as 9 chaves BCP 47 de `catalogoIdiomasOficiaisAresta`, todos valores `String` não vazios após `trim()` e `runes.length <= 500` (Fail-Fast).
  3. `gerar-whatsnew --json-env <VAR> --saida-dir <dir>` (com flag opcional `--saida-androidpublisher-json <arq>`): grava os 9 `whatsnew-<localeGooglePlay>` e opcionalmente o array JSON `[{"language": "...", "text": "..."}]`.
  4. `gerar-notas-ios --json-env <VAR> --saida-json <arq>`: grava `{ "default": notas["pt-BR"], "<localeAppStore>": notas[bcp47], ... }` para leitura segura no `Fastfile`.
  5. `gerar-metadados-lojas --dir-metadados <dir> --saida-dir <dir>`: gera `<dir>/google_play/listings.json` e a árvore Fastlane `deliver` `<dir>/app_store/metadata/<localeAppStore>/{name,subtitle,keywords,promotional_text,description,privacy_url,support_url,marketing_url}.txt`.

### 3. Captura Real em Emulador Android KVM, Composição `dart:ui` com Fontes Reais e Publicador Google Play
- **Orquestrador de captura no host (`frontend/tool/release_tools/orquestrador_captura_screenshots.dart` + espelho `frontend/test/tool/release_tools/orquestrador_captura_screenshots_test.dart`)**:
  - Reutiliza o padrão já provado em produção pelo `smoke_test_pacote.dart` / `build_android.yml` (APK descartável compilado com `ORG_GRADLE_PROJECT_arestaSmokeCi=true` e `-PallowDebugSignForCiSmoke=true`, dispensando `integration_test` Gradle runner e `MainActivityTest`):
    - Sobe servidor HTTP loopback local em `127.0.0.1:<porta>` (acessível do emulador em `http://10.0.2.2:<porta>`) com token efêmero de autenticação;
    - Serve o croqui **real traduzido nos 9 idiomas** (baixado em tempo de execução no CI de `https://serving.arestaclimb.com/v4/` para `--dir-fixture-croqui`, com `compilado.binarypb`, imagens `.webp` reais e os 8 pacotes `traducoes/<locale>.binarypb` verificados via SHA-256 — zero dado fictício em `lib/` e zero binário de croqui novo no Git);
    - Recebe `POST /__captura__/tela-pronta?locale=<bcp47>&tela=<telaId>` do app em execução no emulador e executa `adb exec-out screencap -p` no host para capturar o framebuffer nativo real (incluindo `GoogleMap` e renderização real do Android) diretamente para `<dirBrutos>/<bcp47>/<telaId>.png` no filesystem do runner Linux, evitando qualquer limitação da sandbox Android;
    - Valida ao receber `POST /__captura__/concluido` que todos os 45 PNGs (9 locales × 5 telas) foram gravados com assinatura PNG válida.
- **Entrypoint descartável no emulador (`frontend/integration_test/captura_screenshots_lojas_main.dart`)**:
  - Confinado estritamente a `integration_test/` (jamais importado por `lib/`); inicializa a árvore real do aplicativo apontando para `CAPTURA_SERVER_URL`, itera sobre os 9 idiomas de `catalogoIdiomasOficiaisAresta` e as 5 telas do `roteiro.yaml`, aguarda o carregamento das traduções/imagens reais e sinaliza `POST /__captura__/tela-pronta`.
- **Compositor de screenshots `dart:ui` (`frontend/tool/release_tools/compositor_screenshots_loja.dart` + `frontend/test/tool/release_tools/compositor_screenshots_loja_test.dart` + runner `frontend/integration_test/executar_compositor_screenshots_test.dart`)**:
  - Por usar `dart:ui` (`PictureRecorder`/`Canvas`), é executado em CI exclusivamente via `flutter test integration_test/executar_compositor_screenshots_test.dart --dart-define=...` (jamais via `dart run`).
  - Carrega explicitamente os bytes `.ttf` reais via `ui.loadFontFromList` (eliminando fontes `Ahem`/`□□□`): `Montserrat-Regular.ttf` / `Montserrat-Bold.ttf` e `NotoSansArabic-Regular.ttf` / `NotoSansArabic-Bold.ttf` de `frontend/fonts/`, e `NotoSansJP-Regular.ttf` / `NotoSansJP-Bold.ttf` a partir de `--dir-fontes-cjk` (baixadas no workflow com verificação `sha256sum -c -` em `$RUNNER_TEMP/fonts_cjk/` — fora de `pubspec.yaml` `flutter.fonts` para zero bloat no APK/IPA!).
  - Renderiza moldura + legenda localizada (com `TextDirection.rtl` em `ar` e zero `letterSpacing`) nas resoluções exatas `1080×1920` (Google Play) e `1320×2868` (App Store 6.9") gravando em `google_play/screenshots/<localeGooglePlay>/` e `app_store/screenshots/<localeAppStore>/`.
- **Publicador Google Play testado (`frontend/tool/release_tools/publicar_fichas_google_play.py` + `frontend/tool/release_tools/publicar_fichas_google_play_test.py`)**:
  - Cabeçalho SPDX MPL-2.0; lê credencial exclusivamente de `ANDROID_PLAY_STORE_CONFIG_JSON` via `env:` gravando em `$RUNNER_TEMP/play-service-account.json` (`0600`), jamais via argumento CLI.
  - Executa transação atômica `androidpublisher v3` (`edits.insert` → `edits.listings.update` nos 9 locales → `edits.images.deleteall` + `edits.images.upload` em ordem determinística → `edits.commit`), abortando sem `commit` em caso de falha HTTP. Coberto por `publicar_fichas_google_play_test.py` executado no `pr-code-validator.yml`.

### 4. Workflows GitHub Actions e `Fastfile`
- **`.github/workflows/pr-code-validator.yml`**:
  - Adiciona steps `Validar Fichas de Loja (9 Idiomas)` (`dart run tool/release_tools/validador_lojas_e_release_notes.dart validar-fichas --dir-metadados ../lojas/metadados`) e `Executar Testes do Publicador Google Play (Python)` (`python3 -m unittest frontend/tool/release_tools/publicar_fichas_google_play_test.py -v`).
- **`.github/workflows/release_new_app_version.yml`**:
  - Step 1 (`Validar Notas de Lançamento (Fail-Early)` antes do checkout, `< 2s`): `python3` lendo `os.environ["NOTAS_LANCAMENTO"]`, validando estritamente formato JSON `dict` com 9 entradas `str` não vazias e `len(val.replace("\r\n", "\n")) <= 500` (sem duplicar a lista literal dos 9 locales no YAML).
  - Após `flutter pub get`: `dart run tool/release_tools/validador_lojas_e_release_notes.dart validar-notas --json-env NOTAS_LANCAMENTO` garantindo paridade canônica 1:1 com `catalogoIdiomasOficiaisAresta`.
- **`.github/workflows/build_android.yml`**:
  - Step com `working-directory: ./frontend` executando `dart run tool/release_tools/validador_lojas_e_release_notes.dart gerar-whatsnew --json-env NOTAS_LANCAMENTO --saida-dir build/whatsnew`, gerando todos os 9 `whatsnew-<locale_google_play>` em `frontend/build/whatsnew/` (alinhado com `whatsNewDirectory: frontend/build/whatsnew`).
- **`.github/workflows/submit_ios_review.yml` + `frontend/ios/fastlane/Fastfile`**:
  - Checkout com `submodules: 'recursive'`, setup Flutter, gera `$RUNNER_TEMP/notas_ios.json` a partir de `env: NOTAS_LANCAMENTO_JSON` (zero interpolação em shell) e passa `notas_json_path:"$RUNNER_TEMP/notas_ios.json"` para `bundle exec fastlane submeter_revisao`.
  - No `Fastfile`:
    - `submeter_revisao` lê `notas_json_path` via `JSON.parse` (validando `'default'` e `'pt-BR'`) e envia os 9 `locale_app_store` + `'default'` em `deliver(..., release_notes: mapa_notas)`.
    - Nova lane `:sincronizar_fichas` detecta automaticamente a versão `PREPARE_FOR_SUBMISSION` via `app&.get_edit_app_store_version(platform: Spaceship::ConnectAPI::Platform::IOS)` quando `:versao` for omitido (falhando com `UI.user_error!` claro em PT-BR se inexistente) e chama `deliver(..., overwrite_screenshots: true, submit_for_review: false, skip_binary_upload: true, skip_metadata: false, skip_screenshots: false, force: true, run_precheck_before_submit: false)`.
- **`.github/workflows/sincronizar_fichas_lojas.yml`**:
  - Exclusivamente `workflow_dispatch` (`dry_run: true` padrão, `publicar_google_play: true`, `publicar_app_store: true`, `versao_app_store: ''`), `permissions: contents: read`, todas as Actions pinadas em SHA-40.
  - Fluxo: valida e gera metadados → baixa croqui real traduzido de `serving.arestaclimb.com/v4/` + compila APK descartável + captura 45 screenshots no Android Emulator KVM via `orquestrador_captura_screenshots.dart` → baixa `NotoSansJP` verificada por SHA-256 → compõe PNGs via `flutter test integration_test/executar_compositor_screenshots_test.dart` → sobe sempre o artifact `preview-fichas-lojas` → publica no Google Play e App Store Connect apenas se `!inputs.dry_run`.

## Matriz de Integração Transversal

| Dimensão do Repositório | Impacto / Integração | Verificação |
|---|---|---|
| **Isolamento de produção (`lib/`, `pubspec.yaml`, cobertura 100%)** | Zero alteração em `frontend/lib/` e zero adição de `NotoSansJP` em `pubspec.yaml` (`flutter.fonts`) — o binário de produção das lojas não ganha 1 byte de dado fictício nem fonte extra. `conformidade_spdx_test.dart` passa a cobrir também `integration_test/`. | `isolamento_mvvm_modulos_test.dart`, `conformidade_spdx_test.dart`, `dart run tool/coverage_report.dart --minimo=100` |
| **Contratos canônicos `aresta_api` e URLs de `arestaclimb.com`** | Todos os 9 códigos BCP 47, `localeGooglePlay`, `localeAppStore` e `prefixoWeb` vêm exclusivamente de `catalogoIdiomasOficiaisAresta` (`aresta_api#66`), alinhados às URLs de `arestaclimb.com#51`. | `validador_lojas_e_release_notes_test.dart`, `fronteiras_contratos_aresta_api_test.dart` |
| **Captura KVM + Composição `dart:ui` + Fontes reais** | Orquestrador loopback (`10.0.2.2` + `adb exec-out screencap -p`) transfere capturas reais de croqui traduzido do emulador para o runner; compositor `dart:ui` roda via `flutter test` carregando `Montserrat`, `NotoSansArabic` e `NotoSansJP` com `ui.loadFontFromList`, `TextDirection.rtl` em `ar` e zero `letterSpacing`. (**Escala anti-flaky: N/A justificado** — 9 locales × 5 telas fixas.) | `orquestrador_captura_screenshots_test.dart`, `compositor_screenshots_loja_test.dart` |
| **Publicação atômica nas lojas e segurança de Workflows** | `publicar_fichas_google_play.py` testado em unidade (transação atômica + aborto sem `commit` em erro + credencial via `$RUNNER_TEMP` `0600`); `Fastfile` `:sincronizar_fichas` com autodetecção `PREPARE_FOR_SUBMISSION` e `overwrite_screenshots: true`; `NOTAS_LANCAMENTO_JSON` via `env:`; Actions em SHA-40; `dry_run: true` padrão; zero PNGs em `lojas/`. | `publicar_fichas_google_play_test.py`, `pipeline_release_arquitetura_test.dart`, CodeQL (`Analyze (actions)` e `Analyze (ruby)`) |
| **Harnesses de Caos e Smoke Test Pós-Build** | Zero impacto em código de runtime em `lib/` (`N/A` para novas etapas no caos/smoke; toda a suíte existente permanece 100% verde). | `flutter test --coverage` completo |
