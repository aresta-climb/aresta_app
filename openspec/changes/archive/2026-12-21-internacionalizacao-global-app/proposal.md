# Proposta: Internacionalização Global do Aresta App — Fases 1 e 2 (PEA-0023)

## Why

A **PEA-0023** (*Internacionalização Global do Aresta — 9 Idiomas na UI e Tradução Offline-First de Croquis*) estabelece a expansão global do aplicativo móvel `aresta_app` para **9 idiomas oficiais** (`pt`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), cobrindo scripts latinos, CJK (japonês) e escrita RTL cursiva (árabe), além da tradução offline-first e sob demanda do conteúdo editorial dos croquis produzidos pelo `aresta_db`.

Hoje o `aresta_app` utiliza um dicionário manual em Dart (`ChaveTexto` + `dicionario_*.dart`) limitado a 5 idiomas latinos sem plurais CLDR, sem `flutter_localizations`/`intl`, sem suporte a RTL nem fonte árabe, com 112 usos de `letterSpacing` (que rompem ligaduras do árabe), bandeiras nacionais no seletor de idioma e sem leitura dos pacotes `traducoes/<locale>.binarypb`. Além disso, a atualização do submódulo `aresta_api` (PR `#34`, commit `4312dfb`) remove os campos mortos `ResumoCroqui.descricao` e `ResumoCroqui.resumo`, exigindo sincronização atômica dos mapeamentos residuais no cliente.

## What Changes

### Fase 1 — Infraestrutura de UI em 9 Idiomas, Tipografia, RTL e Documentos Legais
- Substituição integral (corte limpo, Princípio VIII) do motor artesanal (`lib/idioma/modelo_idioma_app.dart`, `dicionario_*.dart`, `tradutor_app.dart`) por **`slang` + `slang_flutter` + `flutter_localizations` + `intl`** com arquivos YAML modulares em `frontend/lib/i18n/<locale>/<modulo>.i18n.yaml` para os 9 idiomas, código Dart gerado em `lib/i18n/generated/`, plurais CLDR nativos (incluindo as 6 formas do Árabe) e datas via `DateFormat.yMMMMd`.
- Detecção automática de idioma no Cold Start em `ControladorIdiomaApp` (preferência salva em `SharedPreferences` → `PlatformDispatcher.instance.locale.languageCode` se nos 9 suportados → fallback `en`), mantendo `pt_BR` como padrão determinístico em `frontend/test/flutter_test_config.dart`.
- Integração completa no `MaterialApp` (`locale`, `supportedLocales`, `localizationsDelegates`, `TranslationProvider`, `BetterFeedback`).
- Remoção integral de `BotaoBolhaIdioma` e `BandeiraIdiomaApp` (Home e Pico); atualização de `CartaoPreferenciaIdioma` (`configuracoes.dart`) com sigla ISO + nome autônimo (`PT · Português`, `JA · 日本語`, `AR · العربية`, sem bandeiras) e adição de seletor compacto de idioma no `AppBar` de `TermsOfUsePage`, carregando `legal/repo/public/docs/<locale>/{termos-de-uso,politica-de-privacidade}.md` (submódulo `arestaclimb.com#16`, commit `93e611b`) com interceptação da âncora `(#privacy-policy)`.
- Empacotamento de `NotoSansArabic-Regular.ttf` e `NotoSansArabic-Bold.ttf` (SIL OFL) em `frontend/fonts/` com `fontFamilyFallback: const ['NotoSansArabic']` global em `temas.dart` e correção dos 4 usos de `BebasNeue` em `grupo.dart` e `setor.dart`.
- Eliminação global de todas as 112 ocorrências de `letterSpacing` em `frontend/lib/`.
- Migração de `EdgeInsets.fromLTRB`/`.only(left/right)`, `Alignment.*Left/Right` e `TextAlign.left/right` para equivalentes direcionais (`EdgeInsetsDirectional`, `AlignmentDirectional`, `TextAlign.start/end`), substituição de setas literais em strings (`VER MAIS ->`, `VER TODOS ->`, `voltar (←)`) por ícones direcionais e isolamento explícito `Directionality(textDirection: TextDirection.ltr, ...)` em componentes cartográficos/técnicos (`MapaInterativo`, `SuperficieGloboExplorar`, coordenadas GPS e badges/filtros de grau).
- Configuração nativa RTL: `android:supportsRtl="true"` em `AndroidManifest.xml`, `CFBundleLocalizations` em `ios/Runner/Info.plist` e 9 arquivos `frontend/ios/Runner/<locale>.lproj/InfoPlist.strings` localizando exclusivamente `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` e `NSLocationWhenInUseUsageDescription`.
- 4 guardas automatizados de CI: `proibicao_letter_spacing_test.dart`, `paridade_i18n_test.dart`, `rtl_direcionalidade_test.dart` e smoke tests parametrizados de overflow em `ar`, `de` e `ja`.

