## ADDED Requirements

### Requirement: Memoização de Índice `Fuzzy` e Virtualização da Lista de Resultados na Busca Global
O componente `GlobalSearch` DEVE (MUST) pré-normalizar as chaves textuais pesquisáveis ao carregar os itens do catálogo, memoizar a instância do índice `Fuzzy` por combinação de conjunto de dados e filtro de categoria ativo (evitando reconstruir o índice a cada tecla digitada) e renderizar a lista de resultados de forma virtualizada sob demanda dentro da área expandida (sem `shrinkWrap: true`).

#### Scenario: Digitação sucessiva de caracteres mantendo o mesmo filtro de categoria
- **WHEN** o usuário digita múltiplos caracteres consecutivos na Busca Global sem trocar o chip de categoria nem atualizar a versão do catálogo
- **THEN** a busca reutiliza o índice `Fuzzy` já memoizado para aquela categoria e constrói apenas os `ListTile`s visíveis na janela de rolagem.
