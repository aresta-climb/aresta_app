## ADDED Requirements

### Requirement: Contrato Único Unificado de Estado no Painel de Filtros e Ordenação
O painel de filtros e ordenação da exploração de setores e escaladas DEVE (MUST) operar exclusivamente sobre o contrato unificado de estado de filtros e ordenação, sem aceitar parâmetros opcionais paralelos ou ramificações de retrocompatibilidade de modelos legados de índice isolado.

#### Scenario: Instanciação e atualização de critérios no painel de filtros
- **WHEN** qualquer tela de exploração de pico, grupo ou setor renderiza o painel de filtros e o usuário altera faixa de grau, modalidade, localização, conquistador, clássicas ou ordenação
- **THEN** todas as leituras e emissões de mudança trafegam por um único modelo unificado obrigatório, mantendo 100% do comportamento de superset e projeção por modalidade sem ramificações duplas.
