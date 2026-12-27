# Design — Onda 4: Limpeza de Código Morto, Modularidade MVVM (`<= 650` Linhas) e Suíte Determinística Sem Mocks (PEA-0018)

## Context

Veja `proposal.md` para a motivação completa da **Onda 4** da `PEA-0018`. Após o merge das Ondas 1, 2 e 3 (`#80`, `#95` e `#96`) e das `PEA-0023`, `PEA-0036` e `PEA-0037` na `main` (`4dceff62`), a auditoria estática do código atual revela quatro lacunas estruturais precisas:

1. **Código morto e modos legados ainda residentes em produção**:
   - Módulos órfãos: `lib/view/function_library/grupo_functions.dart` (`162L`, zero chamadores), `lib/pages/gps.dart` (`24L`) + `lib/view/function_library/gps_functions.dart` (`16L`) + `GPSNode` / `AppNav.toGPS` (referenciados apenas pelo helper morto `buildSecondaryBottomNav`). *(Nota: `baixador_atualizacoes.dart` e `sobreposicao_link.dart` já foram eliminados em commits anteriores na `main`).*
   - Ramificações e helpers mortos dentro de módulos ativos: `EstadoFiltrosIndice` / `filtrarEscaladasIndice` / parâmetros `estado` e `onFiltrosChanged` em `filtro_grau_escalada.dart` e `painel_filtros_indice.dart`; `buildSetorBody` em `setor_functions.dart`; 8 funções sem chamadores em `biblioteca_funcoes_comuns.dart` (`buildOutlineStatCard`, `buildInfoCard`, `buildSearchBar`, `safeString`, `formatDataUpdate`, `formatTimeAgo`, `buildSecondaryBottomNav`, `buildSortMenu`); `_pendenciasAtomicas` em `sync_service.dart`; e duplicatas `@visibleForTesting` em `carrossel_picos_proximos.dart`.
2. **Acoplamentos residuais na camada MVVM e isenções em `isolamento_mvvm_modulos_test.dart`**:
   - `provedor_imagem_aresta.dart` (`591L`) e `imagem_arquivo_aresta.dart` (`148L`) residem em `lib/widgets/` apesar de serem serviços de resolução/cache/decodificação de mídia.
   - `lib/data/modelos/dados_cartao_compartilhamento.dart` possui isenção `continue` no teste de pureza de modelos porque mistura DTOs imutáveis com fábricas que importam `services/` e `view/function_library/via_functions.dart`.
   - `lib/widgets/explorar/malha_relevo_lod.dart` possui isenção `continue` devido a `static MalhaGeograficaGlobo? _cacheMemoria`.
   - Três ViewModels (`meus_croquis_view_model.dart`, `home_view_model.dart` e `configuracoes_view_model.dart`) ainda importam `package:flutter/material.dart` e recebem `BuildContext`.
   - Cinco páginas (`comunidade.dart`, `explorar_local_page.dart`, `regras_pico_page.dart`, `comunidade_pico_page.dart` e `apoie_pico_page.dart`) instanciam ViewModels diretamente em `build()`.
   - Diversos arquivos legados em `lib/pages/`, `lib/widgets/` e `lib/view/function_library/` ainda importam `services/` diretamente (telemetria, logger, remote config, dataset, autenticação) fora da lista parcial antes coberta por `isolamento_mvvm_modulos_test.dart`.
