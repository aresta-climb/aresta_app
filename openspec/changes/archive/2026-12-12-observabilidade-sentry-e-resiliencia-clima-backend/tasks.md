# Tasks

## 1. Governança e Skills Canônicas (`aresta_api`)

- [x] 1.1 Evoluir o Princípio VIII em `AGENTS.md` do `aresta_api` para `Fail-Fast, Proibição de Fallbacks Silenciosos e Observabilidade Obrigatória no Sentry`, validando que o documento mantém a numeração e estrutura íntegras.
- [x] 1.2 Atualizar `skills/explorar-pea/SKILL.md` e `skills/propor-pea/SKILL.md` no `aresta_api` exigindo revisão explícita de instrumentação Sentry e ausência de falhas silenciosas, e verificar a suíte do repositório com `uv run pytest` e `uv run ruff check`.
- [x] 1.3 Abrir Pull Request assinado (`-s`, declarando dispensa explícita de PEA) em `aresta-climb/aresta_api`, aguardar CI verde e realizar merge na `main`.

## 2. Resiliência, Backoff e Observabilidade Sentry em `sincronizar-clima-picos` (`aresta_backend`)

- [x] 2.1 Atualizar o submódulo `aresta_api` e evoluir o Princípio VIII em `aresta_backend/AGENTS.md` com a exigência de observabilidade obrigatória no Sentry, verificando o estado limpo da branch de trabalho.
- [x] 2.2 Escrever testes TDD (*Red*) e implementar (*Green*) em `saude_fontes.ts` + `saude_fontes_test.ts` o suporte a `registrarFalhaPreservada` e ao coordenador `reportarTransicoesSaudeSentry` com `RelatorSentryFake` (alerta imediato na transição `ok`/ausente → degradado, supressão abaixo de `6h` e batimento de persistência após `6h`), verificando com `deno test -A --config supabase/functions/deno.json supabase/functions/sincronizar-clima-picos/saude_fontes_test.ts`.
- [x] 2.3 Escrever testes TDD (*Red*) e implementar (*Green*) em `cliente_supabase_slots.ts` + `cliente_supabase_slots_test.ts` a leitura completa de `saudeFontesAnterior` em `EstadoClimaPersistido`, verificando com `deno test -A --config supabase/functions/deno.json supabase/functions/sincronizar-clima-picos/cliente_supabase_slots_test.ts`.
- [x] 2.4 Escrever testes TDD (*Red*) e implementar (*Green*) em `cliente_open_meteo.ts`, `fusao_contornos_chuva.ts` e respectivas suítes `cliente_open_meteo_test.ts` e `fusao_contornos_chuva_test.ts`: redução da malha sinótica para no máximo `6×6` (`36` pontos), extração do motivo real do corpo de erro HTTP, avaliação da janela de backoff persistido de `60 minutos` e função pura `podarChuvaPorPicoJanelaDias` (5 dias locais), verificando com `deno test -A --config supabase/functions/deno.json supabase/functions/sincronizar-clima-picos/cliente_open_meteo_test.ts supabase/functions/sincronizar-clima-picos/fusao_contornos_chuva_test.ts`.
- [x] 2.5 Escrever testes TDD (*Red*) e implementar (*Green*) em `incendios_satelite.ts` + `malha_e_incendios_test.ts` a operação condicional limpa de `NASA_FIRMS_MAP_KEY` (sem `falha` falsa quando vazia, mantendo `VIIRS 375m` primário e registro de `falha` + fallback INPE quando configurada e com erro HTTP), verificando com `deno test -A --config supabase/functions/deno.json supabase/functions/sincronizar-clima-picos/malha_e_incendios_test.ts`.
- [x] 2.6 Modularizar `sincronizar-clima-picos/index.ts` exportando `criarManipuladorSincronizarClimaPicos` integrado ao `relatarErroSentry` (`servico: "supabase-sincronizar-clima-picos"` para `HTTP 502` fatal e para `reportarTransicoesSaudeSentry` antes da rotação), criar a suíte espelhada 1:1 `index_test.ts` com servidor HTTP local real e `RelatorSentryFake`, atualizar documentação/comentários pertinentes e validar toda a suíte e conformidade SPDX com `deno test -A --config supabase/functions/deno.json supabase/functions/compartilhado/ supabase/functions/sincronizar-clima-picos/`.
- [x] 2.7 Abrir Pull Request assinado em `aresta-climb/aresta_backend`, aguardar todos os jobs de CI verdes, realizar merge na `main` e verificar a conclusão com sucesso do workflow `Deploy Supabase Functions & Migrations` e a saúde do próximo ciclo real em `estado_clima_picos`.

## 3. Propagação dos Princípios `AGENTS.md` e Submódulo nos Demais Repositórios (`aresta_db`, `arestaclimb.com`, `fixalog`, `aresta_app`)

- [x] 3.1 Em worktree temporário limpo de `aresta_db` a partir de `origin/main`, atualizar o submódulo `aresta_api` e o Princípio VIII em `AGENTS.md`, validar com `pytest` nos testes de governança/fronteira e abrir + mesclar Pull Request em `aresta-climb/aresta_db` com CI verde.
- [x] 3.2 Em `arestaclimb.com`, atualizar o submódulo `aresta_api` e o Princípio VIII em `AGENTS.md`, validar com `npm run coverage` e `npm run build`, e abrir + mesclar Pull Request em `aresta-climb/arestaclimb.com` com checks oficiais de GitHub Actions verdes.
- [x] 3.3 Em `fixalog`, atualizar o submódulo `aresta_api` e adicionar formalmente o Princípio `Fail-Fast, Proibição de Fallbacks Silenciosos e Observabilidade Obrigatória no Sentry` ao `fixalog/AGENTS.md` (atualizando a contagem de 11 para 12 princípios e renumerando os princípios subsequentes), validar com `flutter analyze` / testes de estrutura em `fixalog/app` e abrir + mesclar Pull Request em `aresta-climb/fixalog` com CI verde.
- [x] 3.4 Em `aresta_app`, atualizar o submódulo `frontend/lib/aresta_api` e evoluir o Princípio VIII em `AGENTS.md`, verificando análise estática e testes de fronteira com `flutter analyze --fatal-infos --fatal-warnings` e `flutter test test/architecture/fronteiras_contratos_aresta_api_test.dart test/services/firebase/app_logger_test.dart`.

## Workflow follow-up

- Sincronizar as delta specs e arquivar a mudança OpenSpec (`openspec archive observabilidade-sentry-e-resiliencia-clima-backend`) em `aresta_app`, validando 100% das especificações principais com `openspec validate --all --strict`.
- Abrir Pull Request assinado em `aresta-climb/aresta_app` contendo a atualização do `AGENTS.md`, do submódulo `frontend/lib/aresta_api` e o arquivamento da mudança OpenSpec, aguardar CI verde e realizar merge na `main`.
