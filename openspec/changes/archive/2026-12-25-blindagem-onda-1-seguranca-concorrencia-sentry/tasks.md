# Tasks

## 1. Contratos Compartilhados (`aresta_api` + `aresta_backend`) e Submódulo

- [x] 1.1 Adicionar `POST /auth/v1/logout` (`encerrar_sessao_auth`) em `openapi/perfil.yaml` e as restrições RFC-1918 de `ipLocal`/`urlLocal` em `openapi/previa.yaml` no `aresta_api`, regenerar os bindings, validar com `pytest`/`ruff`/`mypy` e mesclar o PR vinculado à `PEA-0018`
- [x] 1.2 Sanitizar `ipLocal` e `urlLocal` contra as faixas privadas RFC-1918 (mantendo fallback pelo relay `previa.arestaclimb.com`) no Worker `cloudflare/previa` do `aresta_backend`, cobrindo em TDD com `deno test` e abrindo o PR correspondente
- [x] 1.3 Atualizar o submódulo `frontend/lib/aresta_api` no `aresta_app` para o commit com os novos bindings Dart gerados e verificar que `flutter test test/architecture/fronteiras_contratos_aresta_api_test.dart` passa com sucesso

## 2. Observabilidade no Cold Start e Correção do Classificador HTTP no `AppLogger`

- [x] 2.1 Implementar em TDD `RedatorEventosSentry` (`lib/services/firebase/redator_eventos_sentry.dart` + teste espelhado 1:1) mascarando JWTs, `refresh_token`, e-mails e códigos de `previa.arestaclimb.com`, integrar `SentryFlutter.init` (`sendDefaultPii = false`, `attachViewHierarchy = false`, `beforeSend`, `beforeBreadcrumb`) envolvendo todo o bootstrap de `main.dart` e restringir `TelemetryService.logDeepLinkAberto` à allowlist `utm_source`/`utm_medium`/`utm_campaign`, verificando 100% de cobertura nos testes correspondentes
- [x] 2.2 Corrigir em TDD `AppLogger.isFalhaConexaoOuTimeout` (`lib/services/firebase/app_logger.dart`) removendo hashes hexadecimais de 32 a 64 caracteres antes da análise textual e exigindo contexto explícito de status HTTP para `408`/`429`/`502`/`503`/`504`, atualizando `README.md` do módulo e verificando que `flutter test test/services/firebase/app_logger_test.dart` passa com 100% de cobertura LCOV

## 3. Cofre Criptografado de Sessão, Ciclo de Autenticação e Endurecimento Nativo

- [x] 3.1 Adicionar `flutter_secure_storage` em `frontend/pubspec.yaml` e implementar em TDD `ArmazenamentoSeguroSessao` (`lib/services/autenticacao/armazenamento_seguro_sessao.dart`), seu `armazenamento_seguro_sessao_test.dart`, a biblioteca `ArmazenamentoSeguroSessaoFake` e seu `armazenamento_seguro_sessao_fake_test.dart`, verificando 100% de cobertura
- [x] 3.2 Remover `access_token` e `refresh_token` de `PerfilEscalador.toMap()`, implementar a migração única transparente para o cofre seguro em `ArmazenamentoLocalCaderneta.carregarPerfil()` e eliminar a sobrescrita destrutiva em caso de JSON corrompido (reportando via `AppLogger.logError`), verificando com `perfil_escalador_test.dart` e `armazenamento_local_caderneta_test.dart`
- [x] 3.3 Implementar em TDD em `ServicoAutenticacaoLocal`, `SincronizadorPerfilSupabase` e `RemoteConfigService`: mutex único `_renovacaoEmAndamento` em `renovarSessaoComRefreshToken` (com `sincronizarCaderneta: false`), chamada a `POST /auth/v1/logout` via binding gerado de `perfil.dart` em `encerrarSessao`, tratamento seguro de token nulo em `excluirConta`, manutenção de `perfilRemotoConfirmado: false` quando o `PATCH` remoto falhar, allowlist `https://` (`*.supabase.co` / `*.arestaclimb.com`) em `RemoteConfigService.supabaseUrl` e atualização dos `README.md` pertinentes, verificando 100% de cobertura nos testes espelhados
- [x] 3.4 Endurecer configurações nativas (`android:allowBackup="false"` em `AndroidManifest.xml`, `namespace = "app.escalada.croquis"` e `GradleException` sem `key.properties` em release no `build.gradle.kts`, e remoção de `NSMicrophoneUsageDescription` e `NSLocationAlwaysAndWhenInUseUsageDescription` em `Info.plist`) e validar via teste arquitetural de manifestos/configuração

