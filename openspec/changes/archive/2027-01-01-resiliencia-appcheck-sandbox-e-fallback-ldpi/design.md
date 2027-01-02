# Design

## Context

Veja `proposal.md` (seção *Why*) para o diagnóstico completo das issues `#156` e `#20`. O aplicativo já realiza o pré-aquecimento não bloqueante do App Check na abertura (`MyApp.initState`), consulta apenas o bit local `app_check_ultima_execucao_falhou` na UI (`SubmitFeedbackUseCase`) e envia avisos estruturados (`AppLogger.logAviso`) como eventos `aviso_operacional` ao GA4 (`TelemetryService`). As lacunas remanescentes são pontuais e distribuídas em três camadas: detecção nativa Android de ambientes automatizados de loja, classificação de `403 App attestation failed.` no `AppCheckService` e presença de fallbacks base em `res/drawable/` para densidade `ldpi` sob Split APKs.

## Goals / Non-Goals

**Goals:**
- Identificar deterministicamente tanto o Firebase Test Lab/Smoke CI (`firebase.test.lab == "true"`) quanto a sandbox interna de análise dinâmica da Google Play (`OnePlus8Pro` `QKR1.191246.002`) sem falsos positivos em celulares reais, testando a regra em JUnit puro no Android.
- Separar no `AppCheckService` erros de recusa de atestação do dispositivo (`App attestation failed` → `naoAtestado` + `logAviso` no GA4) de erros reais de serviço/configuração/timeout (`Permission denied on the service`, `400`, `5xx`, `TimeoutException`, `Too many attempts` → `erroInesperado` + `logError` no Sentry).
- Garantir documentação clara em `docs/` para inspeção dos avisos operacionais (`aviso_operacional`) no GA4.
- Eliminar a ausência de drawables base para `ldpi` (`106 dpi`) em `res/drawable/` mantendo `isShrinkResources = true` e protegendo contra regressão via teste arquitetural em `frontend/test/architecture/`.

**Non-Goals:**
- Não construir um provedor customizado de Play Integrity (`decodeIntegrityToken`) em `aresta_backend` (desproporcional, pois o App Check protege apenas o envio de feedback e exigiria PMA).
- Não desativar `isShrinkResources = true` nem `android.r8.optimizedResourceShrinking=true`.
- Não alterar a configuração da tela *Proteção automática de integridade* no Google Play Console via código (ação exclusivamente operacional no painel do Google Play).

## Decisions

### 1. Extração de detector puro em Kotlin (`DetectorAmbienteAutomacaoLoja.kt`)
- **Decisão:** Extrair uma função pura em `frontend/android/app/src/main/kotlin/app/escalada/croquis/DetectorAmbienteAutomacaoLoja.kt` recebendo `(flagFirebaseTestLab: String?, versaoKernel: String?, abisSuportadas: Array<String>)` e invocada pelo handler `estaEmFirebaseTestLab` em `MainActivity.kt` (lendo `Settings.System("firebase.test.lab")`, `/proc/version` com fallback para `System.getProperty("os.version")` e `Build.SUPPORTED_ABIS`).
- **Critério de detecção da sandbox Google Play:** retornar `true` quando:
  1. `"true".equals(flagFirebaseTestLab, ignoreCase = true)`, **ou**
  2. `versaoKernel` contém simultaneamente `android-build@` e `.mtv.corp.google.com` (assinatura de kernel compilado na infraestrutura interna do Google em Mountain View) **e** `abisSuportadas` contém `x86_64` ou `x86`.
- **Alternativas consideradas:**
  - *Detectar apenas por `Build.MODEL == "OnePlus8Pro"` ou `Build.ID == "QKR1.191246.002"`*: rejeitada por ser frágil caso o Google troque o modelo spoofado ou haja risco teórico de colisão com um OnePlus 8 Pro real rodando Android 11.
  - *Detectar apenas por `x86_64`*: rejeitada pois classificaria Chromebooks comerciais como robô de loja.
  - *Exigir conjuntamente kernel interno Google + ABI x86/x86_64*: zero chance de falso positivo em smartphones comerciais ou Chromebooks, resiliente mesmo se o modelo spoofado mudar, e 100% testável em JUnit puro (`DetectorAmbienteAutomacaoLojaTest.kt`).
- **Impacto na interface Dart:** o nome do método no `MethodChannel` (`estaEmFirebaseTestLab`) e o fluxo de `ContextoBootstrapApp.emRoboLoja` permanecem intactos, evitando quebras em testes existentes; apenas a docstring de `detectarExecucaoFirebaseTestLab` em `inicializacao_app.dart` é atualizada.

