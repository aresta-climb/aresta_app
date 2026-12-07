# Proposal

## Why

Ao liberarmos a instalação do Aresta Climb na Google Play Store para dispositivos com ROMs customizadas (como LineageOS) e aceitarmos `MEETS_BASIC_INTEGRITY` no Firebase App Check, aparelhos sem Google Play Services (de-Googled / microG incompleto) ou com modificações de sistema continuarão legitimamente sem conseguir emitir o token JWT do Play Integrity. No código atual, essa recusa esperada de atestação do dispositivo gera falsos positivos de erro (`logError`) no Sentry/Crashlytics, dispara uploads multipart pesados sem o cabeçalho `X-Firebase-AppCheck` (rejeitados com `HTTP 403`), prende a tarefa em retentativa infinita no `Workmanager` e exibe uma confirmação enganosa de envio na interface.

## What Changes

- Substituir a obtenção simples de string nula no `AppCheckService` (`frontend/lib/services/firebase/validador_app.dart`) por um contrato tipado `obterResultadoToken` (`ResultadoTokenAppCheck` com estados `obtido`, `falhaRede` e `naoAtestado`), rebaixando recusas de integridade/ausência de Play Services de `logError` para `logAviso` e reconhecendo códigos transitórios nativos do Play Integrity (`NETWORK_ERROR`, `GOOGLE_SERVER_UNAVAILABLE`, `TOO_MANY_REQUESTS`) como `falhaRede`.
- Tipar falhas HTTP em `FeedbackNetworkService` (`frontend/lib/services/feedback/feedback_network_service.dart`) implementando `ExcecaoComStatusHttp` (`ExcecaoHttpFeedback`) para permitir inspeção exata do código de status HTTP pelo orquestrador e pelo `AppLogger.isFalhaConexaoOuTimeout`.
- Atualizar `FeedbackOrchestrator` (`frontend/lib/application_managers/feedback/orquestrador_feedback.dart`) e `BackgroundDispatcher` (`frontend/lib/application_managers/segundo_plano/despachante_segundo_plano.dart`) para:
  - Abortar o upload multipart e encerrar a tarefa local (`completeTask`) sem erro no Sentry quando `obterResultadoToken` retornar `naoAtestado` em modo de release oficial (registrando telemetria `bloqueado_atestacao`) ou quando a Edge Function responder com rejeição permanente de autorização (`HTTP 401`/`403`).
  - Tratar `HTTP 400`/`422` como falha terminal de contrato (`completeTask` + `logError`), evitando loop infinito no `Workmanager` sem ocultar quebras reais de payload.
  - Preservar a fila local (`unlockTask`) e o backoff exponencial do `Workmanager` exclusivamente para indisponibilidades transitórias (`falhaRede`, timeouts, `HTTP 408`/`429`/`5xx`), registrando apenas `logAviso` em falhas transitórias de conectividade/gateway.
- Atualizar `SubmitFeedbackUseCase` (`frontend/lib/application_managers/feedback/caso_uso_enviar_feedback.dart`) e os dicionários de tradução (`pt`, `en`, `es`, `de`, `nl`) para verificar a atestação em modo de release oficial antes de enfileirar: caso o aparelho retorne `naoAtestado` (estando online sem suporte a Play Integrity), não enfileirar a tarefa e exibir um `SnackBar` transparente orientando o usuário a enviar o relato pelos canais da comunidade; caso retorne `obtido` ou `falhaRede` (escalador offline na rocha), manter o enfileiramento offline-first normal.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capability necessária -->

### Modified Capabilities
- `discord-feedback-security`: Especifica a classificação tripartida da atestação do App Check (`obtido`, `falhaRede`, `naoAtestado`), o curtocircuito e descarte limpo sem retentativas infinitas para aparelhos não atestados ou respostas `HTTP 401`/`403`, e o aviso transparente na interface para sistemas modificados sem suporte à verificação de integridade.
- `padronizacao-logging-applogger`: Atualiza o cenário de obtenção de token no `AppCheckService` para refletir o contrato `obterResultadoToken` e o registro via `logAviso` tanto em falhas transitórias de rede quanto em recusas de atestação de integridade do dispositivo.

## Impact

- **Código Frontend Afetado**:
  - `frontend/lib/services/firebase/validador_app.dart` e `frontend/lib/services/firebase/README.md`
  - `frontend/lib/services/feedback/feedback_network_service.dart`
  - `frontend/lib/application_managers/feedback/orquestrador_feedback.dart`
  - `frontend/lib/application_managers/segundo_plano/despachante_segundo_plano.dart`
  - `frontend/lib/application_managers/feedback/caso_uso_enviar_feedback.dart`
  - `frontend/lib/idioma/modelo_idioma_app.dart` e dicionários (`dicionario_pt.dart`, `dicionario_en.dart`, `dicionario_es.dart`, `dicionario_de.dart`, `dicionario_nl.dart`)
  - `frontend/lib/widgets/feedback/README.md`
- **Suíte de Testes (`frontend/test/`)**: Atualização 1:1 via TDD com 100% de cobertura comportamental e Fakes determinísticos nos testes espelhados.
- **Backend / Infraestrutura**: Nenhuma alteração necessária na Edge Function `app-feedback` do Supabase; a aceitação de `MEETS_BASIC_INTEGRITY` e a liberação da vitrine para dispositivos não certificados já foram aplicadas no Google Play Console e no Firebase Console.
