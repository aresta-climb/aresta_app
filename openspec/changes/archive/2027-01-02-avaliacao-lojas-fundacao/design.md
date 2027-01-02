# Design — Fundação da Avaliação Não Invasiva nas Lojas (Fatia 1 — PMA-0056)

## Context

Veja `proposal.md` para a motivação baseada na **PMA-0056** e no Anexo Técnico em `frontend/lib/aresta_api/pmas/anexos/PMA-0056-anexo-tecnico.md`.

No estado atual do `aresta_app` (`origin/main`):
- `RemoteConfigService` já gerencia flags e URLs com defaults offline e validação de domínios HTTPS autorizados, mas: (a) `store_url_ios` ainda possui padrão `""`; (b) `getBool`/`getInt`/`getString` retornam `false`/`0`/`""` com `catch (_) {}` silencioso; e (c) `FirebaseRemoteConfigFake` ainda não implementa `getValue(String)` com `ValueSource`.
- `VerificadorVersaoAppViewModel` mantém `_urlPlayStoreAndroid` hardcoded localmente, tem `catch (_) {}` silencioso em `_carregarPackageInfo` (violação legada a corrigir pela Regra do Escoteiro — Princípio VII) e oculta o botão de atualização quando `store_url_ios` está vazio no iOS.
- `TelemetryService` envia eventos ao Firebase Analytics (GA4, limite de 100 caracteres por valor de parâmetro) e alimenta `GravadorBreadcrumbs.instance` (buffer circular de 50 eventos em memória).
- `AppLogger.logAviso` exige literais constantes em `snake_case` nos parâmetros `origem` e `acao` (validado em CI por `padrao_log_aviso_arquitetura_test.dart`).
- `isolamento_smoke_ci_test.dart` proíbe código em `lib/` fora de `lib/services/smoke_ci/` de referenciar `smoke_ci` ou o canal `app.escalada.croquis/smoke_ci`.
- Tanto `MainActivity.kt` (Android, R8 Full Mode + `DetectorAmbienteAutomacaoLoja`) quanto `AppDelegate.swift` (iOS, SPM puro, deployment target 15.0, `SceneDelegate` + Smoke CI Simulator) já adotam `MethodChannel` próprios sem plugins terceiros.

## Goals / Non-Goals

**Goals:**
- Entregar toda a camada de domínio, persistência local, controle remoto, resolução e abertura unificada de URLs das lojas, telemetria com trilha de breadcrumbs e canal nativo Android/iOS com **100% de cobertura comportamental**, espelhamento 1:1 e zero acoplamento à árvore de widgets (`material.dart`).
- Garantir orçamento de execução `< 4 ms` na UI thread, compatibilidade com `MainActivity.moveTaskToBack(true)` via datas calendário locais (`AAAA-MM-DD`), eliminação dos `catch (_)` nos arquivos tocados (Princípios VII/VIII) e conformidade estrita com todos os testes arquiteturais e de mutação (`--min-score 80`).

**Non-Goals:**
- Integração visual na Seção 2 de `HubPerfilCadernetaPage`, `ModalBetaAberto`, traduções nos 9 idiomas (`slang`), ganchos em `main.dart` / `NavegadorArvore` / `ModalRegistroCadena` / `BetterFeedback` / `SyncService`, jornada E2E de UI e harnesses de Caos/Smoke — tudo isso entra na **Fatia 2** (`feat/pma-0056-avaliacao-lojas-ui-gatilhos`), logo em seguida.

## Decisions

