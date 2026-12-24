# Módulo `smoke_ci` (`lib/services/smoke_ci/`)

Este diretório contém suporte para os testes automatizados pós-build executados em emulador Android (`x86_64`) e iOS Simulator (`arm64`) no CI antes da publicação nas lojas.

## Cobertura da Jornada UI Real Pós-Build

O módulo `piloto_arvore_ui_smoke.dart` conduz a interface real compilada (`--release --obfuscate` / `--simulator`) por `ValueKey<String>` e `GestureBinding`, enquanto `executor_jornada_smoke.dart` valida contra `ServidorSmokeCi`:

- **Autenticação sem senha, idiomas, foto R2 e carência de exclusão (PEA-0036):** atalho de configurações sem conta a partir da `LoginPage` com alternância de idiomas (`EscopoIdiomaApp`), Magic Code OTP de 6 dígitos (`/auth/v1/otp` e `/auth/v1/verify`), logout via diálogo real, Apple ID OIDC com `nonce` no iOS Simulator (e ocultação do botão no Android), Google OIDC `id_token` com `nonce` em Android e iOS Simulator, seleção determinística de foto e upload WebP no R2 (`DialogoEditarPerfil`), edição de nome esportivo, renovação via `refresh_token`, agendamento de exclusão de conta (carência de 7 dias via `/rest/v1/rpc/agendar_exclusao_minha_conta` + `logout?scope=global`, ocultação das interações do autor e preservação de croquis offline), re-login bloqueado em `PaginaContaExclusaoAgendada`, prova offline em disco com corte real de socket (`/__smoke__/configurar-offline`) + reinicialização/remontagem da árvore raiz com zero escritas indevidas, e cancelamento via `/rest/v1/rpc/cancelar_exclusao_minha_conta` restaurando acesso e caderneta.
- **Interações comunitárias, consenso de grau, mapa interativo e alertas Waze:** abertura de croqui Protobuf v5 com mapa topográfico e snapshots locais de clima/altimetria, navegação na árvore (`Pico` → `Setor` → `Via` → `MapaInterativoPage`), registro de cadena com voto de grau e beta público pelo `ModalRegistroCadena`, voto direto de 1 toque nas pílulas de grau da `ViaPage`, edição e exclusão do comentário publicado pelo autor, reporte de alerta de segurança com retenção offline (`503`) e drenagem posterior para `/rest/v1/fila_interacoes`, edição de alerta pelo autor, resolução com acionamento de *"Desfazer"* na `SnackBarAction`, confirmação (`+1`) na bolha flutuante sobre o `MapaInterativoPage` e gestão/exclusão em *Meus Alertas* na `CadernetaPage`.
- **Sincronização dinâmica de ponta a ponta (PEA-0017):** `ServidorSmokeCi` serve `/v1/indice.binarypb` com `ResumoDinamicoPico.arquivos` (`PREVISAO`) e SHA-256 real mais `/v1/picos/serra_smoke_ci/previsao.binarypb`; `ExecutorJornadaSmoke` valida o ciclo completo contra o servidor loopback real: `HTTP 200` + `ETag`, revalidação `HTTP 304`, propagação reativa para `ServicoClimaAltimetria`, leitura online/cache `obterPrevisaoPico('serra_smoke_ci')`, persistência offline via `downloadCrag` (`<docs>/dinamico/picos/serra_smoke_ci/previsao.binarypb`) e limpeza atômica via `deleteCrag` (`indice_dinamico_e_previsao_validados`).

## Garantias de Isolamento

1. **Ausência nos Binários de Loja (`lib/main.dart`)**:
   - Os pacotes `.aab` e `.ipa` são compilados a partir de `lib/main.dart`, que não importa `lib/services/smoke_ci/` (verificado por `test/architecture/isolamento_smoke_ci_test.dart`).
   - O script `tool/release_tools/auditar_binario_loja.dart` inspeciona `classes*.dex`, `libapp.so`, `Runner` e `App.framework/App` e interrompe a release se encontrar símbolos de smoke.
2. **Restrição Nativa a Emulador e Loopback**:
   - **Android**: `BuildConfig.ARESTA_SMOKE_CI` é `false` por padrão em `build.gradle.kts` e exige hardware virtual (`ranchu`/`goldfish`) e host de loopback (`127.0.0.1`, `localhost`, `10.0.2.2`).
   - **iOS**: Os canais e ganchos em `AppDelegate.swift` são compilados dentro de `#if targetEnvironment(simulator)`, ficando ausentes em builds para dispositivos físicos (`iphoneos`).
3. **Padronização de Rede e Logs**:
   - Usa apenas `ClienteHttpAresta.instancia` para HTTP e `AppLogger.instance` para logs.
