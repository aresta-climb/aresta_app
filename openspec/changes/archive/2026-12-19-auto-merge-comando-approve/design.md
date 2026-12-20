# Design

## Context

Veja `proposal.md` para a motivação completa. Na organização `aresta-climb`, todos os 8 repositórios públicos (`aresta-climb/.github`, `aresta_app`, `aresta_backend`, `arestaclimb.com`, `fixalog`, `umami`, `aresta_api` e `aresta_db`) já recebem os secrets organizacionais `BOT_CLIENT_ID` e `BOT_PRIVATE_KEY` do GitHub App `aresta-climb-bot` (`Integration: 3572763`). O repositório `aresta-climb/.github` já hospeda o workflow reutilizável `validar-governanca-pea.yml` consumido pelos demais repositórios.

Restrições técnicas reais verificadas na API do GitHub:
- O endpoint `GET /repos/{owner}/{repo}/collaborators/{username}/permission` requer apenas `metadata: read` no GitHub App e retorna `permission` em `{"admin", "write", "read", "none"}` (`maintain` retorna `"write"`).
- A mutation GraphQL `enablePullRequestAutoMerge` aceita `pullRequestId`, `mergeMethod` (`MERGE` | `SQUASH` | `REBASE`) e `expectedHeadOid` (trava explícita ao SHA do HEAD), mas falha com erro `"Pull request is in clean status"` quando todos os checks obrigatórios já passaram — exigindo ramo explícito para merge imediato nesse estado.
- O check obrigatório `DCO` (`integration_id: 1861`) não suporta eventos `merge_group` (impossibilitando Merge Queue nativo) nem aceita commits de merge gerados pela API REST `update-branch` (pois não incluem `Signed-off-by`).
- Pull Requests automatizados do ecossistema são abertos por `aresta-climb-triagem[bot]` e `editor-aresta[bot]`, nunca por `aresta-climb-bot[bot]`.

## Goals / Non-Goals

**Goals:**
- Centralizar 100% da lógica de `/approve` e `/aprovar` em um módulo Python limpo, desacoplado e com 100% de cobertura TDD em `aresta-climb/.github`, chamado por um único workflow reutilizável (`workflow_call`).
- Manter chamadores `.github/workflows/pr-approve.yml` mínimos (~15-25 linhas) nos repositórios consumidores.
- Eliminar desperdício de minutos de runner em polling usando GitHub Auto-Merge nativo (~10s por execução) com feedback visual nativo na interface do PR.
- Garantir segurança ponta a ponta: checagem real de permissão via API, trava de SHA, `dismiss_stale_reviews_on_push: true`, exclusão automática de branches pós-merge (`delete_branch_on_merge: true`), proteção da branch `main` do próprio `.github` e dupla proteção para `peas/` no `aresta_api`.
- Aplicar as correções de segurança equivalentes (permissão real, linha própria, `/approve` ou `/aprovar`, `dismiss_stale_reviews_on_push: true`) no integrador dedicado do `aresta_db`.

**Non-Goals:**
- Substituir o `pr-integrator.yml` do `aresta_db` por Auto-Merge nativo (o `aresta_db` exige compilação e commit de `generated/` via `deploy_generated.py` antes do merge).
- Configurar rulesets ou auto-merge em `aresta_intelligence` (repositório privado sob plano GitHub Free sem suporte a Rulesets).
- Introduzir Merge Queue ou auto-update com push automático da `main`.

## Decisions

### 1. Módulo Python testável + Workflow reutilizável em `aresta-climb/.github`
- **Escolha:** Criar `src/auto_merge_pr.py`, `src/cliente_github_auto_merge_fake.py`, `src/cliente_github_auto_merge_fake_test.py` e `src/auto_merge_pr_test.py` em `aresta-climb/.github` (com `pyproject.toml` mínimo usando `pytest`, `pytest-cov`, `ruff`, `mypy`), executados pelo workflow reutilizável `.github/workflows/auto-merge-approve.yml` (que faz checkout de `aresta-climb/.github@main` em um subdiretório temporário para executar o módulo com `python3`, sem depender de pacotes externos em runtime — biblioteca padrão `urllib` + `gh` CLI já pré-instalado no `ubuntu-latest`).
- **Por quê:** Evita bash/python inline não testável em YAML, segue os Princípios II, III, IV e V do ecossistema Aresta (modularidade, 100% cobertura comportamental, Fake determinístico testado, zero mocks de código interno) e mantém execução ultrarrápida (~10s sem `uv sync` em runtime).
- **Alternativa descartada:** Script Python inline dentro do YAML (difícil de manter e impossível de testar com TDD e 100% de cobertura).

### 2. GitHub Auto-Merge nativo + Revisão `APPROVED` do `aresta-climb-bot` (Opção A)
- **Escolha:** Após validar permissão e caminhos bloqueados, o `aresta-climb-bot` submete revisão `APPROVED` vinculada ao `head_sha` e consulta o estado de mergeabilidade:
  - Se `mergeable == "CONFLICTING"`: falha de forma explícita comentando sobre conflitos.
  - Se `mergeStateStatus == "CLEAN"` (todos os checks obrigatórios já passaram): executa merge imediato via REST/CLI com `--match-head-commit <head_sha>` e método escolhido.
  - Caso contrário (checks ainda pendentes ou rodando): executa a mutation GraphQL `enablePullRequestAutoMerge` com `pullRequestId`, `mergeMethod` e `expectedHeadOid = head_sha`. Se o estado tiver virado `CLEAN` no exato milissegundo entre as duas chamadas (erro explícito `"Pull request is in clean status"`), executa o merge imediato com `--match-head-commit <head_sha>`.
