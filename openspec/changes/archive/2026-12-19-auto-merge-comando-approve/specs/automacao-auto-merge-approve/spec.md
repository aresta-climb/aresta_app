# Automação de Auto-Merge via Comando /approve e /aprovar

## Purpose

Define o contrato comportamental da automação centralizada de aprovação e auto-merge nativo via comentários `/approve` e `/aprovar` em Pull Requests da organização `aresta-climb`, garantindo verificação real de permissões de escrita, proteção contra alterações posteriores à aprovação e governança diferenciada para PEAs em `aresta_api`.

## ADDED Requirements

### Requirement: Reconhecimento estrito dos comandos /approve e /aprovar
O sistema SHALL reconhecer exclusivamente os comandos `/approve` e `/aprovar` (insensíveis a maiúsculas e minúsculas) quando escritos em linha própria no corpo de um comentário em um Pull Request aberto, aceitando opcionalmente o método de merge (`merge`, `squash` ou `rebase`) na mesma linha e adotando `merge` como padrão.

#### Scenario: Comando padrão em linha própria
- **WHEN** um mantenedor comenta `/approve` ou `/aprovar` em uma linha isolada de um Pull Request aberto
- **THEN** o sistema interpreta a solicitação com o método de merge padrão `merge`

#### Scenario: Comando com método explícito de merge
- **WHEN** um mantenedor comenta `/aprovar squash`, `/approve squash`, `/aprovar rebase` ou `/approve merge` em uma linha isolada
- **THEN** o sistema interpreta a solicitação utilizando exatamente o método de merge informado

#### Scenario: Menção acidental no meio de uma frase
- **WHEN** um comentário cita `/approve` ou `/aprovar` no meio de um parágrafo (por exemplo, `"não rode /approve ainda"`)
- **THEN** o sistema ignora o comentário sem aprovar nem alterar o estado do Pull Request

#### Scenario: Pull Request fechado, já integrado ou em rascunho
- **WHEN** um mantenedor envia `/approve` ou `/aprovar` em um Pull Request fechado ou marcado como rascunho (*Draft*)
- **THEN** o sistema não aprova nem habilita auto-merge, registrando aviso explicativo no caso de rascunho (*Draft*)

### Requirement: Validação real de permissão de escrita na API do GitHub
O sistema SHALL verificar a permissão efetiva do autor do comentário no repositório alvo por meio da API de permissões de colaboradores do GitHub, autorizando apenas usuários com permissão `admin` ou `write` (que engloba o papel `maintain`).

#### Scenario: Mantenedor com permissão admin ou write aciona o comando
- **WHEN** um usuário com permissão `admin` ou `write` no repositório envia `/approve` ou `/aprovar`
- **THEN** o sistema autoriza a continuação do fluxo de aprovação e auto-merge

#### Scenario: Usuário sem permissão de escrita tenta acionar o comando
- **WHEN** um colaborador externo ou membro da organização com permissão `read` ou `none` envia `/approve` ou `/aprovar`
- **THEN** o sistema recusa a execução sem submeter revisão nem habilitar auto-merge, sinalizando a recusa

### Requirement: Aprovação pelo bot e ativação de GitHub Auto-Merge nativo com trava de SHA
O sistema SHALL submeter revisão `APPROVED` em nome do GitHub App `aresta-climb-bot` vinculada ao `head_sha` atual do Pull Request e habilitar o GitHub Auto-Merge nativo (`expectedHeadOid`), ou executar merge imediato vinculado ao mesmo `head_sha` caso o Pull Request já esteja com todas as checagens obrigatórias aprovadas (`CLEAN`).

#### Scenario: Checagens obrigatórias ainda em execução
- **WHEN** um mantenedor autorizado envia `/aprovar` enquanto os testes de CI do Pull Request ainda estão rodando
- **THEN** o bot submete revisão `APPROVED` no `head_sha` atual, ativa o GitHub Auto-Merge nativo amarrado a esse SHA com o método solicitado e registra confirmação visual no Pull Request

#### Scenario: Todas as checagens obrigatórias já concluídas com sucesso
- **WHEN** um mantenedor autorizado envia `/approve` em um Pull Request cujas checagens obrigatórias já passaram (`CLEAN`)
- **THEN** o bot submete revisão `APPROVED` e realiza o merge imediato amarrado ao `head_sha` atual com o método solicitado

#### Scenario: Pull Request com conflitos de merge
- **WHEN** o Pull Request apresenta estado conflitante (`CONFLICTING`) ao receber `/approve` ou `/aprovar`
- **THEN** o sistema interrompe de forma explícita (*fail-fast*) e comenta informando a necessidade de resolver conflitos antes do auto-merge

