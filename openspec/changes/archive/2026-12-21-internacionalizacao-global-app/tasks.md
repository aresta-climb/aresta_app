# Tarefas: Internacionalização Global do Aresta App — Fases 1 e 2 (PEA-0023)

## 1. Limpeza Atômica de `ResumoCroqui.descricao` e Submódulos (Pré-requisito de Compilação)

- [x] 1.1 Atualizar submódulos `frontend/lib/aresta_api` (`4312dfb`) e `frontend/legal/repo` (`93e611b`).
- [x] 1.2 Remover referências a `ResumoCroqui.descricao` e `ResumoCroqui.resumo` em `metadados_indice.dart`, `card_croqui_view_model.dart`, `mapa_pico_view_model.dart`, `resumo_pico.dart`, `conjunto_dados_croqui.dart` e atualizar todos os testes afetados (`repositorio_dataset_test.dart`, `metadados_indice_test.dart`, `card_croqui_view_model_test.dart`, `mapa_pico_view_model_test.dart`, `test/widgets/card_pico_test.dart`, `test/caos/fabrica_dataset_caos.dart`).
- [x] 1.3 Adicionar guarda arquitetural em `test/architecture/contratos_protobuf_deprecados_test.dart` bloqueando `ResumoCroqui.descricao` e `ResumoCroqui.resumo`.

## 2. Motor `slang`, Catálogo dos 9 Idiomas e Plurais CLDR (TDD)

- [x] 2.1 Adicionar `flutter_localizations`, `intl`, `slang`, `slang_flutter` e `slang_build_runner` em `frontend/pubspec.yaml` e configurar `frontend/slang.yaml` com `lazy: false`, `timestamp: false` e `string_interpolation: braces`.
- [x] 2.2 Criar arquivos modulares `frontend/lib/i18n/<locale>/<modulo>.i18n.yaml` para os 9 idiomas (`pt`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), migrando todas as 738 chaves existentes, plurais CLDR (incluindo as 6 formas árabes), novas chaves da Fase 2 e removendo setas literais (`->`, `←`), e gerar `lib/i18n/generated/`.
- [x] 2.3 Implementar `lib/idioma/catalogo_idiomas_app.dart` (+ teste espelhado, incluindo `localeFeedbackCompativel` para os 7 locales suportados por `feedback: ^3.2.0` + fallback `en` para `it`/`nl`) e refatorar `lib/idioma/controlador_idioma_app.dart` (+ teste espelhado) com ordem de detecção no Cold Start (`SharedPreferences` → OS locale → `en`), `initializeDateFormatting()` e sincronização com `LocaleSettings`.
- [x] 2.4 Atualizar `frontend/test/flutter_test_config.dart` (`initializeDateFormatting()` + locale padrão `pt_BR`) e `test/legal/conformidade_spdx_test.dart` ignorando `i18n/generated`.
- [x] 2.5 Migrar todas as chamadas em `frontend/lib/` e `frontend/test/` de `ChaveTexto`/`TradutorApp`/`.tr(` para `slang` (`context.t` / `t`) e `DateFormat.yMMMMd`, removendo integralmente `modelo_idioma_app.dart`, `dicionario_*.dart`, `tradutor_app.dart` e seus testes legados.

## 3. `MaterialApp`, Seletor sem Bandeiras e Documentos Legais Localizados (TDD)

- [x] 3.1 Integrar `TranslationProvider`, `locale`, `supportedLocales`, `localizationsDelegates` e `BetterFeedback.localeOverride` em `frontend/lib/main.dart`.
- [x] 3.2 Remover `BotaoBolhaIdioma` e `BandeiraIdiomaApp` (arquivos, testes e referências em `funcoes_home.dart` e `pico.dart`).
- [x] 3.3 Atualizar `CartaoPreferenciaIdioma` (`cartao_preferencia_idioma.dart` + teste) para exibir os 9 idiomas com sigla ISO + nome autônimo sem bandeiras.
- [x] 3.4 Declarar os 9 diretórios `legal/repo/public/docs/<locale>/` em `pubspec.yaml` e atualizar `TermsOfUsePage` (`termos_de_uso.dart` + teste) garantindo `AppBar` visível com seletor compacto de idioma inclusive no primeiro acesso (`showAcceptButton == true`, `automaticallyImplyLeading: false`), recarga reativa ao mudar `notificadorIdioma` (inclusive no modal `_showPrivacyPolicy`) e interceptação de `#privacy-policy`.

## 4. Tipografia Multi-Script, Remoção de `letterSpacing`, RTL e Configuração Nativa (Android + Xcode)

