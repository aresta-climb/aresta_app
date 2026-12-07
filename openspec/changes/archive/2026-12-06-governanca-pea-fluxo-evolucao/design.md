# Design

## Context

O ecossistema `aresta-climb` é composto por múltiplos repositórios especializados (`aresta_api`, `aresta_app`, `aresta_db`, `aresta_backend`, `arestaclimb.com`, `fixalog` e o repositório organizacional `aresta-climb/.github`). Atualmente:
- `aresta_api` já atua como Fonte Única de Verdade de contratos (`.proto`, `.sql`, OpenAPI) e está conectado como submódulo Git em `aresta_app`, `aresta_backend` e `aresta_db` (faltando em `arestaclimb.com` e `fixalog`), além de já estar configurado como repositório-fonte do GitHub Organization Discussions.
- Existem 236 especificações OpenSpec somadas nos 5 repositórios de aplicação/dados (`137` em `aresta_db`, `63` em `aresta_app`, `30` em `fixalog`, `5` em `arestaclimb.com` e `1` em `aresta_backend`), com apenas 1 colisão nominal (`smoke-test-pos-build`), confirmando que cada `openspec/` descreve comportamentos internos da respectiva stack.
- Apenas `aresta_db` possui um `.github/workflows/pr-code-validator.yml` dedicado a Pull Requests; nos demais repositórios, testes automatizados rodam apenas em pipelines de release ou deploy.

Consulte `proposal.md` (*Why*) para a motivação de produto e `specs/governanca-pea/spec.md` para os contratos comportamentais exigidos.

## Goals / Non-Goals

**Goals:**
- Centralizar `peas/` e `skills/` no `aresta_api` com consumo via submódulo Git + `.agents/skills.json`, evitando duplicação de arquivos de skill entre repositórios.
- Garantir que `/explorar-pea` inspecione especificações OpenSpec, contratos e código-fonte de todos os repositórios (localmente via pastas irmãs ou remotamente via API pública do GitHub) sem depender exclusivamente do GitHub CLI (`gh`).
- Validar automaticamente estrutura de PEAs no `aresta_api` e declaração de governança PEA + qualidade de código em Pull Requests de todos os repositórios de código, inclusive PRs oriundos de Forks externos (sem acesso a `secrets.*`).
- Publicar `https://arestaclimb.com/contribuir` usando o pipeline SSG estático já existente (`pluginMarkdownSsg` + `pluginSitemap`).

**Non-Goals:**
- Unificar os diretórios `openspec/` locais em um `openspec store` único (mantemos OpenSpecs locais para preservar PRs atômicos de código + teste + spec e zero configuração manual em clones externos).
- Automatizar gerenciamento local de `git worktree` nesta entrega.
- Alterar regras de validação de dados de croquis já existentes em `aresta_db/pr-db-validator.yml`.

## Decisions

### 1. Arquitetura em 3 Elos: PEA Transversal (`aresta_api`) → OpenSpec Local → Código TDD

```mermaid
flowchart TD
    Disc["GitHub Discussions (aresta-climb / aresta_api) — Ideia livre opcional"] --> Exp["Skill /explorar-pea (Leitura multi-repositório: openspec + contratos + código)"]
    Exp --> Grill["Sabatina recomendada (/grill-me)"]
    Grill --> Prop["Skill /propor-pea (Branch pea/slug e PR no aresta_api)"]
    Prop --> Rev{"Revisão CODEOWNERS (@RenatoUtsch / @eduardoutsch)"}
    Rev -- "Merge na main (Status: Aprovada)" --> OS["OpenSpec local por repositório impactado (cita PEA-NNNN)"]
    OS --> Code["Implementação TDD + PR de código validado pelo pr-code-validator"]
    Fast["Bugfix, Sentry, performance, croquis ou refatoração interna"] --> Code
```

- **Racional**: Separar a decisão transversal de produto/contratos (PEA) do plano técnico por stack (OpenSpec local) evita gerar dezenas de cenários e tarefas TDD antes do alinhamento entre mantenedores e preserva PRs atômicos em cada repositório.
- **Alternativa descartada**: Incluir artefatos OpenSpec dentro da própria PEA ou migrar todos os 236 specs para `openspec store` no `aresta_api` (geraria acoplamento cruzado de dois PRs para qualquer ajuste interno e exigiria `openspec store register` manual para contribuidores externos).

### 2. Formato `PEA-modelo.md` em Duas Camadas, Numeração por PR e Validador Python Testado

