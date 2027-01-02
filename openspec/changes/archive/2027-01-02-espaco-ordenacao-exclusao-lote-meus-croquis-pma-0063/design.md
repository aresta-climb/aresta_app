# Design

## Context

`MeusCroquisPage` (`frontend/lib/pages/meus_croquis.dart`) renderiza os croquis offline a partir de `MeusCroquisViewModel` (`frontend/lib/view/view_models/meus_croquis_view_model.dart`) e `OfflineCragCard` (`frontend/lib/view/function_library/meus_croquis_functions.dart`). A inspeção do repositório existente identificou sete pontos estruturais que moldam o desenho:
1. **Limite `<= 650` linhas**: `repositorio_dataset.dart` tem `642` linhas e `card_croqui_view_model.dart` tem `606` linhas — exigindo extração modular para não violar `isolamento_mvvm_modulos_test.dart:179`.
2. **Duas ramificações e lacunas de propagação de `tamanhoBytes` e ordem**:
   - `ConjuntoDadosCroqui._resolverMetadadosDisponiveis` (`conjunto_dados_croqui.dart:91-125`) não copia `tamanhoDownloadBytes` ao sintetizar `MetadadosIndice` a partir de `ResumoPico`/`Map`;
   - `projetarCroquisSalvosOffline` (`card_croqui_view_model.dart:566-597`) perde `tamanhoBytes` no ramo `croquisBaixados` (`_CardCroquiCroqui`), e `DatasetRepository.updatePicoMetadata` (`repositorio_dataset.dart:588-592`) faz `.add(croquiFinal)` ao fim de `croquisBaixados` fora da ordem de `picosBaixados`;
   - `GerenciadorPrioridadePicos.ordenarPorPrioridade` (`gerenciador_prioridade_picos.dart:88-103`) atribui `999999` a picos nunca abertos sem desempate alfabético.
3. **Cache de traduções (`GerenciadorTraducaoCroqui`)**: `invalidarPico(picoId)` (`gerenciador_traducao_croqui.dart:210-216`) chama `unawaited(garantirCarregado(..., forcarRecarga: true))`, o que dispararia `Isolate.run` ou `GET` HTTP online para croquis que estão sendo **excluídos** e reteria `_croquisRegistrados[picoId]` em RAM.
4. **Janela de corrida na Fase 2 de `SyncService.syncIndex`**: `_downloadOrUpdatePico` na Fase 2 (`sync_service.dart:505,578`) usa `limparProgressoAoConcluir: true`, removendo `crag_A` de `downloadingCrags` antes de `applyAtomicFileUpdates` (`reconciliador_midias_segundo_plano_sync.dart:453`). Apagar `crag_A` nessa janela quebraria o commit atômico inteiro da Fase 2.
5. **Navegação iOS/Android (`TreeNavigationWrapper` + `PopScope`)**: `PopScope` atua apenas na `ModalRoute` local (`MaterialPage` do `Navigator` aninhado em `wrapper_navegacao_arvore.dart:511`); portanto `PopScope` em `MeusCroquisPage` DEVE usar `canPop: !_viewModel.modoSelecaoAtivo` para bloquear o *edge swipe-back* do iOS quando a seleção está ativa, enquanto `NavegadorArvore.onBackInterceptor` intercepta o `PopScope` raiz do Android e `AppNav.back`.
6. **Submódulos e Smoke CI**: os submódulos `frontend/lib/aresta_api` e `frontend/legal/repo` na worktree são sincronizados com `origin/main` (trazendo `PMA-0063` em `frontend/lib/aresta_api/pmas/`), e `ServidorSmokeCi` precisa preencher `tamanhoDownloadBytes` real para `serra_smoke_ci`.

## Goals / Non-Goals

