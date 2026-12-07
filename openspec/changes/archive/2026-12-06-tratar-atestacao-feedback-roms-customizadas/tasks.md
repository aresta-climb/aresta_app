# Tasks

## 1. Bibliotecas de Fakes Determinísticos e Contrato do App Check

- [x] 1.1 Criar `FirebaseAppCheckFake` em `frontend/test/fakes/firebase_app_check_fake.dart` e seu teste espelhado `frontend/test/fakes/firebase_app_check_fake_test.dart`, validando com `flutter test test/fakes/firebase_app_check_fake_test.dart`
- [x] 1.2 Implementar via TDD (`Red-Green-Refactor`) `StatusTokenAppCheck`, `ResultadoTokenAppCheck` e `obterResultadoToken` em `frontend/lib/services/firebase/validador_app.dart` (removendo o método legado `getToken`), atualizar `frontend/test/services/firebase/validador_app_test.dart` e `frontend/lib/services/firebase/README.md`, validando 100% de aprovação em `flutter test test/services/firebase/validador_app_test.dart`

## 2. Serviço de Rede Tipado e Orquestração Sem Loop Infinito

- [x] 2.1 Criar `ClienteHttpFeedbackFake` em `frontend/test/fakes/cliente_http_feedback_fake.dart` e seu teste espelhado `frontend/test/fakes/cliente_http_feedback_fake_test.dart`, validando com `flutter test test/fakes/cliente_http_feedback_fake_test.dart`
- [x] 2.2 Implementar via TDD `ExcecaoHttpFeedback implements ExcecaoComStatusHttp` em `frontend/lib/services/feedback/feedback_network_service.dart` e refatorar `frontend/test/services/feedback/feedback_network_service_test.dart` para usar `ClienteHttpFeedbackFake` sem `mocktail`, validando com `flutter test test/services/feedback/feedback_network_service_test.dart`
- [x] 2.3 Implementar via TDD no `FeedbackOrchestrator` (`frontend/lib/application_managers/feedback/orquestrador_feedback.dart`) e `BackgroundDispatcher` (`frontend/lib/application_managers/segundo_plano/despachante_segundo_plano.dart`) o curtocircuito de `naoAtestado`, o descarte terminal de `HTTP 401`/`403`/`400`/`422` e a preservação em `falhaRede`/`408`/`429`/`5xx`, migrando `frontend/test/application_managers/feedback/orquestrador_feedback_test.dart` para Fakes determinísticos e atualizando `frontend/test/application_managers/segundo_plano/despachante_segundo_plano_test.dart`, validando ambos via `flutter test`

## 3. Comunicação Transparente na UI e Internacionalização

- [x] 3.1 Adicionar a chave `feedbackIndisponivelSemAtestacao` em `frontend/lib/idioma/modelo_idioma_app.dart` e nos 5 dicionários (`dicionario_pt.dart`, `dicionario_en.dart`, `dicionario_es.dart`, `dicionario_de.dart`, `dicionario_nl.dart`), validando a suíte de idiomas com `flutter test test/idioma/`
- [x] 3.2 Implementar via TDD em `SubmitFeedbackUseCase` (`frontend/lib/application_managers/feedback/caso_uso_enviar_feedback.dart`) a verificação prévia de `obterResultadoToken()` em modo de release oficial (exibindo `SnackBar` orientativo sem enfileirar quando `naoAtestado`, e preservando o enfileiramento quando `obtido` ou `falhaRede`), atualizar `frontend/test/application_managers/feedback/caso_uso_enviar_feedback_test.dart` e `frontend/lib/widgets/feedback/README.md`, validando com `flutter test test/application_managers/feedback/caso_uso_enviar_feedback_test.dart`

## 4. Verificação Integrada de Qualidade, Cobertura 100% e Cabeçalhos SPDX

- [x] 4.1 Executar `dart run tool/aplicar_cabecalhos_spdx.dart`, `flutter analyze` e a suíte de testes com cobertura (`flutter test --coverage`) nos módulos afetados e testes arquiteturais, verificando 0 avisos de análise e 100% de cobertura comportamental nas linhas de todos os arquivos alterados

## Workflow follow-up

- Sincronizar os deltas em `openspec/specs/discord-feedback-security/spec.md` e `openspec/specs/padronizacao-logging-applogger/spec.md` e arquivar a mudança `tratar-atestacao-feedback-roms-customizadas`.
- Realizar commit e push na branch `main`.
