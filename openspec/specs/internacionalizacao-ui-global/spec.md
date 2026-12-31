# Spec: Internacionalização Global da UI (PEA-0023 — Fase 1)

## Purpose

Define a arquitetura tipada de internacionalização global da interface do aplicativo nos nove idiomas oficiais em BCP 47, incluindo detecção de idioma no arranque, suporte integral a direcionalidade RTL e carregamento localizado dos documentos legais.

## Requirements

### Requirement: Motor tipado slang em BCP 47 nos 9 idiomas oficiais
O aplicativo MUST utilizar `slang` + `slang_flutter` (`base_locale: pt-BR`) para toda a interface nos 9 idiomas (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), com paridade estrutural 100% verificada em CI e sem dicionário legado `ChaveTexto`.

#### Scenario: Paridade total e plurais CLDR
- **WHEN** `dart run slang` compila os 19 namespaces nos 9 locales
- **THEN** todas as chaves e parâmetros interpolados são idênticos em todos os locales, com suporte às 6 formas plurais CLDR do árabe e resolvedor cardinal em português.

### Requirement: Detecção Cold Start por lista completa do SO com negociação BCP 47
O aplicativo MUST resolver o idioma inicial na ordem: preferência salva (`SharedPreferences`, aceitando BCP 47 ou código legado `'pt'`) → lista ordenada completa `PlatformDispatcher.instance.locales` com negociação hierárquica BCP 47 (`pt-PT` → `pt-BR`, `en-GB` → `en`) → fallback global `en`.

#### Scenario: Usuário com idioma secundário suportado
- **WHEN** o dispositivo lista `[ko-KR, pt-PT]` e não há preferência salva
- **THEN** `ControladorIdiomaApp` seleciona `IdiomaApp.portugues` (`pt-BR`).

### Requirement: Suporte real a RTL, tipografia híbrida e ausência de letterSpacing
O aplicativo MUST suportar espelhamento RTL automático no idioma árabe (`android:supportsRtl="true"`, `EdgeInsetsDirectional`, `AlignmentDirectional`, `Directionality.ltr` em canvas técnicos), carregar `NotoSansArabic` + fallback CJK nativo do SO e proibir `letterSpacing` em toda `frontend/lib/`.

#### Scenario: Renderização sem overflow em 360×800
- **WHEN** as telas principais (`HomePage`, `ExplorarPage`, `MapaGlobalPage` clássico, `PicoDetailsPage`, `ViaPage`, `SettingsPage`, `TermsOfUsePage`, `LoginPage` em iOS e etapa OTP, `HubPerfilCadernetaPage`, `CadernetaPage` com *Meus Alertas* e histórico, `PaginaExcluirConta` e `PaginaContaExclusaoAgendada`) são renderizadas em `ar` (RTL), `de` e `ja` na viewport `360×800`
- **THEN** nenhuma exceção de overflow ou layout é emitida e `Directionality.of` reflete `TextDirection.rtl` em árabe.

### Requirement: Seletor sem bandeiras em Configurações e Termos de Uso nos 9 idiomas
O aplicativo MUST remover o botão de bandeiras da Home e expor o seletor `ISO · Nome Autônimo` exclusivamente em Configurações e na `AppBar` de `TermsOfUsePage`, carregando Termos de Uso e Política de Privacidade de `legal/repo/public/docs/<codigoIso>/`.

#### Scenario: Troca de idioma no primeiro acesso nos Termos de Uso
- **WHEN** o usuário altera o idioma no seletor compacto de `TermsOfUsePage`
- **THEN** o app atualiza imediatamente os textos da interface e recarrega os documentos legais correspondentes ao idioma escolhido.

### Requirement: Resumos do time gerenciados pelo slang
Os resumos descritivos dos membros do time na tela Sobre o Time MUST residir em `comunidade.i18n.yaml` (`timeResumos`) sob o `slang`, sem duplicação multilíngue no JSON embarcado `contribuicoes_time.json`.

#### Scenario: Exibição localizada da biografia do time
- **WHEN** o usuário abre o perfil de qualquer membro do time em qualquer um dos 9 idiomas
- **THEN** o texto descritivo é obtido diretamente de `Translations.comunidade.timeResumos`.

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
