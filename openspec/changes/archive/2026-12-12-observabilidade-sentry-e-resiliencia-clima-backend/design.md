# Design

## Context

Conforme detalhado em `proposal.md` (*Why*), o pipeline periódico `sincronizar-clima-picos` (`aresta_backend/supabase/functions/sincronizar-clima-picos/`) é acionado a cada 10 minutos pelo `pg_cron` no projeto Supabase `yzkhiaoqtxvvcyyuwmqg`. Atualmente:
1. `index.ts` não importa `../compartilhado/relator_sentry.ts` e não possui arquivo de teste espelhado `index_test.ts` (violando o Princípio III do `AGENTS.md`).
2. `criarGradeMesoescalaZerada` em `cliente_open_meteo.ts` dimensiona a malha sinótica em `10×10` até `18×18` (`324` pontos por região a cada 10 min = `46.656` créditos/dia), excedendo em mais de 4 vezes o limite gratuito de `10.000` créditos diários do Open-Meteo.
3. `lerEstadoClimaExistenteSupabase` em `cliente_supabase_slots.ts` só preenche `ultimoHistoricoMeteoEm` quando `saude_fontes.open_meteo_historico.status === "ok"` e descarta o restante de `saude_fontes`, fazendo com que qualquer falha `HTTP 429` anule a janela de espera e martele o Open-Meteo a cada 10 minutos em ambos os endpoints (`open_meteo_historico` e `open_meteo_malha`).
4. Quando `open_meteo_historico` entra em contingência reutilizando `chuva_por_pico` anterior, `index.ts` mescla as leituras do dia (`mesclarPluviometrosCemadenNosPicos` e `associarPicosAsTempestadesAtivas`) sem nunca remover datas anteriores a `dataLocalHoje - 5 dias`.
5. Nos 6 repositórios do ecossistema, `fixalog/AGENTS.md` ainda não possui princípio de *Fail-Fast*, e os demais 5 repositórios mencionam *Fail-Fast* mas não explicitam a obrigatoriedade de instrumentar o relator oficial do Sentry em toda funcionalidade nova ou contingência autorizada.

## Goals / Non-Goals

**Goals:**
- Garantir observabilidade completa no Sentry para `sincronizar-clima-picos` (erros fatais `502` imediatos e degradações de subfontes deduplicadas por transição `ok → degradado` e batimentos de `6h`) usando `RelatorSentry` e `RelatorSentryFake`.
- Reduzir o consumo diário do Open-Meteo para `< 6.000` créditos/dia (`< 60%` do limite gratuito) mantendo vetores reais de vento a 10m em todos os ciclos saudáveis e aplicando backoff persistido de `60 minutos` em caso de `HTTP 429` ou erro HTTP, sem alterar schemas SQL nem contratos OpenAPI (`clima.yaml`).
- Garantir poda determinística da janela móvel `[dataLocalHoje - 5 dias, dataLocalHoje]` em `chuva_por_pico` e seleção limpa `NASA_FIRMS_MAP_KEY` → `INPE BDQueimadas`.
- Unificar o Princípio `Fail-Fast, Proibição de Fallbacks Silenciosos e Observabilidade Obrigatória no Sentry` nos 6 `AGENTS.md` e nas skills `/explorar-pea` e `/propor-pea`.

**Non-Goals:**
- Alterar tabelas PostgreSQL, funções RPC de rotação (`rotacionar_estado_clima_picos`) ou o contrato `aresta_api/openapi/clima.yaml`.
- Contratar plano comercial do Open-Meteo ou introduzir cache externo (Redis/KV) fora do próprio estado transacional `estado_clima_picos` já lido pela Edge Function.
- Modificar a lógica visual do Globo Explorar ou da `CalculadoraUmidadePico` no `aresta_app`.

## Decisions

### 1. Estado Persistido Sem Alteração de Schema (`EstadoClimaPersistido` com `saudeFontesAnterior`)
- **Decisão**: Estender `lerEstadoClimaExistenteSupabase` (`cliente_supabase_slots.ts`) — que já executa `SELECT chuva_por_pico,saude_fontes FROM estado_clima_picos` — para retornar `saudeFontesAnterior: Record<string, EstadoFonteJson>` completo em `EstadoClimaPersistido`, além de `chuvaPorPico` e `ultimoHistoricoMeteoEm`.
- **Racional**: Como Edge Functions no Supabase sofrem *cold starts* frequentes, variáveis em memória do isolate não garantem nem backoff de 60 minutos nem deduplicação de alertas Sentry entre execuções de 10 minutos. Reaproveitar o `saude_fontes` já persistido no slot `atual` (ou `copia_seguranca`) resolve ambos os problemas com zero migração SQL e zero alteração em `clima.yaml`.
- **Alternativas descartadas**:
  - *Cache apenas em memória do Deno Isolate*: ineficaz quando o runtime recicla o isolate a cada poucos minutos, voltando a martelar o Open-Meteo e a duplicar eventos no Sentry.
  - *Nova tabela PostgreSQL de controle de backoff/alertas*: adiciona latência de rede extra e mudança desnecessária de schema para metadados que já pertencem a `saude_fontes`.

