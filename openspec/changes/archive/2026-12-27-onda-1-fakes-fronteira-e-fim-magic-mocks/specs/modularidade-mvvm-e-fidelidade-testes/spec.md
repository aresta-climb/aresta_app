## MODIFIED Requirements

### Requirement: Proibição de Frameworks de Mock e Exigência de Fakes Determinísticos Testados
O manifesto de dependências e toda a suíte de testes DEVEM (MUST) operar sem bibliotecas de geração ou interceptação dinâmica de mocks, sem `MockClient` (`package:http/testing.dart`) e sem declarações explícitas de `noSuchMethod`, utilizando instâncias reais para componentes internos do projeto e bibliotecas determinísticas de Fakes centralizadas em `test/fakes/*_fake.dart` (ou servidores locais) para fronteiras externas, onde cada biblioteca de Fake DEVE (MUST) possuir seu próprio arquivo de teste comportamental espelhado (`*_fake_test.dart`). O uso de `extends Fake` ou `MockPlatformInterfaceMixin` É PERMITIDO exclusivamente dentro de bibliotecas `test/fakes/*_fake.dart` que implementam SDKs externos volumosos ou interfaces de plataforma, sendo proibido reimplementar stubs ad-hoc dessas fronteiras dentro de arquivos `*_test.dart`.

#### Scenario: Auditoria de dependências e código da suíte de testes
- **WHEN** a verificação arquitetural inspeciona o manifesto de pacotes e os arquivos da árvore de testes
- **THEN** nenhuma referência a pacotes de mocking, `package:http/testing.dart` (`MockClient`), herança de classes de mock ou `noSuchMethod` explícito é permitida e toda biblioteca de Fake possui seu respectivo teste de contrato espelhado.

#### Scenario: Tentativa de declarar stub ad-hoc de fronteira externa dentro de arquivo de teste
- **WHEN** qualquer arquivo `*_test.dart` declara uma classe inline que estende ou implementa fronteiras externas (`PathProviderPlatform`, `UrlLauncherPlatform`, `AssetBundle`, `http.BaseClient`, SDKs Firebase, `Workmanager`, `AppLinks`, `FlutterSecureStoragePlatform`, `AutenticadorNativo` ou `Canvas`) ou aplica `MockPlatformInterfaceMixin` fora de `test/fakes/*_fake.dart`
- **THEN** a verificação arquitetural falha imediatamente indicando o arquivo infrator e exigindo o uso da biblioteca determinística centralizada em `test/fakes/`.
