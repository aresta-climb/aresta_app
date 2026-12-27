# Tasks

## 1. Bibliotecas Centrais de Fakes de Fronteira (`test/fakes/`)

- [x] 1.1 Criar `test/fakes/path_provider_platform_fake.dart` (+ `_fake_test.dart`) com suporte a diretório temporário, erro determinístico e limpeza segura, verificando `flutter test test/fakes/path_provider_platform_fake_test.dart`
- [x] 1.2 Criar `test/fakes/firebase_analytics_fake.dart`, `test/fakes/firebase_crashlytics_fake.dart` e `test/fakes/firebase_performance_fake.dart` (+ respectivos `*_fake_test.dart`), verificando os testes de contrato em `flutter test test/fakes/`
- [x] 1.3 Criar `test/fakes/autenticador_nativo_fake.dart`, `test/fakes/flutter_secure_storage_platform_fake.dart` e `test/fakes/canvas_registrador_fake.dart` (+ respectivos `*_fake_test.dart`), verificando os testes de contrato em `flutter test test/fakes/`
- [x] 1.4 Remover `noSuchMethod` explícito de `test/fakes/plugin_notificacoes_locais_fake.dart`, mover `test/services/plataforma_lancador_url_fake.dart` (+ `_fake_test.dart`) para `test/fakes/` e evoluir `cliente_http_fake.dart`, `asset_bundle_fake.dart`, `workmanager_fake.dart` e `app_links_platform_fake.dart` com os ganchos determinísticos necessários, verificando `flutter test test/fakes/`

## 2. Migração de Fronteiras Inline e Remoção de Testes Órfãos com `noSuchMethod`

- [x] 2.1 Absorver cenários únicos em `inicializar_firebase_test.dart` e `telemetria_test.dart`, remover os testes órfãos `init_analytics_test.dart`, `init_crashlytics_test.dart` e `package_info_test.dart` e migrar os testes Firebase (`inicializar_firebase_test.dart`, `performance_telemetria_test.dart`, `telemetria_test.dart`) para os Fakes de `test/fakes/`, verificando `flutter test test/services/firebase/`
- [x] 2.2 Migrar todas as 60 classes inline de `PathProviderPlatform` e todas as 13 classes inline de `UrlLauncherPlatform` para `PathProviderPlatformFake` e `PlataformaLancadorUrlFake` de `test/fakes/`, verificando os arquivos afetados com `flutter test`
- [x] 2.3 Migrar todas as 12 classes inline de `AssetBundle`/`CachingAssetBundle`, `WorkmanagerFake` inline (`despachante_segundo_plano_test.dart`), `FakeAppLinks` inline (`gerenciador_deep_links_test.dart`), `_FakeAutenticadorNativo`, `_PlataformaCofreComFalha` e `CanvasRegistrador` inline para `test/fakes/`, verificando os arquivos afetados com `flutter test`

## 3. Eliminação Total de `MockClient` (`package:http/testing.dart`) e `http.BaseClient` Inline

- [x] 3.1 Migrar todos os 101 usos de `MockClient` (20 arquivos) e as 14 subclasses inline de `http.BaseClient` para `ClienteHttpFake` (ou `HttpServer` local quando já utilizado), removendo todas as importações de `package:http/testing.dart` e verificando os arquivos afetados com `flutter test`

## 4. Guarda Arquitetural Permanente e Validação Completa

- [x] 4.1 Endurecer `test/architecture/isolamento_mvvm_modulos_test.dart` para proibir permanentemente `package:http/testing.dart` (`MockClient`), `noSuchMethod` explícito em `test/`, `MockPlatformInterfaceMixin` fora de `test/fakes/*_fake.dart` e classes inline de fronteiras externas em `*_test.dart`, verificando `flutter test test/architecture/`
- [x] 4.2 Executar `flutter analyze --fatal-infos --fatal-warnings` e a suíte integral `flutter test` em `frontend/` confirmando zero alertas e 100% de aprovação

## Workflow follow-up

- Sincronizar delta spec em `openspec/specs/modularidade-mvvm-e-fidelidade-testes/spec.md`, validar com `openspec validate --specs` e arquivar a mudança `onda-1-fakes-fronteira-e-fim-magic-mocks`.
- Commitar com DCO (`git commit -s`), enviar branch `refactor/testes-onda-1-fakes-fronteira` e abrir PR 1 com `## Governança PEA` marcada como `Dispensa PEA`.