**Goals:**
- Expor `DatasetRepository.obterTamanhoBytesCroquisSalvos()` (`O(1)` via `ResumoPico.tamanhoBytes > 0` + soma assíncrona apenas de arquivos `*.binarypb` efetivados em `$downloadsPath/<slug>/traducoes/`, retornando estritamente `null` quando `tamanhoBytes == null || tamanhoBytes <= 0` mesmo se houver `traducoes/`).
- Expor `int? get tamanhoBytes` e `String? get tamanhoFormatado` em `CardCroquiViewModel`, extraindo `projecao_croquis_salvos_view_model.dart` para manter `card_croqui_view_model.dart <= 650` linhas.
- Garantir ordenação determinística em memória (*Abertos recentemente* com desempate alfabético sem diacríticos para nunca abertos, *Maior tamanho* e *Ordem alfabética*), modo de seleção múltipla e bloqueio integral (seleção múltipla + lixeira individual + `deleteCrag`/`excluirCroquisEmLote`) durante todo o download manual e Fase 2 até o commit atômico.
- Implementar `DatasetRepository.excluirCroquisEmLote` 100% offline, sem chamar `carregarCroqui` do disco antes de apagar, limpando passivamente `GerenciadorTraducaoCroqui.removerCachePico`, `SyncDinamicoService.removerArtefatosOfflinePico` e `recent_picos.yaml` uma vez, e emitindo **exatamente 1 notificação coalescida** em `activeDataset.value`.

**Non-Goals:**
- Executar `Directory.list()` ou `File.stat()` recursivo sobre imagens `.webp` ou `compilado.binarypb` dos croquis salvos.
- Alterar contratos em `frontend/lib/aresta_api` (`proto/`, `sql/`, `openapi/`), modificar o botão `Icons.sync` ou expor limpeza de `temp_cache`.

## Decisions

### 1. Extração Modular Estrita (`<= 650` Linhas) e Resolução Fiel de Tamanho (`obterTamanhoBytesCroquisSalvos`)
- **`GerenciadorArmazenamentoLoteCroquis` (`frontend/lib/services/dataset/armazenamento/gerenciador_armazenamento_lote_croquis.dart` + teste 1:1)**:
  - `medirBytesTraducoesLocaisEfetivadas(String downloadsPath, Iterable<String> cragIds)`: para cada `cragId`, resolve `$downloadsPath/<slug>/traducoes` via `ValidadorCaminhoConfinado`; se o diretório existir, soma `await entity.length()` **exclusivamente** de `File` cujo caminho termine em `.binarypb` (ignorando `.binarypb.tmp` de downloads em andamento em `sync_isolate.dart:418`). Qualquer `FileSystemException` inesperada é reportada a `AppLogger.instance.logError` com `StackTrace` completo.
  - `obterTamanhoBytesCroquisSalvos()` em `DatasetRepository` (Anexo Técnico §2.1): lê `picosBaixados` / `metadadosDisponiveis` em `O(1)`; quando `baseBytes == null || baseBytes <= 0`, mapeia `cragId -> null` **sem** usar bytes parciais de `traducoes/` (evitando mostrar ex.: `12 KB` como peso total de um croqui experimental); quando `baseBytes > 0`, retorna `baseBytes + bytesTraducoesEfetivadas`.
  - Em `ConjuntoDadosCroqui._resolverMetadadosDisponiveis` (`conjunto_dados_croqui.dart:91-125`): propaga `tamanhoDownloadBytes: Int64(bytes)` sempre que `ResumoPico.tamanhoBytes` (ou `estatisticas?.tamanhoDownloadBytes` / `mapa['tamanhoBytes']`) for `> 0`.
  - Em `FormatadorTamanho` (`frontend/lib/utils/formatador_tamanho.dart`, `38` linhas): adiciona `formatarBytesArmazenamento(int? bytes, {String separadorDecimal = '.'})` retornando `null` quando `bytes == null || bytes <= 0`, `KB` inteiros (mínimo `1 KB`) para `< 1024 * 1024`, `MB` com 1 casa decimal para `< 1024 * 1024 * 1024` e `GB` com 2 casas decimais para `>= 1 GB`.
