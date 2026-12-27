# Design

## Context

Veja `proposal.md` para a motivação. Após a Onda 1 centralizar as fronteiras externas em `test/fakes/*_fake.dart`, o restante das violações ao Princípio V concentra-se em duas frentes:
1. Três Fakes que duplicam regras de domínio de serviços internos (`ServicoAutenticacaoFake`, `RepositorioInteracoesViaFake` e `GerenciadorNotificacaoDownloadFake`) + 6 `*_fake.dart` fora de `test/fakes/`.
2. ~35 subclasses inline de serviços internos (`SyncService`, `RemoteConfigService`, `DatasetRepository`, `LocalizadorGpsUsuario`, `ServicoClimaAltimetria`, `RepositorioCatalogo`, `EditorDeCroqui`, `SyncStorage`, `ServicoMalhaViariaOffline`, `ServicoCroquiOnline`, `SubmitFeedbackUseCase`) + 7 `extends Fake` restantes em `*_test.dart`.

## Goals / Non-Goals

**Goals:**
- Fornecer `test/fakes/fabrica_servicos_reais_teste.dart` (+ teste próprio) com fábricas ergonômicas de instâncias **reais** de todos os serviços internos apoiadas exclusivamente em Fakes de fronteira (`test/fakes/*_fake.dart`).
- Eliminar `ServicoAutenticacaoFake`, `RepositorioInteracoesViaFake` e `GerenciadorNotificacaoDownloadFake` substituindo seus consumidores pelas instâncias reais das fábricas.
- Eliminar 100% das subclasses inline de serviços internos em `*_test.dart` e os 7 últimos usos de `extends Fake` fora de `test/fakes/*_fake.dart`.
- Unificar 100% dos arquivos `*_fake.dart` em `test/fakes/` e fechar o guarda arquitetural em CI.

**Non-Goals:**
- Não alterar comportamento observável de produção (somente limpeza de nomes `@visibleForTesting` e eventuais parâmetros opcionais de DI de fronteira estritamente necessários).
- Não atacar ainda `Future.delayed`, reset global de singletons ou cobertura 100% das 288 linhas (escopo da Onda 3) nem gate de cobertura no CI / PT-BR legado (escopo da Onda 4).

## Decisions

1. **`BackendAuthHttpFake` como fronteira HTTP determinística do Supabase GoTrue/PostgREST/R2 para `ServicoAutenticacaoLocal` real**:
   - *Decisão*: Criar uma fronteira HTTP em memória (`test/fakes/backend_auth_http_fake.dart` + `_fake_test.dart`) que responde às rotas oficiais do contrato (`aresta_api`: `/auth/v1/otp`, `/auth/v1/verify`, `/auth/v1/token`, `/auth/v1/user`, `/auth/v1/logout`, `/rest/v1/perfis`, `/rest/v1/rpc/agendar_exclusao_minha_conta`, `/rest/v1/rpc/cancelar_exclusao_minha_conta`, `/api/v1/perfil/midia/avatar.webp`) sobre `ClienteHttpFake`, suportando `Completer`s determinísticos para cenários de concorrência/latência (cancelamento em voo, exclusão em voo, upload lento, login lento), primeiro login sem perfil remoto, conta purgada (`PT404`), e injeção de erros HTTP. Assim, `criarAutenticacaoRealTeste(...)` entrega uma instância **real** de `ServicoAutenticacaoLocal` para todos os testes de UI, ViewModel, Smoke CI e Robô Caótico!
   - *Alternativa descartada*: Manter `ServicoAutenticacaoFake` reimplementando validações, tokens e estado de carência (duplicação de 360 linhas sujeita a divergência de contrato real).

2. **`criarInteracoesViaRealTeste(...)` com `RepositorioInteracoesViaMemoria` real**:
   - *Decisão*: Compor o repositório real `RepositorioInteracoesViaMemoria` com `ClienteInteracoesComunidadeFake` (fronteira Supabase PostgREST/RPC) e `ArmazenamentoFilaInteracoes` real (`SharedPreferences`), removendo `RepositorioInteracoesViaFake` (379 linhas de consenso/comentários/alertas duplicados).

3. **Fábricas de `RemoteConfigService`, `SyncService`, `DatasetRepository`, `LocalizadorGpsUsuario`, `ServicoClimaAltimetria`, `GerenciadorNotificacaoDownload` e `ServicoMalhaViariaOffline` reais**:
   - *Decisão*: Todos os serviços internos passam a ser construídos via suas classes reais em `fabrica_servicos_reais_teste.dart`, controlando cenários de sucesso/falha/latência **exclusivamente na fronteira externa** (`FirebaseRemoteConfigFake`, `ClienteHttpFake`, `PathProviderPlatformFake`, `GeolocatorPlatformFake`, `ClienteClimaAltimetriaFake`, `ArmazenamentoClimaMemoriaFake`, `PluginNotificacoesLocaisFake`, `FonteMalhaViariaFake`, `GoogleMapsPlatformFake`).
   - *Trade-off*: Alguns testes que antes verificavam um erro interno sintético injetado via subclasse (ex.: `_LocalizadorFalha` lançando `StateError` ou `_ServicoClimaExplosivo` falhando em `inicializar()`) passam a disparar a falha pela fronteira real (`GeolocatorPlatformFake` lançando erro, `ArmazenamentoClimaMemoriaFake.erroAoLer`, `PathProviderPlatformFake.comErro`, `ClienteHttpFake` com `Completer`/status 500/`SocketException`).

4. **Observação sobre `AppLoggerFake` e `TelemetriaServiceFake`**:
   - *Decisão*: `AppLogger` e `TelemetryService` são **fachadas de fronteira de observabilidade externa** (Sentry/Crashlytics/Firebase Analytics) usadas como singletons passivos em >65 testes; mantê-los como bibliotecas de fronteira testadas em `test/fakes/` (`app_logger_fake.dart` e `telemetria_service_fake.dart`) enquanto os testes próprios de `AppLogger` e `TelemetryService` exercitam 100% das instâncias reais com `FirebaseAnalyticsFake`/`FirebaseCrashlyticsFake` mantém a suíte limpa e rápida.

## Risks / Trade-offs

- **Timers e I/O real em `testWidgets` (`FakeAsync`) ao usar `SyncService` / `ServicoAutenticacaoLocal` / `DatasetRepository` reais** → Mitigado passando `obterAnonKeySupabase: () => ''` ou `ClienteHttpFake` em memória (sem socket real) e drenando `await syncService.tarefaMidiasEmSegundoPlano` no `tearDown`, conforme registrado na memória do ecossistema.
- **Cobertura de ramos de erro em serviços que capturam erros internamente** → Verificar em cada migração se a fronteira real (`GeolocatorPlatformFake`, `ArmazenamentoClimaMemoriaFake`, `ClienteHttpFake`, `PathProviderPlatformFake`) dispara exatamente o ramo de tratamento esperado, garantindo 0 perda de cobertura.
