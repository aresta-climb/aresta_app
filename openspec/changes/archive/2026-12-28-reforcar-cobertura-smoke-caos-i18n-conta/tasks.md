# Tasks

## 1. Chaves Estáveis de UI (`ValueKey`) e Overflow i18n/RTL em Telas de Conta

- [x] 1.1 Adicionar `ValueKey`s estáveis (`checkbox_aceite_termos`, `btn_aceitar_termos` em `frontend/lib/pages/termos_de_uso.dart` e `chip_estilo_ascensao_<estilo>` em `frontend/lib/widgets/caderneta/controles_formulario_cadena.dart`) e verificar com `flutter test test/pages/termos_de_uso_test.dart test/widgets/caderneta/controles_formulario_cadena_test.dart`
- [x] 1.2 Expandir `frontend/test/integration/i18n_layout_overflow_smoke_test.dart` para validar renderização sem overflow e direcionalidade RTL em `360×800` (`ar`, `de`, `ja`) para `LoginPage` (iOS + etapa OTP), `HubPerfilCadernetaPage`, `CadernetaPage` (com *Meus Alertas* e histórico), `PaginaExcluirConta`, `PaginaContaExclusaoAgendada` e `MapaGlobalPage` clássico, verificando com `flutter test test/integration/i18n_layout_overflow_smoke_test.dart`

## 2. Blindagem do Robô Caótico (`test/caos/`)

- [x] 2.1 Evoluir `frontend/test/caos/fabrica_dataset_caos.dart` e `fabrica_dataset_caos_test.dart` para envolver a raiz com `PortaoContaExclusaoAgendada`, suportar `TermsOfUsePage` (`seed % 13 == 0`), carência de exclusão (`seed % 11 == 0`), alternância de `ControladorExploracaoClimaBeta` (`seed % 4 == 0`), limpador de interações e pontos de partida `HubPerfilCadernetaPage`, `SettingsPage` e `MapaGlobalPage`, verificando com `flutter test test/caos/fabrica_dataset_caos_test.dart`
- [x] 2.2 Evoluir `frontend/test/caos/motor_robo_caotico.dart` e `motor_robo_caotico_test.dart` com passos elementares compatíveis com `ddmin` para `TermsOfUsePage` e `PaginaExcluirConta` (incluindo `'Escalador Caos'` em `_entradasTextoFuzz`) e marcos `portaoCarenciaVisitado` e `termosAceitos` em `MetricasCoberturaCampanha`, verificando com `flutter test test/caos/motor_robo_caotico_test.dart test/caos/regressao_caminhos_test.dart`

## 3. Expansão do Smoke Test Pós-Build e `ServidorSmokeCi`

- [x] 3.1 Evoluir `frontend/tool/release_tools/servidor_smoke_ci.dart`, `smoke_test_pacote.dart` e seus testes espelhados (`servidor_smoke_ci_test.dart`, `smoke_test_pacote_test.dart`) para suportar identidades separadas OTP vs. Google (isolamento de outbox), semeadura de 2 votos de grau de terceiros (quórum 2/3 → 3/3), estado de perfis/clube/avatar R2 e `timeoutJornada` de `210s`, verificando com `flutter test test/tool/release_tools/servidor_smoke_ci_test.dart test/tool/release_tools/smoke_test_pacote_test.dart`
- [x] 3.2 Evoluir `frontend/lib/services/smoke_ci/main_smoke_ci.dart`, `executor_jornada_smoke.dart`, `verificador_invariantes_servidor_smoke.dart` (e helpers coesos se necessário, com espelhamento 1:1 em `test/services/smoke_ci/`) para exercitar na UI real: aceite de `TermsOfUsePage` com troca de idioma, *Explorar clássico* + *Mapa Global clássico* + ausência de umidade no pico antes do switch beta, cancelamento de onboarding + clube, isolamento multiusuário offline OTP→Google, retorno contextual da `ViaPage`, `DELETE` de avatar no R2, *Tentativa* sem voto + quórum 2/3→3/3 + CRUD de cadena e saída offline no portão de carência; atualizar `frontend/lib/services/smoke_ci/README.md` e verificar com `flutter test test/services/smoke_ci/`

## 4. Validação Integral (Analyze, 100% Cobertura e Campanha do Robô Caótico)

- [x] 4.1 Executar `flutter analyze --fatal-infos --fatal-warnings`, `flutter test --coverage`, `dart run tool/coverage_report.dart --minimo=100` e campanha do Robô Caótico (`DURACAO_CAMPANHA_CAOS_SEGUNDOS=65`, `REPORTAR_SENTRY_CAOS=false`) comprovando todos os 7 marcos de cobertura e zero regressões

## Workflow follow-up

- Sincronizar delta specs e arquivar a change `reforcar-cobertura-smoke-caos-i18n-conta` via `/openspec-archive-change`.
- Commitar com DCO (`git commit -s`), publicar PR com `## Governança PEA` (Dispensa PEA), aguardar CI verde e realizar merge na `main`.
