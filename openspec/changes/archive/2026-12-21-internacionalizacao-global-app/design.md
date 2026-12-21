# Design Técnico: Internacionalização Global no `aresta_app` (Fases 1 e 2)

## 1. Arquitetura da Fase 1 — UI em 9 Idiomas (`slang` + RTL + Tipografia)

### 1.1. Motor `slang` e Organização Modular
- **Configuração (`frontend/slang.yaml`):**
  - `base_locale: pt`, `fallback_strategy: base_locale`, `input_directory: lib/i18n`, `output_directory: lib/i18n/generated`, `output_file_name: strings.g.dart`, `namespaces: true`, `flutter_integration: true`, `translate_var: t`, **`lazy: false`**, **`timestamp: false`**, **`string_interpolation: braces`**.
  - Definir explicitamente `lazy: false` garante que os 9 locales sejam carregados em Dart puro síncrono sem imports `deferred`, permitindo `LocaleSettings.setLocaleRawSync(...)` em `O(1)` (`< 1 ms`) para qualquer um dos 9 idiomas.
- **Namespaces em `frontend/lib/i18n/<locale>/<modulo>.i18n.yaml`** (9 diretórios: `pt`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`):
  - `comum`, `navegacao`, `sistema`, `home`, `modalidades`, `explorar`, `clima`, `meus_croquis`, `pico`, `via`, `alerta`, `caderneta`, `perfil`, `auth`, `configuracoes`, `legal`, `feedback`, `compartilhamento`, `traducao_croqui`.
  - Migração dos pares binários manuais (`atualizadoHaAno/Anos`, `atualizadoHaMes/Meses`, `atualizadoHaDia/Dias`, `atualizadoHaHora/Horas`, `atualizadoHaMinuto/Minutos`, `tentativaSingular/Plural`, `contagemUmDia/Dias`, `chuvaProximaUmDia/Dias`, `filtroAtivoSingular/Plural`, `cooldownAposUm/Varios`, `cooldownCadaUm/Varios`, `aplicarUmResultado/VariosResultados`) para mapas plurais CLDR nativos do `slang` (incluindo as 6 categorias `zero`, `one`, `two`, `few`, `many`, `other` em `ar`).
  - Datas por extenso em `formatLegalDate` (`termos_de_uso.dart`) migradas para `DateFormat.yMMMMd(localeTag)` (`package:intl/intl.dart`), garantindo inicialização via `initializeDateFormatting()` (`package:intl/date_symbol_data_local.dart`) no fluxo de `ControladorIdiomaApp` / `main.dart` e em `frontend/test/flutter_test_config.dart` para que chamadas diretas nunca lancem `LocaleDataException`.
- **Camada de Controle (`lib/idioma/catalogo_idiomas_app.dart` e `lib/idioma/controlador_idioma_app.dart`):**
  - `IdiomaApp` (enum enxuto de 9 valores em `catalogo_idiomas_app.dart`): `portugues` (`pt`), `ingles` (`en`), `espanhol` (`es`), `frances` (`fr`), `alemao` (`de`), `italiano` (`it`), `holandes` (`nl`), `japones` (`ja`), `arabe` (`ar`), com `codigoIso`, `siglaExibicao` (`PT`..`AR`), `nomeAutonimo` (`Português`..`العربية`), `locale`, `appLocale` e `localeFeedbackCompativel` mapeando `Locale(codigoIso)` (sem `countryCode`) para os 7 idiomas suportados nativamente pelo pacote `feedback: ^3.2.0` (`pt`, `en`, `es`, `fr`, `de`, `ja`, `ar`) e `const Locale('en')` para `it` e `nl` (evitando `debugPrint` ruidoso).
  - `ControladorIdiomaApp.carregarDoDisco({SharedPreferences? prefsInjetado, Locale? localeSistemaInjetado})`:
    1. Inicializa `initializeDateFormatting()` (idempotente).
    2. Se `prefs.getString('idioma_app_selecionado')` pertencer aos 9 idiomas → usa-o;
    3. Senão, se `(localeSistemaInjetado ?? PlatformDispatcher.instance.locale).languageCode` pertencer aos 9 → usa-o;
    4. Senão → `IdiomaApp.ingles` (`en`).
    - Sincroniza `LocaleSettings.setLocaleRawSync(resolvido.codigoIso)` e `notificadorIdioma`.
  - `ControladorIdiomaApp.definirIdioma(...)` sincroniza `LocaleSettings.setLocaleRawSync` + `notificadorIdioma` + persiste em `SharedPreferences`.
  - Remoção integral de `lib/idioma/modelo_idioma_app.dart`, `lib/idioma/dicionario_*.dart`, `lib/idioma/tradutor_app.dart`, `lib/widgets/idioma/botao_bolha_idioma.dart`, `lib/widgets/idioma/bandeira_idioma_app.dart` e seus testes legados.
  - `frontend/test/flutter_test_config.dart`: inicializa `TestWidgetsFlutterBinding.ensureInitialized()`, chama `await initializeDateFormatting()`, fixa o idioma padrão de teste em `pt_BR` (`LocaleSettings.setLocaleRawSync('pt')` + `ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria()`) sem nenhum código de detecção de teste em produção.

### 1.2. `MaterialApp`, Seletor de Idioma e Documentos Legais
- **`frontend/lib/main.dart`**: envolver a raiz com `TranslationProvider` e configurar `MaterialApp` com `locale: idiomaAtivo.locale`, `supportedLocales: AppLocaleUtils.supportedLocales`, `localizationsDelegates: GlobalMaterialLocalizations.delegates` e `BetterFeedback(localeOverride: idiomaAtivo.localeFeedbackCompativel, ...)`.
- **`CartaoPreferenciaIdioma`** (`lib/widgets/configuracoes/cartao_preferencia_idioma.dart`): chips com `PT · Português`, `EN · English`, `ES · Español`, `FR · Français`, `DE · Deutsch`, `IT · Italiano`, `NL · Nederlands`, `JA · 日本語`, `AR · العربية` (sem bandeiras, sem `letterSpacing`).
- **`TermsOfUsePage`** (`lib/pages/termos_de_uso.dart`):
  - Sempre renderiza `AppBar` (inclusive quando `widget.showAcceptButton == true` no fluxo de primeiro acesso em `main.dart:378`, usando `automaticallyImplyLeading: false` e sem botão voltar nesse modo; quando `showAcceptButton == false`, preserva `BotaoVoltarComRetornoInicio` no `leading`).
  - Exibe botão compacto de idioma (`PopupMenuButton<IdiomaApp>` com `Icons.language_rounded` + sigla ISO) no `actions` do `AppBar`, visível tanto no primeiro acesso quanto via Configurações.
  - Ouve reativamente `ControladorIdiomaApp.instancia.notificadorIdioma` (em vez de carregar apenas uma vez no `initState`), recarregando `legal/repo/public/docs/<codigoIso>/termos-de-uso.md` e `politica-de-privacidade.md` via `didChangeDependencies`/listener e atualizando também o conteúdo da folha modal `_showPrivacyPolicy` caso aberta durante a troca de idioma.
  - `_onTapLink` intercepta `href == '#privacy-policy' || href.toUpperCase().contains('PRIVACIDADE')`.
  - `pubspec.yaml` inclui as 9 pastas `legal/repo/public/docs/{pt,en,es,fr,de,it,nl,ja,ar}/`.

### 1.3. Tipografia, Zero `letterSpacing`, RTL e Configuração Nativa (Android + Xcode)
- **Fontes:** embutir `NotoSansArabic-Regular.ttf` e `NotoSansArabic-Bold.ttf` oficiais (SIL OFL) em `frontend/fonts/`, declarar família `NotoSansArabic` em `pubspec.yaml`, configurar `fontFamilyFallback: const ['NotoSansArabic']` em `construirTemaClaro()` e `construirTemaEscuro()` (`lib/theme/temas.dart`) e `fontFamilyFallback: const ['Montserrat', 'NotoSansArabic']` nos 4 usos de `BebasNeue` (`grupo.dart:338,459` e `setor.dart:316,437`).
- **`letterSpacing`:** eliminar todas as 112 ocorrências em `frontend/lib/` e proteger com `test/architecture/proibicao_letter_spacing_test.dart`.
- **RTL:**
  - Migrar as 69 ocorrências de `EdgeInsets.fromLTRB`/`.only(left/right)` → `EdgeInsetsDirectional.fromSTEB`/`.only(start/end)` (ou `symmetric`/`all` quando simétricas), as 26 de `Alignment.*Left/Right` → `AlignmentDirectional.*Start/End`, e as 2 de `TextAlign.left/right` → `TextAlign.start/end`.
  - Substituir setas literais (`VER MAIS ->`, `VER TODOS ->`, `voltar (←)`) por texto limpo + `Icon(Icons.arrow_forward_rounded)` / `Icon(Icons.arrow_back_rounded)` (com `matchTextDirection` nativo).
  - Envolver com `Directionality(textDirection: TextDirection.ltr, ...)` os componentes cartográficos/técnicos (`MapaInterativo`, `SuperficieGloboExplorar`, coordenadas GPS e badges/filtros de grau).
- **Android e iOS/Xcode:**
  - `frontend/android/app/src/main/AndroidManifest.xml`: adicionar `android:supportsRtl="true"` na tag `<application>`.
  - `frontend/ios/Runner/Info.plist`: declarar `<key>CFBundleLocalizations</key>` com os 9 códigos (`pt`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`).
  - `frontend/ios/Runner/<locale>.lproj/InfoPlist.strings` (9 arquivos): localizar exclusivamente as 3 chaves permitidas (`NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSLocationWhenInUseUsageDescription`), sem reintroduzir `NSMicrophoneUsageDescription` ou `NSLocationAlways*`.
  - **`frontend/ios/Runner.xcodeproj/project.pbxproj`** (`objectVersion = 54`): registrar os 9 códigos em `knownRegions`, criar os 9 `PBXFileReference` apontando para `<locale>.lproj/InfoPlist.strings`, agrupá-los em um `PBXVariantGroup` (`InfoPlist.strings`) no grupo `Runner` e adicioná-lo a `PBXResourcesBuildPhase`, garantindo que `flutter build ios` embuta todos os 9 `.lproj` no `.app`/`.ipa` (validado em `test/architecture/paridade_i18n_test.dart`).