3. **20 arquivos não gerados acima de `650` linhas na `main`**:
   - `pages/mapa_interativo.dart` (`2.660L`), `widgets/painel_filtros_indice.dart` (`1.728L`), `services/http/sync_service.dart` (`1.691L`), `view/function_library/funcoes_configuracoes.dart` (`1.282L`), `widgets/busca_global.dart` (`1.134L`), `services/catalogo/repositorio_catalogo.dart` (`976L`), `services/repositorio_dataset.dart` (`974L`), `view/function_library/comunidade_functions.dart` (`934L`), `services/http/sync_dinamico_service.dart` (`910L`), `services/smoke_ci/executor_jornada_smoke.dart` (`882L`), `utils/filtro_grau_escalada.dart` (`858L`), `view/function_library/biblioteca_funcoes_comuns.dart` (`806L`), `pages/grupo.dart` (`789L`), `view/function_library/via_functions.dart` (`743L`), `pages/setor.dart` (`723L`), `pages/pico.dart` (`665L`), `services/firebase/telemetria.dart` (`660L`), `navigation/funcoes_navegacao.dart` (`660L`), `services/editor_croqui.dart` (`658L`) e `widgets/carrossel_picos_proximos.dart` (`657L`).
4. **Fidelidade e determinismo da suíte de testes**:
   - `explorar_view_model_test.dart` contém `Future.delayed(20..80ms)` suscetíveis a jitter de escalonador em CI.
   - Faltam espelhos 1:1 para `navigation/pagina_modal_bottom_sheet.dart` e `theme/cores_app.dart`; 2 testes de `services/dataset/` estão fora de suas subpastas espelhadas; e existem 3 pares de arquivos `*_test.dart` duplicados (`extrator_assets_preload_test.dart`, `sync_rede_test.dart`, `sync_service_test.dart`).
   - `mocktail: ^1.0.5` permanece em `pubspec.yaml` com 10 arquivos consumidores e 4 dublês legados em `test/mocks/`.

## Goals / Non-Goals

**Goals:**
- Eliminar 100% do código morto e ramificações legadas identificadas na `PEA-0018` §5 sem alterar nenhum comportamento observável ativo do produto.
- Expandir `test/architecture/isolamento_mvvm_modulos_test.dart` para cobrir **100%** de `lib/pages/`, `lib/widgets/`, `lib/view/function_library/`, `lib/view/view_models/` e `lib/data/modelos/` sem `continue`, além de impor `<= 650` linhas e espelhamento 1:1 em todos os arquivos não gerados de `frontend/lib/`.
- Remover `mocktail` de `pubspec.yaml` e `test/mocks/`, consolidando bibliotecas `*_fake.dart` em `test/fakes/` com `*_fake_test.dart` espelhados e 100% de cobertura comportamental LCOV nos módulos alterados/criados.

**Non-Goals:**
- Alterar fluxos visuais, layout, gestos de zoom/rotação do `MapaInterativo`, regras de filtragem de `EstadoFiltrosUnificado` ou contratos em `aresta_api`.
- Modificar código gerado em `lib/aresta_api/`, `lib/i18n/*.g.dart` ou `lib/firebase_options.dart`.

## Decisions

### 1. Ordem de execução: Podar código morto antes de decompor monólitos
- **Decisão**: Executar primeiro a exclusão dos arquivos/funções mortas e do ramo legado `EstadoFiltrosIndice` / `GPSNode` / `@visibleForTesting`.
- **Racional**: Vários arquivos hoje acima de `650` linhas (`navigation/funcoes_navegacao.dart` `660L`, `widgets/carrossel_picos_proximos.dart` `657L`, `view/function_library/biblioteca_funcoes_comuns.dart` `806L`, `utils/filtro_grau_escalada.dart` `858L` e `widgets/painel_filtros_indice.dart` `1.728L`) encolhem imediatamente com a poda de código morto, evitando criar submódulos para código que seria deletado em seguida.
- **Alternativa descartada**: Decompor os arquivos brutos antes da limpeza, o que geraria arquivos e testes temporários desnecessários.