- **Estrutura**: `aresta_api/peas/PEA-modelo.md` divide-se em:
  1. **Metadados de Cabeçalho**: `PEA`, `Título`, `Status` (`Rascunho` | `Em Revisão` | `Aprovada` | `Rejeitada` | `Substituída por PEA-NNNN`), `Autor(es)`, `Data` e `Repositórios Impactados`.
  2. **Camada 1 — Visão de Produto e Experiência**: *Resumo*, *Problema e Motivação*, *Experiência do Usuário e Operação Offline* e *Fora de Escopo (Não-Objetivos)*.
  3. **Linha de Corte Explícita**: Separador orientando que revisores/autores focados exclusivamente em produto podem encerrar a leitura ou a escrita inicial ali.
  4. **Camada 2 — Arquitetura de Alto Nível**: *Impacto em Contratos e Repositórios*, *Fluxo de Dados e Premissas de Performance* (com diagrama `mermaid`) e *Alternativas Descartadas / Questões em Aberto*.
- **Numeração sem colisão**: Toda PEA adota os 4 dígitos do número do seu Pull Request em `aresta-climb/aresta_api` (`PEA-0042-slug.md`). Durante o rascunho pré-PR pode nascer como `PEA-0000-slug.md` e ser renomeada imediatamente após a criação do PR. A proposta fundacional inaugural é registrada como `peas/PEA-0001-processo-evolucao-pea.md` com `Status: Aprovada`.
- **Validador determinístico**: Novo módulo `src/validador_pea.py` (com `src/validador_pea_test.py` mantendo 100% de cobertura em `pytest`, `ruff` e `mypy`) valida os campos de cabeçalho, a linha de corte e as seções obrigatórias da Camada 1 em todos os arquivos `peas/PEA-*.md` (ignorando `PEA-modelo.md`), executado em `.github/workflows/pr-pea-validator.yml`. Notar que `generate_protobuf.yml` permanece restrito a `proto/`, `sql/`, `openapi/` e `build.py`, não disparando regeneração desnecessária em PRs de `peas/` ou `skills/`.

### 3. Skills Transversais (`aresta_api/skills/`) via `.agents/skills.json` sem Dependência Rígida de `gh`

- **Distribuição única**: As skills vivem apenas em `aresta_api/skills/explorar-pea/SKILL.md` e `aresta_api/skills/propor-pea/SKILL.md`. Cada repositório mapeia esse diretório em `.agents/skills.json`:
  - `aresta_app`: `{ "entries": [{ "path": "frontend/lib/aresta_api/skills" }] }`
  - `aresta_backend`, `aresta_db`, `arestaclimb.com`, `fixalog`: `{ "entries": [{ "path": "aresta_api/skills" }] }`
  - `aresta_api`: `{ "entries": [{ "path": "skills" }] }`
- **Resiliência de ferramentas no Windows/Linux/macOS**: Como máquinas de desenvolvimento podem não ter o binário `gh` instalado no `PATH`:
  - `/explorar-pea` varre primeiramente os diretórios irmãos `../<repo>` (`aresta_app`, `aresta_db`, `aresta_backend`, `arestaclimb.com`, `fixalog`, `aresta_api`) executando `openspec list --specs --json`, `openspec show` e leitura direta de código-fonte; para qualquer repositório ausente no disco local, consulta a API HTTP pública do GitHub (`https://api.github.com/repos/aresta-climb/<repo>/contents/...`). Ao concluir a exploração, instrui explicitamente o usuário a rodar `/grill-me` antes de `/propor-pea`.
  - `/propor-pea` cria uma branch limpa `pea/<slug>` a partir de `origin/main` do `aresta_api` (usando clone/worktree temporário isolado para não sujar o repositório atual), envia a branch e abre o PR via `gh pr create` (quando disponível) ou API REST do GitHub (`GITHUB_TOKEN`) / URL assistida de PR, gravando o número definitivo `PEA-NNNN`.

### 4. Validação Reutilizável de Governança PEA e `pr-code-validator.yml` Compatível com Forks

- **Workflow reutilizável central (`aresta-climb/.github/.github/workflows/validar-governanca-pea.yml`)**:
  - Recebe o corpo do PR (`github.event.pull_request.body`) e verifica:
    1. Exatamente uma opção marcada no bloco de Governança PEA (`[x] Funcionalidade nova / mudança de contrato` ou `[x] Dispensa PEA`).
    2. Se marcada a primeira opção: extrai `PEA-(\d{4})`, consulta `https://raw.githubusercontent.com/aresta-climb/aresta_api/main/peas/` (via API pública do GitHub `contents/peas` sem necessidade de token secreto, funcionando em PRs de Forks externos) e exige arquivo correspondente com `Status: Aprovada`.