---

## 2. Arquitetura da Fase 2 — Traduções de Croquis + Limpeza de `ResumoCroqui`

### 2.1. Remoção Atômica de `ResumoCroqui.descricao` / `resumo`
- Remover acessos a `.descricao` sobre `MetadadosIndice` / `ResumoCroqui` em `metadados_indice.dart`, `card_croqui_view_model.dart`, `mapa_pico_view_model.dart`, `conjunto_dados_croqui.dart`, simplificar `resumo_pico.dart` e atualizar todos os testes afetados (`repositorio_dataset_test.dart`, `metadados_indice_test.dart`, `card_croqui_view_model_test.dart`, `mapa_pico_view_model_test.dart`, `test/widgets/card_pico_test.dart`, `test/caos/fabrica_dataset_caos.dart`).
- Expandir `test/architecture/contratos_protobuf_deprecados_test.dart` para proibir regressão de `ResumoCroqui.descricao` / `ResumoCroqui.resumo`.

### 2.2. Sincronização Offline (`sync_isolate.dart`) e Online (`servico_croqui_online.dart`)
- **`sync_isolate.dart` (linha ~305):** no ramo de faxina de recuperação (`else`), substituir `filePath.endsWith('.binarypb') || filePath.endsWith('.binarypb.tmp')` por comparação normalizada de caminho exato com `picoFilePath` e `tmpPicoFilePath`, limpando `traducoes/*.binarypb` órfãos sem remover o binário principal em preparação.
- **`servico_croqui_online.dart`:** adicionar `carregarPacoteTraducaoRemoto({required String urlBaseDiretorioCroqui, required String picoId, required Croqui croqui, required String idioma}) -> Future<Uint8List?>` (com helper puro `derivarUrlDiretorioCroqui` que deriva o diretório remoto diretamente do `ResumoCroqui.caminhoRelativo` — ex.: `$baseUrl/picos/$picoId` em produção ou `$baseUrl/$picoId` no Editor/prévia — ou da URL remota do `compilado.binarypb` em sessão online, mantendo simetria exata com `SyncIsolate:324-329` e `ProvedorImagemAresta._obterBaseDirDoIndice`):
  - Localiza `traducoes/$idioma.binarypb` em `croqui.arquivosExternos`; se ausente ou `idioma == croqui.idiomaOriginal`, retorna `null` sem requisição HTTP.
  - Verifica cache volátil em `$cacheDir/$picoId/traducoes/$idioma.binarypb.${ext.checksumSha256}` (validando SHA-256 antes de devolver).
  - Monta `$urlBaseDiretorioCroqui/traducoes/$idioma.binarypb?v=${ext.checksumSha256}`, baixa via `_buscarComRetentativas`, valida `sha256.convert(bytes).toString() == ext.checksumSha256` antes de persistir no cache volátil e devolver os bytes.
  - Em caso de SHA-256 divergente ou erro HTTP definitivo (não-offline), reporta ao Sentry via `AppLogger.instance.logFalhaSyncOuDownload` com `StackTrace`, `picoId`, `idioma` e `checksum`, seguindo com fallback explícito (`null` → `idioma_original`).