1. **Módulos dedicados sob `frontend/lib/services/avaliacao_loja/` (Library-First, <= 650 linhas, sem `material.dart`)**:
   - `armazenamento_avaliacao_loja.dart`: encapsula leitura/escrita em `SharedPreferences` das 7 chaves da PMA-0056 (`avaliacao_loja_dias_app`, `avaliacao_loja_dias_croqui`, `avaliacao_loja_total_cadenas`, `avaliacao_loja_ultimo_pedido_ms`, `avaliacao_loja_ultima_versao_pedida`, `avaliacao_loja_ultimo_atrito_ms`, `avaliacao_loja_ultimo_clique_manual_ms`), deduplicação/poda em **30 datas locais (`AAAA-MM-DD`)** (constante pública `limiteDiasRetidos = 30`) e captura *Fail-Fast* via `AppLogger.logError` se ocorrer erro de I/O.
   - `formatador_trilha_breadcrumbs.dart`: função pura `formatarTrilhaBreadcrumbs(List<Map<String, dynamic>> breadcrumbs, {int limiteCaracteres = 100})`:
     - Exclui entradas cujo `evento == 'acao_avaliacao_loja'`;
     - Gera token curto sanitizado sem espaços: `evento:acao` quando `parametros['acao']` for `String` não vazia com comprimento sanitizado `<= 32` caracteres (definição explícita de "ação curta"), ou apenas `evento` caso contrário;
     - Concatena de trás para frente com separador `>` enquanto o comprimento total permanecer `<= limiteCaracteres` (se o token mais recente sozinho exceder `limiteCaracteres`, trunca-o para `limiteCaracteres`); retorna `'nenhuma'` quando nenhuma entrada válida restar.
   - `resolvedor_url_loja.dart`: utilitário puro (sem importar `remote_config.dart`, evitando ciclo de importação!) concentrando:
     - `urlPlayStoreMarketAndroid = 'market://details?id=app.escalada.croquis'`
     - `urlPlayStoreHttpsAndroid = 'https://play.google.com/store/apps/details?id=app.escalada.croquis'`
     - `urlAppStoreIosPadrao = 'https://apps.apple.com/app/id6776467893'`
     - `validarUrlAppStoreIos(String? urlBruta)`: valida exclusivamente esquema `https` (sem `userInfo`) nos hosts autorizados `apps.apple.com`, `itunes.apple.com` e `testflight.apple.com`. Retorna `null` se vazia/em branco (sem erro!) ou inválida (para `RemoteConfigService.storeUrlIos` decidir quando reportar ao Sentry — validação em **um único ponto**, sem reporte duplo!).
     - `construirUrlAvaliacaoIos(String urlBaseIos)`: garante o parâmetro de query `action=write-review` via `Uri.replace(queryParameters: ...)` sem duplicar chaves existentes.
     - `abrirLojaExterna({required bool isIOS, required String urlStoreIos, bool paraAvaliacao = false, LancadorUrlExterno? lancador})`: abre `market://` no Android com fallback automático para `urlPlayStoreHttpsAndroid` se o SO retornar `false` ou falhar ao abrir o esquema `market://`; no iOS abre `paraAvaliacao ? construirUrlAvaliacaoIos(urlStoreIos) : urlStoreIos`; reporta qualquer exceção inesperada via `AppLogger.logError` com `StackTrace` e retorna `bool` indicando sucesso. Reutilizado tanto por `VerificadorVersaoAppViewModel.abrirLoja()` quanto por `OrquestradorAvaliacaoLoja.abrirLojaManualmente()`.
   - `canal_avaliacao_loja.dart`: define `StatusAvaliacaoLojaNativa` (`solicitado`, `indisponivel`, `erro`), `ResultadoAvaliacaoLojaNativa` e a interface `CanalAvaliacaoLoja` com **dois** métodos:
     - `Future<bool> estaEmAmbienteTeste()`: consulta o método nativo `'estaEmAmbienteTeste'` no canal `app.escalada.croquis/avaliacao_loja` (cobrindo Android `ARESTA_SMOKE_CI` + `DetectorAmbienteAutomacaoLoja` e iOS Smoke CI Simulator, sem violar `isolamento_smoke_ci_test.dart`!). Em `MissingPluginException`, retorna `false`; em `PlatformException`, reporta via `AppLogger.logError` e retorna `false`.
     - `Future<ResultadoAvaliacaoLojaNativa> solicitarAvaliacaoNativa()`: consulta `'solicitarAvaliacaoNativa'`. Mapeamento determinístico de exceções:
       - `MissingPluginException` → `ResultadoAvaliacaoLojaNativa.indisponivel(codigoErro: 'canal_nao_registrado', mensagemErro: e.message)` (plataforma sem handler nativo, não é crash Sentry);
       - `PlatformException` → `ResultadoAvaliacaoLojaNativa.erro(codigoErro: e.code, mensagemErro: e.message ?? e.code)` (falha nativa real, reportada Fail-Fast ao Sentry pelo orquestrador).
   - `orquestrador_avaliacao_loja.dart`:
     - Define `GatilhoAvaliacaoLoja` (`cadena`, `retornoCroqui`), `MotivoSupressaoAvaliacaoLoja` (`flagDesligada`, `modoEspecial`, `guardiaoSaida`, `posCliqueManual`, `mesmaVersao`, `cooldown`, `atritoRecente`, `offline`), `OrigemAvaliacaoManual` (`comunidade`, `modalBeta`) e **`ContextoAvaliacaoLoja`** (`{bool modoEspecialAtivo = false, bool guardiaoSaidaExibido = false}`) — contrato puro e imutável para a Fatia 2 passar o estado de contexto sem que `lib/services/` importe qualquer ViewModel.
     - Mantém flag de reentrância `_avaliacaoEmAndamento` protegida por `try / finally` (evitando travas presas caso um canal nativo falhe ou seja cancelado).
     - Aceita injeção determinística (com defaults de produção testados via canais padrão/bindings para garantir 100% de cobertura) de: `ArmazenamentoAvaliacaoLoja`, `RemoteConfigService`, `TelemetryService`, `CanalAvaliacaoLoja`, `GravadorBreadcrumbs`, `VerificadorConectividadeAvaliacao`, `ResolvedorVersaoApp`, `LancadorUrlExterno`, relógio (`DateTime Function()`), `isIOS` e `emAmbienteTesteOverride`.

