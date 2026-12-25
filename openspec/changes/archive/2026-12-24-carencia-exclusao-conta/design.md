# Design: Carência de 7 Dias na Exclusão de Conta e Portão Bloqueante (`aresta_app`)

## Context

A `PEA-0036` estabelece uma carência reversível de 7 dias para exclusão de conta em todo o ecossistema Aresta Climb. Os contratos canônicos estão compilados em `frontend/lib/aresta_api` (commit `9430b88`) e o backend provê as RPCs `agendar_exclusao_minha_conta` e `cancelar_exclusao_minha_conta`, as colunas `exclusao_agendada_em` e `idioma_preferido` em `public.perfis` e a purga definitiva (incluindo avatar R2) no cron diário `processar-exclusoes-agendadas` (04:15 UTC).

Todas as decisões seguem estritamente os 13 princípios de `AGENTS.md`:
- **Corte limpo, Regra do Escoteiro e Fail-Fast (Princípios VII e VIII)**: remoção completa de `excluirConta()` / `excluirContaAutenticada()` / `rotaExcluirMinhaConta`; `upsertLinhaPerfis` passa a lançar erro explícito em respostas não-2xx; remoção de strings PT fixas em `servico_autenticacao.dart` (usando `slang`); `ArmazenamentoLocalCaderneta.limparDadosLocais()` inicializa `SharedPreferences` antes de limpar; observabilidade obrigatória via `AppLogger` (`logError` para erros técnicos e `logAviso` para desconexões/revogações esperadas).
- **Zero dados mockados em produção (Princípio XI)**: nenhuma data fictícia; a data exibida no portão e na confirmação de agendamento é sempre a retornada pelo servidor em ISO-8601 UTC convertida para o fuso local e formatada no idioma ativo com texto **"a partir de"** (refletindo a execução diária do cron às 04:15 UTC).
- **Modularidade MVVM e composição limpa (Princípios II e X)**: separação estrita entre serviços (`SincronizadorIdiomaPerfil`, `ServicoAutenticacaoLocal`), ViewModel (`ContaExclusaoAgendadaViewModel`), Dumb UI (`PaginaContaExclusaoAgendada`) e wrapper raiz (`PortaoContaExclusaoAgendada`), sem ciclos de importação nem singletons ocultos.
- **Orçamento de meio frame (Princípio IX)**: todas as chamadas HTTP ocorrem de forma assíncrona fora da trilha síncrona de layout/renderização, com notificações coalescidas via `ValueNotifier`.

## Architecture & Decisions

### 1. Modelo `PerfilEscalador`, Serialização e Proteção Contra Corrupção
- Campo novo em `frontend/lib/data/modelos/perfil_escalador.dart`:
  - `final DateTime? exclusaoAgendadaEm;` (sempre normalizado para `.toUtc()`).
- Getters derivados:
  - `bool get estaEmCarenciaExclusao => estaAutenticado && exclusaoAgendadaEm != null;`
  - `bool get precisaCompletarPerfil => estaAutenticado && !estaEmCarenciaExclusao && (!perfilRemotoConfirmado || autorNomePublico.isEmpty);`
- Serialização JSON (`toMap` / `fromMap`):
  - Chave `'exclusao_agendada_em'` serializada em ISO-8601 UTC (`String?`).
  - Ao desserializar em `fromMap`: se ausente, `null` ou string vazia → `null`. Se presente com tipo inválido ou string ISO-8601 não parseável → lança `FormatException` (jamais engole silenciosamente retornando `null`!).
  - Em `ArmazenamentoLocalCaderneta.carregarOuCriarPerfil()`: ao capturar `FormatException` / erro de decodificação, registra `AppLogger.instance.logError(...)` (Sentry) e regenera um `PerfilEscalador.criarPadrao()` **desautenticado** (fail-closed: sem loop de crash, sem data inventada e sem liberar acesso autenticado).
  - Em `ArmazenamentoLocalCaderneta.limparDadosLocais()` (Regra do Escoteiro): chama `await inicializar();` antes de remover as chaves para jamais falhar silenciosamente quando `_preferencias == null`.
- `copyWith` recebe `DateTime? exclusaoAgendadaEm` e `bool limparExclusaoAgendadaEm = false`. Sempre que `limparUserId == true`, `exclusaoAgendadaEm` também é limpo para `null`.