### 2.3. Separação MVVM Pura (`lib/data/modelos/` × `lib/services/traducao/` × Dumb UI)
Para respeitar integralmente `test/architecture/isolamento_mvvm_modulos_test.dart` (que proíbe imports de `services/` em `lib/utils/extrator_detalhes_tecnicos_via.dart`, `lib/pages/via.dart`, `lib/widgets/via/*` e `lib/view/function_library/via_functions.dart`):

- **Modelos e Índice Puro sem I/O (`lib/data/modelos/traducao_croqui.dart` + `_test.dart`):**
  - `StatusTransparenciaTraducao` (`nenhum`, `ia`, `desatualizada`, `exibindoOriginal`, `originalFallback`), `TextoResolvidoCroqui`, `EstadoTraducaoCroqui` e `ResolvedorTraducaoCroqui` (imutável, `O(1)` por `(uid, campo)`, cobrindo todas as 10 entidades e chaves da Matriz §2.2 inclusive `texto_visivel`).
  - Factory assíncrona `ResolvedorTraducaoCroqui.deBytesEmIsolate(Uint8List bytes)` usando `Isolate.run` (respeitando o orçamento de meio frame `< 4–8 ms` no UI Isolate).
  - `resolver(String uid, String campo, String textoOriginal)` e `avaliarStatusSecao(...)` respeitam instantaneamente `exibirOriginal` e `idiomaAtivo == idiomaOriginal`.
