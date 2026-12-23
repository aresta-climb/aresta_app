# Internacionalização Global da UI (`lib/idioma/` e `lib/i18n/`)

Este módulo implementa a infraestrutura global de internacionalização da interface do **Aresta Climb** (PEA-0023 — Fase 1), combinando o motor tipado e síncrono **`slang` + `slang_flutter`** sobre `flutter_localizations` e `intl` com suporte nativo a RTL (Árabe), plurais CLDR, tipografia híbrida e negociação hierárquica BCP 47.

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

## Detecção no Cold Start e Negociação BCP 47

A resolução inicial em `ControladorIdiomaApp.carregarDoDisco()` segue estritamente a ordem:

1. Preferência explicitamente salva pelo usuário em `SharedPreferences` (`idioma_app_selecionado`), resolvida por negociação hierárquica BCP 47 (aceitando tanto `'pt-BR'` quanto o código legado `'pt'`);
2. Lista ordenada completa de idiomas preferidos do sistema operacional (`PlatformDispatcher.instance.locales` — Android `LocaleList` / iOS `Locale.preferredLanguages`), escolhendo o primeiro idioma compatível via negociação hierárquica BCP 47 (ex.: `pt-PT` → `pt-BR`, `en-GB` → `en`);
3. Fallback global `IdiomaApp.ingles` (`en`).

---

## Arquitetura e Componentes

| Arquivo / Diretório | Responsabilidade |
|---|---|
| `lib/i18n/<locale>/<modulo>.i18n.yaml` | 19 namespaces modulares × 9 locales (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar` — 171 arquivos) com plurais CLDR nativos (incluindo as 6 categorias do árabe: `zero`, `one`, `two`, `few`, `many`, `other`) e resumos do time em `comunidade.i18n.yaml` (`timeResumos`). |
| `lib/i18n/generated/` | Código Dart gerado por `dart run slang` (`base_locale: pt-BR`, `lazy: false`, `timestamp: false`, `string_interpolation: braces`). |
| `lib/idioma/catalogo_idiomas_app.dart` | Enum `IdiomaApp`, tags BCP 47, metadados ISO/autônimos, `rotuloSeletor`, `ehRtl`, `localeFeedbackCompativel` (7 locales nativos do `feedback` + fallback `en` para `it`/`nl`), `normalizarTagBcp47`, negociação hierárquica e `resolverParaColdStart`. |
| `lib/idioma/controlador_idioma_app.dart` | `ControladorIdiomaApp` sincronizando `LocaleSettings` do `slang`, `ValueNotifier<IdiomaApp>`, `SharedPreferences` (persistindo `codigoBcp47`), `DateFormat.yMMMMd` (`intl`) e extensões reativas `context.textos` / `context.idiomaApp`. |

---

## Pontos de Entrada na Interface

- **Tela de Configurações (`CartaoPreferenciaIdioma`)**: exibe os 9 idiomas com sigla ISO + nome autônimo (`PT · Português`), sem bandeiras nacionais.
- **Termos de Uso (`TermsOfUsePage`)**: seletor compacto (`Key('seletor_idioma_termos')`) sempre acessível na `AppBar`, inclusive no primeiro acesso (`showAcceptButton == true`), recarregando os documentos legais localizados em `legal/repo/public/docs/<codigoIso>/`.

---

## Regeneração de Traduções

Após editar qualquer arquivo `.i18n.yaml` em `frontend/lib/i18n/`, execute dentro de `frontend/`:

```bash
dart run slang
flutter test test/architecture/paridade_i18n_test.dart
```
