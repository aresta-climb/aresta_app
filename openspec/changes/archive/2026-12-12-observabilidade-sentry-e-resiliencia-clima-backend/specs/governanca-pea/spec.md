# Spec Delta

## ADDED Requirements

### Requirement: Observabilidade Obrigatória no Sentry e Fail-Fast nos Princípios do Ecossistema
Os documentos `AGENTS.md` de todos os 6 repositórios do ecossistema (`aresta_api`, `aresta_backend`, `aresta_db`, `arestaclimb.com`, `fixalog` e `aresta_app`) e as skills compartilhadas de PEA (`/explorar-pea` e `/propor-pea`) DEVEM (MUST) exigir filosofia Fail-Fast e reporte explícito ao Sentry de comportamentos inesperados, violações de invariantes e degradações de contingência em toda funcionalidade nova ou refatorada.

#### Scenario: Conformidade dos princípios de engenharia nos 6 repositórios
- **WHEN** um desenvolvedor ou agente autônomo consultar o `AGENTS.md` de qualquer um dos 6 repositórios (incluindo `fixalog`) ao implementar ou revisar código
- **THEN** o documento DEVE conter o princípio explícito de `Fail-Fast, Proibição de Fallbacks Silenciosos e Observabilidade Obrigatória no Sentry`, proibindo ocultar falhas em `console.warn`, `print` ou colunas de banco sem instrumentar o relator oficial do Sentry (com deduplicação em rotinas periódicas).

#### Scenario: Verificação de observabilidade Sentry durante exploração e proposição de PEA
- **WHEN** as skills `/explorar-pea` ou `/propor-pea` avaliarem a arquitetura técnica de uma mudança
- **THEN** as instruções DEVEM orientar explicitamente a definição de como falhas inesperadas e contingências autorizadas serão reportadas ao Sentry sem degradação silenciosa.
