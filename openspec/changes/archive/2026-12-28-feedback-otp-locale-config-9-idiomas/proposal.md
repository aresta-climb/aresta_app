# Proposta: `DelegadoLocalizacaoFeedback` (9 Idiomas), `data.idioma_preferido` no OTP e `android:localeConfig` (`PMA-0055` — PR 5a)

## Governança PMA
- **PMA aprovada**: `PMA-0055` (`frontend/lib/aresta_api/pmas/PMA-0055-internacionalizacao-web-emails-lojas-ecossistema.md` + `frontend/lib/aresta_api/pmas/anexos/PMA-0055-anexo-tecnico.md`, seção 6 — Fatia PR 5a).
- **Dependência de contrato**: `aresta-climb/aresta_api#66` (`catalogoIdiomasOficiaisAresta` em `idiomas_oficiais.dart` e `DadosOtpEmailAuth` / `RequisicaoOtpEmailAuth.data` em `perfil.dart`).

## Por quê
1. **Paridade real do `BetterFeedback` nos 9 idiomas (corte limpo de `localeFeedbackCompativel`)**: o pacote `feedback: ^3.2.0` não possui tradução nativa para Italiano (`it`) e Holandês (`nl`), obrigando o workaround `IdiomaApp.localeFeedbackCompativel` que exibia a barra de desenho/navegação em inglês nesses dois idiomas. Portando o padrão já validado no `fixalog` (`DelegadoLocalizacaoFeedback` alimentado pelo cache `O(1)` do `slang`), todos os 9 idiomas (incluindo `it` e `nl`) passam a operar nativamente sem alertas em console.
2. **E-mail OTP no idioma ativo do escalador (`PMA-0055` §5)**: no primeiro login por e-mail via `POST /auth/v1/otp`, o usuário ainda não existe em `public.perfis`. Enviar `data: DadosOtpEmailAuth(idiomaPreferido: ...)` validado em modo Fail-Fast com a tag BCP 47 canônica do idioma ativo permite que o Send Email Hook (`enviar-email-auth`) envie o código mágico no idioma escolhido pelo usuário desde o primeiro contato.
3. **Preferências de idioma por aplicativo no Android 13+ (manifesto + runtime)**: declarar `android:localeConfig="@xml/locales_config"` com os 9 locales BCP 47 oficiais permite ao usuário configurar o idioma do Aresta Climb diretamente nas Configurações nativas do Android; e como `MainActivity` preserva a `FlutterEngine` viva em RAM (`android:configChanges="...|locale|layoutDirection|..."` + `moveTaskToBack(true)`), encaminhar `WidgetsBindingObserver.didChangeLocales` para `ControladorIdiomaApp` garante aplicação imediata em runtime sem sobrescrever preferência explícita salva no app.

## O que muda
1. Adicionar as chaves `navegar` e `desenhar` em `frontend/lib/i18n/<locale>/feedback.i18n.yaml` nos 9 idiomas oficiais e recompilar `strings*.g.dart` via `dart run slang`.
2. Criar `frontend/lib/idioma/delegado_localizacao_feedback.dart` (+ teste espelhado 1:1 `frontend/test/idioma/delegado_localizacao_feedback_test.dart` cobrindo inclusive overlay real `BetterFeedback.of(ctx).show`), remover `IdiomaApp.localeFeedbackCompativel` (`catalogo_idiomas_app.dart`), e atualizar `main.dart`, `main_smoke_ci.dart`, `executor_jornada_smoke_test.dart` e `fabrica_dataset_caos.dart` para usar `DelegadoLocalizacaoFeedback.instancia` e `localeOverride: idiomaAtual.locale`.
3. Adicionar reação `O(1)` a `didChangeLocales` em `_MyAppState` (`main.dart`) → `ControladorIdiomaApp.sincronizarComLocalesSistema` (sem I/O de disco e preservando preferência manual explícita), com testes em `controlador_idioma_app_test.dart` e `main_test.dart`.
4. Atualizar `ClienteSupabaseAutenticacao.solicitarCodigoOtpEmail` e `ServicoAutenticacaoLocal.solicitarCodigoOtpEmail` para validar e enviar `data: DadosOtpEmailAuth(idiomaPreferido: ...)` em modo Fail-Fast via `normalizarIdiomaPreferido`, atualizando `BackendAuthHttpFake`, `fabrica_servicos_reais_teste.dart`, `login_test.dart`, `ServidorSmokeCi` (`GET /__smoke__/estado-exclusao`) e a jornada real de UI `EtapasContaECatalogoSmoke`.
5. Criar `frontend/android/app/src/main/res/xml/locales_config.xml` (9 tags BCP 47), referenciar `android:localeConfig="@xml/locales_config"` em `AndroidManifest.xml`, adicionar teste arquitetural de paridade 1:1 contra `catalogoIdiomasOficiaisAresta` em `android_manifest_test.dart` (traduzindo o bloco legado em inglês pela Regra do Escoteiro) e atualizar `frontend/lib/idioma/README.md` e `frontend/lib/services/README.md`.

## Fora de escopo
- Fichas de loja como código (`lojas/metadados/`), `release_notes` JSON estrito e workflow `sincronizar_fichas_lojas.yml` (entregues na fatia empilhada **PR 5b**).
- Alteração nos documentos legais `.md` já existentes em `legal/repo/`.
