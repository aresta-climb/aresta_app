# Proposal: Internacionalização Global da UI do Aresta Climb (PEA-0023 — Fase 1)

## Why

O `aresta_app` utilizava um dicionário manual em Dart (`tradutor_app.dart` / `ChaveTexto`) limitado a 5 idiomas latinos (`pt`, `en`, `es`, `de`, `nl`), sem suporte a plurais CLDR, sem RTL, sem tipografia árabe/CJK, exibindo bandeiras nacionais na tela inicial e sem cobertura de francês (`fr`), italiano (`it`), japonês (`ja`) e árabe (`ar`). Além disso, os resumos dos membros do time eram duplicados em JSON fora do sistema de tradução.

## What Changes

Conforme a **PEA-0023 (Fase 1)** aprovada em `aresta_api`:

1. **Motor `slang` + `slang_flutter` em BCP 47 (`base_locale: pt-BR`)**:
   - Remoção completa de `tradutor_app.dart`, `dicionario_*.dart`, `modelo_idioma_app.dart`, `BandeiraIdiomaApp` e `BotaoBolhaIdioma`.
   - Adoção de 19 namespaces modulares × 9 locales (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), plurais CLDR nativos (incluindo 6 formas em árabe e resolvedor cardinal explícito em português) e migração dos resumos dos 4 membros do time (`comunidade.timeResumos`) para o `slang`.
2. **Detecção Cold Start com Lista Completa do SO e Negociação BCP 47**:
   - Preferência salva (`SharedPreferences`, aceitando BCP 47 e código legado `'pt'`) → lista ordenada completa `PlatformDispatcher.instance.locales` com negociação hierárquica BCP 47 (`pt-PT` → `pt-BR`, `en-GB` → `en`) → fallback global `en`.
3. **RTL Real, Tipografia Híbrida e Zero `letterSpacing`**:
   - Remoção global de `letterSpacing` (evitando quebra de ligaduras cursivas em árabe), adição de `NotoSansArabic` (SIL OFL) com fallback CJK nativo do SO, migração para `EdgeInsetsDirectional`/`AlignmentDirectional`, isolamento `TextDirection.ltr` em canvas topográficos/mapas/gráficos técnicos, `android:supportsRtl="true"` e 9 `InfoPlist.strings` no iOS.
4. **Seletor Sem Bandeiras + Documentos Legais nos 9 Idiomas**:
   - Seletor `ISO · Nome Autônimo` (`PT · Português`, `JA · 日本語`, `AR · العربية`) apenas em Configurações e no topo de `TermsOfUsePage` (inclusive no 1º acesso), apontando o submódulo `frontend/legal/repo` para os 9 idiomas de `arestaclimb.com#16`.
5. **Guardas Arquiteturais e Smoke Tests em CI**:
   - `paridade_i18n_test.dart`, `proibicao_letter_spacing_test.dart`, `rtl_direcionalidade_test.dart`, `android_manifest_test.dart` e `i18n_layout_overflow_smoke_test.dart` (360×800 em `ar`, `de` e `ja`).

## Impact

- Zero alterações de contrato Protobuf (`frontend/lib/aresta_api` permanece inalterado na `main`).
- A camada de tradução de croquis (`PacoteTraducaoCroqui`, `ResolvedorTraducaoCroqui`, `GerenciadorTraducaoCroqui` e remoção de `ResumoCroqui.descricao`) fica isolada na **Fase 2** (`aresta_app` PR Fase 2).
