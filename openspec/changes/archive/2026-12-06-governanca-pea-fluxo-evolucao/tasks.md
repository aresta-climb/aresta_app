# Tasks

## 1. Central de PEAs, Validador e Skills Transversais (`aresta_api`)

- [x] 1.1 Escrever em TDD os testes comportamentais em `src/validador_pea_test.py` cobrindo validação de metadados obrigatórios (`Status`, `Autor`, `Data`, `Repositórios Impactados`), linha de corte explícita e seções da Camada 1 (inclusive proposta preenchida apenas até a Camada 1), executar `uv run pytest src/validador_pea_test.py` (Red) e implementar `src/validador_pea.py` até atingir 100% de cobertura com `uv run pytest`, `uv run ruff check .` e `uv run mypy .` (Green).
- [x] 1.2 Criar `peas/README.md`, `peas/PEA-modelo.md` (estruturado em Camada 1 de Produto + linha de corte + Camada 2 de Arquitetura) e a proposta fundacional `peas/PEA-0001-processo-evolucao-pea.md` (`Status: Aprovada`), verificando a aprovação de `PEA-0001` via `uv run python -m src.validador_pea peas/`.
- [x] 1.3 Criar as skills compartilhadas `skills/explorar-pea/SKILL.md` (modo somente-leitura, varredura de `openspec/` e código nas pastas irmãs locais + fallback HTTP na API pública do GitHub, sem ASCII art e recomendando `/grill-me` antes da redação) e `skills/propor-pea/SKILL.md` (branch limpa em `aresta_api`, abertura de PR e numeração `PEA-NNNN`), registrando `.agents/skills.json` no próprio `aresta_api` e verificando a presença e sintaxe JSON do arquivo.
- [x] 1.4 Adicionar `.github/CODEOWNERS` (`@RenatoUtsch @eduardoutsch`), `.github/pull_request_template.md`, `.github/workflows/pr-pea-validator.yml` e atualizar `AGENTS.md` e `README.md` de `aresta_api` apontando para `https://arestaclimb.com/contribuir`, verificando que toda a suíte `uv run pytest` continua 100% verde antes de assinar commit (`git commit -s`) e publicar na `origin/main` do `aresta_api`.

## 2. Governança Organizacional e Workflow Reutilizável (`aresta-climb/.github`)

- [x] 2.1 Criar `.github/workflows/validar-governanca-pea.yml` (workflow reutilizável compatível com Forks externos que valida a marcação de Governança PEA no corpo do PR e confirma na `main` pública de `aresta_api` a existência de `peas/PEA-NNNN-*.md` com `Status: Aprovada`), verificando a validade estrutural do YAML e a cobertura dos casos de nova funcionalidade, dispensa e omissão.
- [x] 2.2 Criar `CONTRIBUTING.md` organizacional, `docs/configuracao_rulesets_github.md` (passo a passo dos Rulesets `For pull requests only` e bypass de bots) e atualizar `profile/README.md` apontando para `https://arestaclimb.com/contribuir`, assinando commit (`git commit -s`) e publicando em `aresta-climb/.github`.

## 3. Portal Público `arestaclimb.com/contribuir` e Validador Web (`arestaclimb.com`)

- [x] 3.1 Escrever em TDD teste unitário/integração em `src/` verificando a pré-renderização SSG de `contribuir.html` (`data-doc="/docs/contribuir.md"`) e sua inclusão canônica em `sitemap.xml` (Red), criar `public/docs/contribuir.md`, `contribuir.html` e ajustar `vite.config.js` (entrada `contribuir` e liberação de `vite build` em `pull_request` sem exigir `SENTRY_AUTH_TOKEN`), confirmando 100% de cobertura em `npx vitest run --coverage` e sucesso em `npx vite build` (Green).
- [x] 3.2 Vincular o submódulo `aresta_api`, criar `.agents/skills.json`, `.github/pull_request_template.md`, `.github/workflows/pr-code-validator.yml` e atualizar `AGENTS.md`, `openspec/config.yaml` e `README.md` de `arestaclimb.com` com as travas de PEA aprovada e link para `/contribuir`, validando `npx vitest run --coverage`, assinando commit (`git commit -s`) e publicando em `aresta-climb/arestaclimb.com`.

## 4. Integração em `aresta_backend`, `aresta_db` e `fixalog`

- [x] 4.1 Em `aresta_backend`: atualizar submódulo `aresta_api`, adicionar `.agents/skills.json`, `.github/pull_request_template.md` e `.github/workflows/pr-code-validator.yml` (com cabeçalhos SPDX MPL-2.0 e execução de Governança PEA + testes Deno de `supabase/functions/` e `cloudflare/*/test/`), ajustar `deploy-functions.yml` para não exigir segredos de deploy em `pull_request`, atualizar `AGENTS.md`, `openspec/config.yaml` e `README.md`, validar conformidade com `validador_cabecalhos_spdx_test.ts`, commitar (`git commit -s`) e publicar.
- [x] 4.2 Em `aresta_db`: atualizar submódulo `aresta_api`, adicionar `.agents/skills.json`, `.github/pull_request_template.md`, integrar a validação de Governança PEA em `.github/workflows/pr-code-validator.yml` (preservando isenção automática para PRs restritos a `database/`), atualizar `AGENTS.md`, `openspec/config.yaml` e `README.md`, validar `uv run ruff check` nos scripts afetados e fazer stage/commit (`git commit -s`) + `git push` exclusivamente dos arquivos de governança (mantendo intocadas as alterações locais em `database/` e `generated/`).
- [x] 4.3 Em `fixalog`: vincular submódulo `aresta_api` e atualizar `app/legal/repo`, criar `.agents/skills.json`, `.github/pull_request_template.md` e `.github/workflows/pr-code-validator.yml` (`flutter analyze --fatal-infos --fatal-warnings` + `flutter test` em `app/` + Governança PEA), atualizar `AGENTS.md`, `openspec/config.yaml` e `README.md`, validar análise estática/testes em `app/`, commitar (`git commit -s`) e publicar.

## 5. Integração e Verificação Final no `aresta_app`

- [x] 5.1 Atualizar os submódulos `frontend/lib/aresta_api` e `frontend/legal/repo` em `aresta_app`, criar `.agents/skills.json` apontando para `frontend/lib/aresta_api/skills` e verificar a resolução dos arquivos `SKILL.md` compartilhados.
- [x] 5.2 Criar `.github/pull_request_template.md` e `.github/workflows/pr-code-validator.yml` em `aresta_app` executando Governança PEA, `flutter analyze --fatal-infos --fatal-warnings` e `flutter test` em `frontend/`, além de atualizar `AGENTS.md`, `CONTRIBUTING.md`, `README.md` e `openspec/config.yaml` com a exigência de PEA aprovada para funcionalidades novas e o link para `https://arestaclimb.com/contribuir`.
- [x] 5.3 Executar `flutter analyze --fatal-infos --fatal-warnings` e `flutter test test/legal/conformidade_spdx_test.dart` em `aresta_app/frontend` confirmando integridade total antes do arquivamento da mudança OpenSpec.

## Workflow follow-up

- Sincronizar as especificações delta (`governanca-pea` e `governanca-licenciamento-spdx`) para `openspec/specs/` e arquivar a mudança `governanca-pea-fluxo-evolucao` com `/openspec-archive-change`.
- Assinar commit (`git commit -s`) e executar `git push` em `aresta_app` consolidando a mudança arquivada e todos os artefatos de governança.
