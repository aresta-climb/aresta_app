# Proposal

## Why

A implementação direta de novas funcionalidades sem uma etapa prévia e estruturada de discussão de produto e alinhamento arquitetural vem causando retrabalho recorrente de código, suítes de testes 1:1 e Fakes determinísticos, além de manter as decisões concentradas apenas entre os mantenedores atuais. Instituir as **Propostas de Evolução do Aresta (PEAs)** no `aresta_api`, integradas ao GitHub Discussions, ao portal `https://arestaclimb.com/contribuir`, ao OpenSpec local de cada repositório e à validação automatizada de Pull Requests, elimina reimplementações evitáveis e abre um caminho claro para que escaladores, conquistadores e desenvolvedores externos contribuam com ideias, propostas e código.

## What Changes

- **Central de PEAs e Skills Transversais (`aresta_api`)**:
  - Criação do diretório `peas/` contendo `README.md`, o modelo em duas camadas `PEA-modelo.md` (Camada 1: Visão de Produto e Experiência para leitura universal; linha de corte explícita; Camada 2: Arquitetura de Alto Nível e Contratos) e a proposta inaugural `PEA-0001-processo-evolucao-pea.md`.
  - Adição de `.github/CODEOWNERS` exigindo revisão dos mantenedores (`@RenatoUtsch @eduardoutsch`), `.github/pull_request_template.md` e workflow `.github/workflows/pr-pea-validator.yml` validando metadados e estrutura das PEAs submetidas via Pull Request.
  - Criação das skills canônicas compartilhadas em `skills/explorar-pea/SKILL.md` (exploração somente-leitura com inspeção transversal dos `openspec/` e código-fonte de todos os repositórios do ecossistema, recomendando `/grill-me` antes da redação) e `skills/propor-pea/SKILL.md` (criação de branch limpa no `aresta_api`, abertura de PR e numeração `PEA-NNNN` pelo número do PR).
- **Portal Público `arestaclimb.com/contribuir` e Governança Organizacional (`aresta-climb/.github`)**:
  - Criação da página pública indexável `contribuir.html` pré-renderizada estaticamente a partir de `public/docs/contribuir.md` (com entrada no `vite.config.js` e geração automática no `sitemap.xml`), apresentando de forma acessível os caminhos de contribuição (Croquis no Editor, Ideias e PEAs, e Código/Bugfixes).
  - Adição de `CONTRIBUTING.md` organizacional, atualização de `profile/README.md` em `aresta-climb/.github` apontando para `https://arestaclimb.com/contribuir` e criação do workflow reutilizável `.github/workflows/validar-governanca-pea.yml` (mais guia de configuração de GitHub Rulesets `For pull requests only`).
- **Integração nos Repositórios de Código (`aresta_app`, `aresta_db`, `aresta_backend`, `arestaclimb.com`, `fixalog`)**:
  - Padronização do submódulo `aresta_api` (adicionando-o onde ainda não está vinculado e atualizando-o nos demais) e criação de `.agents/skills.json` apontando para o diretório `skills` do submódulo `aresta_api` sem duplicar arquivos de skill.
  - **BREAKING (Fluxo de Contribuição)**: Proibição explícita em `AGENTS.md`, `openspec/config.yaml` e `CONTRIBUTING.md` de iniciar mudanças OpenSpec ou implementações de funcionalidades novas sem uma `PEA-NNNN` com `Status: Aprovada` na branch `main` do `aresta_api` (mantendo via rápida direta via PR sem PEA para bugfixes, issues do Sentry, performance, dados de croquis e refatorações internas sem alteração de produto, com uso opcional de OpenSpec para planejamento técnico). Atualização dos `README.md` apontando para `https://arestaclimb.com/contribuir`.
  - Implantação de `.github/pull_request_template.md` com marcação obrigatória de Governança PEA e criação/atualização de `.github/workflows/pr-code-validator.yml` em `aresta_app`, `aresta_backend`, `arestaclimb.com`, `fixalog` e `aresta_db`, executando suíte de testes, análise estática, conformidade SPDX e verificação automática da PEA declarada no corpo do PR.

## Capabilities

### New Capabilities
- `governanca-pea`: Estrutura canônica de Propostas de Evolução do Aresta (`aresta_api/peas/`), skills transversais multi-repositório (`/explorar-pea` e `/propor-pea`), página pública `https://arestaclimb.com/contribuir` e validação automatizada de governança PEA e qualidade de código em Pull Requests.

### Modified Capabilities
- `governanca-licenciamento-spdx`: Atualização das diretrizes de contribuição (`CONTRIBUTING.md` e `README.md`) para apontar ao guia unificado `https://arestaclimb.com/contribuir`, documentar o fluxo orientado a Pull Requests e exigir referência a PEA aprovada para funcionalidades novas.

## Impact

- `aresta_api`: `peas/README.md`, `peas/PEA-modelo.md`, `peas/PEA-0001-processo-evolucao-pea.md`, `skills/explorar-pea/SKILL.md`, `skills/propor-pea/SKILL.md`, `src/validador_pea.py`, `src/validador_pea_test.py`, `.github/CODEOWNERS`, `.github/pull_request_template.md`, `.github/workflows/pr-pea-validator.yml`, `AGENTS.md` e `README.md`.
- `aresta-climb/.github`: `CONTRIBUTING.md`, `profile/README.md`, `docs/configuracao_rulesets_github.md` e `.github/workflows/validar-governanca-pea.yml`.
- `arestaclimb.com`: `contribuir.html`, `public/docs/contribuir.md`, `vite.config.js`, testes de build/sitemap, submódulo `aresta_api`, `.agents/skills.json`, `.github/pull_request_template.md`, `.github/workflows/pr-code-validator.yml`, `AGENTS.md`, `openspec/config.yaml` e `README.md`.
- `aresta_app`: `AGENTS.md`, `CONTRIBUTING.md`, `README.md`, `openspec/config.yaml`, `.agents/skills.json`, `.github/pull_request_template.md`, `.github/workflows/pr-code-validator.yml` e atualização dos submódulos `frontend/lib/aresta_api` e `frontend/legal/repo`.
- `aresta_db`: `AGENTS.md`, `README.md`, `openspec/config.yaml`, `.agents/skills.json`, `.github/pull_request_template.md`, `.github/workflows/pr-code-validator.yml` e atualização do submódulo `aresta_api`.
- `aresta_backend`: `AGENTS.md`, `README.md`, `openspec/config.yaml`, `.agents/skills.json`, `.github/pull_request_template.md`, `.github/workflows/pr-code-validator.yml` e atualização do submódulo `aresta_api`.
- `fixalog`: `AGENTS.md`, `README.md`, `openspec/config.yaml`, submódulo `aresta_api`, `app/legal/repo`, `.agents/skills.json`, `.github/pull_request_template.md` e `.github/workflows/pr-code-validator.yml`.
