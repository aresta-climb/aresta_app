# Design

## Context

Veja `proposal.md` para a motivação completa. Atualmente, `AppCheckService` retorna apenas `String?`, misturando duas condições operacionalmente opostas em `null`: (a) o escalador está sem sinal de internet na montanha e o feedback deve aguardar na fila persistente; e (b) o dispositivo roda uma ROM customizada sem Google Play Services ou com modificações que reprovam permanentemente na atestação do Play Integrity. Adicionalmente, `FeedbackNetworkService` lança `Exception` textual genérica, impedindo `FeedbackOrchestrator` e `AppLogger.isFalhaConexaoOuTimeout` de inspecionar o código HTTP de forma determinística via `ExcecaoComStatusHttp`.

## Goals / Non-Goals

**Goals:**
- Modelar explicitamente o resultado de atestação do `AppCheckService` (`obtido`, `falhaRede`, `naoAtestado`) com corte limpo do método legado `getToken`.
- Impedir que aparelhos não certificados gerem falsos alertas de erro no Sentry/Crashlytics, uploads multipart desperdiçados ou loops infinitos de backoff no `Workmanager`.
- Garantir transparência ao usuário na submissão online em aparelhos não suportados pelo Play Integrity sem prejudicar o enfileiramento offline em áreas remotas.
- Refatorar os testes tocados (incluindo `orquestrador_feedback_test.dart`, que ainda usava `mocktail`) para bibliotecas `test-only` de Fakes determinísticos com testes próprios (`*_fake_test.dart`), cumprindo os Princípios III, IV, V e VII do `AGENTS.md`.

**Non-Goals:**
- Alterar a Edge Function `app-feedback` no Supabase ou enfraquecer a exigência de JWT válido do App Check no backend.
- Distribuir APKs fora da Google Play Store.

## Decisions

### 1. Resultado Tipado `ResultadoTokenAppCheck` em vez de `String?`
- **Decisão**: Substituir `getToken` por `obterResultadoToken([bool forcarAtualizacao = false])` retornando `ResultadoTokenAppCheck` imutável com `StatusTokenAppCheck` (`obtido`, `falhaRede`, `naoAtestado`) e `String? token`.
- **Racional**: Elimina ambiguidade semântica sem depender de parsing de strings nos chamadores. Códigos de indisponibilidade de transporte (`AppLogger.isFalhaConexaoOuTimeout` + códigos transitórios da Play Integrity API como `network_error`, `google_server_unavailable`, `too_many_requests`, `cannot_bind_to_service`) mapeiam para `falhaRede`, enquanto recusas de integridade (`app attestation failed`, `permission_denied`, ausência de Play Store/Play Services ou token vazio) mapeiam para `naoAtestado`. Ambos registram `logAviso` (breadcrumb) em vez de `logError`, pois o ambiente do aparelho do usuário não constitui defeito do código-fonte do Aresta.
- **Alternativas descartadas**: Manter `getToken()` retornando `String?` e lançar exceções para o chamador — descartado porque forçaria duplicação da lógica de classificação entre `SubmitFeedbackUseCase` e `FeedbackOrchestrator`.

### 2. `ExcecaoHttpFeedback implements ExcecaoComStatusHttp`
- **Decisão**: Criar `ExcecaoHttpFeedback` em `feedback_network_service.dart` implementando `ExcecaoComStatusHttp` (já existente em `app_logger.dart`).
- **Racional**: Integra nativamente o serviço de feedback com `AppLogger.isFalhaConexaoOuTimeout` (`408`, `429`, `502`, `503`, `504` reconhecidos automaticamente como transitórios em `processarFilaSemPropagarErro` e `BackgroundDispatcher.executarTarefa`) e permite ao `FeedbackOrchestrator` aplicar matriz exata de decisão sobre o arquivo da fila:

| Situação no `FeedbackOrchestrator` (Release) | Ação na Fila Local | Nível no `AppLogger` | Retentativa no `Workmanager`? |
| :--- | :--- | :--- | :--- |
| `StatusTokenAppCheck.obtido` + `HTTP 2xx` | `completeTask` (remove) | `logInfo` / telemetria `sucesso` | Não |
| `StatusTokenAppCheck.naoAtestado` | `completeTask` (remove sem upload) | `logAviso` + telemetria `bloqueado_atestacao` | Não |
| `ExcecaoHttpFeedback` `401` ou `403` | `completeTask` (remove) | `logAviso` + telemetria `rejeitado_atestacao` | Não |
| `ExcecaoHttpFeedback` `400` ou `422` | `completeTask` (remove) | `logError` (quebra real de contrato) | Não |
| `StatusTokenAppCheck.falhaRede` ou `408`/`429`/`502`/`503`/`504`/rede | `unlockTask` (preserva) | `logAviso` | Sim (backoff exponencial) |
| `ExcecaoHttpFeedback` `500` | `unlockTask` (preserva) | `logError` (erro interno real na Edge Function) | Sim (backoff exponencial) |

### 3. Pré-verificação Não Bloqueante Offline no `SubmitFeedbackUseCase`
- **Decisão**: Em `SubmitFeedbackUseCase.execute`, quando em modo de release oficial (`kModoReleaseOficial`, ou override injetável em testes), consultar `obterResultadoToken()` antes de persistir na fila:
  ```mermaid
  flowchart TD
      A["SubmitFeedbackUseCase.execute"] --> B{"Modo release oficial?"}
      B -->|"Não (dev/debug)"| E["Persiste na fila + SnackBar padrão"]
      B -->|"Sim"| C["obterResultadoToken()"]
      C -->|"obtido ou falhaRede (offline)"| E
      C -->|"naoAtestado"| D["Não persiste + telemetria 'bloqueado_atestacao' + SnackBar orientativo"]
  ```
- **Racional**: Se o escalador está sem sinal na rocha, `obterResultadoToken()` retorna `falhaRede` rapidamente e o relato é salvo no disco como hoje. Se está online num aparelho sem suporte ao Play Integrity, recebe orientação imediata e honesta sem falsas promessas nem lixo acumulado no disco.

### 4. Bibliotecas de Fakes Determinísticos Testadas (`test/fakes/`)
- **Decisão**: Extrair `ClienteHttpFeedbackFake` (`test/fakes/cliente_http_feedback_fake.dart`) e `FirebaseAppCheckFake` (`test/fakes/firebase_app_check_fake.dart`), cada um com seu respectivo `_fake_test.dart`, removendo completamente o `mocktail` de `orquestrador_feedback_test.dart` e `feedback_network_service_test.dart`.
- **Racional**: Cumpre estritamente os Princípios V e VII do `AGENTS.md`.

## Risks / Trade-offs

- **[Risco] Aparelho com Play Integrity válido sofrer oscilação momentânea do serviço Google Play na hora do clique em Enviar** → Mitigação: Códigos transitórios (`GOOGLE_SERVER_UNAVAILABLE`, `CANNOT_BIND_TO_SERVICE`, `NETWORK_ERROR`, timeouts) são classificados como `falhaRede`, garantindo que o feedback seja enfileirado normalmente e enviado depois pelo `Workmanager`.
- **[Risco] Mudança de assinatura pública de `AppCheckService.getToken` para `obterResultadoToken`** → Mitigação: `orquestrador_feedback.dart` é o único consumidor em todo `frontend/lib/`; todos os chamadores e testes são migrados atomicamente neste commit (Princípio VIII).
