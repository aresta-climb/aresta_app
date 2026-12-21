# Especificação: Internacionalização Global do Aresta App (`internacionalizacao-global-app`)

## Purpose
Estabelecer o motor de internacionalização modular (`slang`) em 9 idiomas (`pt`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), suporte completo a RTL e tipografia multi-script (`NotoSansArabic` + CJK nativo), detecção automática de idioma no Cold Start com seletor sem bandeiras, documentos legais localizados e consumo offline-first/online sob demanda de pacotes de tradução de croquis (`PacoteTraducaoCroqui`) com transparência editorial e observabilidade no Sentry, conforme aprovado na PEA-0023.

## Requirements

### Requirement: Motor Slang Modular nos 9 Idiomas com Plurais CLDR
O aplicativo MUST utilizar `slang`, `slang_flutter`, `flutter_localizations` e `intl` com arquivos YAML em `frontend/lib/i18n/<locale>/<modulo>.i18n.yaml` nos 9 idiomas (`pt`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), plurais CLDR nativos (incluindo as 6 formas árabes) e datas via `DateFormat.yMMMMd`, removendo o motor legado em `lib/idioma/`.

#### Scenario: Paridade de chaves, plurais árabes e formatação de data
- **WHEN** o aplicativo alterna para qualquer um dos 9 idiomas (`pt`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`)
- **THEN** todas as chaves da interface existem com placeholders idênticos, contagens plurais (`0`, `1`, `2`, `3`, `11`, `100` em `ar`) resolvem a forma CLDR correta e `formatLegalDate` formata datas no padrão local via `DateFormat.yMMMMd`.

### Requirement: Detecção Automática de Idioma no Cold Start e Isolamento de Testes
`ControladorIdiomaApp` MUST resolver o idioma inicial na ordem: preferência salva em `SharedPreferences` (`idioma_app_selecionado`) se pertencer aos 9 idiomas suportados; `PlatformDispatcher.instance.locale.languageCode` se suportado; fallback global `en`. `frontend/test/flutter_test_config.dart` MUST fixar o ambiente de testes em `pt_BR` sem código de teste na produção.

#### Scenario: Primeiro acesso de usuário com celular em japonês ou idioma não suportado
- **WHEN** `SharedPreferences` não possui `idioma_app_selecionado` e o SO reporta `ja_JP` (ou `ko_KR`)
- **THEN** `ControladorIdiomaApp` inicia em `ja` (ou fallback `en` para `ko_KR`), sincronizando `LocaleSettings` e `MaterialApp`.

### Requirement: Seletor de Idioma sem Bandeiras e Documentos Legais Localizados
O aplicativo MUST remover `BotaoBolhaIdioma` e `BandeiraIdiomaApp`, exibir seletor com sigla ISO e nome autônimo em `CartaoPreferenciaIdioma` e seletor compacto no `AppBar` de `TermsOfUsePage`, carregando `legal/repo/public/docs/<locale>/{termos-de-uso,politica-de-privacidade}.md` e interceptando `#privacy-policy`.

#### Scenario: Troca de idioma nos Termos de Uso no primeiro acesso
- **WHEN** o usuário seleciona um novo idioma no `AppBar` de `TermsOfUsePage` e toca no link da Política de Privacidade (`#privacy-policy`)
- **THEN** os Markdowns legais são recarregados imediatamente no idioma escolhido e o modal exibe a Política de Privacidade correspondente.

### Requirement: Tipografia Multi-Script e Proibição Global de `letterSpacing`
O aplicativo MUST embutir `NotoSansArabic-Regular.ttf` e `NotoSansArabic-Bold.ttf` com `fontFamilyFallback` nos temas claro/escuro e nos usos de `BebasNeue`, e MUST eliminar todas as ocorrências de `letterSpacing` em `frontend/lib/` (exceto `aresta_api/`).

#### Scenario: Guarda de proibição de `letterSpacing`
- **WHEN** `test/architecture/proibicao_letter_spacing_test.dart` analisa `frontend/lib/`
- **THEN** zero ocorrências de `letterSpacing` são encontradas em código de produção.

### Requirement: Suporte Completo a RTL, Isolamento Técnico LTR e Configuração Nativa
O aplicativo MUST migrar alinhamentos e espaçamentos horizontais físicos para variantes direcionais, substituir setas literais em strings por ícones direcionais, isolar componentes cartográficos/técnicos (`MapaInterativo`, `SuperficieGloboExplorar`, GPS e badges de grau) em `Directionality(textDirection: TextDirection.ltr)`, ativar `android:supportsRtl="true"` e criar os 9 `ios/Runner/<locale>.lproj/InfoPlist.strings` apenas com as 3 chaves permitidas.

#### Scenario: Guardas de CI e smoke tests de layout em `ar`, `de` e `ja`
- **WHEN** `paridade_i18n_test.dart`, `rtl_direcionalidade_test.dart` e os smoke tests parametrizados em `ar` (`RTL`), `de` e `ja` são executados
- **THEN** zero divergências de tradução/documentos/InfoPlist, zero alinhamentos físicos fora de allowlist e zero erros de `RenderFlex overflowed` ocorrem.

### Requirement: Limpeza Atômica de `ResumoCroqui.descricao` e Faxina Segura no `SyncIsolate`
O aplicativo MUST remover todo acesso a `ResumoCroqui.descricao` e `ResumoCroqui.resumo` (protegido por `contratos_protobuf_deprecados_test.dart`) e corrigir o ramo de recuperação em `sync_isolate.dart` para preservar apenas `picoFilePath` e `tmpPicoFilePath`, removendo `traducoes/*.binarypb` órfãos.

#### Scenario: Faxina de recuperação remove pacote de tradução órfão
- **WHEN** `sync_isolate.dart` executa a recuperação sem `oldPicoData` e existe `traducoes/fr.binarypb` ausente em `newPicoData.arquivosExternos`
- **THEN** `traducoes/fr.binarypb` é excluído enquanto `compilado.binarypb` e os pacotes ativos em `arquivosExternos` são preservados.

### Requirement: Resolução de `PacoteTraducaoCroqui` em Isolate, Transparência Editorial e Sentry
O aplicativo SHALL baixar sob demanda apenas `traducoes/<idiomaAtivo>.binarypb` em `ServicoCroquiOnline` com validação SHA-256, desserializar `PacoteTraducaoCroqui` em `Isolate.run` gerando um `ResolvedorTraducaoCroqui` `O(1)`, exibir selos discretos de transparência editorial com toggle `exibirOriginal`, e reportar corrupção/SHA-256/erro HTTP não-offline ao Sentry via `AppLogger` com fallback para `idioma_original`.

#### Scenario: Alternância instantânea para o original em croqui traduzido por IA
- **WHEN** um usuário em `en` abre um croqui em `pt` com `traducoes/en.binarypb` (`origem == ORIGEM_TRADUCAO_IA`)
- **THEN** as telas exibem o texto traduzido com selo *"Traduzido por IA · Ver original"* e o toque alterna sincronamente para `pt` sem recarregar do disco nem da rede.

#### Scenario: Pacote corrompido ou SHA-256 divergente reporta ao Sentry sem bloquear a tela
- **WHEN** `traducoes/ja.binarypb` falha na verificação SHA-256 ou possui bytes corrompidos
- **THEN** o erro é reportado via `AppLogger` com `StackTrace`, `picoId`, `idioma` e `checksum`, e o croqui abre normalmente no `idioma_original` com aviso discreto de fallback.
