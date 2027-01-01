# Design Técnico: `DelegadoLocalizacaoFeedback`, `data.idioma_preferido` no OTP e `android:localeConfig` (`PMA-0055` — PR 5a)

## Arquitetura da Mudança

### 1. `DelegadoLocalizacaoFeedback` em `O(1)` via `slang` e Corte Limpo de `localeFeedbackCompativel`
- Adiciona as chaves `navegar` e `desenhar` aos 9 arquivos `frontend/lib/i18n/<locale>/feedback.i18n.yaml` (`Navegar`/`Desenhar`, `Navigate`/`Draw`, `Navegar`/`Dibujar`, `Naviguer`/`Dessiner`, `Navigieren`/`Zeichnen`, `Naviga`/`Disegna`, `Navigeren`/`Tekenen`, `操作`/`描画`, `تصفّح`/`رسم`) e recompila `frontend/lib/i18n/generated/strings*.g.dart` com `dart run slang`.
- Cria `frontend/lib/idioma/delegado_localizacao_feedback.dart`:
  - `LocalizacoesFeedbackAresta extends FeedbackLocalizations`: delega `submitButtonText` → `_traducoes.feedback.enviarBtn`, `feedbackDescriptionText` → `_traducoes.feedback.perguntaTipo`, `navigate` → `_traducoes.feedback.navegar`, `draw` → `_traducoes.feedback.desenhar`.
  - `DelegadoLocalizacaoFeedback extends LocalizationsDelegate<FeedbackLocalizations>`: constante `instancia`, `isSupported(_) => true`, `load(Locale locale)` resolvendo `IdiomaApp.tentarDeLocale(locale) ?? IdiomaApp.ingles` → `SynchronousFuture<FeedbackLocalizations>(LocalizacoesFeedbackAresta(idioma.appLocale.translations))` (acesso `O(1)` ao cache de `LocaleSettings.instance.getTranslations`, zero alocação de árvore de 788 strings na UI thread), `shouldReload(_) => false`.
- Remove integralmente o getter legado `IdiomaApp.localeFeedbackCompativel` de `frontend/lib/idioma/catalogo_idiomas_app.dart` (corte limpo `AGENTS.md` Princípio VIII).
- Atualiza todas as 4 montagens raiz de `BetterFeedback` (`frontend/lib/main.dart`, `frontend/lib/services/smoke_ci/main_smoke_ci.dart`, `frontend/test/services/smoke_ci/executor_jornada_smoke_test.dart` e `frontend/test/caos/fabrica_dataset_caos.dart`) para usar:
  ```dart
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    DelegadoLocalizacaoFeedback.instancia,
  ],
  localeOverride: idiomaAtual.locale,
  ```

### 2. Reação em Runtime a `didChangeLocales` (Android 13+ Per-App Language com `FlutterEngine` Viva)
- Em `frontend/lib/idioma/controlador_idioma_app.dart`:
  - Rastreia internamente `bool _possuiPreferenciaExplicita = false`:
    - `carregarDoDisco`: marca `_possuiPreferenciaExplicita = IdiomaApp.tentarDeCodigoIso(codigoSalvo) != null`;
    - `definirIdioma`: marca `_possuiPreferenciaExplicita = true`;
    - `restaurarPadraoEmMemoria`: redefine `_possuiPreferenciaExplicita = false` e volta para `IdiomaApp.portugues`.
  - Expõe `void sincronizarComLocalesSistema(List<Locale>? localesSistema)`:
    - Operação síncrona `O(1)` sem I/O de disco: se `_possuiPreferenciaExplicita` for `true`, não sobrescreve a escolha explícita do usuário; caso contrário, resolve `IdiomaApp.resolverParaColdStart(codigoPersistido: null, localesSistema: localesSistema ?? const <Locale>[])` e aplica via `_aplicarIdiomaEmMemoria(resolvido)`.
- Em `frontend/lib/main.dart` (`_MyAppState`, que já implementa `WidgetsBindingObserver`):
  - Sobrescreve `@override void didChangeLocales(List<Locale>? locales)` delegando diretamente para `ControladorIdiomaApp.instancia.sincronizarComLocalesSistema(locales)`.

