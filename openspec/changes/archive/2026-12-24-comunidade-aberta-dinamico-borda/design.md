# Design: Comunidade Aberta em Borda e Corte Limpo em `aresta_app` (PEA-0037)

## Context
Com a PEA-0037 aprovada e o submódulo `frontend/lib/aresta_api` atualizado para `1eac1e8`, o transporte canônico é:
1. **Leitura pública (100% borda / offline):** `GET https://dinamico.arestaclimb.com/v1/indice.binarypb` anuncia `ArtefatoDinamicoPico(tipo: COMUNIDADE, caminho_relativo: "v1/picos/{pico_id}/comunidade.binarypb", checksum_sha256: <hex64>)`, e o aplicativo obtém `ComunidadePico` via `LeitorComunidadeDinamica.obterComunidadePico(picoId)` (implementado por `SyncDinamicoService`).
2. **Escrita e *"Meus Alertas"* (Supabase autenticado):** `POST`/`PATCH`/`DELETE`/`GET` em `/rest/v1/interacoes_comunidade` com `pico_id` (`id_slug` = `ResumoCroqui.id`, padrão `^[A-Za-z0-9_-]{1,128}$`), sem coluna `status`, e com `GET` estritamente autenticado (Bearer JWT) retornando apenas linhas do próprio autor + confirmações de terceiros sobre alertas criados pelo próprio autor.

## Decisions

### 1. Decodificação Fail-Fast de `ComunidadePico` em `Isolate.run`
Em `DecodificadorIndiceDinamico` (`frontend/lib/services/clima/decodificador_indice_dinamico.dart`):
- `decodificarComunidadeEmSegundoPlano(Uint8List bytes)` copia o buffer e executa `decodificarComunidadeSincrono` em `Isolate.run`.
- Validações Fail-Fast em `decodificarComunidadeSincrono`:
  - `bytes.isEmpty` → `FormatException`.
  - `ComunidadePico.fromBuffer(bytes)`.
  - `validarPicoId(comunidade.picoId)` (`^[A-Za-z0-9_-]{1,128}$` — atualizando `regexPicoIdValido` para impor o teto de 128 chars do contrato `aresta_api`).
  - `geradoEm` obrigatório e ISO-8601 válido (`DateTime.tryParse`).
  - Para cada `ComunidadeEscalada`: `escaladaUid` válido (`validarUid`), sem `escaladaUid` duplicado no mesmo pacote.
  - Para cada `VotoGrauComunidade`: `autorIdPublico` válido (`validarUid`) e **único** por `ComunidadeEscalada`, `criadoEm` ISO-8601 válido, se `hasDeltaGrau()` então `deltaGrau` em `-2..+2`, se `!hasDeltaGrau() && !hasGrauSugerido()` → `FormatException`.
  - Para cada `ComentarioComunidade`: `uid` não vazio e **único** por `ComunidadeEscalada`, `autorIdPublico` válido (`validarUid`), `texto.trim()` não vazio e `<= 280` caracteres (`FormatException` acima do limite), `criadoEm` ISO-8601 válido.
  - Para cada `AlertaAtivoComunidade`: `uid` válido (`validarUid`) e **único** por `ComunidadeEscalada`, `categoria != CategoriaAlertaComunidade_Enum.INDEFINIDO`, `autorIdPublico` válido (`validarUid`), `detalhe.trim().length <= 100`, `criadoEm` ISO-8601 válido, todos os `confirmadoresUids` válidos (`validarUid`).
  - Essas invariantes barram qualquer payload malformado já dentro do `validarBytes` em `Isolate.run`, antes de tocar `temp_cache` ou lançar `ArgumentError` no UI Isolate.

