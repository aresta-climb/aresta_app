# Design

## Context

Veja `proposal.md` para motivação e escopo. O aplicativo possui gate obrigatório de 100% de cobertura unitária/widget no CI (`pr-code-validator.yml`), campanha de 5 minutos do Robô Caótico e Smoke Test pós-build em Android KVM (`--release --obfuscate`) e iOS Simulator (`release_new_app_version.yml`). Este design detalha como fechar todas as lacunas automatizáveis mapeadas na auditoria pré-`0.7.4` RC mantendo determinismo, tempos curtos de CI e 100% de cobertura comportamental.

## Goals / Non-Goals

**Goals:**
- Cobrir overflow e direcionalidade RTL (`360×800`, idiomas `ar`, `de`, `ja`) em todas as telas de conta/exclusão e `MapaGlobalPage` clássico.
- Aproximar a árvore montada pelo `AmbienteAppCaos` do `main.dart` real (`PortaoContaExclusaoAgendada`, `TermsOfUsePage`, alternância de `ControladorExploracaoClimaBeta`, confirmação de exclusão de conta e novos marcos de cobertura).
- Cobrir no Smoke Test pós-build todas as jornadas de ponta a ponta em binário ofuscado (Termos na UI, modo padrão clássico antes do beta, onboarding cancelado + clube, isolamento multiusuário offline OTP→Google, retorno contextual pós-login, `DELETE` de avatar R2, Tentativa sem voto + quórum 2/3→3/3 + CRUD de cadena e saída offline no portão de carência).

**Non-Goals:**
- Não adicionar estado mutável de teste para simular cancelamento OAuth nos canais nativos Kotlin/Swift (`MainActivity.kt` / `AppDelegate.swift`) — comportamento já coberto por `login_test.dart`, `servico_autenticacao_test.dart` e Robô Caótico.
- Não alterar regras de negócio de produto nem contratos `aresta_api`.

## Decisions

### 1. Chaves estáveis (`ValueKey`) mínimas em produção
- Adicionar apenas 3 chaves declarativas em widgets existentes para suportar automação sem depender de texto localizado nem de símbolos removidos por `--obfuscate`:
  - `checkbox_aceite_termos` e `btn_aceitar_termos` em `frontend/lib/pages/termos_de_uso.dart`;
  - `chip_estilo_ascensao_${estilo.name}` em `frontend/lib/widgets/caderneta/controles_formulario_cadena.dart`.
- **Alternativa descartada:** buscar por texto ou índice de widget — quebra em troca de idioma e sob `--obfuscate`.

### 2. Espelhamento da raiz real no `AmbienteAppCaos` sem diluir o fuzzing
- Em `frontend/test/caos/fabrica_dataset_caos.dart`, montar a raiz com um `ValueNotifier<bool>` de termos aceitos (iniciando `false` apenas quando `seed % 13 == 0`), seguido por `PortaoContaExclusaoAgendada` (com `navigatorKey` dedicado) envolvendo `TreeNavigationWrapper`.
- Quando `seed % 11 == 0` (e não em termos), semear `exclusaoAgendadaEm` no perfil e no `BackendAuthHttpFake` para exercitar diretamente `PaginaContaExclusaoAgendada`.
- Alternar `ControladorExploracaoClimaBeta` por seed (`seed % 4 == 0` ativa globo/clima; 75% das seeds exercitam o modo padrão clássico) e restaurar `restaurarPadraoEmMemoria()` em `limpar()`.
- Em `MotorRoboCaotico`, adicionar sequências elementares opcionais (mesmo mecanismo compatível com `ddmin` já adotado para Magic Code OTP) para `TermsOfUsePage` (`checkbox_aceite_termos` → `btn_aceitar_termos`) e `PaginaExcluirConta` (`checkbox_ciencia_exclusao_conta` → digitar `'Escalador Caos'` → `btn_confirmar_exclusao_conta`).
- Expandir `MetricasCoberturaCampanha` com `portaoCarenciaVisitado` e `termosAceitos` exigidos em campanhas `>= 60s`.

### 3. Separação de identidades (OTP vs. Google) e semeadura de quórum 2/3 no `ServidorSmokeCi`
- Evoluir `ServidorSmokeCi` para manter perfis separados por conta (ex.: `usr_smoke_otp` / `autSmokeOtp001` para OTP e `usr_smoke_ci` / `autSmokeCi0001` para Google/Apple, mapeados pelo `Bearer` token emitido em `/auth/v1/verify` vs. `/auth/v1/token`), mantendo compatibilidade com os testes unitários existentes de `servidor_smoke_ci_test.dart`.
- Semear inicialmente **2 votos de grau de terceiros** (`autOutroSmk001` e `autOutroSmk002`) na via `viaSmokeCi0001` em `comunidade.binarypb`, permitindo que o `ExecutorJornadaSmoke` valide objetivamente a transição `2/3` (estático em formação, sem `grafico_distribuicao_grau_via`) → *Tentativa* (sem voto, permanece `2/3`) → *Cadena* com voto `+1` (atinge `3/3`, renderizando `anel_consenso_grau_via` e `grafico_distribuicao_grau_via`).
- Em `main_smoke_ci.dart`, iniciar o estado de termos em `acceptedLegalVersion = kLegalVersion - 1` (`isUpdatingTerms: true`) e manter `TermsOfUsePage` como portão raiz até o aceite pela UI real (permitindo também que testes que montam `TreeNavigationWrapper` direto sem `TermsOfUsePage` continuem funcionando via detecção de `checkbox_aceite_termos` presente ou fallback headless).

### 4. Modularização da jornada de smoke e margem de timeout
- Extrair os blocos coesos da jornada em auxiliares dedicados dentro de `frontend/lib/services/smoke_ci/` (evitando inflar `executor_jornada_smoke.dart` além do razoável e preservando espelhamento 1:1 de testes).
- Elevar `timeoutJornada` em `frontend/tool/release_tools/smoke_test_pacote.dart` de `150s` para `210s` (e default de `aguardarRelatorio` em `ServidorSmokeCi` de `120s` para `180s`), acomodando com folga as etapas extras em SwiftShader/KVM.

## Risks / Trade-offs

- **Aumento moderado do tempo de execução do Smoke Pós-Build (~25–35s em loopback)** → Mitigado por ausência de esperas artificiais longas, uso de `aguardarElementoPorKey` reativo e margem de timeout `210s`.
- **Risco de o Robô Caótico ficar preso em `TermsOfUsePage` ou `PaginaContaExclusaoAgendada`** → Mitigado pela frequência controlada (`1/13` e `1/11` das seeds) e pelas sequências elementares guiadas que concluem aceite ou alternam sair/cancelar, verificadas por testes determinísticos e por execução real da campanha de caos.
- **Compatibilidade com testes existentes de `smoke_ci` e `servidor_smoke_ci`** → Mitigado mantendo contratos retrocompatíveis nos métodos públicos de `ServidorSmokeCi` e atualizando 1:1 todos os testes espelhados mantendo 100% de cobertura.
