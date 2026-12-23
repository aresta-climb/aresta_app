# Design: Internacionalização Global da UI (PEA-0023 — Fase 1)

## Arquitetura de Idioma e Reatividade

- `IdiomaApp` (`lib/idioma/catalogo_idiomas_app.dart`): catálogo imutável dos 9 idiomas com `codigoBcp47` (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), `codigoIso` (`pt`..`ar`), `siglaIso`, `nomeAutonimo`, `rotuloSeletor`, `locale`, `appLocale`, `ehRtl` e `localeFeedbackCompativel`.
- `ControladorIdiomaApp` (`lib/idioma/controlador_idioma_app.dart`): sincroniza `LocaleSettings` do `slang`, `ValueNotifier<IdiomaApp>`, persistência da tag BCP 47 em `SharedPreferences` e formatação `DateFormat.yMMMMd` via `intl`.
- `TranslationProvider` envolvendo o `MaterialApp` com `GlobalMaterialLocalizations.delegates` e `supportedLocales: AppLocaleUtils.supportedLocales`.

## Decisões Chave

- **BCP 47 na UI e compatibilidade de documentos legais**: o idioma-base do `slang` é `pt-BR` (`AppLocale.ptBr`), enquanto os documentos legais em `legal/repo/public/docs/<codigoIso>/` e `pt.lproj` no iOS utilizam `codigoIso` (`pt`).
- **Resumos do time no `slang` (Opção A)**: `MembroContribuidor` remove o mapa inline `resumo` do JSON embarcado e resolve `resumoLocalizado(Translations)` / `resumoNoIdioma(IdiomaApp)` diretamente do namespace `comunidade.timeResumos` do `slang`, preservando `creditos_croquis` em `contribuicoes_time.json`.
- **Segurança RTL**: todos os layouts direcionais usam `EdgeInsetsDirectional` e `AlignmentDirectional`; superfícies técnicas (canvas de croqui, mapa interativo, globo 3D e gráficos numéricos) permanecem isoladas em `Directionality(textDirection: TextDirection.ltr)`.
