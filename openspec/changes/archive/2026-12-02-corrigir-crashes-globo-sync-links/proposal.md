# Proposal

## Why

Três falhas ativas identificadas via Sentry em `main` comprometem a estabilidade visual e a confiabilidade operacional do aplicativo: (1) a superfície do Globo Explorar (`#42`) dispara `notifyListeners()` sincronamente dentro de `LayoutBuilder.build` ao registrar picos com altimetria em memória, provocando `FlutterError: setState() or markNeedsBuild() called during build` (`30` ocorrências escalando); (2) downloads concorrentes do mesmo croqui (`#41`) escrevem e renomeiam simultaneamente o mesmo `compilado.binarypb.tmp`, causando crash fatal `OSError (errno = 2)`; e (3) a abertura de links sociais na Comunidade (`#26`) força `LaunchMode.externalApplication`, falhando silenciosamente na tela e gerando falso erro no Sentry quando o sistema operacional bloqueia a saída externa.

## What Changes

- **Pureza de `build` no Globo Explorar (`Fixes #42`)**: Remove mutações reativas e chamadas síncronas a `notifyListeners()` de dentro de `CenaGloboExplorarViewModel.obterCurvasNivelVisiveis`, movendo o registro e sincronização em lote das coordenadas de referência dos picos para fora da fase de layout/build (`initState` e `didUpdateWidget` de `SuperficieGloboExplorar`).
- **Coalescência atômica de downloads por `picoId` (`Fixes #41`)**: Unifica downloads concorrentes do mesmo croqui em `SyncService` (tanto manuais quanto da Fase 2 de `syncIndex`) reutilizando a mesma `Future` em voo, elimina a remoção prematura de `downloadingCrags[id]` no `finally` interno de `_downloadOrUpdatePico` e antecipa a sinalização de progresso antes da solicitação de permissões em `ServicoDownloadSegundoPlano`.
- **Abertura resiliente de links externos na Comunidade (`Fixes #26`)**: **BREAKING** (comportamento observável de modo de lançamento): altera `abrirLinkExterno` para utilizar `LaunchMode.platformDefault`, retornando `Future<bool>` para que a interface (`ComunidadePage`) apresente `SnackBar` informativo com o endereço quando o SO recusar a abertura (`launched == false`), registrando `logAviso` em recusas do sistema operacional e reservando `logError` exclusivamente para exceções inesperadas.

## Capabilities

### New Capabilities
- `renderizacao-globo-explorar`: Garante pureza de leitura durante o ciclo de `build` e `LayoutBuilder` na superfície do Globo Explorar e sincronização atômica de referências altimétricas fora da fase de construção de widgets.

### Modified Capabilities
- `sincronizacao-cache-croquis`: Adiciona exclusão mútua / coalescência por `picoId` em downloads e atualizações de croquis e ciclo de vida contínuo de `downloadingCrags` até o fim do `rename` atômico.
- `comunidade-links-externos`: Atualiza o modo de abertura dos canais externos da Comunidade para `LaunchMode.platformDefault` com feedback visual em `SnackBar` e classificação de recusa do SO como aviso operacional (`logAviso`).

## Impact

- **Globo e Altimetria (`#42`)**: `frontend/lib/services/clima/servico_elevacao_offline.dart`, `frontend/lib/view/view_models/cena_globo_explorar_view_model.dart`, `frontend/lib/widgets/explorar/superficie_globo_explorar.dart` e respectivos testes 1:1.
- **Sincronização e Download (`#41`)**: `frontend/lib/services/http/sync_service.dart`, `frontend/lib/services/http/servico_download_segundo_plano.dart` e respectivos testes 1:1 (incluindo eliminação de `mocktail` legado em `servico_download_segundo_plano_test.dart` conforme Regra do Escoteiro do `AGENTS.md`).
- **Comunidade (`#26`)**: `frontend/lib/view/function_library/comunidade_functions.dart`, `frontend/lib/view/view_models/comunidade_view_model.dart`, `frontend/lib/pages/comunidade.dart`, dicionários de localização (se necessário) e respectivos testes 1:1.
