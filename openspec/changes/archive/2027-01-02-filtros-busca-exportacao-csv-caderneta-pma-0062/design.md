# Design

## Context

Implementação no `aresta_app` da **PMA-0062** (`frontend/lib/aresta_api/pmas/PMA-0062-filtros-busca-exportacao-csv-caderneta.md` e `anexos/PMA-0062-anexo-tecnico.md`, aprovada e integrada na `main` do `aresta_api`). Ver `proposal.md` para motivação.

Estado atual relevante do código em `frontend/`:
- `CadernetaPage` (`lib/pages/caderneta.dart`) é Dumb UI consumindo exclusivamente `PerfilViewModel` (`lib/view/view_models/perfil_view_model.dart`, `433` linhas), enquanto `HubPerfilCadernetaPage` consome `HubPerfilCadernetaViewModel` — logo os filtros de sessão em `PerfilViewModel` são 100% isolados da aba `Perfil` raiz.
- `CatalogoViasCaderneta` (`lib/services/caderneta/catalogo_vias_caderneta.dart`) consulta `RepositorioCatalogo.obterItensPorUids` (que retorna `ItemCatalogoBusca` com `croquiUid`, `picoNome` e `setorNome`) e usa `localizarEscaladaPorUidEmCroquis` (`lib/utils/formatador_escalada.dart`) como fallback síncrono em memória para croquis carregados no `DatasetRepository`. Em `Croqui`s Protobuf reais, `croqui.nome` frequentemente está vazio (`""`) e o nome real da montanha reside em `Pico.nome` (`croqui.picos[i].nome`), além de `LocalizacaoEscaladaCroqui` hoje fazer fallback `croqui.uid.isNotEmpty ? croqui.uid : croqui.id` (que vazaria `id_slug` se não validado por `validarUid`).
- `CompiladorEstatisticasCaderneta.compilar(List<Cadena>, {obterGrauDaVia})` (`lib/services/caderneta/compilador_estatisticas.dart`) já compila `EstatisticasCaderneta` de forma pura.
- `ServicoCompartilhamento` (`lib/services/compartilhamento/servico_compartilhamento.dart`) e `ServicoCompartilhamentoFake` (`test/fakes/servico_compartilhamento_fake.dart`) já são a fronteira única de `share_plus` no repositório (injetada por `AmbienteAppCaos` em `test/caos/fabrica_dataset_caos.dart`). Porém, seu `_provedorDiretorioTemporario` atual usa `Directory.systemTemp.createTemp('aresta_share_')` (pasta efêmera aleatória por chamada, apagada em `finally` apenas para imagens PNG).
- Guardas arquiteturais ativas no CI:
  - `test/architecture/conformidade_feedback_e_fechamento_ios_test.dart` exige `onTapOutside` ou `onTapUpOutside` em todo `TextField` em `lib/` e `useRootNavigator: true` + `CabecalhoModalAresta`/botão fechar explícito com `tooltip:` em qualquer `showModalBottomSheet`;
  - `test/architecture/isolamento_mvvm_modulos_test.dart` impõe teto estrito de `650` linhas por arquivo `.dart`;
  - `AGENTS.md` Princípio VI exige atualização contínua dos `README.md` modulares afetados (`lib/services/caderneta/README.md`, `lib/widgets/caderneta/README.md`, `lib/services/smoke_ci/README.md`).

## Goals / Non-Goals

**Goals:**
- Hidratar `nomePico`, `nomeSetor` e `croquiUid` validado (`validarUid`) em `CatalogoViasCaderneta` tanto via `catalogo.db` quanto via fallback em memória (`Pico.nome` -> `Croqui.nome`), sem vazar `id_slug` como `croquiUid`.
- Filtrar cadenas em memória com cache do snapshot filtrado por versão de dados/filtro (`< 0,5 ms` para `2.000` registros) e recalcular sincronamente `EstatisticasCaderneta`, `piramideAtiva` e `historicoCadenas` mantendo `meusAlertas` intocado.
- Exportar CSV RFC 4180 com `UTF-8 BOM`, **cabeçalho canônico fixo de 12 colunas `snake_case`** (`data_ascensao,pico,setor,via,grau_oficial,modalidade,estilo,tentativas,grau_sugerido,notas_privadas,escalada_uid,croqui_uid`), proteção OWASP contra *CSV Formula Injection*, execução via `Isolate.run` acima de `200` linhas, limpeza real de `.csv` anteriores em diretório temporário base estável (`getTemporaryDirectory`) e compartilhamento via `ServicoCompartilhamento`.
- Manter todos os arquivos `<= 650` linhas, 100% de cobertura LCOV e aprovação no Ratchet de Mutation Testing (`>= 80%`).