### 2. Dimensionamento da Malha Sinótica (`6×6` Máximo) e Backoff Persistido de 60 Minutos
- **Decisão**:
  1. Ajustar `criarGradeMesoescalaZerada` em `cliente_open_meteo.ts` para `Math.max(4, Math.min(6, Math.round(span / 1.25) + 1))` (máximo `6×6 = 36` pontos por região sinótica, espaçamento `~1,1°–1,3°`, suficiente para interpolação bilinear de campos sinóticos de vento a 10m).
  2. Extrair o corpo de erro HTTP via helper `extrairDetalheErroHttp(resp)` (lendo `reason` JSON do Open-Meteo ou trecho textual sanitizado de até 240 caracteres) tanto em `coletarHistoricoChuvaPicosOpenMeteo` quanto em `coletarGradeMesoescalaOpenMeteo`.
  3. Consultar uma função pura `avaliarJanelaFonteOpenMeteo(estadoAnterior, agoraMs)` antes de chamar `open_meteo_historico` e `open_meteo_malha`:

| Estado anterior da subfonte | Idade (`agora - verificado_em`) | Ação no ciclo atual |
| :--- | :--- | :--- |
| `status === "ok"` (apenas histórico horário) | `< 55 min` (com `chuvaPorPico` não vazio) | Reutiliza histórico com `registrarSucessoPreservado` (`0` créditos) |
| `status === "falha"` (histórico ou malha) | `< 60 min` | **Backoff ativo**: não chama Open-Meteo, preserva `verificado_em` original da falha via `registrarFalhaPreservada` (`0` créditos) |
| Ausente, `ok >= 55 min`, ou `falha >= 60 min` | Expirado | Executa consulta HTTP real ao Open-Meteo |

- **Orçamento resultante**: `36 pontos × 144 ciclos/dia = 5.184` créditos/dia (malha) + `31 picos × ~25 ciclos/dia = 775` créditos/dia (histórico horário) = **`~5.959` créditos/dia** (`< 60%` do teto gratuito de `10.000/dia`), mantendo vento real atualizado em todos os ciclos saudáveis mesmo após *cold start*.

### 3. Deduplicação Determinística de Alertas Sentry (`Transição de Queda` + `Batimento de 6h`)
- **Decisão**: Criar em `saude_fontes.ts` o coordenador `reportarTransicoesSaudeSentry(saudeAtual, saudeAnterior, opcoes)` integrado ao `InterfaceRelatorSentry`:
  - Para cada fonte em `saudeAtual` cujo status seja `"falha"` ou `"parcial"`:
    - Extrai eventual carimbo `[alerta_sentry_em=<ISO>]` presente em `saudeAnterior[fonte]?.detalhe`.
    - Dispara `relatarErroSentry` (`nivel: "warning"`, `servico: "supabase-sincronizar-clima-picos"`, `tags: { fonte, status_fonte, transicao: "queda" | "persistencia_6h" }`) **somente se**:
      1. A fonte não estava degradada no ciclo anterior (`saudeAnterior[fonte]?.status === "ok"` ou inexistente) — **transição de queda**, OU
      2. A fonte já estava degradada, mas não possui carimbo válido ou já se passaram `>= 6 horas` (`21.600.000 ms`) desde `alerta_sentry_em` — **batimento de persistência**.
    - Anexa/preserva o sufixo `[alerta_sentry_em=<ISO_ULTIMO_ENVIO>]` no `detalhe` gravado em `saude_fontes` enquanto a fonte permanecer degradada; assim que a fonte voltar a `status: "ok"`, o sufixo desaparece naturalmente, rearmando o gatilho imediato para futuras quedas.
  - No `catch` fatal de `index.ts` (aborto com `HTTP 502`), `relatarErroSentry` é invocado imediatamente com `nivel: "error"` e `requisicao: req` (com sanitização automática de `Authorization` já provida por `relator_sentry.ts`).

```mermaid
flowchart TD
    A["Disparo pg_cron a cada 10 min"] --> B["Ler indice.binarypb e estado_clima_picos anterior"]
    B --> C{"Falha crítica sem base anterior?"}
    C -- "Sim" --> D["relatarErroSentry (nivel: error) + HTTP 502"]
    C -- "Não" --> E["Avaliar backoff 60 min por fonte Open-Meteo"]
    E -- "Falha < 60 min" --> F["Suprimir chamada HTTP + registrarFalhaPreservada"]
    E -- "Elegível" --> G["Consultar Open-Meteo (malha <= 6x6 / histórico)"]
    F --> H["Fundir Radar RainViewer + CEMADEN + NASA FIRMS / INPE"]
    G --> H
    H --> I["Podar chuva_por_pico para janela [hoje - 5d, hoje]"]
    I --> J{"Fonte degradada em saude_fontes?"}
    J -- "Nova queda ou >= 6h sem alerta" --> K["relatarErroSentry (nivel: warning) + gravar alerta_sentry_em"]
    J -- "Já alertada < 6h ou tudo ok" --> L["Manter carimbo sem duplicar alerta"]
    K --> M["Rotacionar slots no Supabase + HTTP 200"]
    L --> M
```