### Fase 2 — Traduções Offline-First e Sob Demanda de Croquis + Limpeza Atômica de `ResumoCroqui`
- Atualização dos submódulos `frontend/lib/aresta_api` (`4312dfb`, `aresta_api#34`) e `frontend/legal/repo` (`93e611b`, `arestaclimb.com#16`).
- Remoção atômica de referências a `ResumoCroqui.descricao` / `ResumoCroqui.resumo` em `metadados_indice.dart`, `card_croqui_view_model.dart`, `mapa_pico_view_model.dart`, `resumo_pico.dart`, `conjunto_dados_croqui.dart` e testes, mais guarda arquitetural em `contratos_protobuf_deprecados_test.dart`.
- Correção da faxina de recuperação em `sync_isolate.dart` (`filePath == picoFilePath || filePath == tmpPicoFilePath`) para limpar `traducoes/*.binarypb` órfãos.
- Download sob demanda e cache volátil com validação SHA-256 do pacote `traducoes/<idiomaAtivo>.binarypb` em `servico_croqui_online.dart` (`temp_cache/<picoId>/traducoes/<idioma>.binarypb.<sha256>`) e carregamento offline em `Isolate.run` gerando índice imutável `ResolvedorTraducaoCroqui` (`O(1)` por `(uid, campo)`).
- Controlador reativo de tradução do croqui ativo (suportando troca de idioma online/offline em tempo real e toggle local `exibirOriginal`) integrado às telas de croqui (Hub do Pico, subpáginas `Regras`/`Explorar`/`Comunidade`/`Apoie`, Setor, Grupo e Via) com selos discretos de transparência (*"Traduzido por IA · Ver original"*, *"Tradução pode estar desatualizada · Ver original"*, *"Original (XX)"*).
- Observabilidade obrigatória no Sentry via `AppLogger` em falhas de SHA-256, bytes corrompidos ou erro HTTP definitivo (não-offline) ao carregar `traducoes/<locale>.binarypb`, com fallback explícito para `idioma_original`.

## Capabilities

### New Capabilities
- `internacionalizacao-global-app`: Motor `slang` nos 9 idiomas, tipografia multi-script (`Montserrat` + `NotoSansArabic` + CJK do SO), suporte completo a RTL, documentos legais localizados com seletor em Termos de Uso/Configurações, 4 guardas de CI e resolução offline/online em `Isolate` de pacotes `PacoteTraducaoCroqui` com transparência editorial e observabilidade no Sentry.

### Modified Capabilities
- Remoção de `ResumoCroqui.descricao`/`resumo` do índice local (`contratos_protobuf_deprecados_test.dart`).
- Correção de faxina de recuperação de pacotes em `sync_isolate.dart`.
- Expansão de `servico_croqui_online.dart` para download sob demanda do pacote binário de tradução do idioma ativo.

## Impact

- **Submódulos:** `frontend/lib/aresta_api` (`4312dfb`), `frontend/legal/repo` (`93e611b`).
- **Dependências:** `flutter_localizations`, `intl`, `slang`, `slang_flutter` (+ `slang_build_runner` dev).
- **Assets e Fontes:** 9 pastas `legal/repo/public/docs/<locale>/`, `fonts/NotoSansArabic-{Regular,Bold}.ttf`.
- **Nativo:** `AndroidManifest.xml`, `ios/Runner/Info.plist`, 9 `ios/Runner/<locale>.lproj/InfoPlist.strings`.
- **Código Dart e Testes:** Migração de todas as chamadas `ChaveTexto`/`.tr(` para `slang`, remoção de arquivos legados de idioma/bandeiras, criação de `ResolvedorTraducaoCroqui`, `ServicoTraducaoCroqui`, widget `SeloTransparenciaTraducao` e testes espelhados 1:1 com 100% de cobertura comportamental.