**Non-Goals:**
- Importação de arquivos CSV externos (diferida pela PMA-0062).
- Persistência de filtros entre sessões ou sincronização remota de filtros.
- Alteração nos contadores vitalícios exibidos em `HubPerfilCadernetaPage`.

## Decisions

### 1. Reutilizar `ServicoCompartilhamento` com provedor de diretório temporário base estável (`getTemporaryDirectory`)
- **Escolha:** Adicionar `ExecutorCompartilhamentoArquivoCsv` (`Future<void> Function(Uint8List bytesCsv, String nomeArquivo)`) e `Future<Directory> Function() provedorDiretorioBaseExportacao` (padrão: `getTemporaryDirectory` do `path_provider`, já isolado por `PathProviderPlatformFake` em testes) em `ServicoCompartilhamento`, expondo `compartilharArquivoCsvCaderneta({required Uint8List bytesCsv, required String nomeArquivo})` e `arquivosCsvCompartilhados` em `ServicoCompartilhamentoFake`.
- **Por quê:** Diferente de `_provedorDiretorioTemporario` (`createTemp('aresta_share_')`), `getTemporaryDirectory()` aponta para o diretório de cache estável da aplicação (compatível com `<cache-path>` do `FileProvider` do `share_plus` no Android e com sandbox iOS). Em cada chamada a `compartilharArquivoCsvCaderneta`:
  1. Resolve `<baseCacheDir>/exportacoes_caderneta/` (criando-o se ausente);
  2. Lista e remove todos os arquivos `.csv` pré-existentes nessa subpasta estável antes de gravar o novo arquivo (garantindo zero vazamento de planilhas anteriores em disco mesmo sem apagar o arquivo imediatamente após `SharePlus.instance.share`, quando o app receptor ainda pode ler o `XFile`);
  3. Grava `bytesCsv` com `flush: true` e invoca `SharePlus.instance.share(ShareParams(files: [XFile(arquivo.path, mimeType: 'text/csv', name: nomeArquivo)]))`.

### 2. Fallback fiel de `Pico.nome` e guarda `validarUid` em `LocalizacaoEscaladaCroqui` / `CatalogoViasCaderneta`
- **Escolha:**
  - Em `LocalizacaoEscaladaCroqui` (`lib/utils/formatador_escalada.dart`), adicionar `final String? picoNome`, preenchido em `localizarEscaladaPorUidEmCroquis` com `pico.nome.trim().isNotEmpty ? pico.nome.trim() : (croqui.nome.trim().isNotEmpty ? croqui.nome.trim() : null)`.
  - Em `CatalogoViasCaderneta` (`lib/services/caderneta/catalogo_vias_caderneta.dart`):
    - `_DadosEscaladaCatalogo` passa a armazenar `nome`, `grau`, `croquiUid` (`String?`, preenchido **somente** quando `validarUid(candidato)` for `true`, jamais aceitando `id_slug`), `picoId`, `nomePico` e `nomeSetor`, atualizando `equivalenteA` para comparar todos os 6 campos;
    - Expor `obterCroquiUidDaVia`, `obterNomePicoDaVia` e `obterNomeSetorDaVia`.