2. **Padrões offline seguros no `RemoteConfigService` e eliminação de `catch (_)` (Regra do Escoteiro)**:
   - Atualizar `FirebaseRemoteConfigFake` (+ `firebase_remote_config_fake_test.dart`) para implementar `RemoteConfigValue getValue(String key)` com `ValueSource.valueRemote` (em `valoresRemotos`), `ValueSource.valueDefault` (em `padroesConfigurados`) e `ValueSource.valueStatic` (chave ausente).
   - Em `RemoteConfigService`:
     - Adicionar as 8 novas chaves + `store_url_ios: ResolvedorUrlLoja.urlAppStoreIosPadrao` em `setDefaults({...})`.
     - Substituir os `catch (_)` de `getBool`, `getInt` e `getString` por `catch (e, stackTrace)` chamando `AppLogger.instance.logError` (Princípios VII e VIII).
     - Criar `_obterBoolComPadrao(String chave, bool padrao)` e `_obterIntComPadrao(String chave, int padrao, {int? tetoMaximo})`:
       - Se `_remoteConfig == null` ou `getValue(chave).source == ValueSource.valueStatic`: retorna `padrao` (sem `logError`) — garantindo que `avaliacaoLojaAtiva == true` e todos os limiares/cooldowns canônicos valham offline e antes de `initialize()`, enquanto `avaliacao_loja_ativa = false` via `valueRemote`/`valueDefault` retorna corretamente `false`!
       - Para inteiros: se o valor retornado for `<= 0`, registra `AppLogger.instance.logAviso(..., origem: 'remote_config', acao: 'parametro_avaliacao_invalido')` e retorna `padrao`; se `tetoMaximo != null` (`30` para `avaliacaoLojaMinDiasApp` e `avaliacaoLojaMinDiasCroqui`), aplica `.clamp(1, tetoMaximo)` para garantir que nunca exija mais dias do que os 30 retidos no armazenamento.
     - Em `storeUrlIos`: se `getString('store_url_ios').trim()` estiver vazio, retorna `ResolvedorUrlLoja.urlAppStoreIosPadrao` **sem** `logError`; se não estiver vazio, valida via `ResolvedorUrlLoja.validarUrlAppStoreIos`: se válido retorna a URL normalizada, se inválido reporta `AppLogger.instance.logError` uma única vez e retorna `ResolvedorUrlLoja.urlAppStoreIosPadrao`.

