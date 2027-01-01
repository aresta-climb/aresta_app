# Especificação Delta: Internacionalização Global da UI (`internacionalizacao-ui-global`)

## ADDED Requirements

### Requirement: Delegado de localização próprio do `BetterFeedback` nos 9 idiomas oficiais via `slang`
O aplicativo MUST substituir `GlobalFeedbackLocalizationsDelegate` e o workaround `localeFeedbackCompativel` por `DelegadoLocalizacaoFeedback` alimentado pelo cache `O(1)` do catálogo compilado `slang` (`appLocale.translations` para `feedback.{enviarBtn,perguntaTipo,navegar,desenhar}`), cobrindo todos os 9 idiomas oficiais (incluindo `it` e `nl`) e fazendo fallback explícito para inglês (`en`) apenas em locales desconhecidos.

#### Scenario: Overlay do `BetterFeedback` carrega rótulos nativos nos 9 idiomas incluindo Italiano e Holandês
- **WHEN** `DelegadoLocalizacaoFeedback.instancia.load(locale)` é invocado para cada um dos 9 idiomas de `catalogoIdiomasOficiaisAresta` ou `BetterFeedback.of(context).show(...)` é aberto em `it`, `nl` e `ar` (RTL)
- **THEN** retorna `LocalizacoesFeedbackAresta` via `appLocale.translations` (cache `O(1)`) com `submitButtonText`, `feedbackDescriptionText`, `navigate` e `draw` não vazios, renderiza os rótulos nativos nos botões `navigate_button` e `draw_button` em `it`, `nl` e `ar`, e todas as 4 montagens de `BetterFeedback` (`main.dart`, `main_smoke_ci.dart`, `executor_jornada_smoke_test.dart`, `fabrica_dataset_caos.dart`) usam `localeOverride: idiomaAtual.locale` sem `localeFeedbackCompativel`

### Requirement: Declaração nativa `android:localeConfig` e reação em runtime a `didChangeLocales`
O aplicativo Android MUST declarar `android:localeConfig="@xml/locales_config"` em `AndroidManifest.xml` apontando para `res/xml/locales_config.xml` contendo exatamente as 9 tags BCP 47 de `catalogoIdiomasOficiaisAresta`, e `_MyAppState` MUST encaminhar `WidgetsBindingObserver.didChangeLocales` para `ControladorIdiomaApp.sincronizarComLocalesSistema` em `O(1)` (zero I/O) para refletir alterações de idioma por aplicativo com a `FlutterEngine` viva em RAM.

#### Scenario: Manifesto Android e `locales_config.xml` espelham exatamente o catálogo canônico
- **WHEN** a suíte arquitetural `android_manifest_test.dart` valida `AndroidManifest.xml` e `res/xml/locales_config.xml`
- **THEN** confirma a presença de `android:localeConfig="@xml/locales_config"` no elemento `<application>` e a paridade exata entre os atributos `android:name` declarados no XML e `catalogoIdiomasOficiaisAresta.map((e) => e.codigoBcp47)`

#### Scenario: Troca de idioma por aplicativo no SO atualiza a UI em runtime sem sobrescrever preferência explícita
- **WHEN** o sistema operacional dispara `didChangeLocales` com a `FlutterEngine` já viva em RAM (ex.: mudança de idioma em Configurações do Android 13+)
- **THEN** se o usuário não salvou preferência manual em `SharedPreferences`, `ControladorIdiomaApp` adota imediatamente o novo idioma suportado via `IdiomaApp.resolverParaColdStart` sem I/O de disco
- **AND** se o usuário já definiu uma preferência manual explícita no aplicativo, o idioma escolhido no app permanece preservado