### 2. `SyncDinamicoService` e `LeitorComunidadeDinamica`: `COMUNIDADE`, Limpeza Integral de Vestígios e Prevenção de Deadlock em `FakeAsync`
- **Interface `LeitorComunidadeDinamica`** (`frontend/lib/services/http/leitor_comunidade_dinamica.dart`):
  - Contrato coeso (`Listenable` + `IndiceDinamicoDecodificado? get indiceAtual` + `Future<ComunidadePico?> obterComunidadePico(String picoId)`), implementado diretamente por `SyncDinamicoService` em produção.
  - Biblioteca `test-only` `frontend/test/services/http/leitor_comunidade_dinamica_fake.dart` + `leitor_comunidade_dinamica_fake_test.dart` (Princípio V): Fake determinístico em memória (sem `Isolate.run` nem I/O de disco) utilizado em testes `FakeAsync` de widget e caos (`fabrica_dataset_caos.dart`, `i18n_layout_overflow_smoke_test.dart`, `integracao_traducao_croqui_test.dart`), prevenindo deadlock em `testWidgets`, enquanto `sync_dinamico_service_test.dart`, `repositorio_interacoes_via_test.dart` e `executor_jornada_smoke_test.dart` continuam exercitando `SyncDinamicoService` real + `Isolate.run` + `HttpServer` loopback.
- Em `frontend/lib/services/http/sync_dinamico_service.dart`:
  - `tiposSuportados` inclui `TipoArtefatoDinamico_Enum.PREVISAO` e `TipoArtefatoDinamico_Enum.COMUNIDADE`.
  - Mapa estático `_nomeArquivoFallbackPorTipo`:
    - `PREVISAO` → `rotaObterPrevisaoPico.split('/').last` (`previsao.binarypb`)
    - `COMUNIDADE` → `rotaObterComunidadePico.split('/').last` (`comunidade.binarypb`)
  - Cache em RAM dedicado `_cacheComunidadeRam` (`Map<String, _EntradaComunidadeRam>` com `checksum` + `ComunidadePico`), invalidado em `_invalidarCacheRamObsoleto()` e removido em `removerArtefatosOfflinePico(picoId)`.
  - **Limpeza integral sem vestígios (offline + `temp_cache` + RAM) quando `COMUNIDADE` é omitido do índice carregado:**
    - Helper `_purgarComunidadeObsoletaDoPico(String picoId)` executado sob `_executarSerializadoPorPico(picoId, ...)`:
      1. Remove `<docs>/dinamico/picos/<picoId>/comunidade.binarypb` (e eventual `.tmp`) se existir, preservando `previsao.binarypb` intacto.
      2. Remove todos os arquivos `<temp>/temp_cache/dinamico/<picoId>/comunidade.binarypb*` (via listagem segura do diretório do pico em `temp_cache`), impedindo qualquer leitura zumbi pelo salva-vidas de `ArmazemArtefatoSha256`.
      3. Remove `_cacheComunidadeRam.remove(picoId)`.
    - Em `_sincronizarArtefatosPicosOficiais()`: **antes** de verificar `if (specs.isEmpty)`, quando `_indiceAtual != null`, verifica se o pico oficial omitiu `COMUNIDADE` e dispara `_purgarComunidadeObsoletaDoPico(picoId)` para cada pico oficial que não possua `COMUNIDADE` (executando mesmo quando `resumo == null` ou `specs.isEmpty`!).
    - Em `garantirArtefatosOfflinePico(picoId)`: quando `_indiceAtual != null` e `resumo == null` ou `resumo.obterArtefato(COMUNIDADE) == null`, chama `_purgarComunidadeObsoletaDoPico(picoId)` **antes** de retornar (nunca retornando cedo antes da limpeza!).
    - Em `obterArtefatoPico(picoId, tipo, ...)` e `obterComunidadePico(picoId)`: se `tipo == TipoArtefatoDinamico_Enum.COMUNIDADE`, `_indiceAtual != null` e `_resumosPorPico[picoId]?.obterArtefato(COMUNIDADE) == null`, executa `_purgarComunidadeObsoletaDoPico(picoId)` e retorna `null` imediatamente — **nunca** caindo no salva-vidas de `ArmazemArtefatoSha256` (`checksumSha256: ''`).
    - Se `_indiceAtual == null` (cold start totalmente offline antes do primeiro índice), `obterComunidadePico` delega normalmente a `obterArtefatoPico(..., COMUNIDADE)` para ler eventual arquivo offline já baixado.
    - Quando o índice declara `COMUNIDADE`, resolve em 4 camadas (`RAM por SHA-256 → offline → temp_cache → CDN ?v=<sha256>`), validando `decodificada.picoId == picoId` dentro de `Isolate.run`.

