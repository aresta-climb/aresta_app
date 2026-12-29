# Proposal

## Why

Antes do corte da versão candidata `0.7.4` (Internal Testing / TestFlight) e da publicação oficial `0.8.0` nas lojas — primeira versão pública com perfis de usuário, caderneta sincronizada, comunidade em borda e exclusão com carência de 7 dias — uma auditoria das três camadas automatizadas revelou lacunas específicas: o teste de overflow i18n/RTL em `360×800` ainda não cobre as telas de conta/exclusão nem o `MapaGlobalPage` clássico; o Robô Caótico não envolve a árvore com `PortaoContaExclusaoAgendada` nem exercita `TermsOfUsePage`, exclusão confirmada ou alternância do modo Explorar clássico vs. Globo/Clima; e o Smoke Test pós-build (Android KVM + iOS Simulator) pula a UI de aceite de Termos de Uso, liga o modo experimental logo no início e deixa sem validação em binário ofuscado pontos como cancelar onboarding, seleção de clube, retorno contextual pós-login, remoção de avatar no R2, tentativa sem voto, quórum mínimo 3/3, CRUD de cadena, troca de conta com outbox offline e saída offline no portão de carência.

> **Governança PEA**: Dispensa PEA — reforço exclusivo de cobertura de testes automatizados (Smoke Pós-Build, Robô Caótico e smoke de overflow i18n/RTL) e adição de 3 `ValueKey`s estáveis em widgets já existentes, sem alteração de comportamento de produto, sem novos recursos e sem mudança em contratos `aresta_api`.

## What Changes

- **Frente 1 — Overflow & RTL i18n nas Telas de Conta e Mapa Clássico (`i18n_layout_overflow_smoke_test.dart`)**:
  - Expandir a matriz de renderização em `360×800` para os idiomas de estresse (`ar` RTL, `de` e `ja`) incluindo `LoginPage` (iOS com botão Apple + etapa OTP com contagem regressiva e banner de erro), `HubPerfilCadernetaPage`, `CadernetaPage` (com resumo, pirâmide, *Meus Alertas* e histórico), `PaginaExcluirConta`, `PaginaContaExclusaoAgendada` e `MapaGlobalPage` clássico.
- **Frente 2 — Blindagem do Robô Caótico (`test/caos/`)**:
  - Envolver a árvore do `AmbienteAppCaos` com `PortaoContaExclusaoAgendada` (com `navigatorKey` dedicado e limpeza de interações conectada ao `ServicoAutenticacaoLocal`), espelhando `main.dart`.
  - Alternar deterministicamente por `seed` o estado inicial de `ControladorExploracaoClimaBeta`, incluir sessões iniciadas em `TermsOfUsePage` (`seed % 13 == 0`) e em carência de exclusão (`seed % 11 == 0`, sincronizado com `BackendAuthHttpFake`), além de novos pontos de partida profundos (`HubPerfilCadernetaPage`, `SettingsPage` e `MapaGlobalPage`).
  - Adicionar sequências elementares determinísticas (compatíveis com o encolhedor `ddmin`) em `MotorRoboCaotico` para atravessar `TermsOfUsePage` e confirmar `PaginaExcluirConta`, além dos novos marcos de cobertura `portaoCarenciaVisitado` e `termosAceitos` em campanhas longas (`>= 60s`).
- **Frente 3 — Expansão do Smoke Pós-Build em Binário Ofuscado (`lib/services/smoke_ci/` + `tool/release_tools/`)**:
  - Adicionar 3 `ValueKey`s estáveis em produção (`checkbox_aceite_termos`, `btn_aceitar_termos` em `termos_de_uso.dart` e `chip_estilo_ascensao_<estilo>` em `controles_formulario_cadena.dart`).
  - Integrar portão real de `TermsOfUsePage` em `main_smoke_ci.dart` (simulando upgrade `kLegalVersion - 1` → `kLegalVersion`), validando troca de idioma e aceite na UI real.
  - Validar o fluxo padrão de produção (**Explorar clássico + Mapa Global clássico + ausência de tarja de umidade no pico**) antes de ativar o switch experimental.
  - Validar em binário ofuscado: cancelamento de onboarding OTP sem perfil órfão, seleção de clube/associação, isolamento de outbox offline na troca de conta entre identidades distintas (OTP Usuário A → Google Usuário B), retorno contextual pós-login vindo da `ViaPage`, remoção de avatar no R2 (*Voltar ao avatar padrão*), registro de **Tentativa** sem voto de grau, transição real do quórum mínimo **2/3 → 3/3** no consenso de grau, edição e exclusão de cadena na `CadernetaPage`, e **Sair da conta** offline no portão de carência antes do cancelamento online.
  - Manter o cancelamento voluntário OAuth nativo fora dos canais nativos de smoke (já coberto por testes unitários/widget e Robô Caótico), preservando a simplicidade de `MainActivity.kt` e `AppDelegate.swift`.
  - Modularizar os novos blocos em helpers coesos e elevar `timeoutJornada` em `smoke_test_pacote.dart` para `210s`.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capability necessária -->

### Modified Capabilities
- `internacionalizacao-ui-global`: Expandir o requisito de renderização sem overflow em `360×800` (`ar` RTL, `de`, `ja`) para cobrir também as telas de conta/exclusão (`LoginPage`, `HubPerfilCadernetaPage`, `CadernetaPage`, `PaginaExcluirConta`, `PaginaContaExclusaoAgendada`) e `MapaGlobalPage` clássico.
- `robo-caotico-testes-exploratorios`: Envolver o ambiente caótico com `PortaoContaExclusaoAgendada` e `TermsOfUsePage` por `seed`, alternar `ControladorExploracaoClimaBeta`, adicionar passos elementares para termos e confirmação de exclusão de conta e incluir novos pontos de partida e marcos de cobertura (`portaoCarenciaVisitado` e `termosAceitos`).
- `smoke-test-pos-build`: Cobrir na jornada pós-build em binário ofuscado o aceite real de `TermsOfUsePage`, o modo padrão *Explorar clássico + Mapa Global clássico + pico sem umidade*, cancelamento de onboarding e seleção de clube, retorno contextual pós-login, `DELETE` de avatar no R2, *Tentativa* sem voto + quórum 3/3 + CRUD de cadena, isolamento de outbox entre duas contas distintas e saída offline no portão de carência.

## Impact

- **Código de Produção Mínimo (apenas `ValueKey`s)**:
  - `frontend/lib/pages/termos_de_uso.dart`
  - `frontend/lib/widgets/caderneta/controles_formulario_cadena.dart`
- **Infraestrutura de Smoke Pós-Build e Ferramentas de Release**:
  - `frontend/lib/services/smoke_ci/main_smoke_ci.dart`
  - `frontend/lib/services/smoke_ci/executor_jornada_smoke.dart`
  - `frontend/lib/services/smoke_ci/verificador_invariantes_servidor_smoke.dart`
  - `frontend/tool/release_tools/servidor_smoke_ci.dart`
  - `frontend/tool/release_tools/smoke_test_pacote.dart`
- **Suíte de Testes (`frontend/test/`)**:
  - `frontend/test/integration/i18n_layout_overflow_smoke_test.dart`
  - `frontend/test/caos/fabrica_dataset_caos.dart`, `motor_robo_caotico.dart` e testes espelhados (`*_test.dart`)
  - Testes espelhados de `smoke_ci/`, `tool/release_tools/`, `termos_de_uso_test.dart` e `controles_formulario_cadena_test.dart` mantendo 100% de cobertura comportamental.
