# Spec Delta

## MODIFIED Requirements

### Requirement: Diretrizes de Contribuição com DCO
O repositório DEVE (MUST) fornecer um guia de contribuição em `CONTRIBUTING.md` (referenciado também em `README.md`) apontando para o portal unificado `https://arestaclimb.com/contribuir`, detalhando a exigência do Developer Certificate of Origin (DCO v1.1) via commits assinados (`git commit -s`), o fluxo orientado a Pull Requests sem pushes diretos na `main`, a obrigatoriedade de PEA aprovada para funcionalidades novas e os princípios em `AGENTS.md`.

#### Scenario: Orientação a novos contribuidores
- **WHEN** um contribuidor abre o arquivo `CONTRIBUTING.md` ou a seção de contribuição do `README.md`
- **THEN** encontra o link direto para `https://arestaclimb.com/contribuir`, instruções claras de assinatura de commits com `-s`, a regra de governança PEA vs. via rápida de bugfixes e a referência direta ao `AGENTS.md`.