- **Extração de `projecao_croquis_salvos_view_model.dart` (+ teste 1:1, reexportado por `card_croqui_view_model.dart`)**:
  - Move `projetarCroquisSalvosOffline`, `contarCroquisSalvosOffline`, `mapearMetadadosParaCard` e `mapearCroquiParaCard` para `projecao_croquis_salvos_view_model.dart`, liberando ~100 linhas em `card_croqui_view_model.dart` para acomodar `int? get tamanhoBytes`, `String? get tamanhoFormatado` e `CardCroquiViewModel comTamanhoBytes(int? tamanhoBytes)` com folga abaixo de `580` linhas.
  - Em `projetarCroquisSalvosOffline`: quando `picosBaixados` não está vazio, itera **sempre na ordem de `picosBaixados`** (reaproveitando `pico.croqui` via `CardCroquiViewModel.deCroqui(..., tamanhoBytes: tamanhoIndice)` quando carregado, ou `deMetadados` / construtor primitivo com `tamanhoBytes: tamanhoIndice`), garantindo que tanto a ordem `recentes` quanto `tamanhoBytes` sejam 100% idênticos nos dois ramos!

### 2. Desempate Alfabético em `GerenciadorPrioridadePicos` e Preservação de Ordem em `updatePicoMetadata`
- Em `GerenciadorPrioridadePicos.ordenarPorPrioridade`: quando `indexA == indexB` (ambos `999999`, isto é, picos nunca abertos ausentes de `recent_picos.yaml`), aplica desempate alfabético insensível a acentos/caixa sobre `ResumoPico.nome` (com desempate final por `id`). Adiciona também `removerPicosDaPrioridade(String docsPath, Set<String> picoIds)` gravando `recent_picos.yaml` uma única vez.
- Em `DatasetRepository.updatePicoMetadata` (`repositorio_dataset.dart:588-595`): reconstrói `novosCroquisBaixados` projetando a partir da ordem de `novosBaixados` (em vez de `.add(croquiFinal)` no fim), preservando a ordem de prioridade recente.

### 3. Limpeza Passiva de Traduções (`removerCachePico`), Exclusão Sem Desserializar do Disco e Fechamento da Janela da Fase 2
- **`GerenciadorTraducaoCroqui.removerCachePico(String picoId)`**: remove `_chaveCarregadaPorPico[picoId]` e `_croquisRegistrados[picoId]`, incrementa `_geracaoPorPico[picoId]` e descarta/remove `_estadosPorPico[picoId]` **sem** invocar `garantirCarregado`, garantindo zero `Isolate.run`, zero requisições HTTP online e zero retenção de `Croqui` órfãos em RAM ao excluir guias.
- **`GerenciadorArquivosLocais.excluirDiretorioPico` + `executarExclusaoEmLote`**:
  - `excluirCroquisEmLote` preserva em `gerenciadorSessaoOnline` **apenas** `existenteEmMemoria` (`p.croqui != null`) e **somente após** confirmar a exclusão física do diretório — jamais chamando `carregarCroqui` do disco antes de apagar (evitando 120 `Isolate.run` em lotes grandes);
  - Distingue explicitamente entre diretório já ausente e falha real de I/O (`FileSystemException`, registrada em `idsComFalha` e reportada via `AppLogger.instance.logError` com `StackTrace` completo, mantendo o item não removido em `activeDataset.value`);
  - Atualiza `recent_picos.yaml` uma única vez e emite **exatamente 1 atribuição coalescida** em `activeDataset.value`.
