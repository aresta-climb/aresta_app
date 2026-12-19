# Tasks

## 1. Biblioteca e Workflow Reutilizável em `aresta-climb/.github`

- [x] 1.1 Criar estrutura Python (`pyproject.toml`), `src/cliente_github_auto_merge_fake.py`, `src/cliente_github_auto_merge_fake_test.py`, `src/auto_merge_pr_test.py` (Red) e implementar `src/auto_merge_pr.py` (Green/Refactor) com validação de comandos `/approve` e `/aprovar` em linha própria, método opcional (`merge`, `squash`, `rebase`), permissão real (`admin`/`write`), bloqueio de caminhos paginado (incluindo `previous_filename`), rejeição de rascunho/conflito, tratamento de PR de bot, revisão `APPROVED` e ativação de GitHub Auto-Merge (`expectedHeadOid`) ou merge imediato (`--match-head-commit`); verificar 100% de cobertura com `uv run pytest --cov=src --cov-fail-under=100`, `ruff` e `mypy`.
- [x] 1.2 Criar workflow reutilizável `.github/workflows/auto-merge-approve.yml`, chamador `.github/workflows/pr-approve.yml`, CI `.github/workflows/pr-code-validator.yml`, `.github/pull_request_template.md` e atualizar `docs/configuracao_rulesets_github.md` em `aresta-climb/.github`; validar sintaxe YAML e executar suíte de testes local.
- [x] 1.3 Abrir Pull Request em `aresta-climb/.github`, aguardar CI verde e integrar na `main` para disponibilizar o workflow reutilizável `@main`.

## 2. Configurações de Repositório e Rulesets no GitHub

- [x] 2.1 Ativar `allow_auto_merge: true` e `delete_branch_on_merge: true` nos 8 repositórios públicos (`aresta-climb/.github`, `aresta_app`, `aresta_backend`, `arestaclimb.com`, `fixalog`, `umami`, `aresta_api`, `aresta_db`, mantendo `allow_auto_merge` conforme aplicável) e verificar via `gh api`.
- [x] 2.2 Atualizar os rulesets de `aresta_app`, `aresta_backend`, `arestaclimb.com`, `fixalog`, `umami`, `aresta_api` e `aresta_db` (`dismiss_stale_reviews_on_push: true`, `strict_required_status_checks_policy: false` exceto `aresta_db`, bypass do `aresta-climb-bot` em `aresta_backend` e `arestaclimb.com`, `require_code_owner_review: true` em `aresta_api`) e criar o ruleset de proteção na `main` de `aresta-climb/.github`; confirmar cada ruleset via `gh api`.

## 3. Integração nos Repositórios de Código e Dupla Proteção em `aresta_api`

- [x] 3.1 Em `aresta_api`, adicionar `.github/workflows/pr-approve.yml` com `caminhos_bloqueados: "peas/"`, atualizar `.github/CODEOWNERS` para cobrir apenas `/peas/ @RenatoUtsch @eduardoutsch`, executar `uv run pytest`, `ruff` e `mypy`, abrir PR e integrar na `main`.
- [x] 3.2 Adicionar `.github/workflows/pr-approve.yml` em `aresta_backend`, `arestaclimb.com`, `fixalog` e `umami`, abrir PR em cada repositório, aguardar CI verde e integrar na branch padrão.

## 4. Reforço de Segurança do Integrador Dedicado no `aresta_db`

- [x] 4.1 Atualizar `serving/cliente_gh_integrador_fake.py`, `serving/cliente_gh_integrador_fake_test.py`, `serving/integrador_pr_lib_test.py` (Red) e implementar em `serving/integrador_pr_lib.py` + `.github/workflows/pr-integrator.yml` a validação de permissão real via API (`admin`/`write`) e reconhecimento de `/approve` ou `/aprovar` em linha própria; verificar 100% de cobertura com `uv run pytest --cov=serving/integrador_pr_lib --cov=serving/cliente_gh_integrador_fake --cov-fail-under=100`, `ruff` e `mypy`, abrir PR e integrar na `main`.

## 5. Integração no `aresta_app` e Verificação Ponta a Ponta

- [x] 5.1 Adicionar `.github/workflows/pr-approve.yml` em `aresta_app` e validar localmente com `flutter analyze --fatal-infos --fatal-warnings` e `flutter test` em `frontend/`.

## Workflow follow-up

- Executar `openspec-archive-change` (sincronizando `automacao-auto-merge-approve` em `openspec/specs/` e movendo a mudança para `openspec/changes/archive/`).
- Commitar, fazer push, abrir Pull Request no `aresta_app`, testar `/aprovar` em produção e confirmar o auto-merge após CI verde.
