# Design

## Context

Consulte `proposal.md` para a motivação completa e `specs/` para os contratos observáveis atualizados. O `aresta_app` compartilha a mesma instância Supabase GoTrue (`yzkhiaoqtxvvcyyuwmqg.supabase.co`, com verificação criptográfica de `nonce` ativa) utilizada pelo `fixalog`, operando sob seu próprio projeto Google Cloud / Firebase (`app-escalada-croquis` / `737982062809`).

Hoje existem três divergências estruturais na autenticação Google do `aresta_app`:
1. No Android (`MainActivity.kt`), `GetGoogleIdOption.Builder()` não define `.setNonce(sha256Hex(rawNonce))` e qualquer exceção de `CredentialManager.getCredential(...)` cai em um `catch (e: Exception)` que engole o erro original e abre o navegador externo via `Intent(Intent.ACTION_VIEW, uriAuth)`.
2. No iOS (`AppDelegate.swift` + `Info.plist`), o `ASWebAuthenticationSession` aponta para `supabase.co/auth/v1/authorize` com esquema `aresta://`, expondo o domínio `supabase.co` no prompt do sistema e mantendo fluxo PKCE paralelo em `ClienteSupabaseAutenticacao`.
3. Ausência de conta Google cadastrada no Android (`NoCredentialException`) não é distinguida de falhas reais de configuração/plataforma.

## Goals / Non-Goals

**Goals:**
- Unificar Google (Android e iOS) e Apple (iOS) em um único protocolo OIDC baseado em `id_token` com `nonce` SHA-256 (`POST /auth/v1/token?grant_type=id_token`), idêntico ao `fixalog`.
- Aplicar corte limpo (*Princípio VIII — Fail-Fast*), removendo todo código residual de abertura de navegador/Custom Tabs no Android e de callback PKCE do Supabase em Dart e no `ServidorSmokeCi`.
- Propagar códigos e mensagens diagnósticas estruturadas do canal nativo (`erroCodigo`, `erroMensagem`, `semCredencialDispositivo`) e tratar `NoCredentialException` como aviso ambiental sem poluir o Sentry.

**Non-Goals:**
- Introduzir geração de pares de chaves ECDSA / certificados X.509 locais (específicos de laudos periciais do `fixalog`).
- Alterar o fluxo de Magic Code OTP de 6 dígitos por e-mail (`/auth/v1/otp` e `/auth/v1/verify`) ou os mapeamentos existentes de deep links (`aresta.cc`, `arestaclimb.com/croquis` e placas físicas legadas em `app.arestaclimb.com`).

## Decisions

### 1. Protocolo Unificado `rawNonce` → `sha256Hex(rawNonce)` → `grant_type=id_token`

```mermaid
flowchart TD
    Dart["ClienteSupabaseAutenticacao gera rawNonce seguro (32+ chars)"] --> Canal["AutenticadorNativoCanal (solicitarIdTokenGoogle / Apple)"]
    Canal -->|"Android"| CM["MainActivity.kt: CredentialManager + setNonce(sha256Hex(rawNonce))"]
    Canal -->|"iOS Google"| ASWeb["AppDelegate.swift: ASWebAuthenticationSession em accounts.google.com (PKCE + nonceHash)"]
    Canal -->|"iOS Apple"| Apple["AppDelegate.swift: ASAuthorizationAppleIDProvider (nonce = sha256Hex(rawNonce))"]

    ASWeb --> TokenGoogle["AppDelegate.swift: POST oauth2.googleapis.com/token -> id_token"]
    CM --> Retorno["CredencialNativaOAuth(idToken, nonce: rawNonce)"]
    TokenGoogle --> Retorno
    Apple --> Retorno

    Retorno --> Validacao["Validação local do claim nonce no JWT (rawNonce ou sha256Hex(rawNonce))"]
    Validacao --> GoTrue["POST /auth/v1/token?grant_type=id_token {provider, id_token, nonce: rawNonce}"]
```

- **Decisão**:
  - `AutenticadorNativoCanal` define `idClienteWebGooglePadrao` (`737982062809-8tsnq2eb3a8c30rsiolfrl75f1u6h8tr.apps.googleusercontent.com`) e `idClienteIosGooglePadrao` (`737982062809-ctpcrb4vrv67es39kaqi83sfgp8mk11k.apps.googleusercontent.com`), ambos sobrescritíveis via `String.fromEnvironment` (`GOOGLE_WEB_CLIENT_ID` e `GOOGLE_IOS_CLIENT_ID`).
  - Antes de acionar `solicitarCredencialGoogle` ou `solicitarCredencialApple`, `ClienteSupabaseAutenticacao` gera um `rawNonce` aleatório criptograficamente seguro (`Random.secure()`) e o repassa ao canal nativo.
  - Em `MainActivity.kt` e `AppDelegate.swift`, o `nonceHash = sha256Hex(rawNonce)` é injetado na requisição nativa (e também no endpoint local `/__smoke__/oidc-token` durante o Smoke CI).
  - Antes de enviar ao GoTrue, `ClienteSupabaseAutenticacao` valida localmente que o JWT retornado contém o claim `nonce` igual a `rawNonce` ou `sha256Hex(rawNonce)`.
