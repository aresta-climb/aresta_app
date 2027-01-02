# Proposal

## Why

À medida que o catálogo do Aresta Climb cresce rumo a centenas de picos e o escalador acumula dezenas de guias salvos offline de viagens passadas, a tela **Meus Croquis** atual não informa quanto espaço cada guia ocupa nem o total consumido no aparelho, não permite ordenar pelos guias mais pesados ou menos recentes e exige excluir croquis antigos um por um com confirmações repetidas. Conforme aprovado na **`PMA-0063`** (*Espaço Ocupado, Ordenação e Exclusão em Lote na Tela Meus Croquis*, presente no submódulo sincronizado `frontend/lib/aresta_api/pmas/PMA-0063-gestao-espaco-ordenacao-exclusao-lote-meus-croquis.md`), precisamos entregar visibilidade instantânea de armazenamento (reaproveitando o tamanho já pré-computado em `indice.binarypb` somado apenas aos `.binarypb` locais de traduções quando existirem, sem varrer milhares de imagens em disco), ordenação em um toque e exclusão múltipla coalescida 100% offline.

## What Changes

- **Governança PMA e Higiene de Submódulos**: Implementa integralmente a **`PMA-0063`** e seu Anexo Técnico (`pmas/anexos/PMA-0063-anexo-tecnico.md`), sincronizando os submódulos (`frontend/lib/aresta_api` e `frontend/legal/repo`) com `origin/main` sem criar nem alterar contratos em `aresta_api`.
- **Cálculo instantâneo e honesto de espaço ocupado por croqui salvo (`obterTamanhoBytesCroquisSalvos`)**:
  - Lê em `O(1)` na memória o tamanho pré-computado de cada croqui (`ResumoPico.tamanhoBytes` / `ExtensaoMetadadosIndice.tamanhoDownloadBytes`, propagado integralmente também em `ConjuntoDadosCroqui._resolverMetadadosDisponiveis`), sem executar `list()` ou `stat()` recursivo sobre imagens `.webp` ou `compilado.binarypb`;
  - Soma de forma assíncrona, leve e não bloqueante apenas os bytes reais de arquivos `.binarypb` efetivados (ignorando `.tmp`) na subpasta opcional `$downloadsPath/<cragId>/traducoes/` quando `tamanhoBytes > 0`;
  - Exige zero dados fabricados ou parciais enganosos (Princípio XI): quando `tamanhoBytes == null || tamanhoBytes <= 0` no índice, retorna estritamente `null` (mesmo que exista subpasta `traducoes/`), omitindo o selo de tamanho no cartão em vez de exibir `0 B`, `0,0 MB` ou apenas os poucos `KB` de traduções.
- **Resumo de armazenamento no cabeçalho e selo em cada cartão**:
  - Exibe no cabeçalho de `MeusCroquisPage` a contagem de guias salvos combinada ao espaço total conhecido ocupado no aparelho, e expõe `tamanhoBytes` e `tamanhoFormatado` em `CardCroquiViewModel` (`KB` inteiros `< 1 MB`, `MB` com 1 casa decimal `< 1 GB`, `GB` com 2 casas decimais `>= 1 GB`) para o selo em `OfflineCragCard`.
- **Ordenação determinística em memória**:
  - Adiciona seleção imediata entre três modos em `MeusCroquisViewModel`: **Abertos recentemente** (padrão, respeitando a prioridade persistida em `recent_picos.yaml` com desempate alfabético sem diacríticos para picos empatados/nunca abertos em `GerenciadorPrioridadePicos.ordenarPorPrioridade` e preservando a ordem de `picosBaixados` em `updatePicoMetadata` e `projetarCroquisSalvosOffline`), **Maior tamanho** (decrescente por bytes totais, posicionando croquis sem tamanho conhecido ao final com desempate alfabético) e **Ordem alfabética (A–Z)** (normalizada sem diacríticos).
