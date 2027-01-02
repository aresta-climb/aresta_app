# Avaliação Não Invasiva nas Lojas (`lib/services/avaliacao_loja/`)

Implementa o fluxo completo de avaliação não invasiva nas lojas (Google Play e App Store) especificado na **PMA-0056**: fundação de domínio, persistência local, canal nativo próprio, atalhos passivos de UI nos 9 idiomas e ganchos de runtime com proteções contra atrito e contextos especiais.

## Módulos da Fundação

| Arquivo | Responsabilidade |
|---|---|
| `armazenamento_avaliacao_loja.dart` | Persistência local em `SharedPreferences` das 7 chaves de elegibilidade e proteção (datas calendário locais `AAAA-MM-DD` deduplicadas e limitadas a 30 dias para resistir ao `moveTaskToBack` no Android). |
| `formatador_trilha_breadcrumbs.dart` | Formata de forma determinística os últimos eventos de `GravadorBreadcrumbs` em `trilha_acoes` (`<= 100` caracteres, separador `>`, excluindo `acao_avaliacao_loja`). |
| `resolvedor_url_loja.dart` | Fonte única das URLs canônicas da Google Play (`market://` + fallback HTTPS) e App Store (`https://apps.apple.com/app/id6776467893`, validação de hosts Apple HTTPS e `action=write-review`), compartilhada com `VerificadorVersaoAppViewModel`. |
| `canal_avaliacao_loja.dart` | Interface `CanalAvaliacaoLoja` e ponte `MethodChannel('app.escalada.croquis/avaliacao_loja')` (`estaEmAmbienteTeste` e `solicitarAvaliacaoNativa`) ligada a Google Play Review KTX (Android) e StoreKit (iOS 16+ / fallback iOS 15). |
| `orquestrador_avaliacao_loja.dart` | Avalia a regra `OU` (`2+` dias de app e (`2+` cadenas ou `3+` dias de croqui)), compõe `construirContextoAtual` (modo experimental, carência de exclusão e avisos de versão), executa as 9 guardas determinísticas em ordem fixa, coordena abertura manual com silêncio de 365 dias e emite telemetria GA4 + `AppLogger`/Sentry *Fail-Fast*. |

## Pontos de Integração no Aplicativo (UI e Runtime)

| Superfície / Ponto de Integração | Arquivo | Comportamento |
|---|---|---|
| Atalho passivo no Perfil (Seção 2) | `funcoes_hub_perfil_caderneta.dart` + `comunidade_view_model.dart` | Cartão `Key('item_comunidade_avaliar_loja')` com cópia neutra nos 9 idiomas (`comunidade.avaliarLojaTitulo`/`Sub`), `origem: 'comunidade'`, silêncio automático de 365 dias e `SnackBar` em recusa do SO. |
| Atalho passivo no Modal Beta Aberto | `modal_beta_aberto.dart` + `telemetria_ui_view_model.dart` | Botão secundário `Key('btn_avaliar_loja_modal_beta')` (`sistema.avaliarNaLoja`), `origem: 'modal_beta'`, mantém o modal aberto e exibe `SnackBar` em recusa do SO. |
| Dias de uso do app | `main.dart` | `registrarDiaUsoApp()` em `initState`, `_onTermsAccepted`, `onMigrationComplete` e `AppLifecycleState.resumed` (antes de `if (dinamico == null) return;`), apenas após aceite dos Termos e sem migração pendente. |
| Dias de abertura de croqui | `orquestrador_sincronizacao_abertura_view_model.dart` e `localizador_destino_uid.dart` | `registrarDiaUsoCroqui()` em Home, Explorar, Meus Croquis, Busca Global (picos/vias), Deep Links e `AppNav.toViaPorUid` da Caderneta. |
| Gatilho `cadena` | `registro_cadena_view_model.dart` e `modal_registro_cadena.dart` | Incrementa `totalCadenas` apenas para `!editando && isCadena` e dispara `GatilhoAvaliacaoLoja.cadena` imediatamente após `Navigator.pop()` do modal. |
| Gatilho `retorno_croqui` + Guardião | `navegador_arvore.dart` e `wrapper_navegacao_arvore.dart` | Rastreia `TransicaoNavegacaoArvore` (`ehRetornoDeCroquiParaRaiz` via `cragIdAssociado != null` e `interceptadaPorGuardiao`) e dispara `GatilhoAvaliacaoLoja.retornoCroqui` no retorno calmo para tela raiz. |
| Pausa de atrito (14 dias) | `caso_uso_enviar_feedback.dart`, `orquestrador_sincronizacao_abertura_view_model.dart`, `servico_croqui_online.dart`, `executor_isolate_download_croqui.dart`, `sync_service.dart` | Registra `registrarAtrito()` em envio de feedback e em falhas definitivas não-offline (sem disparar para modo offline, cache volátil resgatado ou boot automático). |
| Contexto especial (`modo_especial`) | `verificador_versao_app_view_model.dart`, `editor_croqui.dart`, `repositorio_caderneta.dart` | Bloqueia convites automáticos em modo experimental/Editor Desktop, avisos/bloqueios de versão (`exigeBloqueioDuro \|\| exibirBannerSuave \|\| exibirBannerRecomendado`) e conta em carência de exclusão. |
| Harnesses (E2E, Layout 320 dp/RTL e Smoke CI) | `avaliacao_loja_jornada_e2e_test.dart`, `i18n_layout_overflow_smoke_test.dart`, `etapas_conta_e_catalogo_smoke.dart` | Valida jornada ponta a ponta, layout estreito árabe RTL sem overflow e presença do atalho com silêncio nativo no Smoke CI. |