- **Orquestração de I/O, Cache e Sentry (`lib/services/traducao/gerenciador_traducao_croqui.dart` + `_test.dart`):**
  - Consumido exclusivamente por ViewModels (`PicoViewModel`, `DatasetRepository`, `ViaViewModel`) e pela árvore de navegação (`construtor_view_arvore.dart`).
  - Ouve `ControladorIdiomaApp.instancia.notificadorIdioma` e mantém `ValueNotifier<EstadoTraducaoCroqui>` por `picoId` com toggle instantâneo `alternarExibirOriginal(String picoId)` em memória.
  - Carrega `traducoes/<idioma>.binarypb` do disco local (`Isolate.run` + validação SHA-256) quando baixado offline ou via `ServicoCroquiOnline.carregarPacoteTraducaoRemoto` (usando o `baseDir` derivado de `caminhoRelativo`) quando em sessão online, inclusive ao trocar de idioma durante uma sessão online.
  - Qualquer falha de SHA-256, bytes corrompidos ou erro HTTP não-offline é reportada ao Sentry via `AppLogger` (`logFalhaSyncOuDownload`/`logError` com `StackTrace`, `picoId`, `idioma`, `checksum`) sem bloquear a abertura do croqui.
- **Widget Dumb UI (`lib/widgets/traducao/selo_transparencia_traducao.dart` + `_test.dart`):**
  - Importa apenas `lib/data/modelos/traducao_croqui.dart`, `lib/i18n/generated/strings.g.dart` e `lib/theme/cores_app.dart` (zero `services/`).
  - Renderiza os selos discretos da PEA-0023 §4.4 (*"Traduzido por IA · Ver original"*, *"Tradução pode estar desatualizada · Ver original"*, *"Original (XX) · Ver tradução"*, *"Original (XX)"*, ou `SizedBox.shrink()` quando no idioma original ou 100% humano atualizado).
