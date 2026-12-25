## ADDED Requirements

### Requirement: Virtualização Sob Demanda das Listas de Setores e Escaladas em `SetoresPage`
A página unificada `SetoresPage` (`lib/pages/pico_subpages/setores_page.dart`) DEVE (MUST) renderizar tanto a aba `"Setores"` (cartões de setores e grupos) quanto as abas de modalidades (`CardIndiceEscalada`) utilizando `SliverList.builder` dentro do `CustomScrollView`, instanciando sob demanda apenas os cartões visíveis na janela de rolagem em vez de materializar toda a lista em um `Column` dentro de `SliverToBoxAdapter`.

#### Scenario: Rolagem em pico com dezenas de setores ou centenas de vias filtradas
- **WHEN** o usuário abre `SetoresPage` em um pico com grande volume de setores ou vias em uma aba de modalidade
- **THEN** apenas os cartões dentro da janela visível (e área de cache do `SliverList.builder`) são construídos inicialmente, materializando os itens restantes de forma fluida conforme o usuário rola a página.