## 4. Jaula de Arquivos (`Path Traversal`), Integridade SHA-256/SQLite e Atalho LAN da Prévia

- [x] 4.1 Implementar em TDD `ValidadorCaminhoConfinado` (`lib/utils/validador_caminho_confinado.dart` + teste espelhado 1:1) e aplicá-lo em `SyncIsolate`, `SyncService`, `ServicoCroquiOnline`, `GerenciadorArquivosLocais`, `OfflineMarkdown` e `ProvedorImagemAresta._tentarResolverArquivoLocal` (incluindo allowlist `https`/`http` em `OfflineMarkdown.onTapLink` e serialização segura em `EditorDeCroqui._writeConfig`), verificando bloqueio e log no Sentry para tentativas de `../`
- [x] 4.2 Implementar em TDD a verificação obrigatória de `sha256.convert(response.bodyBytes)` antes da escrita em `ProvedorImagemAresta._baixarESalvarNoCache` e a validação estrutural SQLite (`"SQLite format 3\x00"` + `PRAGMA quick_check` em `Isolate.run` sobre `.tmp`) em `RepositorioCatalogo.substituirBancoCompleto`, verificando com `provedor_imagem_aresta_test.dart` e `repositorio_catalogo_test.dart`
- [x] 4.3 Migrar `EditorDeCroqui.resolverUrlHibrida` para consumir `GET /{codigo}/meta` e `MetadadosSessaoPrevia` gerados de `openapi/generated/dart/previa.dart` (removendo `MetadadosPrevia` manual), validar `ipLocal`/`urlLocal` estritamente em faixas RFC-1918 com fallback automático para `previa.arestaclimb.com`, corrigir a ordem `_config` antes de `_currentMode` em `activateExperimental`, registrar portas `onError`/`onExit` em `SyncService` (`Isolate.spawn`) e reutilizar o singleton `SyncService` em `DeepLinkNavigatorService`, atualizando `README.md` e verificando 100% de cobertura nos testes espelhados

## 5. Exclusão Mútua na Caderneta, Fila Comunitária e Codificação de Filtros

- [x] 5.1 Implementar em TDD a trava de exclusão mútua em `RepositorioCadernetaLocal.sincronizarComNuvem`, preservando todos os registros locais presentes em `_idsUpsertPendentes` e filtrando `_idsRemocaoPendentes` durante a mesclagem com `listarCadenasDoUsuario`, verificando em `repositorio_caderneta_test.dart` que uma ascensão criada durante listagem em trânsito nunca é perdida
- [x] 5.2 Implementar em TDD em `DespachanteFilaInteracoes` e `ArmazenamentoFilaInteracoes`: inicialização atômica (`_carregamentoInicial`), mutex em `drenar()`, conversão de edições/remoções concorrentes sobre itens em voo em operações `edicao`/`remocao` subsequentes, remoção pontual por `idFila` e expurgo/isolamento por `autorId` no `encerrarSessao`/`excluirConta`, verificando em `despachante_fila_interacoes_test.dart`
- [x] 5.3 Substituir em TDD toda concatenação manual de query strings PostgREST e `mailto:` por construção estruturada `Uri.replace(queryParameters: ...)` em `cliente_fila_interacoes_supabase.dart`, `cliente_cadenas_supabase.dart`, `sincronizador_perfil_supabase.dart` e `subpaginas_pico_view_model.dart`, atualizando os `README.md` pertinentes e verificando codificação percentual de UIDs sintéticos com `&`, `#` e `%`

## 6. Verificação Final Integrada da Onda 1

- [x] 6.1 Executar `flutter analyze --fatal-infos --fatal-warnings`, `flutter test --coverage` em `frontend/` e `npx.cmd --yes @fission-ai/openspec validate "blindagem-onda-1-seguranca-concorrencia-sentry" --strict`, confirmando zero avisos e 100% de cobertura LCOV em todos os arquivos novos e alterados da Onda 1

## Workflow follow-up

- Submeter o Pull Request atômico assinado com DCO (`git commit -s`) da Onda 1 para `main` em `aresta-climb/aresta_app` referenciando a `PEA-0018`.
- Arquivar esta mudança OpenSpec após o merge e iniciar o planejamento da **Onda 2** da `PEA-0018`.