### 4. Poda Pura de 5 Dias (`podarChuvaPorPicoJanelaDias`) e Modularização Testável de `index.ts`
- **Decisão**:
  - Implementar função pura `podarChuvaPorPicoJanelaDias(chuvaPorPico, dataReferenciaIso, diasPassados = 5)` (calculando `dataMinimaIso` em UTC a partir de `YYYY-MM-DD` civil local de `America/Sao_Paulo`, filtrando `evento.data >= dataMinimaIso && evento.data <= dataReferenciaIso` e omitindo picos sem eventos restantes) aplicada sempre sobre o mapa final antes de `ROTA_ROTACIONAR_ESTADO_CLIMA_PICOS`.
  - Em `incendios_satelite.ts`, quando `chaveNasaFirms.length === 0`, consultar diretamente `buscarFocosInpeBdQueimadas` sem chamar `saude.registrarFalha("nasa_firms", ...)`. Quando `chaveNasaFirms.length > 0`, manter NASA FIRMS VIIRS 375m como fonte primária e registrar `falha` em `nasa_firms` (que disparará alerta no Sentry!) caso a API da NASA falhe e caia para o INPE.
  - Exportar `criarManipuladorSincronizarClimaPicos(dependencias)` em `index.ts` (protegendo `Deno.serve` sob `if (import.meta.main)`) e criar `index_test.ts` com servidor HTTP local real (`node:http`) + `RelatorSentryFake`, cumprindo o espelhamento 1:1 obrigatório do `AGENTS.md`.

### 5. Padronização do Princípio Fail-Fast + Observabilidade Sentry nos 6 Repositórios
- **Decisão**:
  - Nos 5 repositórios que já possuem o Princípio VIII (`aresta_api`, `aresta_backend`, `aresta_db`, `arestaclimb.com`, `aresta_app`), renomear o título para `## VIII. Fail-Fast, Proibição de Fallbacks Silenciosos e Observabilidade Obrigatória no Sentry` e adicionar a diretriz explícita de **Observabilidade Obrigatória no Sentry** (exigindo envio de erros inesperados, quebras de contrato e acionamentos de contingência ao relator oficial do repositório — `AppLogger`, `RelatorSentry`, `telemetria.js` ou SDK Sentry — com deduplicação/throttling em tarefas periódicas).
  - No `fixalog/AGENTS.md`, inserir o novo princípio completo (atualizando a contagem no preâmbulo de "onze" para "doze princípios basilares" e renumerando os itens seguintes com precisão).
  - Nas skills `aresta_api/skills/explorar-pea/SKILL.md` e `aresta_api/skills/propor-pea/SKILL.md`, incluir item obrigatório de revisão de observabilidade Sentry e comportamento *Fail-Fast*.

## Risks / Trade-offs

- **[Risco] Egress IP compartilhado do Supabase Edge Runtime sofrer `HTTP 429` ocasionais de outros inquilinos no Open-Meteo** → **Mitigação**: O backoff persistido de `60 minutos` impede tempestade de retentativas, preserva o radar Doppler RainViewer + pluviômetros CEMADEN funcionando normalmente a cada 10 minutos e envia apenas 1 alerta deduplicado ao Sentry na queda (e a cada 6h se persistir).
- **[Risco] Grade mesoescala `6×6` suavizar microcélulas convectivas isoladas em zonas totalmente sem radar e sem pluviômetros CEMADEN** → **Mitigação**: As regiões de escalada catalogadas possuem cobertura combinada de radar RainViewer (`z=7`, `~1,1 km/px`) e ~1.830 estações CEMADEN em solo; o Open-Meteo atua primordialmente para o campo sinótico de vento a 10m (que varia suavemente em centenas de quilômetros) e cobertura complementar macro.

## Migration Plan

1. Atualizar e mesclar Pull Request em `aresta_api` (`AGENTS.md` e skills de PEA).
2. Atualizar submódulo `aresta_api`, `AGENTS.md` e `sincronizar-clima-picos` (via TDD Red-Green-Refactor) em `aresta_backend`; abrir e mesclar Pull Request, validando o workflow automático `Deploy Supabase Functions & Migrations` e inspecionando o próximo ciclo real de `estado_clima_picos` (confirmando `nasa_firms: ok` com a nova chave, `chuva_por_pico` podado em 5 dias e `open_meteo_*` saudável ou em backoff limpo).
3. Propagar atualização do submódulo `aresta_api` e do `AGENTS.md` via Pull Requests dedicados em `aresta_db` (usando worktree limpo), `arestaclimb.com`, `fixalog` e `aresta_app`, arquivando a mudança OpenSpec em `aresta_app` antes do Pull Request final.