### 3. Envio Fail-Fast de `data.idioma_preferido` em `POST /auth/v1/otp`, Fakes e Smoke CI
- Em `ClienteSupabaseAutenticacao.solicitarCodigoOtpEmail`:
  - Recebe `required String idiomaPreferido` e valida em modo **Fail-Fast** via `normalizarIdiomaPreferido(idiomaPreferido)!` de `aresta_api/openapi/generated/dart/identidade_perfil.dart` (lança `ArgumentError` imediatamente se vazio ou malformado — sem ramo silencioso `: null` e garantindo 100% de cobertura de linhas e branches):
    ```dart
    final idiomaNormalizado = normalizarIdiomaPreferido(idiomaPreferido)!;
    final payload = RequisicaoOtpEmailAuth(
      email: email.trim(),
      createUser: true,
      data: DadosOtpEmailAuth(idiomaPreferido: idiomaNormalizado),
    );
    ```
- Em `ServicoAutenticacaoLocal.solicitarCodigoOtpEmail`:
  - Reutiliza diretamente `_codigoIdiomaNormalizadoAtual()!` (que já chama `normalizarIdiomaPreferido(_obterCodigoIdiomaAtual())`, lendo `ControladorIdiomaApp.instancia.idiomaAtual.codigoBcp47` em produção) e repassa `idiomaPreferido: idiomaAtivo` a `_clienteSupabase.solicitarCodigoOtpEmail(...)` (sem fallback silencioso nem ramos mortos).
- Fronteiras de teste e Smoke CI ponta a ponta:
  - `frontend/test/fakes/backend_auth_http_fake.dart` (+ `backend_auth_http_fake_test.dart`): registra `idiomasOtpSolicitados` / `ultimoIdiomaOtpSolicitado` no `POST /auth/v1/otp` e propaga `idioma_preferido` para `user.user_metadata` na resposta de `POST /auth/v1/verify` (espelhando o comportamento real do GoTrue).
  - `frontend/test/fakes/fabrica_servicos_reais_teste.dart`: em `criarAutenticacaoRealTeste`, remove o override fixo `obterCodigoIdiomaAtual ?? () => 'pt-BR'` passando `obterCodigoIdiomaAtual: obterCodigoIdiomaAtual` (preservando o default de produção `ControladorIdiomaApp.instancia.idiomaAtual.codigoBcp47`).
  - `frontend/tool/release_tools/servidor_smoke_ci.dart`: registra `(corpo['data'] as Map<String, dynamic>?)?['idioma_preferido']` em `_idiomasOtpSolicitados` no `POST /auth/v1/otp` e expõe `idiomas_otp_solicitados` na rota real `GET /__smoke__/estado-exclusao` (`servidor_smoke_ci.dart:657`).
  - `frontend/lib/services/smoke_ci/etapas_conta_e_catalogo_smoke.dart`: na jornada real `executarConfiguracoesOtpClubeEOutboxIsolado`, executa a etapa **4a** (cancelamento de onboarding OTP) com idioma **`en`** ativo após a troca em Configurações, volta para **`pt`** antes da etapa **4b** (conclusão do onboarding OTP com clube CBME), e asserta em `GET /__smoke__/estado-exclusao` que `idiomas_otp_solicitados` recebeu exatamente `['en']` após 4a e `['en', 'pt-BR']` após 4b — comprovando a integração ponta a ponta no APK/Simulator compilado!