### 3. Cabeçalho canônico fixo de 12 colunas `snake_case`, normalização de grau sugerido e guarda OWASP segura
- **Escolha:** Em `lib/services/caderneta/exportador_csv_caderneta.dart`:
  - A primeira linha do CSV (após o BOM `[0xEF, 0xBB, 0xBF]`) é **sempre** o cabeçalho canônico fixo de 12 colunas definido no Anexo Técnico (`PMA-0062-anexo-tecnico.md:49-60`) e em `spec.md`:
    `data_ascensao,pico,setor,via,grau_oficial,modalidade,estilo,tentativas,grau_sugerido,notas_privadas,escalada_uid,croqui_uid`
    (independente do idioma da UI, garantindo reimportação futura determinística por nome de coluna mesmo quando o usuário exportar em um idioma e reimportar em outro; apenas os valores humanos das células `modalidade` e `estilo` usam `TipoEscalada.rotulo` e `TipoAscensao.rotulo` resolvidos no Isolate principal antes do `Isolate.run`).
  - Formatação de `grau_sugerido`: resolve `GrauBoulder_GrauBoulder` com `normalizarGrauEscalada(formatarTextoGrau(...), tipoEscalada: 'boulder')` (`'V4'` maiúsculo, consistente com `CompiladorEstatisticasCaderneta`) e `GrauVia_GrauVia` (`value >= 2`) com `formatarTextoGrau(...)`, retornando `''` quando `null` ou `INDEFINIDO` (jamais `'0'`).
  - Blindagem OWASP CSV Injection segura contra strings só de controle: para células textuais, `const perigosos = {'=', '+', '-', '@', '\t', '\r'}`; se `valor.isNotEmpty` e (`perigosos.contains(valor[0])` ou (`valor.trimLeft().isNotEmpty && perigosos.contains(valor.trimLeft()[0])`)), prefixa `'` e envolve a célula em aspas duplas RFC 4180 (`"..."`, duplicando `"` internas).

### 4. Modularidade (`<= 650` linhas), Cache de Snapshot Filtrado e Conformidade de Widgets/iOS
- **Escolha:**
  - Extrair a coordenação pura/reativa de filtragem, cache de snapshot `(versão, FiltroCaderneta) -> (List<Cadena>, EstatisticasCaderneta)` e montagem de linhas CSV para um colaborador modular coeso `lib/services/caderneta/motor_filtro_caderneta.dart` (ou `lib/data/modelos/filtro_caderneta.dart` + `lib/services/caderneta/exportador_csv_caderneta.dart`), mantendo `perfil_view_model.dart` e `funcoes_caderneta.dart` confortavelmente abaixo do teto de `650` linhas (`isolamento_mvvm_modulos_test.dart`).
  - Em `BarraFiltrosBuscaCaderneta` (`lib/widgets/caderneta/barra_filtros_busca_caderneta.dart`):
    - O `TextField` (`Key('campo_busca_caderneta')`) declara obrigatoriamente `onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus()` (`conformidade_feedback_e_fechamento_ios_test.dart:339-388`);
    - Todos os seletores de Pico, Estilo, Modalidade e Ano usam pílulas horizontais roláveis (`FilterChip` / chips direcionais inline sem `showModalBottomSheet`), aplicando `ConstrainedBox(constraints: const BoxConstraints(maxWidth: 220))` + `Text(..., maxLines: 1, overflow: TextOverflow.ellipsis)` nos rótulos de Pico para suportar nomes extremos (incluindo o pico tóxico de 370 caracteres sem espaços em `TipoDatasetCaos.toxico` e viewport `320x640`);
    - O diálogo de escopo de exportação (quando `possuiFiltroAtivo == true`) usa `showDialog(..., useRootNavigator: true)` com botões explícitos de ação e cancelamento.

## Matriz de Integração Transversal