3. **Ordem estrita e determinística do disparo no `OrquestradorAvaliacaoLoja` (aderente ao Anexo §3 passo 9)**:
   1. Avaliar pré-condição de valor: `diasAppDistintos >= minDiasApp && (totalCadenas >= minCadenas || diasCroquiDistintos >= minDiasCroqui)`. Se `false`, retorna imediatamente sem telemetria.
   2. **Guarda 1 — Ambiente de teste**: checa `emAmbienteTesteOverride ?? await _canal.estaEmAmbienteTeste()`. Se `true`, **aborta silenciosamente** (zero telemetria, zero persistência, zero chamada nativa).
   3. **Guarda 2 — Controle remoto**: se `!avaliacaoLojaAtiva` → emite `suprimido_elegivel` (`flag_desligada`) e retorna.
   4. **Guarda 3 — Contexto especial**: se `contexto.guardiaoSaidaExibido` → `suprimido_elegivel` (`guardiao_saida`); se `contexto.modoEspecialAtivo` → `suprimido_elegivel` (`modo_especial`).
   5. **Guarda 4 — Silêncio pós-clique manual**: se `ultimoCliqueManualMs != null && agoraUtc - ultimoCliqueManual < silencioManualDias` → `suprimido_elegivel` (`pos_clique_manual`).
   6. **Guarda 5 — Trava de mesma versão**: se `bloquearMesmaVersao && ultimaVersaoPedida == versaoAtual` → `suprimido_elegivel` (`mesma_versao`).
   7. **Guarda 6 — Cooldown entre pedidos**: se `ultimoPedidoMs != null && agoraUtc - ultimoPedido < cooldownDias` → `suprimido_elegivel` (`cooldown`).
   8. **Guarda 7 — Pausa de atrito recente**: se `ultimoAtritoMs != null && agoraUtc - ultimoAtrito < cooldownAtritoDias` → `suprimido_elegivel` (`atrito_recente`).
   9. **Guarda 8 — Conectividade ativa**: se `!await _estaOnline()` → `suprimido_elegivel` (`offline`).
   10. **Disparo nativo (Anexo §3 passo 9)**:
       - Monta `trilha_acoes = formatarTrilhaBreadcrumbs(_breadcrumbs.obterBreadcrumbs())`;
       - Registra `AppLogger.instance.logInfo(...)` com gatilho e trilha;
       - Emite GA4 `acao_avaliacao_loja` (`acao: 'solicitar_nativo'`, `gatilho`, `trilha_acoes`, `dias_uso_app`, `dias_croqui`, `total_cadenas`, `versao_app`, `plataforma`);
       - **Persiste `ultimoPedidoMs` (UTC) e `ultimaVersaoPedida` ANTES de invocar `_canal.solicitarAvaliacaoNativa()`** (evitando loop de Sentry/GA4 em falhas nativas persistentes);
       - Invoca `final resultado = await _canal.solicitarAvaliacaoNativa()`:
         - `solicitado` → conclui;
         - `indisponivel` → se `codigoErro == 'ambiente_teste'`, aborta silenciosamente (defesa em profundidade); caso contrário, registra `AppLogger.instance.logAviso(..., origem: 'avaliacao_loja', acao: 'loja_indisponivel')` e emite GA4 `indisponivel_loja`;
         - `erro` → reporta via `AppLogger.instance.logError(..., error: ..., stackTrace: StackTrace.current)`.

4. **Corte limpo e Regra do Escoteiro em `VerificadorVersaoAppViewModel` / `AppVersionChecker`**:
   - `VerificadorVersaoAppViewModel.obterUrlLojaDeFonte` delega a `ResolvedorUrlLoja.obterUrlLoja`, e `abrirLoja()` delega a `ResolvedorUrlLoja.abrirLojaExterna` (ganhando fallback HTTPS no Android + `logError` em exceção).
   - Como Android e iOS passam a ter sempre URL oficial válida, removemos integralmente o getter constante `temUrlLoja` e as ramificações mortas `if (url.isEmpty)` / `if (temUrlLoja)` inalcançáveis em `VerificadorVersaoAppViewModel` e `AppVersionChecker` (corte limpo), ajustando os testes correspondentes.
   - Em `_carregarPackageInfo`, substituir `catch (_) {}` por `on MissingPluginException { /* ambiente sem plugin */ } catch (e, stackTrace) { AppLogger.instance.logError(...); }`.