- [x] 4.1 Baixar `NotoSansArabic-Regular.ttf` e `NotoSansArabic-Bold.ttf` (SIL OFL) em `frontend/fonts/`, registrar em `pubspec.yaml`, configurar `fontFamilyFallback: const ['NotoSansArabic']` em `lib/theme/temas.dart` e corrigir os 4 usos de `BebasNeue` em `grupo.dart` e `setor.dart`.
- [x] 4.2 Remover todas as 112 ocorrências de `letterSpacing` em `frontend/lib/`.
- [x] 4.3 Migrar todas as ocorrências horizontais físicas (`EdgeInsets.fromLTRB`/`.only(left/right)`, `Alignment.*Left/Right`, `TextAlign.left/right`) para equivalentes direcionais, substituir setas literais por `Icon` direcionais e envolver `MapaInterativo`, `SuperficieGloboExplorar`, coordenadas GPS e badges/filtros de grau em `Directionality(textDirection: TextDirection.ltr, ...)`.
- [x] 4.4 Adicionar `android:supportsRtl="true"` em `AndroidManifest.xml`, `CFBundleLocalizations` em `ios/Runner/Info.plist`, criar os 9 `frontend/ios/Runner/<locale>.lproj/InfoPlist.strings` com exclusivamente `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` e `NSLocationWhenInUseUsageDescription`, e registrar `knownRegions`, `PBXFileReference`, `PBXVariantGroup` (`InfoPlist.strings`) e `PBXResourcesBuildPhase` em `frontend/ios/Runner.xcodeproj/project.pbxproj`.

## 5. Guardas Automatizados de CI e Isolamento MVVM (Fase 1)

- [x] 5.1 Criar `test/architecture/proibicao_letter_spacing_test.dart`.
- [x] 5.2 Criar `test/architecture/paridade_i18n_test.dart` (paridade dos 9 idiomas, placeholders, 9 pares de documentos legais + `#privacy-policy`, exclusivamente as 3 chaves nos 9 `InfoPlist.strings` e registro dos 9 idiomas/`InfoPlist.strings` no `project.pbxproj`).
- [x] 5.3 Criar `test/architecture/rtl_direcionalidade_test.dart` e atualizar `test/architecture/isolamento_mvvm_modulos_test.dart` para refletir a remoção de `tradutor_app.dart`/`widgets/idioma` e o registro dos novos módulos de idioma/tradução.
- [x] 5.4 Criar smoke tests parametrizados de layout em `ar` (`RTL`), `de` e `ja` para Home, Explorar, Pico, Via, Configurações e Termos de Uso sem `RenderFlex overflowed`.

## 6. Sincronização, Resolução em Isolate e Overlay de Traduções de Croquis (Fase 2 — TDD)

- [x] 6.1 Corrigir faxina de recuperação em `lib/services/http/sync_isolate.dart` (`picoFilePath`/`tmpPicoFilePath`) e adicionar teste de integração com limpeza de `traducoes/*.binarypb` órfãos.
- [x] 6.2 Implementar `carregarPacoteTraducaoRemoto` com derivação de `baseDir` via `ResumoCroqui.caminhoRelativo` (simétrica a `SyncIsolate` e `ProvedorImagemAresta`), validação SHA-256 e reporte no Sentry (`AppLogger`) em `lib/services/http/servico_croqui_online.dart` (+ testes com servidor HTTP local real).
- [x] 6.3 Criar `lib/data/modelos/traducao_croqui.dart` (`ResolvedorTraducaoCroqui` puro sem I/O com `Isolate.run`, `TextoResolvidoCroqui`, `StatusTransparenciaTraducao`, `EstadoTraducaoCroqui`) + teste espelhado 1:1 (100% cobertura).
- [x] 6.4 Criar `lib/services/traducao/gerenciador_traducao_croqui.dart` (carregamento offline/online, troca reativa de idioma, toggle `exibirOriginal`, reporte ao Sentry em corrupção/SHA-256) + teste espelhado 1:1 (100% cobertura).
- [x] 6.5 Criar widget Dumb UI `lib/widgets/traducao/selo_transparencia_traducao.dart` (sem imports de `services/`) + teste de widget espelhado 1:1 (100% cobertura).
- [x] 6.6 Propagar `Croqui` em `construtor_view_arvore.dart`, tornar o modal `TextNode` reativo com `SeloTransparenciaTraducao` + `exibirOriginal`, e integrar `GerenciadorTraducaoCroqui` / `ResolvedorTraducaoCroqui` / `SeloTransparenciaTraducao` em `PicoViewModel`/`PicoDetailsPage`, `SubpaginasPicoViewModel` + subpáginas (`Regras`, `Explorar` com `(croqui.uid, 'resumo')` para "Sobre o local", `Comunidade`, `Apoie`), `GrupoPage`, `SetorPage`, `ViaViewModel`/`ExtratorDetalhesTecnicosVia` (incluindo enfiadas por `enf.uid`)/`ViaPage`/`SecoesDetalhesVia` e `MapaInterativoPage._buildEscaladaCard` (sem alterar `ExtratorRotulosReferencia`), com testes de widget/integração.

## 7. Documentação e Validação Completa

- [x] 7.1 Atualizar `frontend/lib/idioma/README.md` e `README.md` (se aplicável).
- [x] 7.2 Executar `flutter analyze --fatal-infos --fatal-warnings`, `flutter test --coverage` (verificando 100% de cobertura nos novos/refatorados módulos) e confirmar zero regressões.