- **Propagação de `Croqui` e Integração nas Telas e Modais:**
  - `construtor_view_arvore.dart`: repassar `croqui` para `SetorPage`, `GrupoPage` (linha 172), `ViaPage`, `MapasCarrosselPage`/`MapaInterativoPage` e para o modal `TextNode`.
  - **Modal `TextNode` (`construtor_view_arvore.dart` / `AppNav.toTextoModal`):** suportar fonte reativa vinculada ao `picoId`/`croqui` + lista de campos `(uid, campo)` (ex.: página única de Regras/Comunidade, subpáginas `PaginaTexto` ou *"Sobre o local"*), exibindo `SeloTransparenciaTraducao` no cabeçalho do modal e alternando o Markdown renderizado em tempo real ao tocar em *"Ver original"* / *"Ver tradução"*.
  - **`PicoViewModel` / `PicoDetailsPage`:** inicia carregamento do `GerenciadorTraducaoCroqui`, traduz `Croqui.resumo` (`(croqui.uid, 'resumo')`) e `Croqui.paginas` (base e subpáginas), e expõe `estadoTraducao` + `alternarExibirOriginal()`.
  - **`SubpaginasPicoViewModel` + `RegrasPicoPage` / `ExplorarLocalPage` / `ComunidadePicoPage` / `ApoiePicoPage`:** traduzem `paginas.*.conteudo`, `PaginaTexto.{titulo,subtitulo,conteudo}`, *"Sobre o local"* mapeado via `(croqui.uid, 'resumo')` (cobrindo `croqui.resumo` e `pico.descricao`) e `Patrocinador.mensagem` via `(pat.uid, 'mensagem')`, exibindo `SeloTransparenciaTraducao`.
  - **`GrupoPage` / `SetorPage`:** traduzem `(grupo.uid, 'descricao')` e `(setor.uid, 'descricao')` com `SeloTransparenciaTraducao`.
  - **`ViaViewModel` / `ExtratorDetalhesTecnicosVia` / `ViaPage` / `SecoesDetalhesVia`:** aceitam `ResolvedorTraducaoCroqui?` opcional (do pacote puro `lib/data/modelos/traducao_croqui.dart`), traduzem `(escalada.uid, 'descricao'|'protecoes_moveis'|'equipamento_recomendado'|'tipo_ancoragem'|'descricao_acesso'|'descricao_ancoragem')` e, em `extrairEnfiadas`, resolvem `(enf.uid, 'descricao')` e `(enf.uid, 'protecoes_moveis')` usando o próprio `enf.uid` de cada enfiada, exibindo `SeloTransparenciaTraducao`.
  - **`MapaInterativoPage._buildEscaladaCard`:** traduz a prévia `descricao` da escalada selecionada via `(escalada.uid, 'descricao')`. `ExtratorRotulosReferencia` permanece inalterado (`rotulo` jamais é traduzido).

### 2.4. Conformidade com `AGENTS.md` e Guardas de CI
- Atualizar `test/architecture/isolamento_mvvm_modulos_test.dart` removendo referências aos módulos legados excluídos (`lib/idioma/tradutor_app.dart`, `lib/widgets/idioma`) e registrando os novos módulos (`lib/idioma/catalogo_idiomas_app.dart`, `lib/data/modelos/traducao_croqui.dart`, `lib/services/traducao`, `lib/widgets/traducao`).
- Incluir `'i18n/generated'` em `kDiretoriosIgnorados` de `test/legal/conformidade_spdx_test.dart`.
- 100% PT-BR, anti-mocking (instâncias reais, `Directory.systemTemp`, `HttpServer` local em `localhost`, `SharedPreferences.setMockInitialValues`), 1:1 test mirroring e 100% de cobertura comportamental em todos os módulos novos e refatorados.