### 2. Desacoplamento MVVM sem over-engineering (Princípios II e VI)
- **Decisão**:
  - Mover `provedor_imagem_aresta.dart` e `imagem_arquivo_aresta.dart` para `lib/services/midia/`.
  - Em `lib/data/modelos/dados_cartao_compartilhamento.dart`, manter exclusivamente as classes de valor imutáveis (`DadosCartaoCompartilhamento` e enums/submodelos puros), extraindo a fábrica de montagem a partir de entidades de croqui/dataset (`MontadorDadosCartaoCompartilhamento`) para `lib/services/compartilhamento/` (ou `lib/view/view_models/`), eliminando o `continue` no teste de pureza de `lib/data/modelos`.
  - Mover o cache em memória de `MalhaGeograficaGlobo` de campo `static` no widget/modelo visual `malha_relevo_lod.dart` para um carregador dedicado em `lib/services/clima/` (injetável no `CenaGloboExplorarViewModel`), eliminando o `continue` em `lib/widgets/explorar`.
  - Nos 3 ViewModels com `BuildContext` (`MeusCroquisViewModel`, `HomeViewModel`, `SettingsViewModel`), substituir chamadas diretas de UI (`AppNav`, `SnackBar`, `mostrarDialogConexao`, `handleManualSync(context, ...)`) por métodos assíncronos de domínio que retornam resultados tipados (ex.: `ResultadoAberturaCroqui`, `ResultadoSincronizacaoManual`) consumidos pela View para disparar navegação e feedback visual.
  - Para os demais widgets/páginas/funções de UI que ainda importavam `services/` diretamente (majoritariamente `TelemetryService`, `AppLogger`, `RemoteConfigService`, `DatasetRepository`, `SyncService` e `GerenciadorFiltrosCroqui`), mover a orquestração de serviços para os ViewModels existentes (ou pequenos ViewModels/controladores coesos em `lib/view/view_models/`) de modo que `lib/pages/`, `lib/widgets/` e `lib/view/function_library/` nunca importem `services/` — com única fronteira clara para `ProvedorImagemAresta` caso widgets precisem de um adaptador em `lib/view/view_models/` ou fábrica injetada pelo ViewModel.
- **Alternativa descartada**: Manter exceções por nome de arquivo em `isolamento_mvvm_modulos_test.dart` (viola explicitamente o escopo da `PEA-0018` §5 e enfraquece a guarda arquitetural).

### 3. Estratégia de decomposição `<= 650` linhas por fronteira funcional real (Princípios II, III e VI)
- **Decisão**: Fatiar cada arquivo `> 650` linhas exclusivamente por responsabilidade funcional coesa com interface pública própria e teste espelhado `1:1` comportamental:
  - `mapa_interativo.dart` (`2.660L`) → página coordenadora Dumb UI + `MapaInterativoViewModel` (telemetria, carregamento de imagem/aspect ratio, resolução de seleção/foco e metadados de feedback) + pintores/overlays vetoriais e gestos (`widgets/mapa_interativo/`).
  - `painel_filtros_indice.dart` (`1.728L`, já sem `EstadoFiltrosIndice`) → barra externa de resumo/chips + modal bottom sheet de controles + seções de réguas de grau e seletores (`widgets/filtros_indice/`).
  - `sync_service.dart` (`1.691L`) + `sync_dinamico_service.dart` (`910L`) → extração de sincronização incremental do catálogo SQLite, reconciliação/limpeza de pacotes locais e orquestração de artefatos dinâmicos em submódulos de `lib/services/http/`.
  - `funcoes_configuracoes.dart` (`1.282L`), `comunidade_functions.dart` (`934L`), `biblioteca_funcoes_comuns.dart` (`806L`), `via_functions.dart` (`743L`) → extração de widgets/modais autônomos (ex.: leitor QR/diálogo de conexão do servidor, cards/ações de comunidade, barras/componentes comuns, seções visuais de via) e delegação de chamadas de serviço aos respectivos ViewModels.
  - `busca_global.dart` (`1.134L`) → motor/estado de busca `BuscaGlobalViewModel` + modal/widgets de resultados (`widgets/busca_global/`).
  - `repositorio_catalogo.dart` (`976L`) e `repositorio_dataset.dart` (`974L`) → separação entre gerenciamento de schema/snapshot SQLite vs consultas de busca/hidratação, e orquestração de memória/índice vs resolução de croquis/prioridades.
  - `executor_jornada_smoke.dart` (`882L`), `filtro_grau_escalada.dart` (`858L`), `grupo.dart` (`789L`), `setor.dart` (`723L`), `pico.dart` (`665L`), `telemetria.dart` (`660L`) e `editor_croqui.dart` (`658L`) → extração cirúrgica de etapas/cenários, escalas/conversores de grau, cabeçalhos/seções de grupo-setor-pico, constantes/eventos de telemetria e cliente de handshake LAN da prévia.