| Dimensão / Superfície | Ponto de Integração no Repositório | Como esta Mudança se Integra |
|---|---|---|
| **Ciclo de vida de dados (CRUD de Cadena & Sync)** | `RepositorioCaderneta.cadenasNotifier` → `PerfilViewModel` | Qualquer criação, edição, exclusão ou sync invalida o cache do snapshot filtrado em `PerfilViewModel` e recalcula atomicamente `historicoCadenas`, `estatisticas`, `piramideAtiva`, `picosDisponiveisFiltro` e `anosDisponiveisFiltro`, mantendo `meusAlertas` sem filtro. |
| **Hidratação SQLite + Fallback Protobuf em memória** | `CatalogoViasCaderneta` + `LocalizacaoEscaladaCroqui` (`formatador_escalada.dart`) + `PerfilViewModel.comCatalogo` | Hidrata `nomePico`, `nomeSetor` e `croquiUid` (protegido por `validarUid`) tanto de `catalogo.db` quanto de `Croqui.picos[i].nome` em memória, atualizando `equivalenteA` para notificar `PerfilViewModel` sempre que nomes de pico/setor mudarem. |
| **Isolamento entre `CadernetaPage` e `HubPerfilCadernetaPage`** | `construtor_view_arvore.dart` (`PerfilNode` vs `CadernetaNode`) | `CadernetaNode` cria e descarta `PerfilViewModel.comCatalogo` a cada visita (filtros iniciam sempre limpos), enquanto `HubPerfilCadernetaPage` usa `HubPerfilCadernetaViewModel` (contadores vitalícios inalterados). |
| **Ergonomia iOS/Android, `PopScope` e `TextField` (CI Arquitetural)** | `conformidade_feedback_e_fechamento_ios_test.dart`, `isolamento_mvvm_modulos_test.dart` | `TextField` declara `onTapOutside` para dispensar teclado no iOS; `showDialog` usa `useRootNavigator: true`; callbacks assíncronos usam `capturarDespachanteSnackBarSeguro` e `mounted`; todos os arquivos `.dart` permanecem `<= 650` linhas. |
| **Fronteira de plataforma, Limpeza Temp e Robô Caótico** | `ServicoCompartilhamento` (`getTemporaryDirectory`), `ServicoCompartilhamentoFake` e `AmbienteAppCaos` (`fabrica_dataset_caos.dart`) | Limpa `.csv` anteriores no diretório estável `<tempDir>/exportacoes_caderneta/`; em `AmbienteAppCaos`, `ServicoCompartilhamentoFake` intercepta a exportação sem `MissingPluginException` e os chips truncam nomes tóxicos de 370 caracteres sem overflow. |
| **Internacionalização (9 idiomas), RTL e Documentação (`README.md`)** | `i18n/<9-idiomas>/caderneta.i18n.yaml`, `i18n_layout_overflow_smoke_test.dart`, `README.md` modulares | Strings de UI nos 9 idiomas via `slang` (mantendo o cabeçalho de 12 colunas do CSV fixo em `snake_case`), zero `letterSpacing > 0`, layouts `*Directional`, e atualização de `lib/services/caderneta/README.md`, `lib/widgets/caderneta/README.md` e `lib/services/smoke_ci/README.md`. |
| **Smoke Test Pós-Build (`ExecutorJornadaSmoke` Etapa 9)** | `executor_jornada_smoke.dart:495-545` e `verificador_invariantes_servidor_smoke.dart:273-284` | Antecipa `syncService.downloadCrag(resumoSmoke)` (que antes rodava apenas no início de `executarCicloExclusaoContaECarenciaUi` logo ao sair da `CadernetaPage`) para imediatamente antes de abrir a `CadernetaPage` na Etapa 9 (tornando a chamada subsequente em `verificador_invariantes_servidor_smoke.dart` idempotente se já baixado). Assim, `serra_smoke_ci` está em `croquisBaixados` ao abrir a `CadernetaPage`, permitindo validar busca/filtro real hidratado, banner de filtro ativo e limpeza de filtros no binário ofuscado. |
| **Observabilidade no Sentry e Escala Determinística** | `AppLogger.instance.logError`, `tester.runAsync` | Falhas de disco/compartilhamento na exportação CSV reportam `AppLogger.instance.logError` com `StackTrace` e exibem `SnackBar`; testes `> 200` linhas (`Isolate.run`) em `testWidgets` usam `tester.runAsync` e fixture sintética fixa de `1.500` ascensões sem asserções *wall-clock*. |

## Risks / Trade-offs

- **[Isolate secundário sem estado de locale do singleton `slang`]** → Resolver rótulos localizados das células `modalidade` e `estilo` em `LinhaExportacaoCsvCaderneta` no Isolate principal antes de despachar a geração RFC 4180 + BOM UTF-8 para `Isolate.run`.
- **[Vazamento de `.csv` antigos vs. leitura tardia pelo SO]** → Subdiretório fixo `<getTemporaryDirectory()>/exportacoes_caderneta/` limpo no início da próxima exportação (validado em teste com duas exportações seguidas sobre o mesmo diretório base).
- **[Cabeçalho CSV em múltiplos idiomas]** → Cabeçalho fixo de 12 colunas `snake_case` canônicas garante compatibilidade 100% com `PMA-0062-anexo-tecnico.md`, `spec.md` e futura reimportação cross-locale.

## Migration Plan

- Mudança 100% local no cliente (`aresta_app`), sem migração de schema SQLite ou backend e sem etapas diferidas pós-release.
