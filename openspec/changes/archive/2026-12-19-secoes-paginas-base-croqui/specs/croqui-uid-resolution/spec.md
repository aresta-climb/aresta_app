## MODIFIED Requirements

### Requirement: Indexação e Resolução O(1) por UID de Páginas, Grupos, Setores e Escaladas
O sistema MUST indexar em uma única passada O(N) durante o carregamento do `Pico` todas as entidades estruturais portadoras de identificadores únicos (`PaginaTexto` em `Croqui.paginas.{regras,explorar,comunidade}.subpaginas`, `Grupo`, `Setor` e `Escalada`), disponibilizando consultas em tempo constante O(1) por UID através do `DatasetResolver`.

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
- **WHEN** o `DatasetResolver` consulta um UID correspondente a uma `PaginaTexto` em `paginas.regras.subpaginas`, `paginas.explorar.subpaginas` ou `paginas.comunidade.subpaginas`
- **THEN** ele retorna imediatamente o `ResolvedDataset` com a `PaginaTexto` e o `tipo` igual a `pagina`