### 3. Corte Limpo dos Modelos, `ArmazenamentoFilaInteracoes` e `ClienteInteracoesComunidadeSupabase`
- **`ItemFilaInteracao` (`frontend/lib/data/modelos/item_fila_interacao.dart`):**
  - Campo obrigatório `final String picoId;` em todos os factories (`votoGrau`, `comentario`, `alertaSeguranca`, `confirmacaoAlerta`), validado Fail-Fast via `DecodificadorIndiceDinamico.validarPicoId(picoId)`.
  - `toJson()` inclui `'pico_id': picoId` e **remove** `'status'`.
  - `fromJson()` exige `json['pico_id'] as String` válido (Fail-Fast via `FormatException` se ausente/inválido).
  - `deContrato` / `paraContrato` usam `LinhaInteracaoComunidadePostgrest` (de `interacoes_comunidade.dart`).
  - `_consolidarEpisodiosDeAlerta` propaga `picoId: eventoBase.picoId` para `AlertaSegurancaVia.criar(...)`.
- **`MutacaoFilaInteracao` (`frontend/lib/data/modelos/mutacao_fila_interacao.dart` + `mutacao_fila_interacao_test.dart`):**
  - Campo obrigatório `final String picoId;` em todos os factories (`editarComentario`, `excluirComentario`, `editarAlerta`, `excluirAlerta`), validado Fail-Fast via `DecodificadorIndiceDinamico.validarPicoId(picoId)`.
  - `toJson()` inclui `'pico_id': picoId`; `fromJson()` exige `pico_id` válido (`FormatException` se ausente/inválido).
- **`AlertaSegurancaVia` (`frontend/lib/data/modelos/interacao_via.dart`):**
  - Campo opcional `final String? picoId;` preservado em `criar`, `copyWith` e propagado em `DadosComunidadeVia.comAlertaReportado(...)`.
- **`ArmazenamentoFilaInteracoes` (`frontend/lib/data/repositorios/armazenamento_fila_interacoes.dart`) — Princípios VII e VIII:**
  - **Elimina os dois blocos `catch (_) { return const []; }` silenciosos** (linhas 50 e 166):
    - Ao decodificar o JSON raiz: se não for `List` ou JSON corrompido, reporta via `AppLogger.instance.logError(..., stackTrace)` com `StackTrace` completo (Sentry) e devolve lista vazia sem travar o boot.
    - Ao decodificar cada entrada da lista (isolamento item a item!): se falhar por `pico_id` ausente (item legado pré-PEA-0037), descarta apenas aquele item com `AppLogger.instance.logAviso(...)` preservando todos os demais itens válidos; qualquer outra corrupção estrutural registra `AppLogger.instance.logError` com `StackTrace` e descarta apenas o item corrompido.
  - Acrescenta persistência do **overlay otimista recente**:
    - `itensOtimistasConfirmados`: `List<ItemOtimistaConfirmado>` (`item: ItemFilaInteracao`, `enviadoEm: DateTime`).
    - `mutacoesOtimistasConfirmadas`: `List<MutacaoOtimistaConfirmada>` (`mutacao: MutacaoFilaInteracao`, `enviadoEm: DateTime`).
    - `expurgarOtimismoAte(String picoId, DateTime corteUtc)`: remove entradas de `itensOtimistasConfirmados` e `mutacoesOtimistasConfirmadas` cujo `picoId == picoId` e `!enviadoEm.isAfter(corteUtc)` (`enviadoEm <= corteUtc`).
    - `limparTodosDadosConta()`: limpa fila pendente, mutações pendentes **e** ambos os overlays otimistas confirmados.