- **Fechamento da corrida na Fase 2 de `SyncService` e bloqueio da lixeira individual**:
  - Em `SyncService._executarAtualizacaoMidiasEmSegundoPlano` (`sync_service.dart:505`), `baixarOuAtualizarPico` passa `limparProgressoAoConcluir: false`, e o `finally` de `ReconciliadorMidiasSegundoPlanoSync.executarFase2EmSegundoPlano` (`reconciliador_midias_segundo_plano_sync.dart:538-547`) remove de `downloadingCrags` os IDs de `picosReservadosNaFase2` (que não tenham download manual concorrente ativo) **somente após** `applyAtomicFileUpdates`, `atualizarMetadadosPico` e `persistirNovoIndice` terminarem!
  - Tanto o modo de seleção múltipla quanto a lixeira individual (`OfflineCragCard.onExcluir`, `MeusCroquisViewModel.excluirCroqui` e `DatasetRepository.deleteCrag` verificando `SyncService.instance?.downloadingCrags` / parâmetro `downloadsEmAndamento`) ficam bloqueados enquanto `cragId` estiver em `downloadingCrags`.

### 4. Interceptação Correta do Voltar em Android e iOS (`PopScope` + `onBackInterceptor`)
- Em `MeusCroquisPage`:
  - `PopScope(canPop: !_viewModel.modoSelecaoAtivo, onPopInvokedWithResult: (didPop, _) { if (!didPop) _viewModel.cancelarModoSelecaoSeAtivo(); })`: como `PopScope` registra-se apenas na `ModalRoute` local (`MaterialPage` dentro do `Navigator` aninhado de `TreeNavigationWrapper`), `canPop: false` durante `modoSelecaoAtivo` impede que o gesto *edge swipe-back* do iOS remova a `MaterialPage` e dessincronize `Navigator` ↔ `ArvoreNavegacao`, além de funcionar em montagem standalone nos testes de widget;
  - `NavegadorArvore.onBackInterceptor`: encadeia `_aoInterceptarVoltarArvore()` verificando `(tree.currentNode is MeusCroquisNode) && _viewModel.cancelarModoSelecaoSeAtivo()` para interceptar o `PopScope` raiz do Android e `AppNav.back`;
  - Escuta também transições de `treeController` para limpar automaticamente o modo de seleção caso `MeusCroquisNode` saia do topo por `AppNav.home` (long-press em `BotaoVoltarComRetornoInicio`).

---

## Matriz de Integração Transversal

### 1. Ciclo de Vida Completo de Dados, Submódulos e Artefatos
- **Submódulos sincronizados**: `frontend/lib/aresta_api` (`8fef557`) e `frontend/legal/repo` (`f5d37cd`) alinhados à `origin/main` (Princípio XII), com `pmas/PMA-0063-*.md` presente no checkout.
- **Consistência entre `MeusCroquisViewModel`, `HomeViewModel` e `HubPerfilCadernetaViewModel`**: todos consomem `projetarCroquisSalvosOffline` mantendo assinatura compatível, ordem estrita de `picosBaixados` e `tamanhoBytes` propagado do índice nos dois ramos (`deCroqui` e `deMetadados`).
- **Exclusão 100% offline**: `excluirCroquisEmLote` e `deleteCrag` usam `gerenciadorTraducao.removerCachePico(id)` (passivo), `syncDinamicoService.removerArtefatosOfflinePico(id)`, `gerenciadorPrioridade.removerPicosDaPrioridade` e 1 único `_refreshActiveDataset()`.

### 2. Ergonomia, Internacionalização (9 Idiomas + CLDR Árabe) e Responsividade
- **Orçamento de meio frame (`< 4 ms` a 120fps)**: `ResumoPico.tamanhoBytes` já está em RAM no 1º frame (`O(N)` puro); a leitura complementar de `traducoes/*.binarypb` roda assincronamente com token monotônico `_geracaoMedicaoTraducoes` e guarda `!_descartado`.
- **i18n e RTL**: 9 arquivos `meus_croquis.i18n.yaml` compilados via `slang`, com as **6 formas plurais CLDR obrigatórias em árabe (`zero`, `one`, `two`, `few`, `many`, `other`)**, zero setas literais, widgets 100% `*Directional`, zero `letterSpacing > 0`, `TextOverflow.ellipsis` para `TipoDatasetCaos.toxico` em `320x640`, e `useRootNavigator: true` explícito em ambos os diálogos de exclusão (individual e em lote).

