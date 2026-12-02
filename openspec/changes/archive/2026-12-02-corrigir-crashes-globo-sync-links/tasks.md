# Tasks

## 1. Pureza de Build no Globo Explorar (Issue #42)

- [x] 1.1 Escrever testes comportamentais falhando (Red) em `servico_elevacao_offline_test.dart`, `cena_globo_explorar_view_model_test.dart` e `superficie_globo_explorar_test.dart` reproduzindo a presença prévia de malha DEM `30m` em memória durante `LayoutBuilder.build` (`LOD >= 2.70`) e verificando ausência de `FlutterError`
- [x] 1.2 Implementar sincronização silenciosa/em lote em `ServicoElevacaoOffline`, `CenaGloboExplorarViewModel` e ciclo de vida (`initState`/`didUpdateWidget`) de `SuperficieGloboExplorar`, atualizando `README.md` pertinentes e validando com `flutter test` nos 3 testes espelhados (100% de cobertura)

## 2. Coalescência Atômica de Downloads por Pico (Issue #41)

- [x] 2.1 Refatorar `servico_download_segundo_plano_test.dart` removendo `mocktail` em favor de `SyncService` real com servidor HTTP local e Fake determinístico testado (`gerenciador_notificacao_download_fake.dart` + `_fake_test.dart`), adicionando testes falhando (Red) em `sync_service_test.dart` e `servico_download_segundo_plano_test.dart` para chamadas concorrentes ao mesmo `picoId` e permanência contínua em `downloadingCrags`
- [x] 2.2 Implementar coalescência por `picoId` em `SyncService` (`downloadCrag` + Fase 2 `_updateDownloadedPicos`) e `ServicoDownloadSegundoPlano`, remover limpeza prematura no `finally` de `_downloadOrUpdatePico`, atualizar `README.md` pertinentes e validar com `flutter test` nos testes espelhados (100% de cobertura)

## 3. Abertura Resiliente de Links Externos na Comunidade (Issue #26)

- [x] 3.1 Atualizar testes comportamentais falhando (Red) em `comunidade_functions_test.dart`, `comunidade_view_model_test.dart` e `comunidade_test.dart` validando `LaunchMode.platformDefault`, retorno `Future<bool>`, `logAviso` (sem `logError`) quando o SO retorna `false` e exibição de `SnackBar` com a URL
- [x] 3.2 Implementar `LaunchMode.platformDefault`, retorno `Future<bool>` em `abrirLinkExterno` / `ItemCanalComunidade.executar` e `acionarCanalComunidade` em `ComunidadePage`, atualizando `README.md` pertinentes e validando com `flutter test` nos 3 testes espelhados (100% de cobertura)

## 4. Verificação Arquitetural e Qualidade Integral

- [x] 4.1 Executar `flutter analyze`, `isolamento_mvvm_modulos_test.dart` e suíte de testes com `--coverage` verificando zero avisos, limites modulares respeitados e 100% de cobertura comportamental nos arquivos alterados

## Workflow follow-up

- Sincronizar delta specs para `openspec/specs/`, validar com `openspec validate --specs` e arquivar `corrigir-crashes-globo-sync-links` em `openspec/changes/archive/`.
- Realizar commit referenciando `Fixes #26, Fixes #41, Fixes #42` e fazer push para `origin/main`.
- Gerar relatório executivo em PDF resumindo as 9 issues investigadas, as 6 fechadas e as 3 corrigidas para compartilhamento no grupo de desenvolvimento.