- **`ClienteInteracoesComunidade` / `ClienteInteracoesComunidadeSupabase` (`frontend/lib/services/comunidade/cliente_interacoes_comunidade_supabase.dart`):**
  - Substitui em corte limpo `cliente_fila_interacoes_supabase.dart` (removendo arquivo, teste e fake antigos e criando `_test.dart`, `_fake.dart`, `_fake_test.dart`).
  - Exceção tipada `ExcecaoHttpInteracoesComunidade` (`HttpException` + `ExcecaoComStatusHttp`).
  - Remove `buscarInteracoesPendentes` e `buscarInteracoesPendentesEmLote`.
  - `buscarInteracoesRelacionadasAoAutor({required String accessToken})` exige `accessToken.trim().isNotEmpty` (lançando `ExcecaoHttpInteracoesComunidade(401)` se vazio) e envia `GET $_baseUrl$rotaListarInteracoesComunidade?order=criado_em.asc&select=*` com `Authorization: Bearer <accessToken>`.
  - `inserirInteracao`, `atualizarComentario`, `excluirComentario`, `atualizarAlerta`, `excluirAlerta` usam exclusivamente constantes e DTOs de `interacoes_comunidade.dart`, **sem** `&status=eq.PENDENTE`.

### 4. Regras de Drenagem (`DespachanteFilaInteracoes`) e Projeção Estrutural (`SincronizadorLeituraInteracoes`)
- **`DespachanteFilaInteracoes` (`frontend/lib/data/repositorios/despachante_fila_interacoes.dart`):**
  - Aceita relógio injetável `DateTime Function()? relogio`.
  - **Regra explícita sobre absorção de mutações:**
    - `_absorverMutacaoEmItemAindaNaoEnviado(mutacao)` permanece **estritamente restrita** a `_filaPendente` (itens que **ainda não foram enviados** ao PostgREST).
    - Quando o alvo da mutação **não** está em `_filaPendente` — inclusive quando já está em `itensOtimistasConfirmados` (já gravado no Supabase!) — a mutação **sempre** entra em `_mutacoesPendentes`, dispara `PATCH`/`DELETE` real no PostgREST e, após confirmação HTTP `2xx`, é gravada em `mutacoesOtimistasConfirmadas` com seu **próprio** `enviadoEm = _relogio().toUtc()`.
    - Isso impede tanto a omissão silenciosa do `PATCH`/`DELETE` remoto quanto a ressurreição do item se um snapshot intermediário do R2 tiver sido gerado entre o `POST` original e o `PATCH`/`DELETE`.
  - Quando `cliente.inserirInteracao(item)` sucede: remove de `_filaPendente` e grava em `itensOtimistasConfirmados` com `enviadoEm = _relogio().toUtc()`. Se for um novo `VOTO_GRAU`, substitui eventual `VOTO_GRAU` anterior da mesma `escaladaUid` já presente em `itensOtimistasConfirmados` (evitando sobreposição stale do voto antigo).
- **`SincronizadorLeituraInteracoes` (`frontend/lib/data/repositorios/sincronizador_leitura_interacoes.dart`):**
  - **Distinção de pico zerado vs falha/offline sem índice:**
    - Se `leitorComunidade.obterComunidadePico(picoId)` retorna `ComunidadePico`: usa o pacote como base e chama `expurgarOtimismoAte(picoId, DateTime.parse(comunidade.geradoEm).toUtc())`.
    - Se retorna `null` **e** `leitorComunidade.indiceAtual != null`: o índice carregado confirma legitimamente que o pico não possui contribuições públicas; usa base vazia e chama `expurgarOtimismoAte(picoId, DateTime.parse(indiceAtual.geradoEm).toUtc())`, limpando/recalculando `_dadosPorEscalada[uidVia]` e `_votosLocaisPorAutor[uidVia]` (removendo dados antigos quando a última interação do pico desaparece!).
    - Se retorna `null` **e** `leitorComunidade.indiceAtual == null` (ou se ocorrer erro de I/O/rede): preserva o estado anterior já em memória (ou usa apenas outbox/overlay otimista se nunca sincronizado) sem limpar erroneamente dados válidos nem expurgar o overlay otimista.
  - **Precedência estrutural imune a *clock skew* (`outbox > overlayOtimista > base ComunidadePico`):**
    - Converte `ComunidadeEscalada` (Protobuf) → eventos base preservando explicitamente `hasDeltaGrau()`/`hasGrauSugerido()` e **todos** os `confirmadoresUids` de terceiros de cada `AlertaAtivoComunidade`.
    - Sobrepõe primeiro `overlayOtimista` (itens confirmados ainda não refletidos no R2, substituindo qualquer voto/comentário/alerta de mesma chave da base, e aplicando `mutacoesOtimistasConfirmadas` por cima!) e por último `_filaPendente` + `_mutacoesPendentes` (o *outbox* local mais recente vence sempre, independentemente de pequenos desvios de relógio entre o celular e o servidor).
  - **`sincronizarMeusAlertasContribuidos`:**
    - Verifica inicialmente o perfil no `ServicoAutenticacao`: se `!estaAutenticado` ou `obterPerfil().estaEmCarenciaExclusao`, aborta imediatamente **sem disparar rede** (reconciliando coerência com `RepositoriosCaderneta`/`ServicoAutenticacao`).
    - Executa `buscarInteracoesRelacionadasAoAutor` com renovação automática `401` via `ServicoAutenticacao`.
    - Para cada `CONFIRMACAO_ALERTA` do usuário cujo `alertaAlvoUid` não tenha `ALERTA_SEGURANCA` nas linhas retornadas pelo PostgREST (alerta criado por terceiro e confirmado `+1` pelo usuário), consulta `leitorComunidade.obterComunidadePico(item.picoId)` e hidrata o `AlertaAtivoComunidade` correspondente preservando **todos os `confirmadoresUids` de terceiros**, categoria, autor, detalhe e `picoId`.