- **Alternativa descartada**: Usar `part` / `part of` apenas para driblar o contador de linhas sem criar módulos independentes testados 1:1 (proibido pelos Princípios II e III do `AGENTS.md`).

### 4. Substituição de `mocktail` e `test/mocks/` por bibliotecas `test/fakes/*_fake.dart` testadas
- **Decisão**:
  - Converter os 4 arquivos de `test/mocks/` (`mock_app_links_platform.dart`, `mock_app_logger.dart`, `mock_geolocator_platform.dart`, `mock_telemetria.dart` — que já são implementações em memória sem `mocktail`, apenas nomeadas `mock_*`) para `test/fakes/` (`app_links_platform_fake.dart`, `app_logger_fake.dart`, `geolocator_platform_fake.dart`, `telemetria_service_fake.dart`) com seus respectivos `*_fake_test.dart`, removendo `test/mocks/`.
  - Nas 10 suítes que ainda importam `package:mocktail/mocktail.dart`, substituir mocks de classes internas (`DatasetRepository`, `SyncService`, `RemoteConfigService`, etc.) por instâncias reais apoiadas por micro-servidores `HttpServer.bind(InternetAddress.loopbackIPv4, 0)`, `Directory.systemTemp` e Fakes determinísticos de fronteira externa (`FirebaseRemoteConfigFake`, `PluginNotificacoesLocaisFake`, etc., cada qual com seu `*_fake_test.dart`).
  - Remover `mocktail` do `frontend/pubspec.yaml` e adicionar asserção arquitetural em `isolamento_mvvm_modulos_test.dart` proibindo `mocktail`, `mockito` e `extends Mock`.

## Risks / Trade-offs

- **[Risco] Quebra acidental de animações, foco de via ou hit-test rotacionado ao modularizar `mapa_interativo.dart`** → **Mitigação**: Manter intacta toda a matemática geométrica e chaves de widgets existentes, rodar `mapa_interativo_test.dart` e `fluxo_indice_escaladas_test.dart` a cada extração em ciclo Red-Green-Refactor e exigir 100% de cobertura LCOV em cada submódulo extraído.
- **[Risco] Grande número de imports afetados ao mover `test/mocks/*` para `test/fakes/*` e `provedor_imagem_aresta.dart` para `lib/services/midia/`** → **Mitigação**: Executar a realocação e atualização de imports em passo dedicado e isolado, validando imediatamente com `flutter analyze --fatal-infos --fatal-warnings` antes da decomposição dos demais módulos.
- **[Risco] Falsos positivos na guarda de espelhamento 1:1 para arquivos gerados** → **Mitigação**: Restringir explicitamente a exclusão apenas a artefatos gerados por ferramentas externas (`lib/aresta_api/`, `lib/i18n/*.g.dart`, `lib/constants/legal_version.g.dart` e `lib/firebase_options.dart`), exigindo teste espelhado 1:1 para 100% dos demais arquivos `.dart` em `frontend/lib/`.

## Migration Plan

1. Mudança 100% interna ao cliente Flutter (`frontend/`), sem alteração de schema local persistido (`SharedPreferences`, `flutter_secure_storage`, `catalogo.db` ou formato de pasta `downloads/`).
2. Entrega em commits atômicos assinados com DCO (`git commit -s`) via Pull Request único da Onda 4 para `main`, validado por `flutter analyze --fatal-infos --fatal-warnings`, suíte completa de testes unitários/widget/arquitetura e verificação de 100% de cobertura LCOV das linhas novas/modificadas.
