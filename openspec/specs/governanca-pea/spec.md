# governanca-pea Specification

## Purpose

Estabelecer o fluxo transversal de Propostas de Evolução do Aresta (PEAs), conectando exploração multi-repositório, aprovação prévia de produto e arquitetura, portal público de orientação a contribuidores e validação automatizada em Pull Requests antes da especificação OpenSpec e da codificação TDD.

## Requirements

### Requirement: Repositório Central e Modelo em Duas Camadas para PEAs
O repositório canônico de contratos (`aresta_api`) DEVE (MUST) manter no diretório `peas/` o índice do processo, a proposta inaugural, eventuais anexos técnicos opcionais em `peas/anexos/` e o modelo `PEA-modelo.md` dividido em duas camadas separadas por linha de corte explícita: Camada 1 voltada a produto e experiência do usuário e Camada 2 voltada à arquitetura técnica e contratos impactados, dispensando campo `Status` em propostas completas.

#### Scenario: Contribuidor redige proposta focada apenas em visão de produto
- **WHEN** um contribuidor cria uma nova PEA copiando `peas/PEA-modelo.md`, declara `- **Status**: Rascunho` no cabeçalho e preenche integralmente os metadados e a Camada 1 (Resumo, Problema, Experiência do Usuário e Fora de Escopo) até a linha de corte
- **THEN** o documento mantém estrutura válida de revisão inicial de produto, permitindo que os mantenedores complementem a Camada 2 técnica e removam `- **Status**: Rascunho` antes da aprovação final.

#### Scenario: Validação estrutural de metadados obrigatórios da PEA
- **WHEN** um Pull Request adiciona ou altera um arquivo `peas/PEA-NNNN-<slug>.md` sem os campos obrigatórios de cabeçalho (`PEA`, `Autor`, `Data`, `Repositórios Impactados`), com valor de `Status` inválido ou sem as seções obrigatórias
- **THEN** a verificação automatizada do Pull Request no `aresta_api` falha apontando exatamente a seção ou metadado inválido.

### Requirement: Numeração Sem Colisão e Revisão Obrigatória de PEAs
Toda nova PEA submetida ao `aresta_api` DEVE (MUST) ser revisada via Pull Request com aprovação obrigatória de um mantenedor designado e receber identificador numérico correspondente ao número do Pull Request (`PEA-NNNN-<slug>.md`), sendo considerada aprovada pelo próprio merge na branch `main` sem necessidade de campo `Status` no documento (reservando `Status` apenas para exceções como `Rascunho`, `Rejeitada` ou `Substituída por PEA-NNNN`).

#### Scenario: Abertura de duas propostas simultâneas por autores distintos
- **WHEN** dois autores abrem Pull Requests concorrentes propondo novas PEAs no `aresta_api` (por exemplo, PR `#41` e PR `#42`)
- **THEN** cada proposta recebe o número exclusivo do seu respectivo Pull Request (`PEA-0041` e `PEA-0042`), eliminando conflitos de numeração na branch `main`.

#### Scenario: Exigência de revisão cruzada na aprovação de PEA
- **WHEN** um autor abre um Pull Request alterando arquivos em `peas/` no `aresta_api`
- **THEN** a integração à branch `main` exige aprovação explícita de um mantenedor distinto do autor conforme definido em `CODEOWNERS`, com auto-merge bloqueado em `peas/`.

### Requirement: Exploração Multi-Repositório Pré-PEA e Abertura Assistida
O ecossistema DEVE (MUST) disponibilizar skills compartilhadas a partir do `aresta_api` sem duplicação entre repositórios: uma skill somente-leitura para explorar ideias inspecionando especificações OpenSpec, contratos e código-fonte de todos os repositórios do ecossistema (recomendando sabatina prévia com `/grill-me`), uma skill de proposição que abre o Pull Request numerado no `aresta_api` e uma skill de implementação (`/implementar-pea`).

#### Scenario: Exploração transversal com repositórios clonados localmente
- **WHEN** o usuário aciona `/explorar-pea` a partir de qualquer repositório do ecossistema onde os demais repositórios existem como pastas irmãs locais
- **THEN** o agente permanece em modo somente-leitura, consulta as PEAs vigentes, contratos do `aresta_api`, especificações `openspec/specs/` e código-fonte relevante dos repositórios irmãos, e ao final recomenda executar `/grill-me` antes de `/propor-pea`.

#### Scenario: Exploração transversal por contribuidor externo com clone único
- **WHEN** o usuário aciona `/explorar-pea` em uma máquina que possui apenas um repositório clonado localmente
- **THEN** o agente consulta o submódulo `aresta_api` local e lê especificações e arquivos públicos dos demais repositórios da organização no GitHub em modo somente-leitura, informando quais fontes foram lidas localmente e quais foram consultadas remotamente.

### Requirement: Trava Obrigatória de PEA Aprovada para Funcionalidades Novas
Os repositórios do ecossistema DEVEM (MUST) exigir uma PEA aprovada e integrada na branch `main` em `aresta_api/peas/` (sem campo `Status` de exceção como `Rascunho` ou `Rejeitada`) antes de iniciar artefatos OpenSpec ou implementação de código para qualquer funcionalidade nova ou alteração de contrato compartilhado, permitindo via rápida direta via Pull Request apenas para correções de bugs, incidentes, otimizações internas, dados de croquis e refatorações puras.

#### Scenario: Tentativa de iniciar funcionalidade nova sem PEA aprovada
- **WHEN** um desenvolvedor ou usuário solicita a criação de uma mudança OpenSpec ou implementação direta de uma funcionalidade nova que não possui `PEA-NNNN` aprovada na branch `main` em `aresta_api/peas/`
- **THEN** o agente recusa iniciar o OpenSpec ou a codificação e orienta iniciar o alinhamento via `/explorar-pea` ou `/propor-pea`.

