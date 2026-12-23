# Tasks: Internacionalização Global da UI (PEA-0023 — Fase 1)

- [x] Configurar `slang` + `slang_flutter` (`base_locale: pt-BR`) com 19 namespaces × 9 idiomas e plurais CLDR
- [x] Migrar 100% da UI (incluindo confirmação reforçada de exclusão de conta do PR #79) para `slang` e remover `tradutor_app.dart` / `ChaveTexto`
- [x] Migrar os resumos do time para `comunidade.i18n.yaml` (`timeResumos`) mantendo `creditos_croquis` intacto
- [x] Implementar negociação hierárquica BCP 47 e lista completa `PlatformDispatcher.instance.locales` em `IdiomaApp` / `ControladorIdiomaApp`
- [x] Remover `BandeiraIdiomaApp` e `BotaoBolhaIdioma`; manter seletores `ISO · Autônimo` em Configurações e Termos de Uso
- [x] Adicionar `NotoSansArabic`, remover globalmente `letterSpacing`, migrar RTL direcional + isolamento LTR de canvas técnicos, `android:supportsRtl="true"` e 9 `InfoPlist.strings`
- [x] Apontar submódulo `frontend/legal/repo` para os 9 idiomas de `arestaclimb.com#16`
- [x] Adicionar guardas arquiteturais de CI (`paridade_i18n`, `proibicao_letter_spacing`, `rtl_direcionalidade`, `android_manifest`) e smoke tests 360×800 (`ar`, `de`, `ja`)
- [x] Validar `flutter analyze --fatal-infos --fatal-warnings`, 100% de cobertura nos módulos novos/refatorados e suíte completa `flutter test`
