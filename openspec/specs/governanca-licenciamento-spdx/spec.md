# Especificação de Governança, Licenciamento e SPDX

## Purpose

Definir os invariantes legais, de licenciamento de código aberto (MPL-2.0), proteção de marca e direitos autorais de croquis, diretrizes de contribuição com DCO e conformidade automatizada de cabeçalhos SPDX no repositório `aresta_app`.

## Requirements

### Requirement: Licença Mozilla Public License 2.0
O repositório DEVE (MUST) conter o texto integral da licença Mozilla Public License 2.0 (MPL-2.0) em seu arquivo raiz `LICENSE`.

#### Scenario: Presença do arquivo de licença MPL 2.0
- **WHEN** o repositório é inspecionado na raiz
- **THEN** o arquivo `LICENSE` existe e contém os termos oficiais e completos da licença MPL 2.0

### Requirement: Documentação de Marca e Ativos
O arquivo `README.md` raiz DEVE (MUST) delimitar expressamente a separação entre o código-fonte livre sob MPL 2.0, a titularidade das marcas registradas ("Aresta", "Aresta Climb", logotipos e identidade visual) e os direitos autorais dos dados e croquis de escalada.

#### Scenario: Leitura da seção legal no README
- **WHEN** o desenvolvedor ou usuário acessa o `README.md`
- **THEN** visualiza a declaração explícita de que a licença de código não transfere direitos de uso de marca nem dos dados comerciais/oficiais de croquis

### Requirement: Diretrizes de Contribuição com DCO
O repositório DEVE (MUST) fornecer um guia de contribuição em `CONTRIBUTING.md` (referenciado também em `README.md`) apontando para o portal unificado `https://arestaclimb.com/contribuir`, detalhando a exigência do Developer Certificate of Origin (DCO v1.1) via commits assinados (`git commit -s`), o fluxo orientado a Pull Requests sem pushes diretos na `main`, a obrigatoriedade de PEA aprovada para funcionalidades novas e os princípios em `AGENTS.md`.

#### Scenario: Orientação a novos contribuidores
- **WHEN** um contribuidor abre o arquivo `CONTRIBUTING.md` ou a seção de contribuição do `README.md`
- **THEN** encontra o link direto para `https://arestaclimb.com/contribuir`, instruções claras de assinatura de commits com `-s`, a regra de governança PEA vs. via rápida de bugfixes e a referência direta ao `AGENTS.md`.

### Requirement: Identificadores SPDX em Arquivos de Código
Todos os arquivos de código-fonte Dart (`.dart`) presentes no projeto (em `frontend/lib/`, `frontend/test/` e scripts de `frontend/tool/`) DEVEM (MUST) conter no topo do arquivo o identificador SPDX e o aviso de direitos autorais padronizados.

#### Scenario: Estrutura do cabeçalho SPDX
- **WHEN** qualquer arquivo `.dart` de autoria do projeto é lido
- **THEN** as primeiras linhas contêm exatamente:
  ```dart
  // SPDX-FileCopyrightText: Copyright (C) <ANO>=2026 Aresta Climb Contributors
  // SPDX-License-Identifier: MPL-2.0
  ```

### Requirement: Teste Automatizado de Conformidade SPDX
A suíte de testes de unidade do projeto DEVE (MUST) conter um teste automatizado (`frontend/test/legal/conformidade_spdx_test.dart`) que varre todos os arquivos `.dart` do projeto e falha se algum arquivo não contiver o identificador SPDX e copyright válidos.

#### Scenario: Execução do teste de conformidade de licença
- **WHEN** o comando de teste de conformidade (`flutter test test/legal/conformidade_spdx_test.dart`) é executado
- **THEN** o teste verifica 100% dos arquivos Dart do projeto e passa com sucesso apenas se todos possuírem o cabeçalho SPDX obrigatório
