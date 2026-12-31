# Design

## Context

Veja `proposal.md` (*Why*) para o diagnóstico completo do incidente na `v0.7.5+118`. O aplicativo já possui fila persistente em disco (`FeedbackQueueService` / `FeedbackLocalRepository`), orquestrador (`FeedbackOrchestrator`), despachante em segundo plano (`BackgroundDispatcher`), `AppCheckService`, `AppLogger`, `RedatorEventosSentry` e `TelemetryService`. No GA4 (`properties/540204745`), as dimensões personalizadas de evento `origem`, `acao`, `detalhe`, `status`, `dispatcher`, `tipo_feedback` e `motivo_erro` já estão cadastradas e ativas.

## Goals / Non-Goals

**Goals:**
- Garantir entrega imediata de feedbacks em primeiro plano com contingência resiliente em segundo plano (`WorkManager` + `app_startup` + `app_resumed` + `connectivity_plus`).
- Eliminar completamente o descarte silencioso de feedbacks já aceitos pelo aplicativo (retenção até `HTTP 2xx` confirmado ou GC de 90 dias com aviso).
- Inverter a classificação do `AppCheckService` para uma allowlist estrita de `logAviso`, enviando qualquer falha inesperada ao Sentry/Crashlytics.
- Tornar todos os `logAviso` visíveis estatisticamente no GA4 via `aviso_operacional` com baixa cardinalidade garantida em CI (teste arquitetural + regra no `AGENTS.md`).
- Monitorar retenção de feedbacks pendentes no GA4 sem gerar eventos vazios quando a fila está limpa.

**Non-Goals:**
- Alterar a Edge Function `app-feedback` no repositório `aresta_backend` ou contratos do submódulo `aresta_api`.
- Introduzir armazenamento persistente adicional (ex.: SQLite) para a fila de feedback — a fila baseada em arquivos em `getApplicationSupportDirectory()/feedback_queue` permanece canônica.
- Enviar `logInfo` para o GA4 (apenas `logAviso` entra no fluxo `aviso_operacional`).

## Decisions

### 1. Allowlist estrita no `AppCheckService` (`validador_app.dart`)
- **Decisão:** Adicionar o valor `erroInesperado` ao enum `StatusTokenAppCheck` e campo opcional `motivo` em `ResultadoTokenAppCheck`.
  - Allowlist `falhaRede`: `AppLogger.isFalhaConexaoOuTimeout(e)` ou substrings explícitas de indisponibilidade transitória (`network_error`, `google_server_unavailable`, `cannot_bind_to_service`, `too_many_requests`, `too many attempts`, `play_services_updating`).
  - Allowlist `naoAtestado`: exclusivamente assinaturas de ausência/desatualização de GMS/Play Store, plataforma sem App Attest ou recusa explícita de integridade (`play_services_not_found`, `play_store_not_found`, `play_services_version_outdated`, `play_store_version_outdated`, `play_store_account_not_found`, `app_not_installed`, `app attestation failed`, `attestation_failed`, `app_attest_not_supported`, `device_not_supported`). Não inclui `'403'` genérico (um `403` de configuração SHA-256/API no GCP deve ir ao Sentry!).
  - Qualquer outro erro (incluindo token `null`/vazio) retorna `erroInesperado` e chama `AppLogger.instance.logError(..., stackTrace: st)`.
- **Alternativa considerada:** Tratar todos os erros do App Check como `logError`. Rejeitada porque aparelhos offline na montanha e ROMs customizadas sem GMS gerariam ruído constante no Sentry.

### 2. Envio imediato + tarefa única do `WorkManager` + cancelamento + retomada em `resumed`
- **Decisão:**
  - Em `FeedbackQueueService`, substituir a chave por UUID (`'feedback_$uuid'`) pela constante canônica `uniqueTaskName = 'send_feedback_queue_task'` com `existingWorkPolicy: ExistingWorkPolicy.replace`. Como o orquestrador sempre drena toda a pasta `feedback_queue/`, uma tarefa única elimina corridas entre múltiplas `FlutterEngine`s e permite cancelamento exato via `cancelByUniqueName(uniqueTaskName)`.
  - Em `SubmitFeedbackUseCase.execute`, após `enqueueFeedback` e exibição do `SnackBar` de confirmação, disparar sem bloquear a UI o callback de processamento imediato (`FeedbackOrchestrator.processarFilaSemPropagarErro(dispatcher: 'foreground_imediato')`).
  - No `FeedbackOrchestrator.processFeedbackQueue`, ao concluir o processamento fora do `work_manager` e confirmar `await localRepository.contarPendentes() == 0`, cancelar o agendamento pendente via `Workmanager().cancelByUniqueName(FeedbackQueueService.uniqueTaskName)` (com override injetável para testes determinísticos).
  - Em `BackgroundDispatcher.executarTarefa`, substituir `throw Exception(...)` por `return false` em falhas transitórias (e quando `migracaoRunner` retorna `false`), acionando o `Result.retry()` real do `workmanager_android 0.10.x`. Para falhas não-transitórias já reportadas ao Sentry, retornar `true` para evitar loop infinito de bateria enquanto o arquivo permanece salvo no disco.
  - Em `_MyAppState.didChangeAppLifecycleState` (`main.dart`), disparar `FeedbackOrchestrator.processarFilaSemPropagarErro(dispatcher: 'app_resumed')` no `AppLifecycleState.resumed` **antes** do retorno antecipado `if (dinamico == null) return;`.
- **Alternativa considerada:** Aguardar o envio HTTP antes de fechar a UI / mostrar o `SnackBar`. Rejeitada porque em conexão lenta na montanha travaria o fluxo do usuário por até 120s.

