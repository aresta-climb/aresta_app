# Proposal

## Why

Uma auditoria operacional pós-implantação (3 dias após a consolidação do Supabase em `aresta_backend`) revelou que a Edge Function periódica `sincronizar-clima-picos` sofria `HTTP 429` contínuo na API gratuita do Open-Meteo (pelo excesso de `18×18 = 324` pontos consultados a cada 10 minutos, somando `46.656` créditos/dia frente ao teto gratuito de `10.000/dia`, agravado pela ausência de backoff persistido quando `status === "falha"`), acumulava eventos de chuva além da janela móvel de 5 dias em `chuva_por_pico` durante indisponibilidades do histórico horário e registrava `falha` espúria quando `NASA_FIRMS_MAP_KEY` não estava configurada — tudo isso **sem gerar nenhum alerta no Sentry**, pois `sincronizar-clima-picos` era a única unidade serverless não integrada ao `relator_sentry.ts` e convertia falhas de subfontes em `console.warn` + `HTTP 200`.

Além de corrigir a resiliência e a instrumentação dessa função, é necessário institucionalizar no `AGENTS.md` dos 6 repositórios do ecossistema (incluindo `fixalog`, que ainda não possuía princípio formal de *Fail-Fast*) e nas skills de PEA a obrigatoriedade de **reportar comportamentos inesperados, violações de invariantes e degradações de contingência ao Sentry** em toda funcionalidade nova ou refatorada.

> **Governança PEA (Dispensa Explícita — Princípio XII):** Esta mudança enquadra-se na **Via Rápida de Correções, Observabilidade e Governança Interna** (correção de bug de rate-limit/backoff e poda de janela temporal em `sincronizar-clima-picos`, instrumentação de telemetria de erros no Sentry e fortalecimento dos princípios de engenharia `AGENTS.md`), sem introduzir funcionalidade nova de produto ao usuário final e sem alterar contratos compartilhados em `aresta_api` (`proto/`, `sql/` ou `openapi/`).

## What Changes

- **Instrumentação Sentry e Deduplicação de Alertas em `sincronizar-clima-picos` (`aresta_backend`)**:
  - Integrar `supabase/functions/compartilhado/relator_sentry.ts` (`servico: "supabase-sincronizar-clima-picos"`) na Edge Function `sincronizar-clima-picos`.
  - Reportar imediatamente ao Sentry (`nivel: "error"`) qualquer falha crítica que aborte a rotação dos slots (`HTTP 502`).
  - Reportar ao Sentry (`nivel: "warning"`) degradações de subfontes externas (`saude_fontes` com status `falha` ou `parcial`) na **transição de queda** (`ok`/ausente → degradado) e em **batimentos espaçados de persistência** (a cada `6 horas` enquanto a falha persistir), evitando tanto o silêncio operacional quanto a exaustão da cota do Sentry em execuções de `pg_cron` a cada 10 minutos.
- **Orçamento de Créditos Open-Meteo, Diagnóstico Real e Backoff Persistido de 60 Minutos (`aresta_backend`)**:
  - Reduzir a grade sinótica mesoescala de vento/zonas cegas em `coletarGradeMesoescalaOpenMeteo` de até `18×18` (`324` pontos, `~46.656` créditos/dia) para uma malha enxuta de até `6×6` (`36` pontos, `~5.184` créditos/dia + `~744` créditos/dia do histórico horário = `< 60%` da cota diária gratuita de `10.000` créditos, mantendo precisão para campos sinóticos de vento a 10m).
  - Capturar e incluir o corpo textual/JSON real de erro HTTP retornado pelo Open-Meteo (ex.: `reason` de limite diário ou por minuto) nas mensagens de erro enviadas a `saude_fontes` e ao Sentry.
  - Implementar **backoff persistido de 60 minutos** tanto para `open_meteo_historico` quanto para `open_meteo_malha` com base nos timestamps `verificado_em` gravados no `saude_fontes` do slot anterior em `estado_clima_picos`: quando uma fonte do Open-Meteo registrar `status === "falha"` há menos de 60 minutos, os ciclos seguintes de 10 minutos não martelam a API externa, preservam o carimbo original da falha até completar a janela de 60 minutos e mantêm as observações físicas de radar RainViewer e pluviômetros CEMADEN ativas.
