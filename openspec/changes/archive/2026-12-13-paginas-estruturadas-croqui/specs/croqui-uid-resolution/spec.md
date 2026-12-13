## ADDED Requirements

### Requirement: Indexação e Resolução O(1) por UID de Páginas, Grupos, Setores e Escaladas
O sistema MUST indexar em uma única passada O(N) durante o carregamento do `Pico` todas as entidades estruturais portadoras de identificadores únicos (`PaginaTexto` de `Croqui.paginas`, `Grupo`, `Setor` e `Escalada`), disponibilizando consultas em tempo constante O(1) por UID através do `DatasetResolver`.

#### Scenario: Resolução direta de Escalada por UID
- **WHEN** o `DatasetResolver` consulta um UID correspondente a uma `Escalada`
- **THEN** ele retorna imediatamente o `ResolvedDataset` contendo a `Escalada`, o `tipo` igual a `escalada`, seu `Setor` pai e seu `Grupo` pai (se houver)

#### Scenario: Resolução direta de Setor por UID
- **WHEN** o `DatasetResolver` consulta um UID correspondente a um `Setor`
- **THEN** ele retorna imediatamente o `ResolvedDataset` com o `Setor`, o `tipo` igual a `setor` e seu `Grupo` pai (se houver)

#### Scenario: Resolução direta de Grupo por UID
- **WHEN** o `DatasetResolver` consulta um UID correspondente a um `Grupo`
- **THEN** ele retorna imediatamente o `ResolvedDataset` com o `Grupo` e o `tipo` igual a `grupo`

#### Scenario: Resolução direta de Página Textual por UID
- **WHEN** o `DatasetResolver` consulta um UID correspondente a uma `PaginaTexto` em `paginas.regras`, `paginas.explorar` ou `paginas.comunidade`
- **THEN** ele retorna imediatamente o `ResolvedDataset` com a `PaginaTexto` e o `tipo` igual a `pagina`

## MODIFIED Requirements

### Requirement: Normalização In-Place de Croquis no Carregamento
O sistema MUST normalizar qualquer instância de `Croqui` ou `Pico` uma única vez na entrada de dados (carregamento local ou download), convertendo dados legados in-place de forma idempotente para que o restante da aplicação consuma unicamente os campos estruturais atuais sem repetir varreduras de normalização em transições de tela.

#### Scenario: Normalização de entidades estruturais legadas
- **WHEN** um `Pico` legado é carregado onde `Grupo`, `Setor` ou `Escalada` não possuem `uid` preenchido
- **THEN** o normalizador popula o campo `uid` com um identificador sintético determinístico baseado em seu tipo e caminho hierárquico
- **AND** páginas textuais de `Croqui.paginas` mantêm seus UIDs originais sem geração sintética adicional.

#### Scenario: Normalização de referências e pontos de interesse legados
- **WHEN** um mapa possui pontos de interesse com `label` ou referências com `ids`/`escalada`/`setor`/`grupo`
- **THEN** o normalizador preenche `ponto.rotulo` com o valor de `label`, `ponto.uid` com `id`, `ref.pontosUids` com `ref.ids` e `ref.alvoUid` com o UID correspondente da entidade alvo

#### Scenario: Idempotência em chamadas subsequentes de normalização na mesma instância
- **WHEN** `NormalizadorCroqui.normalizarCroqui` ou `NormalizadorCroqui.normalizarPico` for invocado para uma instância de `Croqui` ou `Pico` que já foi normalizada em memória
- **THEN** o sistema reconhece que a instância já está normalizada e retorna em tempo constante O(1) sem percorrer novamente a árvore de grupos, setores, escaladas e mapas

## REMOVED Requirements

### Requirement: Indexação e Resolução O(1) por UID de Entidades Estruturais
**Reason**: O campo `Croqui.botoes` (`Botao`) foi deprecado na Fase 1 e substituído por `Croqui.paginas` (`PaginaTexto`), tornando obsoleto o cenário de resolução de `Botao` no `DatasetResolver`.
**Migration**: Utilizar `Indexação e Resolução O(1) por UID de Páginas, Grupos, Setores e Escaladas` com `TipoEntidadeResolved.pagina` e `ResolvedDataset.pagina`.
