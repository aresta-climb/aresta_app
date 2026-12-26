## ADDED Requirements

### Requirement: Ausência de Nós e Rotas Órfãs na Árvore Declarativa
A árvore de navegação declarativa DEVE (MUST) conter exclusivamente nós e construtores de página que possuam fluxos ativos alcançáveis pelo usuário ou por links profundos suportados, sem manter rotas legadas inertes de localização GPS avulsa sem consumidores.

#### Scenario: Resolução completa dos nós suportados pela árvore declarativa
- **WHEN** o construtor declarativo da árvore mapeia os tipos de nós válidos do aplicativo
- **THEN** apenas nós ativos de produto são registrados, sem ramificações ou páginas placeholder legadas de GPS sem ponto de entrada.