5. **Ponte nativa Android e iOS com proteção de `MethodChannel.Result` e testes estruturais TDD**:
   - **Android (`build.gradle.kts` + `MainActivity.kt`)**:
     - `implementation("com.google.android.play:review-ktx:2.0.2")`;
     - Em `MainActivity.kt`, registrar `CANAL_AVALIACAO_LOJA = "app.escalada.croquis/avaliacao_loja"` atendendo `"estaEmAmbienteTeste"` e `"solicitarAvaliacaoNativa"`;
     - Proteger a resposta do `MethodChannel.Result` com `AtomicBoolean` para garantir resposta única sem exceção de dupla resposta caso a coroutine conclua próximo ao `onDestroy()`;
     - Checar `ehAmbienteTesteAvaliacaoLoja()` (`BuildConfig.ARESTA_SMOKE_CI || DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja(...)`), depois `GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(this) != ConnectionResult.SUCCESS`, depois `ReviewManagerFactory.create(this)` com `requestReview()` + `launchReview(this, reviewInfo)` mapeando `ReviewException` com `ReviewErrorCode.PLAY_STORE_NOT_FOUND` ou `ReviewErrorCode.INVALID_REQUEST` para `status: "indisponivel"` e demais exceções para `status: "erro"`.
   - **iOS (`AppDelegate.swift`)**:
     - `import StoreKit`;
     - Registrar `FlutterMethodChannel(name: "app.escalada.croquis/avaliacao_loja", ...)` atendendo `"estaEmAmbienteTeste"` e `"solicitarAvaliacaoNativa"`;
     - Bloqueio automático em `#if targetEnvironment(simulator)` quando `obterConfiguracaoSmokeSimulator() != nil`;
     - Localizar `UIWindowScene` em `.foregroundActive`; chamar `if #available(iOS 16.0, *) { AppStore.requestReview(in: scene) } else { SKStoreReviewController.requestReview(in: scene) }` na main queue respondendo `["status": "solicitado"]`, ou `["status": "indisponivel", "codigoErro": "cena_indisponivel"]` se ausente.
   - **Teste arquitetural TDD (`frontend/test/architecture/canal_avaliacao_loja_nativo_test.dart`)**: escrito **antes** (Red → Green) verificando `build.gradle.kts`, `MainActivity.kt` e `AppDelegate.swift`.

## Matriz de Integração Transversal