#### Scenario: Planejamento técnico opcional com OpenSpec em refatoração interna
- **WHEN** um desenvolvedor inicia uma refatoração técnica complexa ou correção estrutural de bug que não introduz nova funcionalidade de produto nem altera contratos públicos
- **THEN** o fluxo permite o uso opcional do OpenSpec local para planejamento técnico e execução direta via Pull Request com dispensa explícita de PEA.

### Requirement: Validação Automatizada de Governança e Qualidade em Pull Requests
Todo repositório de código do ecossistema DEVE (MUST) apresentar template de Pull Request com declaração explícita de governança PEA e executar workflow automatizado em cada Pull Request validando suíte de testes, análise estática, conformidade de licenças e a presença da `PEA-NNNN` aprovada na `main` do `aresta_api` (sem `Status` de exceção bloqueante) quando a mudança declarar nova funcionalidade ou alteração de contrato.

#### Scenario: Pull Request de nova funcionalidade referenciando PEA aprovada
- **WHEN** um Pull Request marca a opção de nova funcionalidade informando `PEA-0001` e todos os testes e análises estáticas passam
- **THEN** o validador confirma que `peas/PEA-0001-*.md` existe na branch `main` do `aresta_api` sem `Status` de `Rascunho`, `Em Revisão` ou `Rejeitada` e aprova a checagem de governança.

#### Scenario: Pull Request sem declaração de governança ou com PEA inexistente
- **WHEN** um Pull Request omite a marcação de governança PEA no corpo da descrição ou referencia um identificador `PEA-9999` inexistente ou marcado como rascunho/rejeitado
- **THEN** o workflow de validação do Pull Request falha imediatamente com mensagem explícita orientando como corrigir a declaração ou aguardar a aprovação da PEA.

### Requirement: Portal Público Unificado de Contribuição
O portal institucional DEVE (MUST) publicar em `https://arestaclimb.com/contribuir` uma página estática indexável documentando o fluxo completo de participação aberta (edição de croquis, ideias no GitHub Discussions, submissão de PEAs e Pull Requests de código), referenciada pelos documentos de entrada dos repositórios e da organização.

#### Scenario: Acesso ao guia unificado de contribuição
- **WHEN** um visitante ou potencial colaborador acessa `https://arestaclimb.com/contribuir` ou segue o link de contribuição no `README.md` de qualquer repositório do ecossistema
- **THEN** visualiza a página pré-renderizada com instruções claras para sugerir ideias no GitHub Discussions, propor uma PEA em duas camadas, enviar croquis pelo Aresta Editor e submeter Pull Requests de código.

### Requirement: Declaração Explícita de Contratos Entre Processos em PEAs Aprovadas
O modelo `PEA-modelo.md`, as skills compartilhadas (`/explorar-pea` e `/propor-pea`) e o validador `validador_pea` DEVEM (MUST) exigir na Seção `5. Impacto em Contratos e Repositórios` de toda PEA completa uma linha explícita `- **Contratos aresta_api**:` listando os schemas `.proto`, `.sql` ou `openapi/*.yaml` impactados (ou declarando explicitamente ausência de comunicação entre processos), além de proibir código de servidor fora de `aresta_backend`.

#### Scenario: Aprovação de PEA com comunicação entre processos declarada na Seção 5
- **WHEN** o validador inspeciona uma PEA completa (sem `Status: Rascunho`) cuja Seção 5 inclui `- **Contratos aresta_api**:` listando os contratos criados ou alterados (ou `Nenhum`)
- **THEN** a validação estrutural da Camada 2 é aprovada com sucesso.

#### Scenario: Rejeição de PEA completa que omite a declaração explícita de contratos
- **WHEN** uma PEA completa (sem `Status: Rascunho`) omite o item `- **Contratos aresta_api**:` preenchido na Seção `5. Impacto em Contratos e Repositórios`
- **THEN** o validador automatizado falha indicando a ausência da declaração obrigatória de contratos entre processos.

### Requirement: Observabilidade Obrigatória no Sentry e Fail-Fast nos Princípios do Ecossistema
Os documentos `AGENTS.md` de todos os 6 repositórios do ecossistema (`aresta_api`, `aresta_backend`, `aresta_db`, `arestaclimb.com`, `fixalog` e `aresta_app`) e as skills compartilhadas de PEA (`/explorar-pea` e `/propor-pea`) DEVEM (MUST) exigir filosofia Fail-Fast e reporte explícito ao Sentry de comportamentos inesperados, violações de invariantes e degradações de contingência em toda funcionalidade nova ou refatorada.

#### Scenario: Conformidade dos princípios de engenharia nos 6 repositórios
- **WHEN** um desenvolvedor ou agente autônomo consultar o `AGENTS.md` de qualquer um dos 6 repositórios (incluindo `fixalog`) ao implementar ou revisar código
- **THEN** o documento DEVE conter o princípio explícito de `Fail-Fast, Proibição de Fallbacks Silenciosos e Observabilidade Obrigatória no Sentry`, proibindo ocultar falhas em `console.warn`, `print` ou colunas de banco sem instrumentar o relator oficial do Sentry (com deduplicação em rotinas periódicas).

#### Scenario: Verificação de observabilidade Sentry durante exploração e proposição de PEA
- **WHEN** as skills `/explorar-pea` ou `/propor-pea` avaliarem a arquitetura técnica de uma mudança
- **THEN** as instruções DEVEM orientar explicitamente a definição de como falhas inesperadas e contingências autorizadas serão reportadas ao Sentry sem degradação silenciosa.
