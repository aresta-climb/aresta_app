# Internacionalização Global (`lib/idioma/`, `lib/i18n/` e `lib/services/traducao/`)

Este módulo implementa a infraestrutura global de internacionalização do **Aresta Climb** (PEA-0023 — Fases 1 e 2), combinando o motor tipado **`slang` + `slang_flutter`** (BCP 47 `pt-BR`) para a interface do aplicativo com a camada reativa de sobreposição offline-first/online sob demanda de traduções de croquis (`lib/data/modelos/traducao_croqui.dart`, `lib/services/traducao/gerenciador_traducao_croqui.dart` e `lib/widgets/traducao/selo_transparencia_traducao.dart`).

---

## Catálogo Oficial dos 9 Idiomas (`IdiomaApp`)

| Enum | Tag BCP 47 | Subtag ISO | Rótulo no Seletor | Direção | Escrita / Tipografia |
|---|---|---|---|---|---|
| `IdiomaApp.portugues` | `pt-BR` | `pt` | `PT · Português` | `LTR` | Montserrat |
| `IdiomaApp.ingles` *(fallback global)* | `en` | `en` | `EN · English` | `LTR` | Montserrat |
| `IdiomaApp.espanhol` | `es` | `es` | `ES · Español` | `LTR` | Montserrat |
| `IdiomaApp.frances` | `fr` | `fr` | `FR · Français` | `LTR` | Montserrat |
| `IdiomaApp.alemao` | `de` | `de` | `DE · Deutsch` | `LTR` | Montserrat |
| `IdiomaApp.italiano` | `it` | `it` | `IT · Italiano` | `LTR` | Montserrat |
| `IdiomaApp.holandes` | `nl` | `nl` | `NL · Nederlands` | `LTR` | Montserrat |
| `IdiomaApp.japones` | `ja` | `ja` | `JA · 日本語` | `LTR` | Montserrat + CJK nativa do SO |
| `IdiomaApp.arabe` | `ar` | `ar` | `AR · العربية` | `RTL` | `NotoSansArabic` embutida (SIL OFL) |

---

## Arquitetura e Componentes

| Arquivo / Diretório | Responsabilidade |
|---|---|
| `lib/i18n/<locale>/<modulo>.i18n.yaml` | 20 namespaces modulares × 9 locales (`pt-BR`..`ar` — 180 arquivos) com plurais CLDR nativos e `traducao_croqui.i18n.yaml`. |
| `lib/i18n/generated/` | Código Dart gerado por `dart run slang` (`base_locale: pt-BR`, `lazy: false`, `timestamp: false`). |
| `lib/idioma/catalogo_idiomas_app.dart` | Enum `IdiomaApp`, normalização e negociação hierárquica BCP 47 (`pt-PT` → `pt-BR`, `en-GB` → `en`) e detecção Cold Start sobre toda a lista `PlatformDispatcher.instance.locales`. |
| `lib/idioma/controlador_idioma_app.dart` | `ControladorIdiomaApp` sincronizando `LocaleSettings` (`slang`), `ValueNotifier<IdiomaApp>`, `SharedPreferences` (`codigoBcp47`), `DateFormat.yMMMMd` (`intl`), reação `O(1)` a `didChangeLocales` (Android 13+ `android:localeConfig`) e `context.textos` / `context.idiomaApp`. |
| `lib/idioma/delegado_localizacao_feedback.dart` | `DelegadoLocalizacaoFeedback` e `LocalizacoesFeedbackAresta` fornecendo rótulos nativos do `BetterFeedback` via cache `O(1)` do `slang` para todos os 9 idiomas (incluindo Italiano `it` e Holandês `nl`). |
| `lib/data/modelos/traducao_croqui.dart` | `CamposTraducaoCroqui` (chaves tipadas sem strings mágicas), `ResolvedorTraducaoCroqui` `O(1)` com `Isolate.run` e negociação BCP 47 (`idiomasEquivalentes`), `EstadoTraducaoCroqui` e `StatusTransparenciaTraducao`. |
| `lib/services/traducao/gerenciador_traducao_croqui.dart` | Carregamento offline/online de `traducoes/<tagBcp47>.binarypb` com validação SHA-256 em Isolate, reporte ao Sentry via `AppLogger` e toggle instantâneo `exibirOriginal`. |
| `lib/widgets/traducao/selo_transparencia_traducao.dart` | Selo editorial declarativo (Dumb UI) para tradução por IA, desatualizada, fallback original e alternância de idioma. |

---

## Regeneração de Traduções

Após editar qualquer arquivo `.i18n.yaml` em `frontend/lib/i18n/`, execute dentro de `frontend/`:

```bash
dart run slang
flutter test test/architecture/paridade_i18n_test.dart
```
