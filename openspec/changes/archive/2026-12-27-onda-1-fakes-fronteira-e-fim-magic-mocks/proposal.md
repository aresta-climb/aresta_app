# Proposal

## Why

A suíte de testes do `aresta_app` já baniu `mocktail`, `mockito` e `extends Mock`, mas ainda acumula equivalentes dinâmicos ("magic mocks") e duplicação massiva de stubs ad-hoc que burlam a verificação de contratos em tempo de compilação e os testes `*_fake_test.dart`: `noSuchMethod` manual em 3 arquivos, `MockClient` (`package:http/testing.dart`) em 20 arquivos (101 ocorrências), `extends Fake` em 30 `*_test.dart` e mais de 110 classes inline reimplementando fronteiras externas (`60× PathProviderPlatform`, `13× UrlLauncherPlatform`, `12× AssetBundle`, `14× http.BaseClient`, `9× Firebase SDK`, `2× AutenticadorNativo`, duplicatas de `WorkmanagerFake` e `AppLinks` e 3 testes órfãos legados).

Esta é a **Onda 1** de um plano incremental de 4 ondas de refatoração interna da suíte de testes (**Dispensa PEA** pelo Princípio XII do `AGENTS.md`: refatoração técnica interna sem alteração de produto ou contratos externos).

## What Changes

- Criar bibliotecas `test-only` centralizadas e testadas (`*_fake.dart` + `*_fake_test.dart`) em `frontend/test/fakes/` para todas as fronteiras externas que hoje sofrem reimplementação ad-hoc:
  - `path_provider_platform_fake.dart` (com suporte a diretórios temporários reais e limpeza segura, eliminando 60 classes inline e 41 `catch (_) {}` de `tearDown`);
  - `firebase_analytics_fake.dart`, `firebase_crashlytics_fake.dart`, `firebase_performance_fake.dart` (incluindo `TraceFake`);
  - `autenticador_nativo_fake.dart` (sem `extends Fake` nem `noSuchMethod`);
  - `flutter_secure_storage_platform_fake.dart` (para injeção determinística de falhas de I/O no cofre seguro);
  - `canvas_registrador_fake.dart` (para gravação determinística de desenho em testes de `CustomPainter`).
- Remover `noSuchMethod` manual de `plugin_notificacoes_locais_fake.dart` (substituindo por `extends Fake`, restrito exclusivamente a bibliotecas `test/fakes/*_fake.dart` de SDKs externos volumosos) e consolidar `plataforma_lancador_url_fake.dart` em `frontend/test/fakes/`.
- Evoluir `cliente_http_fake.dart`, `asset_bundle_fake.dart`, `workmanager_fake.dart` e `app_links_platform_fake.dart` com os ganchos determinísticos mínimos necessários para cobrir 100% dos cenários antes feitos com stubs inline ou `MockClient`.
- Migrar todos os `101` usos de `MockClient` (`package:http/testing.dart`) em `20` arquivos e todas as subclasses inline de fronteiras externas (`PathProviderPlatform`, `UrlLauncherPlatform`, `AssetBundle`, `http.BaseClient`, Firebase SDKs, `AutenticadorNativo`, `FlutterSecureStoragePlatform`, `Workmanager`, `AppLinks`, `Canvas`) para as bibliotecas centrais de `frontend/test/fakes/` (ou `HttpServer` local quando aplicável).
- Absorver cenários únicos em `inicializar_firebase_test.dart` / `telemetria_test.dart` e remover os 3 arquivos órfãos legados: `test/services/firebase/init_analytics_test.dart`, `test/services/firebase/init_crashlytics_test.dart` e `test/pages/package_info_test.dart`.
- Endurecer o guarda arquitetural em CI (`frontend/test/architecture/isolamento_mvvm_modulos_test.dart`) proibindo permanentemente `package:http/testing.dart` (`MockClient`), `noSuchMethod` em toda a árvore `test/`, `MockPlatformInterfaceMixin` fora de `test/fakes/*_fake.dart` e classes inline de fronteiras externas dentro de `*_test.dart`.

## Capabilities

### New Capabilities

_(Nenhuma nova capacidade de produto; apenas reforço da capacidade arquitetural existente.)_

### Modified Capabilities

- `modularidade-mvvm-e-fidelidade-testes`: Ampliar o requisito de proibição de mocks e exigência de Fakes determinísticos testados para vedar `MockClient`, `noSuchMethod` explícito, `MockPlatformInterfaceMixin` fora de `test/fakes/*_fake.dart` e reimplementações ad-hoc inline de fronteiras externas em arquivos `*_test.dart`.

## Impact

- **Código de produção (`frontend/lib/`)**: nenhuma alteração de comportamento de produto; impacto nulo em APIs/contratos externos.
- **Suíte de testes (`frontend/test/`)**: criação de 7 novos pares `*_fake.dart` + `*_fake_test.dart` em `test/fakes/`, consolidação de `plataforma_lancador_url_fake.dart`, atualização de ~95 arquivos `*_test.dart`, remoção de 3 testes órfãos legados e reforço permanente de `test/architecture/isolamento_mvvm_modulos_test.dart`.
- **CI**: `flutter analyze --fatal-infos --fatal-warnings` e `flutter test` passam a garantir ausência de `MockClient`, `noSuchMethod` e stubs ad-hoc de fronteira em todo PR.