| Dimensão / Módulo Existente | Como esta Fatia 1 se integra | Onde é verificado |
|---|---|---|
| `RemoteConfigService` (`remote_config.dart`) + `FirebaseRemoteConfigFake` | Adiciona `getValue`/`ValueSource` ao Fake, 8 chaves + `store_url_ios` padrão oficial em `setDefaults`, getters com fallback offline seguro (teto 30d nos dias) e reporte de erro em vez de `catch (_)` | `remote_config_test.dart`, `firebase_remote_config_fake_test.dart`, `fabrica_servicos_reais_teste_test.dart` |
| `VerificadorVersaoAppViewModel` & `AppVersionChecker` | Reutiliza `ResolvedorUrlLoja` (URL canônica Android/iOS + abertura com fallback HTTPS Android e `logError`), remove ramificações mortas de URL vazia e troca `catch (_)` por `MissingPluginException` + `logError` | `verificador_versao_app_view_model_test.dart` + `verificador_versao_app_test.dart` |
| `TelemetryService`, `ConstrutorParametrosTelemetria` & `TelemetriaServiceFake` | Adiciona `logAcaoAvaliacaoLoja` e `construirAcaoAvaliacaoLoja`; mantém `TelemetriaServiceFake` 100% aderente à interface | `telemetria_test.dart`, `construtor_parametros_telemetria_test.dart`, `telemetria_service_fake_test.dart` |
| `GravadorBreadcrumbs` (`gravador_breadcrumbs.dart`) | Leitura somente-leitura via `obterBreadcrumbs()` no `FormatadorTrilhaBreadcrumbs` (zero mutação, exclusão de `acao_avaliacao_loja`) | `formatador_trilha_breadcrumbs_test.dart` + `orquestrador_avaliacao_loja_test.dart` |
| `AppLogger` + `padrao_log_aviso_arquitetura_test.dart` | `logInfo` no disparo, `logAviso` com literais `origem: 'avaliacao_loja'`, `acao: 'loja_indisponivel'` e `origem: 'remote_config'`, `acao: 'parametro_avaliacao_invalido'`, `logError` com `StackTrace` em falhas inesperadas | `padrao_log_aviso_arquitetura_test.dart` + `isolamento_logs_arquitetura_test.dart` + `orquestrador_avaliacao_loja_test.dart` |
| `MainActivity.kt`, `build.gradle.kts`, `proguard-rules.pro`, `AppDelegate.swift` | Canal `app.escalada.croquis/avaliacao_loja` (`estaEmAmbienteTeste` + `solicitarAvaliacaoNativa`), `play:review-ktx:2.0.2`, `StoreKit` iOS 16+ / iOS 15 fallback, sem tocar `smoke_ci` em Dart | `canal_avaliacao_loja_nativo_test.dart`, `isolamento_smoke_ci_test.dart`, `seguranca_configuracao_nativa_test.dart`, `build_android_gradle_arquitetura_test.dart` |
| `isolamento_mvvm_modulos_test.dart` | Todos os novos módulos `<= 650` linhas, sem `material.dart`, espelhamento 1:1 em `test/` e `CanalAvaliacaoLojaFake` em `test/fakes/` testado 1:1 | `isolamento_mvvm_modulos_test.dart` |
| **Jornada Ponta a Ponta (Fatia 1)** | Teste integrado exercitando `OrquestradorAvaliacaoLoja` real + `ArmazenamentoAvaliacaoLoja` real (`SharedPreferences`) + `RemoteConfigService` real (`FirebaseRemoteConfigFake`) + `TelemetryService` real (`FirebaseAnalyticsFake`) + `GravadorBreadcrumbs` real + `ResolvedorUrlLoja` (`PlataformaLancadorUrlFake`) + `CanalAvaliacaoLojaFake` através de múltiplos dias locais, atrito, clique manual, troca de versão e disparo nativo | `test/services/avaliacao_loja/orquestrador_avaliacao_loja_test.dart` |
| **Escala / Caos / Smoke CI** | Escala de UI: `N/A` na Fatia 1 (sem coleções em UI; listas de datas podadas em 30 entradas `< 1 ms`). Caos/Smoke: detecção nativa real via `estaEmAmbienteTeste` (Test Lab, Play sandbox, Android Smoke CI e iOS Smoke Simulator) pronta nesta fatia; integração nos harnesses de UI do Robô Caótico e Smoke CI entra na **Fatia 2**. | `canal_avaliacao_loja_nativo_test.dart`, `canal_avaliacao_loja_test.dart` + Fatia 2 |

## Risks / Trade-offs

- **[Mudança do default de `storeUrlIos` de `""` para a URL oficial da App Store]** → Atualizar testes legados (`remote_config_test.dart`, `verificador_versao_app_view_model_test.dart`, `verificador_versao_app_test.dart`, `fabrica_servicos_reais_teste.dart`) mantendo validação de domínio Apple HTTPS em ponto único e cobertura 100% sem ramificações mortas.
- **[Volume de `suprimido_elegivel` durante cooldown de 120 dias]** → Segue fielmente o Anexo Técnico da `PMA-0056`; caso o volume no GA4 se mostre alto em produção, uma futura melhoria pode deduplicar por dia local sem quebrar o contrato do evento.
- **[Mutation Testing no CI (`--min-score 80`)]** → Escrever testes comportamentais cobrindo limites exatos de todos os operadores (`>=`, `<`, `<=`, clamping em 30, precedência entre guardas, fallback HTTPS e exceções) e executar `auditor_mutacao.dart` localmente antes do Portão 2.
- **[Deprecation warning de `SKStoreReviewController` no Xcode 27 / SDK iOS 18+]** → Mantido exclusivamente dentro do `else` de `if #available(iOS 16.0, *)` porque o `IPHONEOS_DEPLOYMENT_TARGET` atual do projeto é `15.0`; assim que o target mínimo subir para `16.0`, o ramo `else` poderá ser removido em corte limpo.