- **Alternativas consideradas**:
  - *Habilitar "Skip nonce checks" no Supabase*: Descartado porque enfraqueceria a segurança contra *replay* de tokens e afetaria a instância compartilhada com o OpenPubkey do `fixalog`.

### 2. Google OIDC Direto no iOS sem Redirecionamento pelo Supabase

- **Decisão**:
  - Registrar em `frontend/ios/Runner/Info.plist`:
    - `GIDClientID`: `737982062809-ctpcrb4vrv67es39kaqi83sfgp8mk11k.apps.googleusercontent.com`
    - `GIDServerClientID`: `737982062809-8tsnq2eb3a8c30rsiolfrl75f1u6h8tr.apps.googleusercontent.com`
    - `CFBundleURLTypes`: adicionar o esquema reverso `com.googleusercontent.apps.737982062809-ctpcrb4vrv67es39kaqi83sfgp8mk11k` preservando o esquema existente `aresta`.
  - Em `AppDelegate.swift`, `iniciarLoginNativoGoogle` constrói a URL `https://accounts.google.com/o/oauth2/v2/auth` com `client_id = iosClientId`, `redirect_uri = com.googleusercontent.apps.<prefixo>:/oauth2redirect`, `response_type = code`, `scope = openid email profile`, `nonce = sha256Hex(rawNonce)` e `code_challenge` PKCE (`S256`). Ao capturar o `code` no `ASWebAuthenticationSession`, o próprio `AppDelegate.swift` faz `POST https://oauth2.googleapis.com/token` com `code_verifier` (clientes iOS públicos não usam `client_secret`) e devolve `idToken` ao Dart.
- **Racional**: Exibe *"Aresta deseja usar google.com para iniciar sessão"* (em vez de `supabase.co`), dispensa `Client Secret` OAuth no Supabase e elimina todo o código de callback PKCE em Dart.

### 3. Taxonomia Estruturada de Erros Nativos e `NoCredentialException`

| Cenário Nativo | Payload do `MethodChannel` | Comportamento em Dart / UI / Observabilidade |
| :--- | :--- | :--- |
| Cancelamento voluntário | `{"cancelado": true}` | Lança `ExcecaoAutenticacaoCancelada` → UI encerra carregamento em silêncio, zero log no Sentry. |
| Android sem conta Google (`NoCredentialException`) | `{"erroCodigo": "sem_credencial_dispositivo", "erroMensagem": ...}` | Lança `ExcecaoAutenticacao(..., ehErroUsuario: false, semCredencialDispositivo: true)` → `LoginViewModel` exibe `ChaveTexto.authSemContaGoogleDispositivo` e registra apenas `AppLogger.instance.logAviso`. |
| Falha de configuração / plataforma (`GetCredentialException`, `NSError`, etc.) | `{"erroCodigo": ..., "erroMensagem": ...}` | Lança `ExcecaoAutenticacao(..., ehErroUsuario: false, causaTecnica: ...)` → `LoginViewModel` exibe mensagem amigável e registra `AppLogger.instance.logError` com `StackTrace`. |

- **Alternativas consideradas**:
  - *Marcar `semCredencialDispositivo` apenas como `ehErroUsuario: true` sem log*: Registrar `AppLogger.instance.logAviso` preserva o breadcrumb diagnóstico caso um usuário relate dificuldade, sem abrir falsos positivos de bug no Sentry (especialmente nos robôs de *Pre-Launch Report* da Google Play Store).

## Risks / Trade-offs

- **[Risco] Desalinhamento de SHA-1 em ambientes locais de terceiros** → **Mitigação**: Mantenedores nucleares possuem seus SHA-1 de debug cadastrados no GCP (`737982062809`); demais contribuidores utilizam normalmente o modo offline sem conta ou o login por código OTP de 6 dígitos no e-mail (que independe de SHA-1), e eventual falha de SHA-1 agora reporta o `GetCredentialException` real em vez de abrir o navegador silenciosamente.
- **[Risco] Validação estrita de `nonce` no `ServidorSmokeCi`** → **Mitigação**: Atualizar `ServidorSmokeCi` para validar `sha256(nonce) == claim['nonce']` em `POST /auth/v1/token?grant_type=id_token` e remover as rotas obsoletas `/auth/v1/authorize` e `grant_type=pkce`, espelhando com fidelidade o GoTrue real.

## Migration Plan

1. Atualizar `google-services.json`, `GoogleService-Info.plist` e `Info.plist` com os clientes OAuth oficiais do projeto `737982062809`.
2. Refatorar `MainActivity.kt` e `AppDelegate.swift` para o contrato estruturado `idToken` + `rawNonce` + `erroCodigo`/`erroMensagem` sem fallback de navegador.
3. Aplicar TDD (Red-Green-Refactor) na camada Dart (`tradutor_erros_autenticacao.dart`, `autenticador_nativo.dart`, `cliente_supabase_autenticacao.dart`, `servico_autenticacao.dart`, `login_view_model.dart`, traduções em `idioma/` e `servidor_smoke_ci.dart`), mantendo espelhamento 1:1 e 100% de cobertura comportamental.
4. Atualizar documentação `README.md` pertinente.
