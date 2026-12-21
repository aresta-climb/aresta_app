# Internacionalização Global (`lib/idioma/` e `lib/i18n/`)

Este módulo implementa a infraestrutura global de internacionalização do **Aresta Climb** (PEA-0023), combinando o motor tipado e síncrono **`slang` + `slang_flutter`** para a interface do aplicativo com a camada reativa de sobreposição offline-first de traduções de croquis (`lib/data/modelos/traducao_croqui.dart`, `lib/services/traducao/gerenciador_traducao_croqui.dart` e `lib/widgets/traducao/selo_transparencia_traducao.dart`).

---

## Catálogo Oficial dos 9 Idiomas (`IdiomaApp`)

| Enum | Código ISO | Rótulo no Seletor | Direção | Escrita / Tipografia |
|---|---|---|---|---|
| `IdiomaApp.portugues` | `pt` | `PT · Português` | `LTR` | Montserrat |
| `IdiomaApp.ingles` *(fallback global)* | `en` | `EN · English` | `LTR` | Montserrat |
| `IdiomaApp.espanhol` | `es` | `ES · Español` | `LTR` | Montserrat |
| `IdiomaApp.frances` | `fr` | `FR · Français` | `LTR` | Montserrat |
| `IdiomaApp.alemao` | `de` | `DE · Deutsch` | `LTR` | Montserrat |
| `IdiomaApp.italiano` | `it` | `IT · Italiano` | `LTR` | Montserrat |
| `IdiomaApp.holandes` | `nl` | `NL · Nederlands` | `LTR` | Montserrat |
| `IdiomaApp.japones` | `ja` | `JA · 日本語` | `LTR` | Montserrat + CJK nativa do SO |
| `IdiomaApp.arabe` | `ar` | `AR · العربية` | `RTL` | `NotoSansArabic` embutida (SIL OFL) |

---

## Detecção no Cold Start e Persistência

A resolução inicial em `ControladorIdiomaApp.carregarDoDisco()` segue estritamente a ordem:

1. Preferência explicitamente salva pelo usuário em `SharedPreferences` (`idioma_app_selecionado`), se pertencer aos 9 códigos suportados;
2. `PlatformDispatcher.instance.locale` (idioma do sistema operacional), se pertencer aos 9 códigos suportados;
3. Fallback global `IdiomaApp.ingles` (`en`).

---

## Arquitetura e Componentes

| Arquivo / Diretório | Responsabilidade |
|---|---|
| `lib/i18n/<locale>/<modulo>.i18n.yaml` | 20 namespaces modulares × 9 locales (180 arquivos) com plurais CLDR nativos (incluindo as 6 categorias do árabe: `zero`, `one`, `two`, `few`, `many`, `other`). |
| `lib/i18n/generated/` | Código Dart gerado por `dart run slang` (`lazy: false`, `timestamp: false`, `string_interpolation: braces`). |
| `lib/idioma/catalogo_idiomas_app.dart` | Enum `IdiomaApp`, metadados ISO/autônimos, `rotuloSeletor`, `ehRtl`, `localeFeedbackCompativel` (7 locales nativos do `feedback` + fallback `en` para `it`/`nl`) e `resolverParaColdStart`. |
| `lib/idioma/controlador_idioma_app.dart` | `ControladorIdiomaApp` sincronizando `LocaleSettings` do `slang`, `ValueNotifier<IdiomaApp>`, `SharedPreferences`, `DateFormat.yMMMMd` (`intl`) e extensões reativas `context.textos` / `context.idiomaApp`. |
| `lib/data/modelos/traducao_croqui.dart` | Modelos puros e `ResolvedorTraducaoCroqui` `O(1)` (com decodificação via `Isolate.run`) + `EstadoTraducaoCroqui` e `StatusTransparenciaTraducao`. |
| `lib/services/traducao/gerenciador_traducao_croqui.dart` | Carregamento offline/online de `traducoes/<idioma>.binarypb` com verificação SHA-256 em Isolate, reporte ao Sentry via `AppLogger` e toggle instantâneo `exibirOriginal`. |
| `lib/widgets/traducao/selo_transparencia_traducao.dart` | Selo editorial declarativo (Dumb UI) de transparência (IA, desatualizada, fallback original e alternância de idioma). |

---

## Pontos de Entrada na Interface

- **Tela de Configurações (`CartaoPreferenciaIdioma`)**: exibe os 9 idiomas com sigla ISO + nome autônimo (sem bandeiras nacionais).
- **Termos de Uso (`TermsOfUsePage`)**: seletor compacto (`Key('seletor_idioma_termos')`) sempre acessível na `AppBar`, inclusive no primeiro acesso (`showAcceptButton == true`), recarregando os documentos legais localizados em `legal/repo/public/docs/<locale>/`.

---

## Regeneração de Traduções

Após editar qualquer arquivo `.i18n.yaml` em `frontend/lib/i18n/`, execute dentro de `frontend/`:

```bash
dart run slang
flutter test test/architecture/paridade_i18n_test.dart
```