### 3. Zero perda silenciosa + force-refresh em 401/403 + GC 90 dias + métrica de retenção
- **Decisão:**
  - Remover `localRepository.completeTask(task)` de todos os caminhos de erro (`naoAtestado`, `401`/`403`, `400`/`422`). O descarte só ocorre em `HTTP 2xx` (ou debug mock) e no GC de **90 dias** (`FeedbackLocalRepository.diasRetencaoMaxima = 90`, emitindo `logAviso(origem: 'feedback', acao: 'feedback_expirado_gc')` para arquivos `.json`/`.processing` expirados).
  - Em `HTTP 401`/`403`: tentar **1** renovação forçada (`obterResultadoToken(true)`) e reenviar a tarefa na mesma execução. Se persistir `401`/`403` (ou token continuar indisponível fora de `falhaRede`), destravar a tarefa, reportar `logError` ao Sentry e seguir sem retry frenético do `WorkManager`.
  - Em `HTTP 400`/`422`: destravar a tarefa, reportar `logError` ao Sentry e seguir sem retry frenético (permitindo resgate por hotfix de backend ou atualização do app).
  - Ao término de `processFeedbackQueue` (incluindo saídas antecipadas por erro de atestação ou exceção), verificar `contarPendentes()`. **Somente se `qtdPendentes >= 1`**, emitir `telemetria.logAcaoFeedback('fila_pendente_retida', dispatcher: dispatcher, status: statusRetencao, detalhe: '$qtdPendentes', qtdPendentes: qtdPendentes)`. Quando `qtdPendentes == 0`, não emite nenhum evento.
- **Alternativa considerada:** Emitir `qtd_pendentes: 0` em toda abertura do app. Rejeitada para evitar volume e tráfego desnecessários no GA4.

### 4. `logAviso` estruturado + pipeline GA4 (`aviso_operacional`) + `motivo_erro` + Teste Arquitetural
- **Decisão:**
  - Criar biblioteca modular pura `frontend/lib/services/firebase/formatador_aviso_telemetria.dart` (com teste 1:1 espelhado) contendo:
    - `higienizarDetalhe(String texto, {int limite = 100})`: aplica `RedatorEventosSentry.redigirTexto`, normaliza espaços/quebras de linha e trunca em ≤100 caracteres (usado tanto para `detalhe` de `aviso_operacional` quanto para `motivo_erro` de `acao_feedback`).
    - `ControladorThrottleAvisos`: janela configurável (padrão 60s) com relógio injetável (`DateTime Function()`) por chave `'$origem|$acao'`.
  - Evoluir `AppLogger.logAviso(String mensagem, {required String origem, required String acao})` com callback opcional `aoRegistrarAviso` e flag `_notificandoAviso` anti-reentrância. `logFalhaSyncOuDownload` recebe `String origem = 'sync'` e `String acao = 'falha_conexao_ou_timeout'` com defaults válidos em `snake_case`.
  - Conectar `AppLogger.instance.aoRegistrarAviso` dentro de `TelemetryService.initialize()` somente quando `!isDebug` e `analytics != null`. O envio chama `analytics.logEvent(name: 'aviso_operacional', parameters: ...)` diretamente (sem chamar `_logEvent`) para evitar duplicidade de `logInfo`/`GravadorBreadcrumbs` e qualquer risco de ciclo.
  - Substituir `'erro'` por `'motivo_erro'` (passando por `FormatadorAvisoTelemetria.higienizarDetalhe`) em `ConstrutorParametrosTelemetria.construirAcaoFeedback`.
  - Migrar todas as chamadas `logAviso(...)` existentes em `frontend/lib/` e `frontend/test/` (incluindo remover `\n$stackTrace` da chamada em `feedback_metadata_collector.dart:317`, onde falha de integridade criptográfica deve registrar mensagem limpa ou `logError` se inesperado).
  - Criar `frontend/test/architecture/padrao_log_aviso_arquitetura_test.dart` garantindo estaticamente `origem` e `acao` literais em `snake_case` (`^[a-z][a-z0-9_]{1,39}$`), ausência de interpolação `$` nesses campos e ausência de `$stackTrace` em `logAviso`, e atualizar o Princípio VIII do `AGENTS.md`.
- **Alternativa considerada:** Manter `logAviso(String mensagem)` livre e inferir `origem`/`acao` por regex. Rejeitada porque não previne regressões de alta cardinalidade em chamadas futuras nem permite validação estática forte em CI.

## Risks / Trade-offs

- **Risco:** Mudança de assinatura de `logAviso` toca ~25 arquivos em `frontend/lib/` e testes correspondentes → **Mitigação:** Migração mecânica e verificada por `flutter analyze --fatal-infos --fatal-warnings`, suíte completa de testes e gate de cobertura 100% (`coverage_report.dart --minimo=100`).
- **Risco:** Feedback preso por erro `400`/`422` ou `401`/`403` em dispositivo problemático disparar `logError` a cada abertura do app → **Mitigação:** Como o `AppLogger` já registra breadcrumbs e o Sentry agrupa por stack/fingerprint (e o usuário só verá o app tentar na abertura/resume, não em loop de background), o alerta no Sentry servirá exatamente para diagnosticarmos e corrigirmos a causa raiz rapidamente; além disso, o teto de 90 dias no GC impede acúmulo infinito.
- **Risco:** `Workmanager().cancelByUniqueName` falhar em ambientes sem plugin nativo (testes ou desktop) → **Mitigação:** Injeção de dependência `cancelarAgendamentoOverride` / encapsulamento com `try/catch` em `FeedbackQueueService.cancelarAgendamento()`.