### 4. Android 13+ `android:localeConfig`, Paridade Arquitetural e Documentação
- Cria `frontend/android/app/src/main/res/xml/locales_config.xml` declarando as 9 tags BCP 47 oficiais (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`).
- Adiciona `android:localeConfig="@xml/locales_config"` ao elemento `<application>` em `frontend/android/app/src/main/AndroidManifest.xml`.
- Adiciona validação de paridade 1:1 contra `catalogoIdiomasOficiaisAresta` em `frontend/test/architecture/android_manifest_test.dart` (traduzindo o bloco inicial legado em inglês pela Regra do Escoteiro) e `frontend/test/idioma/catalogo_idiomas_app_test.dart`.
- Atualiza `frontend/lib/idioma/README.md` (documentando `delegado_localizacao_feedback.dart` e `didChangeLocales`) e `frontend/lib/services/README.md` (documentando `data.idioma_preferido` em `/auth/v1/otp`).

## Matriz de Integração Transversal

| Dimensão do Repositório | Impacto / Integração | Verificação |
|---|---|---|
| **Árvore raiz (`main.dart`), `BetterFeedback`, `didChangeLocales` e Voltar do SO** | `BetterFeedback` usa `DelegadoLocalizacaoFeedback.instancia` (cache `O(1)` via `appLocale.translations`) + `localeOverride: idiomaAtual.locale`, mantendo intactos `customFeedbackBuilder`, `GerenciadorFeedbackSheet` e `didPopRoute`; `_MyAppState.didChangeLocales` encaminha mudanças de idioma do Android 13+ em `O(1)` para `ControladorIdiomaApp` preservando preferência explícita. | `delegado_localizacao_feedback_test.dart` (incluindo `BetterFeedback.of(ctx).show` real em `it`/`nl`/`ar`), `controlador_idioma_app_test.dart`, `main_test.dart`, `conformidade_feedback_e_fechamento_ios_test.dart` |
| **Autenticação OTP e Jornada E2E de Login (`LoginPage`, `LoginViewModel`, `ServicoAutenticacaoLocal`, `BackendAuthHttpFake`)** | `LoginViewModel` mantém a assinatura limpa; `ServicoAutenticacaoLocal` injeta `_codigoIdiomaNormalizadoAtual()!` (lendo `ControladorIdiomaApp`) em `ClienteSupabaseAutenticacao.solicitarCodigoOtpEmail` (Fail-Fast via `normalizarIdiomaPreferido`); `BackendAuthHttpFake` e `criarAutenticacaoRealTeste` espelham fielmente o contrato GoTrue + default de produção. | `cliente_supabase_autenticacao_test.dart`, `servico_autenticacao_test.dart`, `backend_auth_http_fake_test.dart`, `login_test.dart` (jornada E2E `LoginPage` em idioma não-PT como `ja`/`ar`/`it`) |
| **Internacionalização, RTL e Orçamento de Meio Frame (`< 4 ms` / `< 8 ms`)** | `DelegadoLocalizacaoFeedback.load` (`appLocale.translations`) e `sincronizarComLocalesSistema` são `O(1)` em memória sem I/O; zero `letterSpacing`, zero violações RTL. Sem processamento sobre coleções grandes na UI (**validação anti-flaky de escala: N/A justificado**). | `paridade_i18n_test.dart`, `proibicao_letter_spacing_test.dart`, `rtl_direcionalidade_test.dart` |
| **Robô Caótico (`frontend/test/caos/fabrica_dataset_caos.dart`)** | Atualizado para montar `BetterFeedback` com `DelegadoLocalizacaoFeedback.instancia` e `localeOverride: idiomaAtual.locale`, exercitando os 9 idiomas (inclusive `it` e `nl`) durante exploração caótica. | `fabrica_dataset_caos_test.dart` |
| **Smoke Test Pós-Build (`main_smoke_ci.dart`, `etapas_conta_e_catalogo_smoke.dart`, `executor_jornada_smoke_test.dart`, `servidor_smoke_ci.dart`)** | `main_smoke_ci.dart` e `executor_jornada_smoke_test.dart` usam `DelegadoLocalizacaoFeedback.instancia`; `servidor_smoke_ci.dart` expõe `idiomas_otp_solicitados` em `GET /__smoke__/estado-exclusao` e `EtapasContaECatalogoSmoke` valida `['en', 'pt-BR']` ponta a ponta na jornada real de UI. | `executor_jornada_smoke_test.dart`, `servidor_smoke_ci_test.dart` |
| **Manifesto Nativo Android (`AndroidManifest.xml`, `res/xml/locales_config.xml`)** | Declaração nativa de preferências de idioma por aplicativo no Android 13+ sem alterar `allowBackup`, `supportsRtl`, `enableOnBackInvokedCallback="false"`, `configChanges` ou `intent-filter`s de App Links. | `android_manifest_test.dart` |
| **Contratos `aresta_api`, Cobertura 100% e Documentação** | Submódulo `frontend/lib/aresta_api` no commit do PR 1 (`aresta-climb/aresta_api#66`); gate exato de CI `flutter analyze --fatal-infos --fatal-warnings` + `dart run tool/coverage_report.dart --minimo=100`; `README.md`s atualizados. | `fronteiras_contratos_aresta_api_test.dart`, `flutter analyze --fatal-infos --fatal-warnings`, `dart run tool/coverage_report.dart --minimo=100` |
