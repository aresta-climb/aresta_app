# Tasks

## 1. Credenciais e Integração Nativa (Android e iOS)

- [x] 1.1 Atualizar `frontend/android/app/google-services.json`, `frontend/ios/Runner/GoogleService-Info.plist` e `frontend/ios/Runner/Info.plist` (`GIDClientID`, `GIDServerClientID` e esquema reverso `com.googleusercontent.apps.737982062809-ctpcrb4vrv67es39kaqi83sfgp8mk11k`), verificando que os IDs Web e iOS do projeto `737982062809` estão presentes e íntegros sem remover o esquema `aresta`.
- [x] 1.2 Refatorar `frontend/android/app/src/main/kotlin/com/example/frontend/MainActivity.kt` para aplicar `.setNonce(sha256Hex(rawNonce))` no `GetGoogleIdOption.Builder()`, remover integralmente o fallback de navegador (`iniciarSessaoWebGooglePkce` e estado PKCE em `onNewIntent`/`onPause`/`onResume`), capturar `NoCredentialException` (`sem_credencial_dispositivo`) e `GetCredentialException`, e propagar `rawNonce` no modo `ARESTA_SMOKE_CI`, verificando ausência de `Intent.ACTION_VIEW` de OAuth no arquivo.
- [x] 1.3 Refatorar `frontend/ios/Runner/AppDelegate.swift` para autenticar o Google diretamente em `https://accounts.google.com/o/oauth2/v2/auth` e trocar o código por `id_token` em `https://oauth2.googleapis.com/token` (com PKCE e `nonce = sha256Hex(rawNonce)`), aceitar `rawNonce` externo no Apple ID e unificar o desvio de Simulator em `solicitarIdTokenLoopbackSmoke`, verificando remoção de `solicitarCallbackPkceLoopbackSmoke`.

## 2. Canal Nativo, Cliente OIDC `id_token` e Traduções (TDD 1:1)

- [x] 2.1 Adicionar a chave localizada `authSemContaGoogleDispositivo` nos dicionários de idiomas de `frontend/lib/idioma/` e verificar que os testes espelhados de tradução passam com 100% de cobertura.
- [x] 2.2 Via TDD em `frontend/test/services/autenticacao/tradutor_erros_autenticacao_test.dart` e `frontend/lib/services/autenticacao/tradutor_erros_autenticacao.dart`, adicionar geração segura de `rawNonce` e validação criptográfica do claim `nonce` no JWT `id_token` (removendo helpers órfãos de callback PKCE do Supabase), verificando aprovação e 100% de cobertura do módulo.
- [x] 2.3 Via TDD em `frontend/test/services/autenticacao/autenticador_nativo_test.dart` e `frontend/lib/services/autenticacao/autenticador_nativo.dart`, atualizar `CredencialNativaOAuth` e `AutenticadorNativoCanal` para trafegar `rawNonce`, `webClientId` e `iosClientId`, interpretar `erroCodigo`/`erroMensagem` (`sem_credencial_dispositivo`) e remover `callbackUri`/`uriAutorizacaoPkce`, verificando aprovação e 100% de cobertura.
- [x] 2.4 Via TDD em `frontend/test/services/autenticacao/cliente_supabase_autenticacao_test.dart`, `frontend/test/services/autenticacao/servico_autenticacao_test.dart`, `frontend/test/view/view_models/login_view_model_test.dart` e respectivos arquivos em `frontend/lib/`, unificar Google e Apple em `autenticarComIdToken` com verificação de `nonce`, remover `_processarRetornoPkceInApp`/`urlRedirecionamentoOAuth`, propagar `semCredencialDispositivo` em `ExcecaoAutenticacao` e tratar `semCredencialDispositivo` em `LoginViewModel` com `logAviso` + mensagem localizada (atualizando `README.md` de autenticação se aplicável), verificando aprovação e 100% de cobertura em todos os arquivos tocados.

## 3. Servidor de Smoke CI e Verificação Integrada

- [x] 3.1 Via TDD em `frontend/test/tool/release_tools/servidor_smoke_ci_test.dart` e `frontend/tool/release_tools/servidor_smoke_ci.dart`, validar `nonce` SHA-256 em `POST /auth/v1/token?grant_type=id_token`, remover as rotas legadas `/auth/v1/authorize` e `grant_type=pkce` e atualizar `frontend/test/services/smoke_ci/executor_jornada_smoke_test.dart` se necessário, verificando aprovação e 100% de cobertura.
- [x] 3.2 Executar `flutter analyze` e a suíte de testes de autenticação, login e smoke CI com `--coverage`, verificando zero avisos do analisador e 100% de cobertura de linhas nos arquivos Dart modificados.

## Workflow follow-up

- Sincronizar os delta specs com `openspec/specs/` e arquivar a mudança `unificar-oauth-google-id-token`.
- Criar branch dedicada, realizar commit, push e abrir Pull Request conforme governança do `AGENTS.md`.