### 3. Verificação Ponta a Ponta, Fakes Determinísticos e Harnesses
- **Fake determinístico testado para falhas de I/O (`Princípio V`)**: criar `frontend/test/fakes/sistema_arquivos_io_overrides_fake.dart` + `frontend/test/fakes/sistema_arquivos_io_overrides_fake_test.dart` estendendo `IOOverrides` (`dart:io`, fronteira externa do SO permitida por `isolamento_mvvm_modulos_test.dart`) para simular `FileSystemException` determinística por caminho em `Directory.delete` e leitura de `traducoes/` tanto no Windows quanto no Linux CI, mantendo os arquivos reais intactos em disco!
- **Regra do Escoteiro (`Princípio VII`)**: eliminar todos os `Future.delayed` fixos legados ao editar `meus_croquis_test.dart`, `meus_croquis_view_model_test.dart` e `meus_croquis_functions_test.dart`.
- **Jornada E2E + Escala (`120` croquis)**: `frontend/test/integration/jornada_meus_croquis_espaco_ordenacao_lote_test.dart` cobrindo árvore real `TreeNavigationWrapper`, `traducoes/*.binarypb` (ignorando `.tmp`), ordenações, bloqueio durante download/Fase 2, cancelamento pelo 1º Voltar, exclusão em lote com falha parcial simulada via `SistemaArquivosIoOverridesFake`, `320x640` + RTL `ar` e fixture fixa de `120` croquis comprovando `1` única notificação em `activeDataset.value` e zero chamadas a `carregarCroqui`.
- **Smoke Test Pós-Build (`ServidorSmokeCi` + `VerificadorInvariantesServidorSmoke`)**: `ServidorSmokeCi._gerarArtefatosProtobufSmoke` passa a gravar `tamanhoDownloadBytes = Int64(bytesCroqui.length + _bytesPng1x1.length)` real no `PrecomputadosResumoCroqui` de `serra_smoke_ci`, e `VerificadorInvariantesServidorSmoke.executarCicloExclusaoContaECarenciaUi` (logo após concluir `downloadCrag(resumoSmokeAntesExclusao)` e retornar ao `HubPerfilCadernetaPage` com o croqui efetivamente salvo em disco!) abre `MeusCroquisPage`, valida o cartão e selo de tamanho de `serra_smoke_ci`, alterna a ordenação, entra no modo de seleção, cancela com o 1º Voltar permanecendo na tela e sai no 2º Voltar preservando `serra_smoke_ci` para as etapas finais de exclusão de conta.
- **Robô Caótico (`test/caos/`)**: controles com `ValueKey<String>` estáveis, validados com `regressao_caminhos_test.dart` e `robo_caotico_exploratorio_test.dart`.

## Risks / Trade-offs

- **[Risk] Estouro de `650` linhas em `repositorio_dataset.dart` ou `card_croqui_view_model.dart`** → **Mitigation**: Extrair `GerenciadorArmazenamentoLoteCroquis`, `projecao_croquis_salvos_view_model.dart` e `OrdenacaoMeusCroquis` com testes espelhados 1:1.
- **[Risk] Exclusão concorrente durante commit atômico da Fase 2** → **Mitigation**: Reter `downloadingCrags` durante toda a Fase 2 até o `finally` pós-commit e bloquear exclusão individual e em lote para IDs em `downloadingCrags`.
- **[Risk] Dessincronização de `Navigator` aninhado no *swipe-back* do iOS durante seleção ativa** → **Mitigation**: `PopScope(canPop: !_viewModel.modoSelecaoAtivo)` na rota local aliado a `onBackInterceptor` na árvore.