#### Scenario: Novo commit enviado após aprovação
- **WHEN** um novo commit é enviado à branch do Pull Request após a revisão do bot
- **THEN** a regra `dismiss_stale_reviews_on_push` do ruleset descarta automaticamente a aprovação anterior, impedindo o auto-merge de código não revisado até novo `/approve` ou `/aprovar`

### Requirement: Tratamento de Pull Requests abertos por bots
O sistema SHALL aprovar e habilitar auto-merge normalmente em Pull Requests abertos por outros bots do ecossistema (como `aresta-climb-triagem` e `editor-aresta`) e tratar explicitamente o caso excepcional de Pull Requests abertos pelo próprio `aresta-climb-bot`.

#### Scenario: Pull Request aberto por aresta-climb-triagem
- **WHEN** um mantenedor autorizado envia `/aprovar` em um Pull Request cujo autor é `aresta-climb-triagem[bot]`
- **THEN** o `aresta-climb-bot` submete revisão `APPROVED` e ativa o Auto-Merge nativo normalmente

#### Scenario: Pull Request aberto pelo próprio aresta-climb-bot sem aprovação humana
- **WHEN** um mantenedor autorizado envia `/approve` em um Pull Request aberto pelo próprio `aresta-climb-bot[bot]` ainda sem revisão humana aprovada
- **THEN** o sistema não tenta auto-aprovar o PR e comenta instruindo o mantenedor a aprovar pela interface do GitHub para acionar o auto-merge

#### Scenario: Pull Request aberto pelo próprio aresta-climb-bot já aprovado por humano
- **WHEN** o Pull Request aberto pelo próprio `aresta-climb-bot[bot]` já possui revisão humana `APPROVED` e recebe `/approve` ou `/aprovar` (ou recebe aprovação humana via interface)
- **THEN** o sistema ativa o Auto-Merge nativo (ou realiza merge imediato se já `CLEAN`) sem tentar nova revisão do bot

### Requirement: Bloqueio configurável de caminhos sensíveis e dupla proteção de PEAs em aresta_api
O sistema SHALL aceitar uma lista configurável de prefixos de caminhos bloqueados e recusar `/approve` ou `/aprovar` sempre que qualquer arquivo modificado, adicionado, removido ou renomeado no Pull Request (considerando também o caminho anterior em renames e paginação completa) corresponder a um prefixo bloqueado.

#### Scenario: Pull Request no aresta_api altera arquivo em peas/
- **WHEN** um mantenedor envia `/approve` ou `/aprovar` em um Pull Request de `aresta_api` que altera ou renomeia qualquer arquivo sob `peas/`
- **THEN** o sistema recusa a aprovação pelo bot, não ativa auto-merge e comenta explicando que alterações em PEAs exigem revisão cruzada humana conforme a governança PEA

#### Scenario: Pull Request no aresta_api altera apenas contratos, código ou skills fora de peas/
- **WHEN** um mantenedor envia `/aprovar` em um Pull Request de `aresta_api` que altera apenas arquivos em `proto/`, `openapi/`, `sql/`, `skills/` ou `src/`
- **THEN** o sistema aprova pelo bot e ativa o Auto-Merge nativo normalmente

#### Scenario: Proteção nativa via CODEOWNERS e ruleset em aresta_api
- **WHEN** um Pull Request altera qualquer arquivo sob `peas/` em `aresta_api`
- **THEN** o arquivo `.github/CODEOWNERS` restrito a `/peas/` combinado com `require_code_owner_review: true` no ruleset impede nativamente no GitHub qualquer merge sem aprovação humana de um Code Owner

### Requirement: Fortalecimento de segurança do integrador dedicado do aresta_db
O integrador dedicado do repositório `aresta_db` SHALL validar permissão real de escrita (`admin` ou `write`) via API do GitHub, reconhecer `/approve` e `/aprovar` apenas em linha própria e operar sob `dismiss_stale_reviews_on_push: true` no ruleset da branch `main`.

#### Scenario: Comentário /aprovar em linha própria de mantenedor no aresta_db
- **WHEN** um usuário com permissão `admin` ou `write` em `aresta_db` comenta `/approve` ou `/aprovar` em linha própria em um Pull Request aberto
- **THEN** o integrador executa a validação de checks, compilação de `generated/` e merge mantendo a segurança por permissão real da API

#### Scenario: Comentário de membro read-only ou menção casual no aresta_db
- **WHEN** um usuário sem permissão `admin`/`write` comenta `/approve` ou um mantenedor menciona `/approve` no meio de uma frase no `aresta_db`
- **THEN** o integrador não inicia o fluxo de integração
