# Design

## Context

Veja `proposal.md` para a motivação quantitativa. Hoje o guarda arquitetural em `frontend/test/architecture/isolamento_mvvm_modulos_test.dart` bloqueia apenas `mocktail`, `mockito`, `test/mocks/` e `extends/implements/with Mock`. Isso permitiu o acúmulo de equivalentes dinâmicos (`noSuchMethod`, `MockClient`, `extends Fake` inline) e de 110+ classes ad-hoc repetidas para fronteiras externas sem `*_fake_test.dart`.

Esta Onda 1 ataca **exclusivamente fronteiras externas e testes órfãos críticos**, deixando a substituição de fakes de serviços internos (`SyncService`, `DatasetRepository`, `RemoteConfigService`, `ServicoAutenticacao`, `RepositorioInteracoesVia`) para a Onda 2, determinismo/cobertura 100% para a Onda 3 e gate de cobertura no CI/higiene PT-BR para a Onda 4.

## Goals / Non-Goals

**Goals:**
- Centralizar 100% das fronteiras externas de teste em `frontend/test/fakes/*_fake.dart`, todas com teste de contrato espelhado `*_fake_test.dart`.
- Zerar ocorrências de `noSuchMethod` em toda a árvore `frontend/test/`.
- Zerar ocorrências de `package:http/testing.dart` (`MockClient`) em toda a árvore `frontend/test/`.
- Zerar usos de `MockPlatformInterfaceMixin` e classes inline de fronteiras externas fora de `frontend/test/fakes/*_fake.dart`.
- Blindar permanentemente todas essas invariantes em `frontend/test/architecture/isolamento_mvvm_modulos_test.dart`.

**Non-Goals:**
- Não alterar comportamento nem APIs de produção em `frontend/lib/`.
- Não substituir ainda subclasses inline de serviços internos (`SyncService`, `DatasetRepository`, `RemoteConfigService`, etc.) — escopo dedicado da Onda 2.
- Não adicionar gate de `--coverage` ao CI nem eliminar `Future.delayed` nesta PR — escopo das Ondas 3 e 4.

## Decisions

1. **Política para `extends Fake` e `noSuchMethod`**:
   - *Decisão*: Banir `noSuchMethod` explícito em 100% da árvore `test/`. Permitir `extends Fake` **apenas** em bibliotecas `test/fakes/*_fake.dart` de SDKs externos volumosos (`FirebaseAnalytics`, `FirebaseCrashlytics`, `FirebasePerformance`, `FirebaseRemoteConfig`, `FirebaseAppCheck`, `Workmanager`, `FlutterLocalNotificationsPlugin`, `Canvas`), cada uma com seu próprio `*_fake_test.dart`. Fronteiras pequenas/médias (`PathProviderPlatform`, `UrlLauncherPlatform`, `AppLinksPlatform`, `GeolocatorPlatform`, `GoogleMapsFlutterPlatform`, `AssetBundle`, `http.BaseClient`, `AutenticadorNativo`, `FlutterSecureStoragePlatform`) devem implementar explicitamente seus contratos sem `extends Fake`.
   - *Alternativa descartada*: Banir `extends Fake` inclusive em SDKs Firebase (exigiria implementar ~40 métodos não utilizados de `FirebaseAnalytics`/`Crashlytics`/`Performance`, aumentando ruído sem ganho proporcional).

2. **Substituição de `MockClient` (`package:http/testing.dart`)**:
   - *Decisão*: Migrar todos os 101 usos para `ClienteHttpFake` (evoluindo-o com suporte opcional a manipulador tipado por `http.Request` quando conveniente, além de `http.BaseRequest`, filas de respostas e erro determinístico), mantendo `HttpServer.bind(InternetAddress.loopbackIPv4, 0)` onde testes de sync/isolate já exercitam rede real.
   - *Alternativa descartada*: Subir `HttpServer` real nos 20 arquivos, inclusive em testes unitários puros de serialização HTTP (aumentaria latência desnecessariamente onde `ClienteHttpFake` já modela fielmente `http.BaseClient`).

3. **`PathProviderPlatformFake` com suporte a erro e helper de diretório temporário**:
   - *Decisão*: Criar `test/fakes/path_provider_platform_fake.dart` suportando caminho fixo ou `Directory.systemTemp`, simulação determinística de falha (`erroSimulado`), e helper de limpeza `excluirDiretorioTemporarioSeguro(Directory)` para eliminar repetição de `try { dir.deleteSync(recursive: true); } catch (_) {}`.

4. **Unificação do diretório de fakes de fronteira em `test/fakes/`**:
   - *Decisão*: Mover `test/services/plataforma_lancador_url_fake.dart` (+ `_fake_test.dart`) para `test/fakes/plataforma_lancador_url_fake.dart` (+ `_fake_test.dart`) para que o guarda arquitetural possa aplicar uma regra simples e sem exceções para `MockPlatformInterfaceMixin` e fronteiras externas exclusivamente em `test/fakes/*_fake.dart`.

## Risks / Trade-offs

- **Volume de arquivos tocados (~95 testes)** → Mitigado por migração em lotes temáticos validados com `flutter test` incremental e validação final completa (`flutter analyze --fatal-infos --fatal-warnings` + `flutter test`).
- **Regressão sutil em `AssetBundleFake` ou `PlataformaLancadorUrlFake`** (ex.: testes que dependiam de `Completer` assíncrono em `termos_de_uso_test.dart` ou `canLaunch` distinto de `launchUrl`) → Mitigado evoluindo os Fakes existentes com ganchos opcionais determinísticos (`aoCarregarString`, `resultadoCanLaunch`, etc.) cobertos pelos respectivos `*_fake_test.dart`.
- **Conflito temporário com `extends Fake` em stubs de serviços internos da Onda 2** → Na Onda 1 o guarda proíbe `extends Fake` em fronteiras externas, `noSuchMethod` em 100% de `test/`, `MockClient` em 100% de `test/` e `MockPlatformInterfaceMixin` fora de `test/fakes/*_fake.dart`; na Onda 2, ao eliminar os stubs internos, o guarda fecha `extends Fake` para 100% de `*_test.dart`.
