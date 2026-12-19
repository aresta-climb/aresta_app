# Proposal

## Why

Hoje, mantenedores com permissão de escrita/administração na organização `aresta-climb` não conseguem aprovar os próprios Pull Requests no GitHub e todos os repositórios estão com `allow_auto_merge: false`, forçando a escolha entre esperar o CI terminar (5 a 15 minutos em projetos Flutter) para voltar e fazer bypass manual do ruleset ou realizar force-merge pulando testes. Além disso, o fluxo `/approve` existente apenas no `aresta_db` valida apenas `author_association` (sem confirmar permissão real de push no repositório), dispara em qualquer substring no texto do comentário e todos os rulesets mantêm `dismiss_stale_reviews_on_push: false`.

Esta mudança dispensa PEA formal por tratar-se exclusivamente de automação interna de CI/CD, segurança de rulesets e experiência de desenvolvimento (sem alteração de produto ou de contratos da `aresta_api`).

## What Changes

- Centralizar em `aresta-climb/.github` um módulo Python modular (com 100% de cobertura comportamental via TDD e Fake determinístico testado) e um workflow reutilizável (`.github/workflows/auto-merge-approve.yml`) acionado por comentários `/approve` ou `/aprovar` em linha própria (com método opcional `merge`, `squash` ou `rebase`, padrão `merge`).
- Validar permissão real do autor do comentário via API do GitHub (`admin` ou `write`, abrangendo `maintain`), rejeitando usuários sem escrita, Pull Requests em rascunho (*Draft*) e alterações em caminhos bloqueados.
- Fazer o `aresta-climb-bot` submeter review `APPROVED` amarrado ao `head_sha` atual do PR e ativar o **GitHub Auto-Merge nativo** (`enablePullRequestAutoMerge` com `expectedHeadOid`) ou executar merge imediato (`--match-head-commit`) quando todas as checagens já estiverem verdes (`CLEAN`).
- Suportar reação ao evento `pull_request_review` (`approved`) e tratamento explícito *fail-fast* caso algum PR futuro seja aberto pelo próprio `aresta-climb-bot`.
- Proteger `aresta_api` com dupla defesa contra auto-aprovação de PEAs: bloqueio explícito de `peas/` (incluindo renames com paginação completa) no workflow reutilizável **e** `CODEOWNERS` focado em `/peas/` combinado com `require_code_owner_review: true` no ruleset.
- Implantar o chamador leve `.github/workflows/pr-approve.yml` em `aresta-climb/.github`, `aresta_app`, `aresta_backend`, `arestaclimb.com`, `fixalog`, `umami` e `aresta_api`.
- Configurar nos repositórios alvo `allow_auto_merge: true`, `delete_branch_on_merge: true`, `dismiss_stale_reviews_on_push: true` e `strict_required_status_checks_policy: false` (permitindo integração fluida de PRs concorrentes sem conflito com DCO), além de criar o ruleset de proteção da `main` em `aresta-climb/.github` e alinhar o bypass do `aresta-climb-bot` em `aresta_backend` e `arestaclimb.com`.
- Reforçar o integrador dedicado do `aresta_db` (`pr-integrator.yml` e `serving/integrador_pr_lib.py`) para verificar permissão real via API, aceitar `/approve` ou `/aprovar` em linha própria, ativar `dismiss_stale_reviews_on_push: true` e manter seu fluxo próprio de compilação `deploy_generated.py`.
- Atualizar `docs/configuracao_rulesets_github.md` em `aresta-climb/.github` refletindo a configuração canônica de rulesets e auto-merge.

## Capabilities

### New Capabilities
- `automacao-auto-merge-approve`: Automação centralizada de aprovação e auto-merge nativo via comandos `/approve` e `/aprovar` em Pull Requests da organização `aresta-climb`, com verificação real de permissões, trava por SHA contra pushes pós-aprovação e bloqueio configurável de caminhos sensíveis (como PEAs em `aresta_api`).

### Modified Capabilities
<!-- Nenhuma especificação existente tem seus requisitos modificados. -->

## Impact

- **Repositório central (`aresta-climb/.github`)**: novo módulo Python e suíte TDD, workflow reutilizável `.github/workflows/auto-merge-approve.yml`, caller `.github/workflows/pr-approve.yml`, CI `pr-code-validator.yml`, novo ruleset na `main` e atualização de `docs/configuracao_rulesets_github.md`.
- **Repositórios consumidores (`aresta_app`, `aresta_backend`, `arestaclimb.com`, `fixalog`, `umami`, `aresta_api`)**: adição de `.github/workflows/pr-approve.yml`, habilitação de `allow_auto_merge` e `delete_branch_on_merge`, atualização dos rulesets; no `aresta_api`, ajuste de `.github/CODEOWNERS` para `/peas/`.
- **Repositório de dados (`aresta_db`)**: fortalecimento de segurança em `.github/workflows/pr-integrator.yml`, `serving/integrador_pr_lib.py`, `serving/cliente_gh_integrador_fake.py` e respectivos testes, mais `dismiss_stale_reviews_on_push: true` no ruleset.
- **Zero impacto em runtime do aplicativo Flutter ou contratos binários/REST da `aresta_api`**.
