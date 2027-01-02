# Proposal

## Why

A **PMA-0056** (*Avaliação Não Invasiva do Aplicativo nas Lojas*, aprovada e integrada na `main` em `frontend/lib/aresta_api/pmas/PMA-0056-avaliacao-lojas-nao-invasiva.md`) define uma estratégia em duas camadas (atalhos passivos sob demanda e convite nativo oportuno) para incentivar avaliações orgânicas do Aresta Climb na Google Play e na App Store sem interromper escaladores e em total conformidade com as políticas das lojas (zero *review gating*, zero pré-pergunta, operação 100% offline).

Esta mudança (**Fatia 1 de 2**) estabelece toda a fundação de domínio, persistência local por data calendário, resolução canônica de URLs das lojas, controle remoto, telemetria com trilha compacta de breadcrumbs e ponte nativa Android/iOS, preparando a base coesa e 100% testada antes da integração nas superfícies de UI, 9 idiomas e gatilhos da navegação (**Fatia 2**).

## What Changes

- **Persistência local por data calendário (`ArmazenamentoAvaliacaoLoja`)**: armazena em `SharedPreferences` os conjuntos deduplicados de datas locais (`AAAA-MM-DD`, limitados aos últimos 30 dias distintos) de uso do app e abertura de croquis, total acumulado de novas cadenas concluídas, timestamp e versão do último pedido nativo, timestamp do último atrito e timestamp do último clique manual — resistente ao `moveTaskToBack` no Android.
- **Formatador determinístico de trilha de breadcrumbs (`FormatadorTrilhaBreadcrumbs`)**: extrai do `GravadorBreadcrumbs` uma trilha resumida das ações recentes anteriores ao disparo (`<= 100` caracteres, separador `>`), excluindo o próprio evento `acao_avaliacao_loja`.
- **Resolução unificada de URLs das lojas (`ResolvedorUrlLoja`)**: centraliza as URLs canônicas da Google Play (`market://details?id=app.escalada.croquis` com fallback HTTPS) e da App Store (`https://apps.apple.com/app/id6776467893`, com sobrescrita remota via `store_url_ios` validada em domínios Apple HTTPS e suporte a `action=write-review`), reutilizada pelo `VerificadorVersaoAppViewModel` (eliminando duplicação de constantes e ramificações inalcançáveis de URL vazia no iOS).
- **Parâmetros no `RemoteConfigService`**: registra os 8 novos parâmetros da `PMA-0056` (`avaliacao_loja_ativa = true`, limiares e cooldowns) e atualiza `store_url_ios` para o padrão oficial offline `"https://apps.apple.com/app/id6776467893"` (sobrescritível remotamente apenas para hosts Apple HTTPS autorizados).
- **Telemetria (`TelemetryService` + `ConstrutorParametrosTelemetria` + `TelemetriaServiceFake`)**: adiciona o evento `acao_avaliacao_loja` cobrindo `solicitar_nativo`, `abrir_loja_manual`, `indisponivel_loja` e `suprimido_elegivel` (este último exclusivamente para escaladores já elegíveis).
- **Canal nativo próprio (`app.escalada.croquis/avaliacao_loja`)**:
  - Interface e implementação `CanalAvaliacaoLoja` no Dart + `CanalAvaliacaoLojaFake` (`test-only`, testado 1:1);
  - **Android (`build.gradle.kts` + `MainActivity.kt`)**: integra `com.google.android.play:review-ktx:2.0.2`, bloqueia automaticamente em `ARESTA_SMOKE_CI` e ambientes detectados por `DetectorAmbienteAutomacaoLoja` (Firebase Test Lab / pré-lançamento Google Play) e classifica indisponibilidade da Play Store sem lançar exceções para o usuário;
  - **iOS (`AppDelegate.swift`)**: integra `StoreKit` nativo (mantendo SPM puro) com `AppStore.requestReview(in:)` no iOS 16+ e fallback `SKStoreReviewController.requestReview(in:)` no iOS 15, bloqueando automaticamente no Smoke CI Simulator.
- **Orquestrador de elegibilidade e guardas (`OrquestradorAvaliacaoLoja`)**: implementa a regra `OU` (`>= 2` dias de app E (`>= 2` cadenas OU `>= 3` dias de croqui)), as 9 guardas em ordem determinística, registro de clique manual com abertura direta da loja (com fallback navegador Android) e observabilidade no `AppLogger`/Sentry (*Fail-Fast* apenas em falhas inesperadas).

## Capabilities

### New Capabilities
- `avaliacao-lojas-nao-invasiva`: Fundação de avaliação não invasiva nas lojas (persistência local por data, controle remoto, resolução unificada de URLs das lojas, orquestrador de elegibilidade e guardas, canal nativo Android/iOS e telemetria GA4 com trilha compacta de breadcrumbs).

### Modified Capabilities
<!-- Nenhuma spec existente tem seus requisitos modificados nesta fatia (a integração nas telas e gatilhos de navegação entra na Fatia 2). -->

## Impact

- **Repositório**: exclusivamente `aresta_app` (**Contratos `aresta_api`: Nenhum**).
- **Dependência nativa Android**: `com.google.android.play:review-ktx:2.0.2` em `frontend/android/app/build.gradle.kts` (compatível com `minSdk 26`, AGP 9 e R8 Full Mode com `-dontwarn com.google.android.play.core.**` já presente em `proguard-rules.pro`).
- **iOS**: apenas `import StoreKit` do SDK nativo da Apple em `frontend/ios/Runner/AppDelegate.swift` (zero pacote externo, SPM puro preservado).
- **Módulos existentes atualizados**: `remote_config.dart`, `telemetria.dart`, `construtor_parametros_telemetria.dart`, `verificador_versao_app_view_model.dart`, `verificador_versao_app.dart` e respectivos testes + `firebase_remote_config_fake.dart` e `telemetria_service_fake.dart`.