- **Modo de seleção múltipla, bloqueio integral durante downloads/Fase 2 e exclusão em lote coalescida**:
  - Permite entrar no modo de seleção pelo botão *"Selecionar"* no topo ou por *long-press* em qualquer `OfflineCragCard` elegível, com ações de marcar/desmarcar todos, cancelamento explícito e interceptação do primeiro comando Voltar (`NavegadorArvore.onBackInterceptor` + `PopScope(canPop: !_viewModel.modoSelecaoAtivo)`) para apenas sair da seleção sem fechar `MeusCroquisNode` nem quebrar o *swipe-back* no iOS;
  - Mantém `cragId` presente em `SyncService.downloadingCrags` até o fim do commit atômico da Fase 2 (`applyAtomicFileUpdates`), bloqueando tanto a seleção múltipla quanto a exclusão individual (`onExcluir` / `deleteCrag`) enquanto o croqui estiver em download ou atualização;
  - Exibe barra inferior fixa somando ao vivo a quantidade selecionada e os bytes a liberar, solicita confirmação única em diálogo (`useRootNavigator: true`) e executa `DatasetRepository.excluirCroquisEmLote` preservando apenas instâncias já residentes em memória (sem desserializar do disco antes de apagar), removendo `$downloadsPath/<id>`, artefatos dinâmicos offline, cache passivo de traduções (`GerenciadorTraducaoCroqui.removerCachePico` sem disparar `Isolate`/HTTP), limpando `recent_picos.yaml` uma única vez e emitindo **uma única notificação coalescida** em `activeDataset.value`.
- **Internacionalização completa nos 9 idiomas**:
  - Traduz todas as novas chaves em `frontend/lib/i18n/{pt-BR,en,es,fr,de,it,nl,ar,ja}/meus_croquis.i18n.yaml` via `slang` (com as 6 formas plurais CLDR obrigatórias em árabe `ar`), respeitando layout direcional RTL (`*Directional`) e zero `letterSpacing > 0`.

## Capabilities

### New Capabilities
- `gestao-armazenamento-meus-croquis`: Exibição de espaço ocupado (`O(1)` via índice + traduções `.binarypb` locais sem dados inventados ou parciais), ordenação em memória (*Recentes*, *Maior tamanho*, *A–Z*), seleção múltipla com proteção integral de downloads/Fase 2 e exclusão em lote coalescida na tela *Meus Croquis*.

### Modified Capabilities
- `sincronizacao-cache-croquis`: Amplia o gerenciamento de armazenamento local de croquis baixados para incluir exclusão em lote coalescida (com limpeza passiva de cache de tradução, `recent_picos.yaml` e artefatos dinâmicos sem `Isolate`/HTTP espúrios) e retenção contínua de `downloadingCrags` até o término do commit atômico da Fase 2.
- `smoke-test-pos-build`: Popula `tamanhoDownloadBytes` real no artefato gerado por `ServidorSmokeCi` e valida `MeusCroquisPage` (selo de tamanho, ordenação e entrada/cancelamento do modo de seleção via Voltar) na jornada pós-build após o download de `serra_smoke_ci`.

## Impact

- **Domínio, Sincronização e Armazenamento (`frontend/lib/services/`)**: `repositorio_dataset.dart`, `gerenciador_armazenamento_lote_croquis.dart`, `gerenciador_arquivos_locais.dart`, `gerenciador_prioridade_picos.dart`, `conjunto_dados_croqui.dart`, `gerenciador_traducao_croqui.dart`, `sync_service.dart`, `reconciliador_midias_segundo_plano_sync.dart` e `formatador_tamanho.dart`.
- **Apresentação MVVM (`frontend/lib/view/view_models/`)**: `card_croqui_view_model.dart`, extração modular `projecao_croquis_salvos_view_model.dart`, `meus_croquis_view_model.dart` e `ordenacao_meus_croquis.dart` (todos estritamente `<= 650` linhas).
- **Interface Dumb UI (`frontend/lib/pages/meus_croquis.dart`, `frontend/lib/view/function_library/meus_croquis_functions.dart` e `frontend/lib/widgets/meus_croquis/`)**: cabeçalho de resumo, pílulas de ordenação, cartões com selo de tamanho e bloqueio em download ativo, barra inferior de exclusão em lote e diálogos `useRootNavigator: true`.
- **Testes, Fakes e Harnesses (`frontend/test/`, `frontend/tool/release_tools/`, `frontend/lib/services/smoke_ci/`)**: biblioteca `test/fakes/sistema_arquivos_io_overrides_fake.dart` (+ `_fake_test.dart`), remoção de `Future.delayed` legados nos testes tocados, jornada E2E + fixture fixa de `120` croquis, Smoke CI e Robô Caótico.
