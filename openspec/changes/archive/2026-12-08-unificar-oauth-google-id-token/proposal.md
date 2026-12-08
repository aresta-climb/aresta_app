# Proposal

## Why

Atualmente, o login com Google no `aresta_app` ainda abre o navegador externo no Android sempre que o `CredentialManager` falha (devido a um `catch` genérico de fallback PKCE em `MainActivity.kt` e à ausência de `.setNonce(sha256(rawNonce))` exigido pelo Supabase GoTrue), além de no iOS redirecionar via `supabase.co/auth/v1/authorize` em vez de autenticar diretamente em `accounts.google.com`. Unificar a implementação com a arquitetura OIDC `id_token` já validada em produção no `fixalog` elimina a abertura de navegador externo, garante validação criptográfica de `nonce` em ambas as plataformas e propaga diagnósticos nativos reais sob a filosofia *Fail-Fast* (**Dispensa de PEA**: correção de bug e alinhamento técnico interno enquadrados na Via Rápida do Princípio XII do `AGENTS.md`, sem nova funcionalidade de produto nem alteração de contrato em `aresta_api`).

## What Changes

- **Unificação OAuth/OIDC do Google via `grant_type=id_token` com `nonce` SHA-256 (Android e iOS)**:
  - Gerar `rawNonce` criptograficamente seguro em Dart a cada tentativa de login social (Google e Apple) e enviá-lo ao canal nativo junto com `webClientId` (`737982062809-8tsnq2eb3a8c30rsiolfrl75f1u6h8tr.apps.googleusercontent.com`) e `iosClientId` (`737982062809-ctpcrb4vrv67es39kaqi83sfgp8mk11k.apps.googleusercontent.com`), validando o claim `nonce` no JWT recebido antes de trocar em `POST /auth/v1/token?grant_type=id_token`.
  - **Android (`MainActivity.kt`)**: Configurar `.setNonce(sha256Hex(rawNonce))` no `GetGoogleIdOption.Builder()`, remover integralmente o fallback de navegador/Custom Tabs (`iniciarSessaoWebGooglePkce`, `Intent.ACTION_VIEW` e ganchos `onNewIntent`/`onPause`/`onResume` de PKCE) e capturar explicitamente `NoCredentialException` (`sem_credencial_dispositivo`) e `GetCredentialException` com código e mensagem diagnóstica reais.
  - **iOS (`Info.plist` e `AppDelegate.swift`)**: Registrar `GIDClientID`, `GIDServerClientID` e o esquema reverso `com.googleusercontent.apps.737982062809-ctpcrb4vrv67es39kaqi83sfgp8mk11k`, substituindo o salto via `/auth/v1/authorize` do Supabase por `ASWebAuthenticationSession` direto em `https://accounts.google.com/o/oauth2/v2/auth` com PKCE + `nonce` e troca direta do código por `id_token` em `https://oauth2.googleapis.com/token`.
  - **Remoção do fluxo PKCE do Supabase em Dart e no Smoke CI**: Remover `urlRedirecionamentoOAuth`, `_processarRetornoPkceInApp`, `callbackUri` e as rotas `/auth/v1/authorize` e `grant_type=pkce` do `ServidorSmokeCi`, validando `nonce` em `grant_type=id_token` tanto para Android quanto para iOS Simulator.
- **Tratamento dedicado de ausência de conta Google no aparelho (`sem_credencial_dispositivo`)**: Exibir orientação amigável localizada instruindo o escalador a adicionar uma conta Google nas configurações do dispositivo e registrar apenas aviso operacional (`logAviso`), sem poluir o Sentry com falsos erros em aparelhos sem conta ou robôs de *Pre-Launch Report* da Google Play.
- **Atualização de credenciais Firebase/OAuth (`google-services.json` e `GoogleService-Info.plist`)**: Atualizar os arquivos oficiais do projeto `app-escalada-croquis` (`737982062809`) contendo os clientes OAuth Web e iOS configurados.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capability é introduzida; trata-se do refinamento e correção das capabilities existentes. -->

### Modified Capabilities
- `autenticacao-escalador`: Atualiza o login social in-app para exigir protocolo unificado `grant_type=id_token` com `nonce` SHA-256 em Android (`CredentialManager`) e iOS (`ASWebAuthenticationSession` direto em `accounts.google.com` para Google e `ASAuthorizationAppleIDProvider` para Apple), eliminando fluxos PKCE via `/auth/v1/authorize` do Supabase e especificando o tratamento de dispositivos Android sem conta Google cadastrada (`NoCredentialException`).
- `smoke-test-pos-build`: Atualiza a validação multiplataforma de autenticação em loopback para exercitar `grant_type=id_token` com verificação criptográfica de `nonce` tanto no Android quanto no iOS Simulator (substituindo o desvio legado de callback PKCE do Supabase no iOS Simulator).

## Impact

- **Nativo Android**: `frontend/android/app/google-services.json`, `frontend/android/app/src/main/kotlin/com/example/frontend/MainActivity.kt`.
- **Nativo iOS**: `frontend/ios/Runner/GoogleService-Info.plist`, `frontend/ios/Runner/Info.plist`, `frontend/ios/Runner/AppDelegate.swift`.
- **Serviços, Idioma e ViewModel Flutter**: `frontend/lib/services/autenticacao/autenticador_nativo.dart`, `frontend/lib/services/autenticacao/cliente_supabase_autenticacao.dart`, `frontend/lib/services/autenticacao/servico_autenticacao.dart`, `frontend/lib/services/autenticacao/tradutor_erros_autenticacao.dart`, `frontend/lib/view/view_models/login_view_model.dart`, `frontend/lib/idioma/` e `README.md` do módulo.
- **Ferramentas de Smoke CI e Testes Espelhados 1:1**: `frontend/tool/release_tools/servidor_smoke_ci.dart` e arquivos `*_test.dart` espelhados em `frontend/test/`.