### 5. Passagem de `picoId`, `CatalogoViasCaderneta` (`idSlug`) e Wiring Reativo
- `RepositorioInteracoesVia` exige `required String picoId` em:
  - `sincronizarEscalada(String escaladaUid, {required String picoId, ...})`
  - `sincronizarEscaladasEmLote(List<String> escaladasUids, {required String picoId, ...})`
  - `registrarAvaliacaoAscensao(..., required String picoId, ...)`
  - `reportarAlerta(..., required String picoId, ...)`
  - `confirmarAlerta(..., required String picoId, ...)`
  - `editarComentario(..., required String picoId, ...)`
  - `excluirComentario(..., required String picoId, ...)`
  - `editarAlerta(..., required String picoId, ...)`
  - `excluirAlerta(..., required String picoId, ...)`
- **Retenção de metadados em `RepositorioInteracoesViaMemoria`:**
  - Mantém `_metadadosEscaladasConsultadas` (`Map<String, ({String picoId, int? codigoGrauOficial, bool ehBoulder})>`) populado em `sincronizarEscalada` / `sincronizarEscaladasEmLote` (limpo em `limparTodosDadosConta()`).
  - Quando `leitorComunidade` (`SyncDinamicoService`) notifica mudança de índice/artefato, re-projeta automaticamente os `picoId`s ativos preservando exatamente `(codigoGrauOficial, ehBoulder)` de cada via.
- **`CatalogoViasCaderneta.obterPicoIdDaVia(String escaladaUid)`:**
  - Armazena `picoId` canônico (`id_slug`) usando **`LocalizacaoEscaladaCroqui.idCroqui`** (de `RepositorioCatalogo.localizarEscaladaPorUid`) e **`ItemCatalogoBusca.idSlug`** / `RepositorioCatalogo.obterIdSlugPorUid(croquiUid)` — **jamais** o `croquiUid` NanoID 14c!
  - Cobre inclusive vias que só aparecem em *"Meus Alertas"* sem cadena local, resolvendo o `id_slug` sob demanda pelo `RepositorioCatalogo`.
- **Chamadores em `frontend/lib/`:**
  - `ViaPage` → `ViaViewModel(cragId: widget.cragId)` e `CorpoDetalhesVia` (`via_functions.dart:244`) → `SecaoCadernetaVia` (`secao_caderneta_via.dart:45`) → `SecaoCadernetaViaViewModel(cragId: ...)` → `RegistroCadenaViewModel(picoId: ...)`.
  - `MapaInterativoPage` → `AlertasMapaInterativoViewModel(picoId: widget.cragId)`.
  - `PerfilViewModel` (`CadernetaPage`) → propaga `picoId` a partir de `AlertaSegurancaVia.picoId` (com resolução via `CatalogoViasCaderneta.obterPicoIdDaVia`), incluindo `picoId` na estrutura `_resolucoesAlertasPendentes` para o `confirmarAlerta` disparado no `dispose()`!
- **Raiz de composição:** `setupAppServices` (`inicializacao_app.dart`) e `iniciarSmokeCi` (`main_smoke_ci.dart`) injetam `syncDinamicoService` em `RepositorioInteracoesViaMemoria.instancia.configurarLeitorComunidade(...)`.

