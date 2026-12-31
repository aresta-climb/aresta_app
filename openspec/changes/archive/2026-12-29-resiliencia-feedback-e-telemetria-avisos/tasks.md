# Tasks

## 1. Padronização estruturada de `logAviso`, higienização e pipeline GA4

- [x] 1.1 Criar `frontend/lib/services/firebase/formatador_aviso_telemetria.dart` com higienização PII via `RedatorEventosSentry.redigirTexto`, truncamento em ≤100 caracteres e `ControladorThrottleAvisos` com relógio injetável; validar via TDD em `frontend/test/services/firebase/formatador_aviso_telemetria_test.dart`
- [x] 1.2 Evoluir `AppLogger.logAviso` (`frontend/lib/services/firebase/app_logger.dart`) para exigir `origem` e `acao` obrigatórios em `snake_case`, adicionar gancho `aoRegistrarAviso` com proteção anti-reentrância e repassar `origem`/`acao` em `logFalhaSyncOuDownload`; validar com `flutter test test/services/firebase/app_logger_test.dart`
- [x] 1.3 Conectar `AppLogger.instance.aoRegistrarAviso` no `TelemetryService.initialize()` (`telemetria.dart`) emitindo evento `aviso_operacional` (`origem`, `acao`, `detalhe` ≤100 chars) com *throttle*, atualizar `ConstrutorParametrosTelemetria` trocando `'erro'` por `'motivo_erro'` higienizado e adicionando `detalhe`/`qtd_pendentes` para `acao_feedback`; validar em `test/services/firebase/telemetria_test.dart` e `test/services/firebase/construtor_parametros_telemetria_test.dart`
- [x] 1.4 Migrar todas as chamadas `logAviso(...)` em `frontend/lib/` e `frontend/test/` para o novo contrato estruturado (`origem`, `acao`, sem `$stackTrace` na mensagem), criar o teste arquitetural `frontend/test/architecture/padrao_log_aviso_arquitetura_test.dart` e atualizar o Princípio VIII do `AGENTS.md`; validar com `flutter test test/architecture/padrao_log_aviso_arquitetura_test.dart`

## 2. Allowlist estrita no `AppCheckService`

- [x] 2.1 Introduzir `StatusTokenAppCheck.erroInesperado` e allowlists estritas de `falhaRede` (incluindo `too many attempts`) e `naoAtestado` (sem `403` genérico) em `frontend/lib/services/firebase/validador_app.dart`, enviando token vazio e qualquer erro fora da allowlist para `AppLogger.instance.logError` no Sentry/Crashlytics; validar em `frontend/test/services/firebase/validador_app_test.dart`

## 3. Fila persistente (90 dias), envio imediato, zero perda silenciosa e retomada de ciclo de vida

- [x] 3.1 Atualizar `FeedbackLocalRepository` (`feedback_local_repository.dart`) com `diasRetencaoMaxima = 90`, emissão de `logAviso` estruturado ao expirar arquivo no GC e método `contarPendentes()`, e atualizar `FeedbackQueueService` (`feedback_queue_service.dart`) para usar tarefa única canônica (`uniqueTaskName`) com `ExistingWorkPolicy.replace` e `cancelarAgendamento()`; validar em `test/services/feedback/feedback_local_repository_test.dart` e `test/services/feedback/feedback_queue_service_test.dart`
- [x] 3.2 Atualizar `FeedbackOrchestrator` (`orquestrador_feedback.dart`) para política de zero perda silenciosa (sem `completeTask` em `naoAtestado`, `erroInesperado`, `401`/`403` e `400`/`422`), 1 tentativa de renovação forçada em `401`/`403`, cancelamento do `WorkManager` ao esvaziar a fila fora de `work_manager`, uso de `motivo_erro` e emissão de `acao_feedback` (`acao: 'fila_pendente_retida'`) somente quando `qtdPendentes >= 1`; validar em `test/application_managers/feedback/orquestrador_feedback_test.dart`
- [x] 3.3 Atualizar `SubmitFeedbackUseCase` (`caso_uso_enviar_feedback.dart`) para bloquear com barra vermelha somente em `naoAtestado`, enfileirar normalmente em `erroInesperado` e disparar envio imediato em foreground (`foreground_imediato`) sem bloquear a UI; validar em `test/application_managers/feedback/caso_uso_enviar_feedback_test.dart`
- [x] 3.4 Corrigir `BackgroundDispatcher.executarTarefa` (`despachante_segundo_plano.dart`) para retornar `false` (acionando `Result.retry()` no `WorkManager`) em falhas transitórias e `true` em falhas não-transitórias reportadas ao Sentry, e adicionar drenagem `app_resumed` em `_MyAppState.didChangeAppLifecycleState` (`main.dart`); validar em `test/application_managers/segundo_plano/despachante_segundo_plano_test.dart` e `test/main_test.dart`

## 4. Verificação integral de CI local

- [x] 4.1 Executar `flutter analyze --fatal-infos --fatal-warnings`, `flutter test --coverage` e `dart run tool/coverage_report.dart --minimo=100` garantindo zero avisos, 100% dos testes passando e 100% de cobertura comportamental

## Workflow follow-up

- Sincronizar delta specs e arquivar a mudança OpenSpec (`openspec-archive-change`).
- Commitar com assinatura DCO (`git commit -s`), abrir Pull Request, comentar `/aprovar` e aguardar merge na `main`.
- Disparar workflow `release_new_app_version.yml` para teste interno apenas (Android e iOS, `enviar_para_producao: false`, `publicar_nas_lojas: true`) e monitorar até publicação concluída em ambas as plataformas.