### 2. Consulta Fail-Closed em `SincronizadorPerfilSupabase` e `upsertLinhaPerfis` Fail-Fast
- `consultarLinhaPerfis` seleciona `autor_id_publico,autor_nome_publico,avatar_url,clube_associacao,exclusao_agendada_em,idioma_preferido` e aceita:
  - `DateTime? exclusaoAgendadaEmSugerida`
  - `bool exigirRespostaRemota = false`
- **Semântica estrita no login vs reconciliação (correção do bloqueador #1):**
  - **No login** (`verificarCodigoOtpEmail`, `autenticarComIdToken` para Google/Apple): `extrairESincronizarUsuario` recebe `exigirRespostaRemota: true` e `exclusaoAgendadaEmSugerida: null`. **Qualquer** falha de `GET /rest/v1/perfis` — inclusive timeout ou ausência de rede — lança `ExcecaoAutenticacao` e **aborta a entrada**, impedindo que o perfil local desautenticado seja usado como cache falso de conta ativa.
  - **Na reconciliação / renovação do mesmo `userId`** (`garantirLinhaPerfisSincronizada`, `renovarSessaoComRefreshToken`): `exigirRespostaRemota: false`, passando `exclusaoAgendadaEmSugerida: atual.exclusaoAgendadaEm`. Apenas falhas de transporte/rede (`AppLogger.isFalhaConexaoOuTimeout(e)`) registram `logAviso` e devolvem o estado em cache (`respondeuDoServidor: false`, preservando `exclusaoAgendadaEmSugerida`).
- **Validação de contrato da resposta `2xx`:**
  - Corpo precisa ser `List<dynamic>`. Quando não vazia, `exclusao_agendada_em` deve ser `null` ou `String` ISO-8601 válida com indicador de fuso explícito (`Z` ou `±HH:MM`) e `idioma_preferido` deve ser `null` ou `String`. Violações lançam `ExcecaoAutenticacao(..., ehErroUsuario: false)` e registram no Sentry (`logError`).
  - HTTP `401` lança `ExcecaoAutenticacao(..., codigoStatusHttp: 401)` para permitir 1 renovação via `refresh_token`.
  - HTTP `403`, `5xx` ou demais não-`2xx` registram `logError` (Sentry) e **relançam** (fail-closed).
- **`upsertLinhaPerfis` Fail-Fast (Regra do Escoteiro):**
  - Recebe parâmetro opcional `String? idiomaPreferido` (omitido do JSON via `LinhaPerfilPublico.toJson()` quando `null`).
  - **Deixa de engolir erros**: em resposta não-`2xx` (como `401`/`403`/`5xx`) ou falha de transporte, registra via `_registrarFalhaSincronizacao` e **lança `ExcecaoAutenticacao`** (com `codigoStatusHttp`), garantindo que `atualizarPerfilRemoto` jamais marque `perfilRemotoConfirmado = true` após `403` de conta em carência.

### 3. Tratamento de Sessão Revogada em Outros Aparelhos e Conta Já Purgada
- `ExcecaoAutenticacao` ganha dois campos estruturados:
  - `final String? codigoErroServidor;` extraído do JSON da resposta GoTrue/PostgREST com precedência estrita: `error_code` (string GoTrue) → `code` **somente quando `is String`** (PostgREST, ignorando o campo numérico `code` do GoTrue moderno) → `error` (string GoTrue);
  - `final bool sessaoRevogada;` (`true` quando `renovarSessaoComRefreshToken` recebe HTTP `400`/`401` com `codigoErroServidor` em `{'refresh_token_not_found', 'session_not_found', 'invalid_grant', 'user_not_found', 'bad_jwt'}` ou HTTP `403` com `user_banned`).
- **Retentativa de `401` em `garantirSessaoEPerfilSincronizados()`:**
  - Se `GET /rest/v1/perfis` retornar `401` e `atual.refreshToken != null` (e ainda não tiver forçado renovação nessa rodada), aciona automaticamente 1 renovação via `renovarSessaoComRefreshToken`.
  - Se a renovação falhar com `sessaoRevogada == true`: chama `_encerrarSessaoLocalPorRevogacao(motivo)`, que incrementa `_geracaoSessao`, limpa **somente** os dados de sessão autenticada (`limparUserId: true`, preservando croquis offline e cadenas locais), registra `AppLogger.instance.logAviso(...)` (**sem abrir erro no Sentry**) e retorna o perfil desautenticado.
  - Em `cancelarExclusaoConta()` e `agendarExclusaoConta()`: se um `401` seguido de renovação falhar com `sessaoRevogada == true`, encerra a sessão local via `_encerrarSessaoLocalPorRevogacao` e relança `ExcecaoAutenticacao(t.auth.srvSessaoExpirada, codigoStatusHttp: 401, ehErroUsuario: true, sessaoRevogada: true)` para feedback amigável sem Sentry.
- **Conta já purgada detectada em `GET /rest/v1/perfis` (`[]` com portão ativo):**
  - Quando o perfil local já está em carência (`atual.estaEmCarenciaExclusao == true`) e uma resposta fresca do servidor (`respondeuDoServidor == true`) retorna lista vazia (`existeNoServidor == false`), o aplicativo **NÃO** limpa `exclusaoAgendadaEm` nem abre onboarding: mantém o portão bloqueante ativo e sinaliza `contaJaExcluidaNoServidor` (`ValueNotifier<bool>` / estado no `ServicoAutenticacao`), exibindo exatamente a mesma UX definitiva do `PT404` (apenas botão **Sair da conta**).

### 4. Concorrência e Eliminação de Corridas de Escrita Perdida (`_geracaoSessao`)
- `ServicoAutenticacaoLocal` mantém:
  - `int _geracaoSessao = 0;` incrementado em toda transição mutadora de estado de conta: login, `agendarExclusaoConta`, `cancelarExclusaoConta`, `encerrarSessao`, `_encerrarSessaoLocalPorRevogacao` e `atualizarPerfilRemoto`.
  - Coalescência segura de reconciliação em voo (`Future<PerfilEscalador>? _reconciliacaoEmAndamento` e `bool _reconciliacaoEmAndamentoForcaRenovacao`): nunca descarta um pedido com `forcarRenovacaoToken: true` (usado na retentativa de `401` em agendar/cancelar). Se houver uma reconciliação sem renovação em andamento quando chegar uma chamada com `forcarRenovacaoToken: true`, aguarda a anterior concluir (sem propagar erro) e executa em seguida a renovação forçada.
- Em `garantirSessaoEPerfilSincronizados()`:
  1. Captura `final geracaoInicial = _geracaoSessao;` e `final userIdInicial = atual.userId;` antes de qualquer `await`.
  2. Após cada `await` de rede e imediatamente antes de `_repositorio.salvarPerfil(...)`, verifica:
     `if (geracaoInicial != _geracaoSessao || _repositorio.obterPerfil().userId != userIdInicial) return _repositorio.obterPerfil();`
  3. Constrói o novo perfil a partir do `_repositorio.obterPerfil()` mais recente, impedindo que uma reconciliação lenta sobrescreva um **Sair**, **Cancelar exclusão** ou **Agendar exclusão** ocorrido durante a espera.

### 5. Agendamento, Falhas Parciais, Limpeza Desacoplada de Interações e Guarda em Carência
- **Injeção sem ciclo de dependências (correção do bloqueador #5):**
  - `ServicoAutenticacaoLocal` **não** importa `RepositorioInteracoesVia`. Recebe no construtor `Future<void> Function()? aoLimparInteracoesLocais` e expõe `void configurarLimpadorInteracoesLocais(Future<void> Function()? limpador)`.
  - Na raiz de composição — `setupAppServices` (`frontend/lib/services/inicializacao_app.dart`, chamado por `main.dart`) e `main_smoke_ci.dart` — a composição conecta explicitamente `ServicoAutenticacaoLocal.instancia.configurarLimpadorInteracoesLocais(() => RepositorioInteracoesViaMemoria.instancia.limparDadosContaLocal())`. Em testes unitários, o callback é injetado diretamente no construtor de `ServicoAutenticacaoLocal`.
- **`agendarExclusaoConta()` retornando `Future<DateTime>` (correção do bloqueador #6):**
  1. Valida `estaAutenticado`, `anonKey` e presença de `accessToken` ou `refreshToken` (mensagens localizadas via `t.perfil.*` / `t.auth.*`, eliminando strings PT hardcoded).
  2. Executa `POST $rotaAgendarExclusaoMinhaConta` (com 1 retentativa via `refresh_token` em `401`):
     - `404` + `codigoErroServidor == 'PT404'`: conta sem perfil em `public.perfis` — lança `ExcecaoAutenticacao` amigável (`ehErroUsuario: true`, sem limpar sessão).
     - Timeout / falha de transporte (`AppLogger.isFalhaConexaoOuTimeout`): realiza 1 consulta **somente leitura** (`_clienteSupabase.garantirLinhaPerfisSincronizada(..., exigirRespostaRemota: true)`, sem salvar no `_repositorio` nem ativar o portão antes da limpeza) para verificar se o servidor efetivou o agendamento. Se o servidor confirmou `exclusaoAgendadaEm != null`, segue diretamente para o Passo 3 usando essa data; senão relança erro offline mantendo o usuário na tela com banner inline.
     - Resposta `2xx` com JSON/timestamp malformado: registra `AppLogger.instance.logError` (Sentry) e realiza 1 consulta somente leitura (`consultarLinhaPerfis`, sem gravar no repositório); se o servidor confirmou `exclusaoAgendadaEm != null`, segue para o Passo 3; senão falha explicitamente (`ehErroUsuario: false`).
  3. **Revogação global bloqueante (`POST $rotaEncerrarSessaoAuth?scope=global`)**:
     - Executada e aguardada **antes** de limpar o estado local e fechar a tela (enquanto o indicador bloqueante permanece visível).
     - Como o banco já persistiu `exclusao_agendada_em`, falhas nesta etapa **não** revertem o agendamento nem prendem o usuário na tela:
       - `401`/`403` ou offline/timeout → `AppLogger.instance.logAviso(...)`;
       - `5xx` ou erro inesperado → `AppLogger.instance.logError(...)` (Sentry);
       - Em todos esses casos prossegue para o Passo 4.
  4. **Limpeza exclusiva de dados da conta local**:
     - Incrementa `_geracaoSessao`;
     - Chama `await _repositorio.limparDadosContaExcluida()`;
     - Chama `await _aoLimparInteracoesLocais?.call()` (que executa `ArmazenamentoFilaInteracoes.limparTodosDadosConta()` — inicializando `SharedPreferences` antes — zera `_filaPendente`/`_mutacoesPendentes` no `DespachanteFilaInteracoes` e zera os mapas em memória do `RepositorioInteracoesViaMemoria`, notificando `alteracoesListenable`);
     - **Jamais** toca em `<docs>/downloads/` nem `<docs>/dinamico/`.
  5. Retorna o `DateTime` UTC confirmado para que `HubPerfilCadernetaPage` / `PaginaExcluirConta` exiba confirmação com a data formatada **"a partir de <data>"**.
- **`cancelarExclusaoConta()`**:
  1. Valida `estaAutenticado` e `anonKey`; chama `POST $rotaCancelarExclusaoMinhaConta` (com 1 retentativa via `refresh_token` em `401`, tratando `sessaoRevogada`).
  2. Em sucesso (`204`/`2xx`): incrementa `_geracaoSessao`, limpa `contaJaExcluidaNoServidor`, salva perfil local com `limparExclusaoAgendadaEm: true`, dispara sincronização de `idioma_preferido` (melhor esforço não bloqueante) e dispara `_repositorio.sincronizarComNuvem()`.
  3. Classificação de erros:
     - `404` + `codigoErroServidor == 'PT404'`: marca `contaJaExcluidaNoServidor = true`, lança `ExcecaoAutenticacao(..., ehErroUsuario: true)` sem Sentry; UI desabilita o botão de cancelar deixando apenas **Sair da conta**.
     - `401` (sem refresh válido / revogada): `ehErroUsuario: true`, orienta sair da conta e entrar novamente.
     - Offline: `logAviso`, mensagem amigável exigindo internet mantendo portão bloqueante.
     - `404` com outro código (`PGRST202`) ou `5xx`: `AppLogger.instance.logError` (Sentry), exibe erro técnico amigável **sem jamais afirmar** que a conta foi excluída.
- **`encerrarSessao()`**:
  1. Captura `accessToken` atual e incrementa `_geracaoSessao`.
  2. Limpa `contaJaExcluidaNoServidor` e salva `atual.copyWith(limparUserId: true)`.
  3. Dispara `unawaited(_encerrarSessaoRemotaBestEffort(accessToken, escopo: 'local'))` sem bloquear saída offline (`401`/`403`/offline → `logAviso`; `5xx` → `logError` no Sentry).
- **Guarda de carência e `403` como sinal em `RepositorioCadernetaLocal` e `DespachanteFilaInteracoes`:**
  - `RepositorioCadernetaLocal` ignora chamadas de rede quando `perfil.estaEmCarenciaExclusao`. Ao receber `401` ou `403` em `sincronizarComNuvem`, reconcilia via `garantirSessaoEPerfilSincronizados(forcarRenovacaoToken: eh401)`; se após reconciliar `!perfil.estaAutenticado || perfil.estaEmCarenciaExclusao`, registra `logAviso` e encerra sem reenviar nem poluir Sentry.
  - `DespachanteFilaInteracoes.drenar` retorna imediatamente quando `perfilAtual.estaEmCarenciaExclusao`. Ao receber `401` ou `403`, reconcilia; se o perfil retornado estiver desautenticado ou em carência, registra `logAviso` (não `logError`) e interrompe o laço preservando a fila sem tentativas repetidas.

### 6. Sincronização de `idioma_preferido` sem Sobrescrita Remota (`SincronizadorIdiomaPerfil`)
- Novo serviço modular `frontend/lib/services/autenticacao/sincronizador_idioma_perfil.dart` (com teste 1:1 espelhado):
  - Ouve `ValueListenable<IdiomaApp>` fora de qualquer widget (instanciado em `inicializacao_app.dart` / `MyApp` em vez de dentro do portão), com **debounce de 300ms** (configurável em teste) e controle **"última escrita vence"** (`_geracaoIdioma`).
  - Sempre chama `ServicoAutenticacao.sincronizarIdiomaPreferido(codigoIdioma)`:
    1. Aborta imediatamente se `!estaAutenticado || estaEmCarenciaExclusao || !perfilRemotoConfirmado`.
    2. Normaliza via `normalizarIdiomaPreferido(codigoIdioma)` de `aresta_api`.
    3. Executa **leitura fresca** (`consultarLinhaPerfis(..., exigirRespostaRemota: true)`) antes de gravar:
       - Se o servidor devolve `exclusaoAgendadaEm != null` ou `!existeNoServidor`: atualiza estado local (acionando portão se em carência) e **aborta escrita**;
       - Se `linhaFresca.idiomaPreferido == codigoNormalizado`: nada a gravar (no-op);
       - Caso contrário, chama `upsertLinhaPerfis` passando **exatamente** `autorIdPublico`, `nomePublico`, `fotoUrl` e `clubeAssociacao` da **`linhaFresca` recém-lida do servidor** + `idiomaPreferido: codigoNormalizado` (garantindo que edições feitas no Fixalog, Editor ou outro aparelho jamais sejam apagadas!).
- **Demais gatilhos de `idioma_preferido`:**
  - No login e na reconciliação: aproveita a própria linha fresca já retornada pelo `GET /rest/v1/perfis` (quando `respondeuDoServidor && existeNoServidor && exclusaoAgendadaEm == null && linha.idiomaPreferido != codigoNormalizado`), sem consulta redundante e sem sobrescrever campos remotos.
  - Em `atualizarPerfilRemoto`: passa `idiomaPreferido: atual.perfilRemotoConfirmado ? null : codigoNormalizado` — ou seja, no onboarding inicial já grava o idioma ativo, e em edições posteriores do perfil **omite** `idioma_preferido` (`null`) preservando o valor do banco (coerente 100% com a spec!).

### 7. Portão Bloqueante na Rota Raiz `'/'` (`PortaoContaExclusaoAgendada`)
- Arquivos novos (seguindo a convenção do repositório):
  - ViewModel: `frontend/lib/view/view_models/conta_exclusao_agendada_view_model.dart`
  - Página (Dumb UI): `frontend/lib/pages/conta_exclusao_agendada.dart`
  - Wrapper raiz: `frontend/lib/widgets/portao_conta_exclusao_agendada.dart` (na raiz de `lib/widgets/`, junto a `verificador_versao_app.dart` e `banner_modo_experimental.dart`, respeitando o isolamento Dumb UI de `lib/widgets/autenticacao/` validado em `isolamento_mvvm_modulos_test.dart`).
- **Montagem na rota raiz `'/'` dentro do `Navigator` (correção do bloqueador #1 da rodada 2):**
  - Montado envolvendo `TreeNavigationWrapper` na rota raiz `'/'`: em `_construirTelaRaiz` de **`lib/main.dart`** (dentro de `Navigator`, dispondo de `ModalRoute` e `Overlay` para `PopScope`, diálogos, tooltips e seleção de texto, enquanto `AppVersionChecker` em `MaterialApp.builder` continua podendo exibir o diálogo de atualização obrigatória acima do portão) e em `home` de **`lib/main_smoke_ci.dart`**.
  - Expõe um `InheritedWidget` interno (`PortaoContaExclusaoAgendada.estaBloqueado(context)`) consultado no início de `TreeNavigationWrapperState` (`PopScope.onPopInvokedWithResult`: `if (didPop || PortaoContaExclusaoAgendada.estaBloqueado(context)) return;`).
  - Quando `perfil.estaEmCarenciaExclusao` é `true`:
    1. Mantém `TreeNavigationWrapper` (e `_resultadoColdStart.treeController`) montado em um `Stack` sob `Offstage(offstage: true)` + `TickerMode(enabled: false)` + `ExcludeFocus(excluding: true)` + `ExcludeSemantics(excluding: true)` + `AbsorbPointer(absorbing: true)` — **jamais** chama `TreeNavigationWrapper.dispose()`, evitando crash de `TreeNavigationController` descartado e evitando reprocessamento de `linkInicialProcessado`.
    2. Ao transicionar de ativo para carência (`!estavaEmCarencia && estaEmCarencia`), agenda `addPostFrameCallback` chamando `navigatorKey?.currentState?.popUntil((route) => route.isFirst)` para descartar qualquer modal/bottom sheet aberto em `appNavigatorKey` (`useRootNavigator: true`).
    3. Renderiza `Positioned.fill(child: PopScope(canPop: false, child: PaginaContaExclusaoAgendada(...)))` cobrindo 100% da viewport. Como o `PopScope` está registrado na `ModalRoute` da rota `'/'` e `TreeNavigationWrapper` ignora `onPopInvokedWithResult` enquanto `estaBloqueado(context) == true`, pressionar o botão Voltar do sistema (`handlePopRoute()`) não fecha o app, não remove o portão e não altera o nó atual da árvore oculta.
  - **Reconciliação de ciclo de vida com rate-limit (recomendação #6):**
    - Em `initState` e em `didChangeAppLifecycleState(AppLifecycleState.resumed)` (com intervalo mínimo de 15s entre reconciliações automáticas de `resumed`, configurável via `Duration` / relógio injetável), dispara reconciliação não-bloqueante se `estaAutenticado`, permitindo detectar agendamento feito em outro dispositivo sem sobrecarregar a rede.
  - **Cobertura em `test/main_test.dart`:** testes de widget reais com `MyApp(resolucaoInicialColdStart: ...)` cobrindo: (a) entrada em carência e cancelamento sem crash de `TreeNavigationController` descartado; (b) fechamento de modal raiz aberto em `appNavigatorKey`; (c) `await tester.binding.handlePopRoute()` com o portão ativo confirmando que o portão permanece, o nó da árvore oculta não muda e o app não fecha; e (d) exibição do diálogo de atualização obrigatória do `AppVersionChecker` acima do portão.

### 8. Smoke CI Camada 3 com Prova Real Offline em Disco
- `ServidorSmokeCi` estendido com:
  - `POST /rest/v1/rpc/agendar_exclusao_minha_conta` → `200 {"exclusao_agendada_em": "<now+7d>"}`
  - `POST /rest/v1/rpc/cancelar_exclusao_minha_conta` → `204`
  - `POST /auth/v1/logout` → `204` registrando `scope` (`global` / `local`)
  - `GET /rest/v1/perfis` retornando `exclusao_agendada_em` e `idioma_preferido`; `POST /rest/v1/perfis` atualizando `idioma_preferido` e rejeitando `403` + contabilizando tentativas em carência
  - `POST/PATCH/DELETE /rest/v1/cadenas` e `/rest/v1/fila_interacoes` rejeitando `403` + contabilizando tentativas em carência; `GET /rest/v1/fila_interacoes` ocultando linhas do autor enquanto `_exclusaoAgendadaEm != null`
  - `POST /__smoke__/configurar-offline` (`{"offline": bool}`) para simular ausência real de conectividade **exclusivamente** via falha de socket (`request.response.detachSocket().then((s) => s.destroy())` para rotas não-`/__smoke__/*`, gerando `SocketException` / `ClientException` real — jamais retornando HTTP `503` que seria classificado como `5xx` no Sentry)
  - `GET /__smoke__/estado-exclusao` expondo: `em_carencia`, `exclusao_agendada_em`, `idioma_preferido`, `scopes_logout`, `escritas_bloqueadas_carencia` (`perfis`, `cadenas`, `fila_interacoes`) e `requisicoes_bloqueadas_offline`.
- `ExecutorJornadaSmoke` prova ponta a ponta:
  1. Agendamento via `PaginaExcluirConta` + verificação de `scope=global` recebido, preservação do croqui offline e ocultação das interações do autor em `GET /rest/v1/fila_interacoes`;
  2. Re-login exibindo imediatamente `PaginaContaExclusaoAgendada` com a data local;
  3. **Prova real de persistência offline em disco**: aciona modo offline simulado no servidor, executa `RepositorioCadernetaLocal.inicializar()` relendo do `SharedPreferences` em disco, remonta a árvore raiz (`aoRemontarArvoreRaiz`) e valida que o portão bloqueante continua montado **sem** conseguir consultar o servidor;
  4. Reativa o servidor, valida via `/__smoke__/estado-exclusao` zero escritas em `cadenas`/`perfis`/`fila_interacoes` durante a carência;
  5. Toca em **Cancelar exclusão**, valida `cancelar_exclusao_minha_conta`, fechamento do portão, restauração do app normal e da caderneta.

```mermaid
flowchart TD
    RotaRaiz["Rota '/' (_construirTelaRaiz / main_smoke_ci home)"] --> Gate["PortaoContaExclusaoAgendada (ModalRoute + Overlay)"]
    Gate -->|"Stack camada base (sempre viva)"| Offstage["Offstage + TickerMode(false) + InheritedWidget bloqueado -> TreeNavigationWrapper"]
    Gate -->|"estaEmCarenciaExclusao == true"| Bloqueio["Positioned.fill -> PopScope(canPop=false) -> PaginaContaExclusaoAgendada"]
    Gate -->|"transição -> carência"| PopModals["appNavigatorKey.popUntil(isFirst)"]

    Bloqueio -->|"Cancelar exclusão"| RPC_Cancel["POST /rest/v1/rpc/cancelar_exclusao_minha_conta"]
    RPC_Cancel -->|"204"| Ativo["Libera TreeNavigationWrapper + sync caderneta/idioma"]
    RPC_Cancel -->|"404 PT404 ou GET []"| Purgada["Estado conta purgada (apenas Sair)"]
    RPC_Cancel -->|"401 revogada"| SessaoExp["Limpa sessão local (logAviso) + mensagem"]
    RPC_Cancel -->|"offline / PGRST202 / 5xx"| ErroInline["Banner inline (+ Sentry se técnico)"]

    Bloqueio -->|"Sair da conta"| LogoutLocal["Limpa credenciais + unawaited logout?scope=local"]
    LogoutLocal --> Ativo

    Ativo -->|"PaginaExcluirConta"| RPC_Agendar["POST /rest/v1/rpc/agendar_exclusao_minha_conta"]
    RPC_Agendar -->|"200 + data UTC"| LogoutGlobal["Aguarda POST /auth/v1/logout?scope=global"]
    LogoutGlobal --> Limpeza["Limpa conta/caderneta/interações (preserva downloads/ e dinamico/)"]
    Limpeza --> Feedback["Confirmação com data 'a partir de' + modo desautenticado"]
```

## Risks / Trade-offs

- **Risco:** manter `TreeNavigationWrapper` montado sob `Offstage` durante a carência poderia manter timers/animações ativos ou permitir foco por teclado/leitor de tela.
  - **Mitigação:** envolver a camada base em `Offstage(offstage: bloqueado)` + `TickerMode(enabled: !bloqueado)` + `ExcludeFocus(excluding: bloqueado)` + `ExcludeSemantics(excluding: bloqueado)` + `AbsorbPointer(absorbing: bloqueado)` e limpar modais raiz com `popUntil((r) => r.isFirst)`.
- **Risco:** corrida entre troca rápida de idioma e edição de perfil em outro app.
  - **Mitigação:** `SincronizadorIdiomaPerfil` com debounce de 300ms, contador *last-write-wins* e leitura fresca prévia do servidor antes do upsert, preservando nome, avatar e clube remotos.
- **Risco:** quebra de traduções ou overflows em RTL (`ar`) / textos longos (`de`, `fr`, `ja`) nos 9 idiomas.
  - **Mitigação:** atualizar os 9 `perfil.i18n.yaml`, regenerar com `dart run slang` e rodar `test/widgets/i18n_layout_overflow_smoke_test.dart` cobrindo todos os 9 idiomas.