### 6. Smoke CI (`ServidorSmokeCi`, `ExecutorJornadaSmoke`), Fronteira de Contratos e Documentação
- **`ServidorSmokeCi`:**
  - Migra rota PostgREST para `rotaListarInteracoesComunidade` (`/rest/v1/interacoes_comunidade`), valida `pico_id` obrigatório em `POST` (`400` se ausente/inválido), rejeita `status` (`400`), exige Bearer JWT em `GET` (`401` sem token) aplicando filtro idêntico à RLS de produção (linhas próprias + confirmações em alertas próprios).
  - Migra a chave `'fila_interacoes'` → `'interacoes_comunidade'` em `/__smoke__/estado-exclusao` (`escritas_bloqueadas_carencia`).
  - Mantém contador de revisão monotônico `_versaoComunidade` + timestamp determinístico `_comunidadeGeradaEmUtc` (inicializado no start e avançado apenas quando há mutação em `_interacoesComunidade` ou transição de `_exclusaoAgendadaEm`):
    - Enquanto não houver mutação, `/v1/indice.binarypb` e `/v1/picos/serra_smoke_ci/comunidade.binarypb` preservam **exatamente os mesmos bytes e `ETag`**, garantindo que o teste de revalidação `HTTP 304` da etapa 2 (`executor_jornada_smoke.dart:208`) continue verde!
    - A cada escrita/edição/exclusão ou agendamento/cancelamento de carência, avança `_comunidadeGeradaEmUtc` para `max(DateTime.now().toUtc(), _comunidadeGeradaEmUtc + 1s)` e recomputa `ComunidadePico`, `IndiceDinamico` e `ETag`, entregando `HTTP 200` com `geradoEm >= enviadoEm` (e omitindo `COMUNIDADE` do índice quando não houver interações visíveis).
- **`ExecutorJornadaSmoke`:**
  - Valida que `downloadCrag` persiste `previsao.binarypb` e `comunidade.binarypb` em `<docs>/dinamico/picos/serra_smoke_ci/` e `deleteCrag` remove ambos.
  - Valida `syncDinamicoService.obterComunidadePico(idCroquiSmoke)` contendo o alerta inicial `altFaunaSmk001`.
  - Substitui `_listarInteracoesDoAutorNoServidor` sem Bearer na etapa 9 por:
    1. Assert explícito de que `GET /rest/v1/interacoes_comunidade` sem `Authorization` recebe `HTTP 401`.
    2. `syncDinamicoService.sincronizar(forcar: true)` + `obterComunidadePico(idCroquiSmoke)` confirmando ocultação das contribuições do autor durante carência (etapa 9) e restauração após cancelamento (etapa 10).
    3. Verificação da chave `'interacoes_comunidade'` em `escritas_bloqueadas_carencia`.
- **Fronteira de contratos e documentação (Princípios VI e XIII):**
  - Adiciona `'/LICENCA.txt'` em `trechosProibidosForaDeArestaApi` de `frontend/test/arquitetura/fronteiras_contratos_aresta_api_test.dart`.
  - Atualiza os 7 `README.md`: `README.md`, `docs/recursos/README.md`, `frontend/lib/README.md`, `frontend/lib/data/README.md`, `frontend/lib/services/README.md`, `frontend/lib/services/smoke_ci/README.md` e `frontend/test/services/README.md`.

## Risks / Trade-offs
- **Invariante de testes existentes:** Testes de UI/ViewModel e o gerador de caos instanciam `RepositorioInteracoesVia`, `ViaViewModel`, `AlertasMapaInterativoViewModel`, `SecaoCadernetaViaViewModel`, `RegistroCadenaViewModel`, `ItemFilaInteracao` e `MutacaoFilaInteracao`. Todos serão atualizados em corte limpo sem parâmetros legados.
- **Zero strings literais de transporte:** Todas as rotas (`/rest/v1/interacoes_comunidade`, `/v1/picos/{pico_id}/comunidade.binarypb`, `/LICENCA.txt`) vêm exclusivamente de `frontend/lib/aresta_api/openapi/generated/dart/`.
