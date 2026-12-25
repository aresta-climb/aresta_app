# Integração Firebase e Logs (`lib/services/firebase/`)

Este diretório concentra todo o acesso do aplicativo aos SDKs do Firebase e ao envio de logs para Crashlytics e Sentry. O teste `test/architecture/firebase_isolation_test.dart` bloqueia importações de pacotes `firebase_*` fora desta pasta.

---

## Componentes

### 1. `inicializar_firebase.dart`
Exporta `initFirebase()`, chamada uma vez na inicialização (`main.dart`):
- Inicializa `Firebase.initializeApp()` com `firebase_options.dart`.
- Encaminha erros do Flutter (`FlutterError.onError`) e exceções assíncronas não tratadas (`PlatformDispatcher.instance.onError`) ao Crashlytics preservando e encadeando manipuladores registrados antes (como o Sentry inicializado no início do Cold Start).
- Desativa a coleta de Analytics e Performance quando `kDebugMode` é `true`.
- Inicializa o `RemoteConfigService`.

### 2. `telemetria.dart`, `performance_telemetria.dart` e `classificador_dispositivo.dart`
- **`ClassificadorDispositivo`**: Classifica a RAM do aparelho (`baixo` $\le 3$ GB, `medio` $4\text{--}6$ GB, `alto` $\ge 8$ GB ou `desconhecido`) lendo `/proc/meminfo` e define o limite do `imageCache` (50 / 100 / 150 MB).
- **`TelemetryService`**: Registra eventos GA4 com parâmetros em português (`duracao_ms`, `tier_dispositivo`, `ram_gb`, `modo_acesso`, etc.) e restringe `parametrosUtm` de deep links estritamente à allowlist `utm_source`, `utm_medium` e `utm_campaign`.
- **`ServicoPerformance`**: Mede traces (`cold_start_home`, `cold_start_deep_link`, `warm_start_deep_link`, `sync_index_fase1`, `sync_index_fase2`, `abrir_croqui`, `navegacao_interna_croqui`, `abrir_mapa_interativo`) e métricas de quadros (`SchedulerBinding.addTimingsCallback` $\rightarrow$ `fluidez_sessao_tela`), enviando para Firebase Performance e GA4 fora do modo debug.

### 3. `remote_config.dart`
Abstração sobre `firebase_remote_config` com valores locais padrão e cache de 12 horas:
- Expõe `supabaseUrl` (validada estritamente sob `https://` em domínios `*.supabase.co` ou `*.arestaclimb.com`), `supabaseAnonKey`, `feedbackEdgeFunctionUrl` e `servingBaseUrl`, aplicando o valor padrão canônico sempre que o dispositivo estiver offline, o valor vier vazio ou fora de domínio autorizado.
- Falhas de rede na inicialização são registradas como `logAviso` e limpam `_initFuture` para permitir nova tentativa.

### 4. `validador_app.dart`
Abstração sobre `firebase_app_check`:
- Em `kModoReleaseOficial`, usa Play Integrity (Android) e App Attest (iOS).
- Em `kModoDesenvolvimento` (`--debug`, `--profile` ou `--dart-define=RELEASE_LOCAL=true`), usa `AndroidDebugProvider` / `AppleDebugProvider`.
- `obterResultadoToken` retorna `ResultadoTokenAppCheck` (`obtido`, `falhaRede` ou `naoAtestado`), registrando tanto indisponibilidades de rede quanto recusas de integridade em ROMs customizadas via `logAviso` (sem gerar falsos erros no Sentry/Crashlytics).

### 5. `app_logger.dart` e `redator_eventos_sentry.dart`
Serviço único de logging e proteção de privacidade do projeto (`test/architecture/isolamento_logs_arquitetura_test.dart` proíbe `print` e `debugPrint` fora deste arquivo):
- **`RedatorEventosSentry`**: Scrubber determinístico conectado em `beforeSend` e `beforeBreadcrumb` do `SentryFlutter.init` desde o início do *Cold Start* (`sendDefaultPii = false`, `attachViewHierarchy = false`), mascarando tokens `Bearer`, JWTs, `access_token`/`refresh_token`, e-mails, IPs de usuário e códigos efêmeros de `previa.arestaclimb.com`.
- **`logInfo` e `logAviso`**: Imprimem no console em debug e registram breadcrumbs no Crashlytics e no Sentry.
- **`logError` e `logCrash`**: Enviam exceção e `StackTrace` ao Crashlytics e ao Sentry (`fatal: true` em `logCrash`), aceitando `fingerprint` explícito no `Scope` do Sentry para agrupar falhas equivalentes entre múltiplos chamadores e rastreando capturas assíncronas em voo para flush via `aguardarEnviosSentryPendentes()` antes do encerramento de isolates em segundo plano (WorkManager).
- **`gerarFingerprintFalhaSync`**: Constrói um `fingerprint` determinístico (`[servico, tipoErro, host+path, statusHttp]`) normalizando a URI sem query strings voláteis e removendo hashes hexadecimais antes de extrair o status HTTP para impedir a explosão de issues duplicadas no Sentry.
- **`logFalhaSyncOuDownload` e `isFalhaConexaoOuTimeout`**: Remove hashes hexadecimais de 32 a 64 caracteres (`?v=<sha256>`) antes da análise textual e exige contexto explícito de status HTTP para rebaixar apenas falhas transitórias de rede/transporte (`SocketException`, timeouts, falhas nativas de DNS no Android/iOS como `Unable to resolve host` / `NSURLErrorDomain`, HTTP `408`, `429`, `502`, `503`, `504`) para `logAviso`, reportando códigos HTTP definitivos (`400`, `401`, `403`, `404`, `422`, `500`) e divergências de checksum SHA-256 ao Sentry (propagando `fingerprint` opcional).

### 6. Símbolos de Desofuscação (CI/CD)
Os workflows de release enviam os `dSYMs` do iOS (`Runner.xcarchive`) e os arquivos `.symbols` do Dart (`--split-debug-info=build/symbols`) ao Crashlytics usando a credencial `FIREBASE_SERVICE_ACCOUNT_JSON`.
