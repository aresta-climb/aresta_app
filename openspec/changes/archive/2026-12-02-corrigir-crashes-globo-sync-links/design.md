# Design

## Context

Veja `proposal.md` para a motivação das 3 issues ativas em `main` (`#42`, `#41` e `#26`). O design respeita estritamente a separação MVVM validada por `isolamento_mvvm_modulos_test.dart` (widgets e páginas Dumb UI não importam `services/`, ViewModels permanecem desacoplados de `BuildContext`, limite modular de `< 650` linhas por arquivo e proibição de mocks internos como `mocktail`).

## Goals / Non-Goals

**Goals:**
- Eliminar 100% das mutações e notificações síncronas durante `build`/`LayoutBuilder` no Globo Explorar (`#42`).
- Garantir exclusão mútua / coalescência por `picoId` em todas as rotas de download/atualização de croquis (`#41`), mantendo `downloadingCrags` íntegro do início ao fim.
- Adotar `LaunchMode.platformDefault` com retorno tipado `Future<bool>`, `SnackBar` com URL e distinção limpa entre recusa do SO (`logAviso`) e exceção (`logError`) (`#26`).

**Non-Goals:**
- Alterar o formato binário de `compilado.binarypb` ou dos tiles de elevação SRTM.
- Introduzir dependências externas de sincronização ou locks baseados em pacotes de terceiros.

## Decisions

### 1. Sincronização em lote de referências altimétricas fora de `build` (`#42`)
- **Decisão**: Criar `ServicoElevacaoOffline.sincronizarCoordenadasPicosReferencia(Iterable<({String id, double latitude, double longitude})> picos, {bool notificar = true})` (exposto via `CenaGloboExplorarViewModel.sincronizarReferenciasRelevo(List<PicoRelevoReferencia> picos, {bool notificar = false})`).
  - `SuperficieGloboExplorar` invoca essa sincronização em `initState` e `didUpdateWidget` com `notificar: false` (pois o framework já executará `build` em seguida lendo `versaoDados` atualizada).
  - Em `CenaGloboExplorarViewModel.obterCurvasNivelVisiveis` (chamado dentro de `LayoutBuilder`), caso receba coordenadas ainda não vistas (ex.: chamada direta em testes isolados), registra silenciosamente com `notificar: false` antes de ler `_servicoElevacao.versaoDados`, incorporando imediatamente a cota na malha do próprio frame atual sem jamais disparar `notifyListeners()` durante `build`.
- **Alternativas descartadas**: Agendar `addPostFrameCallback` dentro de `build` (causa 1 frame extra de atraso visual e mantém efeito colateral escondido em método de consulta).

### 2. Coalescência de downloads por `picoId` em `SyncService` e `ServicoDownloadSegundoPlano` (`#41`)
- **Decisão**:
  1. Em `SyncService`, adicionar `final Map<String, Future<bool>> _downloadsPorPicoAtivos = {}` para coalescer chamadas concorrentes a `downloadCrag(resumo)`: se `_downloadsPorPicoAtivos[id]` já existir, retorna a mesma `Future<bool>`.
  2. Coordenar também `_updateDownloadedPicos` (Fase 2 de `syncIndex`) por pico: se `_downloadsPorPicoAtivos.containsKey(newResumo.id)` já estiver ativo, aguarda sua conclusão antes de decidir se ainda há atualização pendente, e registra um lock/operação por `id` enquanto `_downloadOrUpdatePico` executa, impedindo que dois isolates escrevam no mesmo `<downloads>/<id>/compilado.binarypb.tmp`.
  3. Remover `downloadingCrags.value = {...downloadingCrags.value}..remove(id)` do `finally` interno de `_downloadOrUpdatePico`, mantendo o ciclo de vida de `downloadingCrags[id]` controlado unicamente pelo escopo completo de `downloadCrag` (que cobre `syncIndex`, tentativas 1 e 2, `applyAtomicFileUpdates`, `_updatePicoMetadata` e `updateDatasetAfterDownload`).
  4. Em `ServicoDownloadSegundoPlano`, coalescer chamadas concorrentes a `executarDownload(resumo)` pelo mesmo `picoId` (ou sinalizar `syncService.iniciarMarcacaoDownload(picoId)` antes de `solicitarPermissoes()`), fechando a janela assíncrona enquanto o diálogo nativo de permissão do SO está aberto.
  5. Refatorar `servico_download_segundo_plano_test.dart` removendo `mocktail` e utilizando `SyncService` real com servidor HTTP local em memória e Fake determinístico de notificações (Regra do Escoteiro, Princípios V e VII do `AGENTS.md`).
- **Alternativas descartadas**: Gerar sufixos aleatórios `.tmp.<uuid>` no isolate sem coalescer o download (evitaria o `errno = 2` no `rename`, mas desperdiçaria banda dobrada, bateria e CPU baixando o mesmo croqui duas vezes em paralelo).

### 3. Retorno `Future<bool>` em `abrirLinkExterno` e feedback na camada de UI (`#26`)
- **Decisão**:
  - Alterar `abrirLinkExterno(String url, String nomeServico)` para usar `LaunchMode.platformDefault` e retornar `Future<bool>`:
    - `launched == true` → retorna `true`.
    - `launched == false` → registra `AppLogger.instance.logAviso('Falha ao abrir link do $nomeServico ($url): recusado pelo sistema operacional')` e retorna `false`.
    - `catch (e, stackTrace)` → registra `AppLogger.instance.logError('Erro ao abrir link do $nomeServico ($url)', error: e, stackTrace: stackTrace)` e retorna `false`.
  - Atualizar `ItemCanalComunidade.executar()` para retornar `Future<bool>`, preservando `ComunidadeViewModel` livre de `BuildContext`.
  - Adicionar helper de UI `acionarCanalComunidade(BuildContext context, ItemCanalComunidade canal)` em `comunidade_functions.dart` (consumido por `ComunidadePage`) que aguarda `canal.executar()` e, quando `false` e `context.mounted`, exibe `SnackBar` com ` '${context.tr(ChaveTexto.comumErroAbrirLink)} ($url)'`.
- **Alternativas descartadas**: Passar `BuildContext` para dentro de `ComunidadeViewModel` (violaria o desacoplamento MVVM entre ViewModel e framework visual).

## Risks / Trade-offs

- **[Risco] Limite de 650 linhas em `cena_globo_explorar_view_model.dart` (atualmente 614 linhas)** → Mitigação: manter a API enxuta delegando a lógica de lote para `ServicoElevacaoOffline` (atualmente 206 linhas) e validar com `isolamento_mvvm_modulos_test.dart`.
- **[Risco] Testes existentes de `comunidade_functions_test.dart` esperavam `logError` quando `launchUrl` retornava `false`** → Mitigação: atualizar o teste comportamental espelhado para validar o novo contrato (`LaunchMode.platformDefault`, `logAviso` em retorno `false`, `logError` em exceção e exibição de `SnackBar` com a URL).