### 2. Reclassificação cirúrgica de `App attestation failed.` em `validador_app.dart`
- **Decisão:** Em `AppCheckService._executarObtencaoToken`, após `_ehDispositivoOfflineConfirmado(e)` e `_ehPlataformaSemSuporteAtestacao(e)`, tratar `_ehRecusaExplicitaAtestacao(e)` (`app attestation failed`, `attestation_failed`, `app_not_installed`) retornando `ResultadoTokenAppCheck.naoAtestado(motivo: 'atestacao_recusada')`, persistindo `chaveUltimaFalhaAtestacao = true` e emitindo `AppLogger.instance.logAviso('AppCheck atestação recusada: $e', origem: 'app_check', acao: 'atestacao_recusada')` — encerrando o `catch` antes de `logError`.
- **Por que manter `acao` distinta (`atestacao_recusada` vs `dispositivo_sem_suporte`):** permite separar claramente no GA4 dispositivos sem Play Services (`dispositivo_sem_suporte`) de dispositivos cujo hardware/ROM/assinatura reprovou a atestação (`atestacao_recusada`), facilitando detectar qualquer pico anômalo (~100% de uma release) que indicaria regressão de assinatura/configuração nossa.
- **Alternativas consideradas:**
  - *Heurística nativa de `installSourceInfo` + SHA-256 no celular para enviar `logError` quando instalado pela Play Store*: rejeitada porque usuários reais com LineageOS/root que baixam pela Play Store (permitido intencionalmente pela ausência de trava `MEETS_DEVICE_INTEGRITY` na vitrine) continuariam disparando `logError` falso-positivo no Sentry.
  - *Manter `logError` no Sentry com Metric Alert*: rejeitada porque o usuário optou explicitamente por `logAviso` no GA4 + `SnackBar` orientativo no feedback para falhas de integridade do aparelho, reservando o Sentry para erros de implementação/serviço.

### 3. Documentação operacional de consulta ao GA4 em `docs/`
- **Decisão:** Adicionar uma seção dedicada em `docs/guia_configuracao_observabilidade_e_alertas.md` documentando o evento `aviso_operacional` (parâmetros `origem`, `acao`, `detalhe`, dimensões personalizadas no GA4 e tabela de pares críticos de `app_check` como `dispositivo_offline`, `dispositivo_sem_suporte` e `atestacao_recusada`), incluindo o roteiro prático de filtragem no painel do Google Analytics 4.

### 4. Fallbacks base em `res/drawable/` + teste arquitetural
- **Decisão:** Copiar os 4 PNGs de `frontend/android/app/src/main/res/drawable-mdpi/` (`ic_launcher_background.png`, `ic_launcher_foreground.png`, `splash.png` e `android12splash.png`, ~139 KB no total) para `frontend/android/app/src/main/res/drawable/` e adicionar teste arquitetural em `frontend/test/architecture/android_manifest_test.dart` (ou novo arquivo dedicado em `frontend/test/architecture/`) verificando que toda referência `@drawable/<nome>` presente em `mipmap-anydpi-v26/`, `drawable/`, `drawable-v21/` e `values*/styles.xml` exista em `res/drawable/` (seja `.xml`, `.png` ou `.webp`).
- **Racional:** garante que `base-master.apk` carregue sempre o fallback base em qualquer combinação de Split APKs e densidades (incluindo `ldpi` / `106 dpi`), mantendo `isShrinkResources = true` e impedindo regressões futuras quando splash ou ícones forem regenerados.

## Risks / Trade-offs

- **Risco:** uma regressão futura no SHA-256 cadastrado no Firebase Console geraria `403 App attestation failed.`, que passaria a ir para o GA4 (`aviso_operacional`) em vez de abrir issue imediata no Sentry.
  → **Mitigação:** com Google Play App Signing a chave final da loja é fixa; todos os outros erros de configuração/API (`Permission denied on the service`, `400`, `5xx`, `TimeoutException`, erro na Edge Function `app-feedback`) continuam como `logError` no Sentry; e a documentação em `docs/` registra como monitorar picos de `app_check/atestacao_recusada` no GA4 e no painel do Firebase App Check.
- **Risco:** leitura de `/proc/version` em dispositivos Android com restrição SELinux mais rígida poderia lançar `SecurityException`/`IOException`.
  → **Mitigação:** encapsular a leitura de `/proc/version` em `runCatching` com fallback para `System.getProperty("os.version")`, garantindo degradação segura para `false` sem nunca bloquear o boot.
- **Risco:** aumento marginal no tamanho do `base-master.apk` pelos 4 PNGs `mdpi` (~139 KB).
  → **Mitigação:** impacto insignificante (<0,4% do AAB) e totalmente compatível com `isShrinkResources = true`.