- **Suítes de `pr-code-validator.yml` nos 5 repositórios de código** (todos usando checkout público `submodules: recursive` sem depender de `secrets.*` bloqueados em Forks):
  - `aresta_app`: Governança PEA + `flutter analyze --fatal-infos --fatal-warnings` + `flutter test` em `frontend/`.
  - `fixalog`: Governança PEA + `flutter analyze --fatal-infos --fatal-warnings` + `flutter test` em `app/`.
  - `aresta_backend`: Governança PEA + testes Deno de `supabase/functions/` (migrações, bibliotecas compartilhadas, cabeçalhos SPDX e Edge Functions) + testes Deno dos 6 Workers em `cloudflare/*/test/` (e ajuste de `deploy-functions.yml` para rodar apenas em `push`/`workflow_dispatch`, evitando falha por ausência de `SUPABASE_ACCESS_TOKEN` em PRs de Forks).
  - `arestaclimb.com`: Governança PEA + `npm ci` + `npx vitest run --coverage` + `npx vite build` (ajustando `vite.config.js` para exigir `SENTRY_AUTH_TOKEN` apenas quando `process.env.CI && process.env.GITHUB_EVENT_NAME !== 'pull_request' && process.env.NODE_ENV !== 'test'`, permitindo validação limpa do build estático em PRs).
  - `aresta_db`: Inclusão do job de Governança PEA no `pr-code-validator.yml` existente (com isenção automática para PRs automatizados de dados restritos a `database/`).

### 5. Portal `arestaclimb.com/contribuir` via SSG Estático

- Adição de `public/docs/contribuir.md` e `contribuir.html` (com `<link rel="canonical" href="https://arestaclimb.com/contribuir">` e `<main data-doc="/docs/contribuir.md">`), registrado em `vite.config.js` (`rollupOptions.input.contribuir`).
- O `pluginMarkdownSsg` pré-renderiza o guia completo em HTML estático durante `vite build` e o `pluginSitemap` inclui automaticamente `https://arestaclimb.com/contribuir` no `sitemap.xml`.

## Risks / Trade-offs

- **[Ordem de atualização de submódulos entre repositórios]** → Se um repositório pai (`aresta_app`, `fixalog`, `aresta_db`, `aresta_backend`) apontar para um SHA de submódulo (`aresta_api` ou `arestaclimb.com`) ainda não enviado ao GitHub, o CI falhará no checkout recursivo. **Mitigação**: Executar commits e pushes estritamente em ordem topológica (`aresta_api` → `aresta-climb/.github` → `arestaclimb.com` → repositórios consumidores).
- **[Alterações locais pré-existentes de croquis em `aresta_db`]** → O diretório local `aresta_db` possui edições em andamento em `database/` e `generated/`. **Mitigação**: Fazer stage explícito exclusivamente dos arquivos de governança (`git add AGENTS.md README.md openspec/config.yaml .agents/skills.json .github/... aresta_api`) sem tocar nos arquivos de croquis em andamento.
- **[Cabeçalhos SPDX estritos em `.yml`/`.yaml`/`.js`/`.ts`]** → Repositórios como `aresta_backend` validam cabeçalhos SPDX em arquivos `.yml` e `.yaml`. **Mitigação**: Incluir o cabeçalho SPDX padrão MPL-2.0 (`2026 Aresta Climb Contributors`) em todos os novos scripts, testes e workflows criados.

## Migration Plan

1. Implementar, testar (`pytest`, `ruff`, `mypy`) e publicar (`commit -s` + `push`) `peas/`, `skills/`, `validador_pea.py` e workflows em `aresta_api`.
2. Publicar `CONTRIBUTING.md`, `profile/README.md`, guia de Rulesets e workflow reutilizável `validar-governanca-pea.yml` em `aresta-climb/.github`.
3. Vincular submódulo `aresta_api`, criar `contribuir.html` + `public/docs/contribuir.md`, configurar governança e `pr-code-validator.yml` em `arestaclimb.com`, validar `vitest --coverage` + `vite build` e publicar.
4. Atualizar submódulos, `.agents/skills.json`, `AGENTS.md`, `openspec/config.yaml`, `README.md`, templates de PR e `pr-code-validator.yml` em `aresta_backend`, `aresta_db`, `fixalog` e `aresta_app`, validando as suítes locais, arquivando esta mudança OpenSpec e publicando em cada repositório.
5. Aplicar manualmente na interface do GitHub os dois Rulesets documentados em `aresta-climb/.github/docs/configuracao_rulesets_github.md` após o push inicial.