- **Por quê:** Zero minutos de runner desperdiçados esperando CI de 15 min de Flutter, badge e botão nativo *"Disable auto-merge"* na UI do GitHub, e preservação de eventos `on: push` na branch padrão após o merge (porque a ação é feita pelo GitHub App e não por `GITHUB_TOKEN`).

### 3. Concorrência com `strict_required_status_checks_policy: false` (Opção 3B)
- **Escolha:** Definir `strict_required_status_checks_policy: false` nos rulesets dos repositórios com Auto-Merge nativo (`aresta_app`, `aresta_backend`, `arestaclimb.com`, `fixalog`, `umami`, `aresta_api`, `.github`), mantendo todos os checks obrigatórios, `DCO`, bloqueio de conflitos e `dismiss_stale_reviews_on_push: true`.
- **Por quê:** Com `DCO` obrigatório, tanto o Merge Queue quanto `PUT /update-branch` travam ou quebram o DCO; desligar `strict` permite que múltiplos PRs com `/aprovar` em paralelo integrem sequencialmente sem re-executar 15 minutos de CI de Flutter. No `aresta_db`, mantém-se `strict: true` pois o `pr-integrator.yml` já ressincroniza com `git commit -s`.

### 4. Dupla proteção de PEAs em `aresta_api`
- **Escolha:**
  1. Workflow `pr-approve.yml` em `aresta_api` passa `caminhos_bloqueados: "peas/"` ao workflow reutilizável, que lista todas as páginas de arquivos do PR e verifica `filename` e `previous_filename`.
  2. `.github/CODEOWNERS` em `aresta_api` restringe a posse declarada a `/peas/ @RenatoUtsch @eduardoutsch` e o ruleset ativa `require_code_owner_review: true`.
- **Por quê:** O motor nativo de rulesets do GitHub garante revisão cruzada humana em qualquer alteração em `/peas/` mesmo independentemente do workflow, enquanto alterações em `proto/`, `openapi/`, `sql/`, `skills/` e `src/` continuam elegíveis para `/approve` e `/aprovar` pelo bot.

### 5. Gatilhos do workflow chamador nos repositórios
- **Escolha:** Cada repositório instala `.github/workflows/pr-approve.yml` escutando `issue_comment: types: [created]` (com filtro rápido no `if` para PR + presença de `/approve` ou `/aprovar` case-insensitive) e `pull_request_review: types: [submitted]` (quando `state == 'approved'` e o autor do PR é `aresta-climb-bot[bot]`, para ativar auto-merge após aprovação humana caso já haja pedido `/approve` ou `/aprovar`).
- **Por quê:** O filtro `if` no caller evita disparar runners em comentários comuns de PR, enquanto a validação estrita em linha própria e permissão real via API acontece dentro do módulo Python no workflow reutilizável.

## Risks / Trade-offs

- **[Risco] Conflito semântico entre dois PRs paralelos (`strict: false`)** → Mitigação: conflitos textuais continuam bloqueados pelo GitHub e a suíte completa roda na `main` ou no próximo PR; aceito explicitamente frente ao custo de re-execução de CI Flutter e incompatibilidade do DCO com Merge Queue.
- **[Risco] Alteração maliciosa no próprio `aresta-climb/.github`** → Mitigação: criação de Branch Ruleset na `main` de `aresta-climb/.github` exigindo PR, DCO, CI verde de testes Python e `dismiss_stale_reviews_on_push: true`.
- **[Risco] `aresta_db` descartando aprovação humana quando `pr-integrator.yml` commita `generated/` com `dismiss_stale_reviews_on_push: true`** → Mitigação: verificado que `aresta-climb-bot` (`Integration: 3572763`) já está configurado como `exempt` no bypass do ruleset do `aresta_db`, permitindo que o próprio integrador finalize o merge após compilar `generated/` enquanto bloqueia pushes externos antes da integração.

## Migration Plan

1. Implementar módulo Python, testes TDD (100% cobertura), workflow reutilizável, CI e documentação em branch de PR em `aresta-climb/.github`; validar CI verde e integrar na `main`.
2. Configurar via GitHub API em todos os repositórios alvo: `allow_auto_merge: true`, `delete_branch_on_merge: true`, atualização dos rulesets (`dismiss_stale_reviews_on_push: true`, `strict: false`, bypass de `aresta-climb-bot` onde ausente, `require_code_owner_review: true` em `aresta_api`) e criação do ruleset na `main` de `aresta-climb/.github`.
3. Abrir e integrar PRs em `aresta_api` (caller + `CODEOWNERS`), `aresta_backend`, `arestaclimb.com`, `fixalog`, `umami`, `aresta_db` (reforço de segurança em `pr-integrator.yml` + `integrador_pr_lib.py`) e `aresta_app` (caller + arquivamento OpenSpec), exercitando `/aprovar` em produção nos PRs após o passo 2.
4. Rollback: basta desabilitar `allow_auto_merge` ou remover `pr-approve.yml` no repositório desejado; nenhum dado persistente ou contrato é afetado.
