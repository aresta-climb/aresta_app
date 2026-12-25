# Proposta: Blindagem de Segurança, Contratos, Sincronização Concorrente e Sentry — Onda 1 (PEA-0018)

## Why

Com a aprovação da `PEA-0018` (`frontend/lib/aresta_api/peas/PEA-0018-blindagem-seguranca-estabilidade-arquitetura-app.md`, `Status: Aprovada`), iniciamos a **Onda 1** para eliminar imediatamente as brechas críticas de exposição de credenciais e sistema de arquivos, condições de corrida que podiam apagar ascensões recém-registradas na reconexão de rede e o ponto cego do `AppLogger` que ocultava ~22% das falhas reais de download com URLs SHA-256 no Sentry. Resolver esta fundação primeiro garante proteção das contas e integridade dos dados locais dos escaladores antes das ondas subsequentes de navegação, Globo 3D e refatoração modular.

## What Changes

- **Contratos canônicos pré-requisito (`aresta_api` + `aresta_backend/cloudflare/previa`)**:
  - `openapi/perfil.yaml`: inclusão da rota canônica `POST /auth/v1/logout` (`encerrar_sessao_auth`) e regeneração dos bindings para consumo no app sem URLs literais.
  - `openapi/previa.yaml` e Worker `cloudflare/previa`: restrição explícita de `ipLocal`/`urlLocal` a endereços IPv4 privados de LAN (RFC-1918: `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) em origem `http://{ipLocal}:{portaLocal}` limpa, mantendo fallback transparente pelo túnel `previa.arestaclimb.com` em 4G/5G, redes públicas isoladas ou endereços inválidos, e remoção do DTO manual `MetadadosPrevia` no app em favor do binding gerado de `GET /{codigo}/meta`.
- **Cofre criptografado de sessão, ciclo de autenticação e endurecimento nativo**:
  - Migração limpa única de `access_token` e `refresh_token` para `ArmazenamentoSeguroSessao` (`flutter_secure_storage` — Android Keystore / iOS Keychain), removendo ambos de `PerfilEscalador.toMap()` no `SharedPreferences` e impedindo sobrescrita silenciosa de perfil caso o JSON local falhe ao carregar.
  - Mutex único em `renovarSessaoComRefreshToken()` (evitando *Refresh Token Reuse Detection* e loop recursivo de sincronização), correção de nulo em `excluirConta`, revogação `POST /auth/v1/logout` e limpeza/isolamento por `autorId` da fila comunitária offline ao encerrar ou excluir conta.
  - `android:allowBackup="false"` no `AndroidManifest.xml`, `namespace = "app.escalada.croquis"` e falha explícita sem `key.properties` em builds `release` no `build.gradle.kts`, e remoção das permissões não utilizadas de microfone e localização contínua no `Info.plist`.
- **Jaula canônica de caminhos (`Path Traversal`), integridade de mídias/SQLite e transporte seguro**:
  - `ValidadorCaminhoConfinado` garantindo slug estrito para `picoId` e confinamento `p.isWithin` dentro da raiz permitida antes de qualquer leitura, escrita, renomeação ou exclusão em `SyncIsolate`, `SyncService`, `ServicoCroquiOnline`, `GerenciadorArquivosLocais` e `OfflineMarkdown`, além de allowlist `http`/`https` em links Markdown, codificação JSON segura em `EditorConfig` e allowlist de domínio `https://` em `RemoteConfigService.supabaseUrl`.
  - Cálculo e validação obrigatória do hash SHA-256 em memória antes de gravar imagens transmitidas online em `ProvedorImagemAresta`.
  - Validação estrutural em `Isolate.run` dos 16 bytes do cabeçalho SQLite (`"SQLite format 3\x00"`) e `PRAGMA quick_check` sobre o `.tmp` antes de substituir `catalogo.db` em downloads completos (preservando intocada a sincronização incremental por deltas lógicos com Cloudflare D1).
- **Travas de concorrência contra perda de dados e resiliência de Isolates**:
  - Trava assíncrona única em `RepositorioCadernetaLocal.sincronizarComNuvem` preservando incondicionalmente todas as ascensões locais pendentes em `_idsUpsertPendentes` e respeitando `_idsRemocaoPendentes`.
  - Inicialização e drenagem serializadas em `DespachanteFilaInteracoes`, rastreando itens em voo para converter edições/exclusões concorrentes em operações subsequentes sem perder novos itens enfileirados.
  - Preservação de `perfilRemotoConfirmado: false` quando o `PATCH` remoto de perfil falhar, portas `onError`/`onExit` no `Isolate.spawn` do `SyncIsolate`, ordem atômica `_config` antes de `_currentMode` em `EditorDeCroqui.activateExperimental` e injeção do `SyncService` existente sem sobrescrever o singleton em deep links de prévia.
- **Observabilidade desde o cold start e eliminação do ponto cego no Sentry**:
  - `SentryFlutter.init` envolvendo todo o `main()` logo após `WidgetsFlutterBinding.ensureInitialized()`, com `sendDefaultPii = false`, `attachViewHierarchy = false`, redator `beforeSend`/`beforeBreadcrumb` (tokens, e-mails e códigos de prévia) e allowlist de parâmetros `utm_*` na telemetria de deep links.
  - Higienização prévia de hashes hexadecimais longos (`32..64` chars) e regex contextual de status HTTP (`429`/`502`/`503`/`504`) em `AppLogger.isFalhaConexaoOuTimeout`.

## Capabilities

### New Capabilities
- `sincronizacao-concorrente-caderneta-comunidade`: Serialização concorrente, preservação de mutações locais em trânsito, isolamento multiusuário da fila offline no logout e codificação segura de filtros PostgREST/`mailto:` para caderneta e interações comunitárias.

### Modified Capabilities
- `autenticacao-escalador`: Armazenamento de tokens exclusivamente em cofre criptografado por hardware com migração limpa única, mutex de renovação JWT, revogação remota `POST /auth/v1/logout`, proteção contra sobrescrita silenciosa de perfil, validação de `supabaseUrl` remota e endurecimento nativo Android/iOS.
- `sincronizacao-cache-croquis`: Confinamento canônico contra path traversal (`../`) em downloads e Markdown, verificação SHA-256 obrigatória antes de persistir imagens online, descoberta LAN restrita a RFC-1918 via DTO gerado de `previa.yaml` com fallback pelo relay, portas de falha do `SyncIsolate` e preservação do singleton `SyncService`.
- `catalogo-sqlite-sync`: Validação estrutural em background (`Isolate.run`) do cabeçalho SQLite e `PRAGMA quick_check` sobre o arquivo `.tmp` antes da substituição atômica em downloads completos do `catalogo.db`.
- `padronizacao-logging-applogger`: Inicialização `SentryFlutter.init` no início do cold start com filtro `beforeSend` redator de dados sensíveis e remoção do falso-positivo de substrings hexadecimais SHA-256 em `AppLogger.isFalhaConexaoOuTimeout`.

## Impact

- Contratos compartilhados em `aresta_api` (`openapi/perfil.yaml`, `openapi/previa.yaml` e `openapi/generated/`) e sanitização RFC-1918 em `aresta_backend/cloudflare/previa`.
- Dependência `flutter_secure_storage` em `frontend/pubspec.yaml` (encapsulada por `ArmazenamentoSeguroSessao` + biblioteca `test-only` `ArmazenamentoSeguroSessaoFake` e seu `*_fake_test.dart`).
- Configurações nativas: `frontend/android/app/src/main/AndroidManifest.xml`, `frontend/android/app/build.gradle.kts` e `frontend/ios/Runner/Info.plist`.
- Serviços e modelos Dart em `frontend/lib/main.dart`, `lib/data/modelos/perfil_escalador.dart`, `lib/utils/validador_caminho_confinado.dart`, `lib/services/autenticacao/`, `lib/services/caderneta/`, `lib/services/comunidade/`, `lib/services/catalogo/`, `lib/services/http/`, `lib/services/editor_croqui.dart`, `lib/services/firebase/`, `lib/navigation/servico_navegacao_deep_link.dart`, `lib/view/function_library/markdown_offline.dart`, `lib/view/view_models/subpaginas_pico_view_model.dart` e `lib/widgets/provedor_imagem_aresta.dart` (com espelhamento 1:1 integral em `frontend/test/`).