- **Poda Determinística da Janela Móvel de 5 Dias em `chuva_por_pico` (`aresta_backend`)**:
  - Podar sistematicamente todos os registros de `chuva_por_pico` com data anterior à janela móvel local de 5 dias (`America/Sao_Paulo`) antes de persistir a rotação de `estado_clima_picos`, garantindo que datas expiradas nunca se acumulem mesmo durante janelas de backoff ou indisponibilidade do histórico horário.
- **Tratamento Condicional Limpo de `NASA_FIRMS_MAP_KEY` (`aresta_backend`)**:
  - Quando `NASA_FIRMS_MAP_KEY` estiver configurada no ambiente, consultar os 3 satélites `VIIRS 375m` da NASA FIRMS como fonte primária e acionar contingência para `INPE BDQueimadas` apenas em falha real de rede/HTTP (reportando a falha da NASA ao Sentry). Quando a chave não estiver configurada em ambientes locais/dev, operar diretamente via `INPE BDQueimadas` sem registrar falha falsa em `nasa_firms`.
- **Evolução do Princípio Fail-Fast + Observabilidade Obrigatória no Sentry nos 6 Repositórios**:
  - Evoluir o Princípio VIII (`Fail-Fast, Proibição de Fallbacks Silenciosos e Observabilidade Obrigatória no Sentry`) em `aresta_api/AGENTS.md`, `aresta_backend/AGENTS.md`, `aresta_db/AGENTS.md`, `arestaclimb.com/AGENTS.md` e `aresta_app/AGENTS.md`.
  - Adicionar formalmente o Princípio de `Fail-Fast, Proibição de Fallbacks Silenciosos e Observabilidade Obrigatória no Sentry` ao `fixalog/AGENTS.md` (elevando de 11 para 12 princípios alinhados ao ecossistema).
  - Atualizar as skills compartilhadas `aresta_api/skills/explorar-pea/SKILL.md` e `aresta_api/skills/propor-pea/SKILL.md` para exigir verificação explícita de instrumentação Sentry e ausência de falhas silenciosas em toda nova proposta ou implementação.

## Capabilities

### New Capabilities
- `coleta-clima-e-resiliencia-backend`: Orquestração resiliente do coletor periódico `sincronizar-clima-picos` no `aresta_backend`, cobrindo orçamento de malha mesoescala Open-Meteo, captura de corpo de erro HTTP, backoff persistido de 60 minutos entre execuções serverless, poda determinística da janela móvel de 5 dias de precipitação por pico e seleção condicional limpa entre NASA FIRMS VIIRS e INPE BDQueimadas.

### Modified Capabilities
- `telemetria-sentry-backend-e-web`: Inclusão obrigatória de `sincronizar-clima-picos` (e totalidade dos Workers/Edge Functions do `aresta_backend`) na instrumentação padronizada com `relator_sentry.ts`, adicionando reporte deduplicado por transição de queda e batimento periódico (`6h`) para degradações de subfontes em coletores agendados via `pg_cron`.
- `governanca-pea`: Institucionalização da regra transversal de `Fail-Fast e Observabilidade Obrigatória no Sentry` nos arquivos `AGENTS.md` dos 6 repositórios do ecossistema e nos checklists arquiteturais das skills `/explorar-pea` e `/propor-pea`.

## Impact

- **`aresta_api`**: Atualização de `AGENTS.md`, `skills/explorar-pea/SKILL.md` e `skills/propor-pea/SKILL.md` (zero alteração nos contratos `proto/`, `sql/` ou `openapi/clima.yaml`, mantendo 100% de compatibilidade com os clientes publicados).
- **`aresta_backend`**: Refatoração modular com TDD e espelhamento 1:1 em `supabase/functions/sincronizar-clima-picos/` (`index.ts` + `index_test.ts`, `cliente_open_meteo.ts`, `cliente_supabase_slots.ts`, `fusao_contornos_chuva.ts`, `incendios_satelite.ts`, `saude_fontes.ts` e respectivas suítes `*_test.ts`), atualização de `AGENTS.md` e do submódulo `aresta_api`, seguida de deploy automático via GitHub Actions para o projeto Supabase `yzkhiaoqtxvvcyyuwmqg`.
- **`aresta_db`, `arestaclimb.com`, `fixalog` e `aresta_app`**: Atualização sincronizada dos arquivos `AGENTS.md` (incluindo adição do novo princípio em `fixalog/AGENTS.md`) e atualização do ponteiro do submódulo `aresta_api`.
