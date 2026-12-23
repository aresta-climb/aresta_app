# Subpáginas do Pico (`lib/pages/pico_subpages/`)

Este diretório contém as subpáginas abertas a partir de `PicoDetailsPage`. Todas utilizam `buildCommonAppBar` com `BotaoVoltarComRetornoInicio` e renderizam diretamente as páginas estruturadas de `Croqui.paginas` na ordem declarada no Protobuf (sem heurísticas textuais nem carrossel lateral multi-página).

---

## 1. `SetoresPage` (`setores_page.dart`)

Tela de consulta de setores e escaladas de um pico (atende `SetoresNode` e `IndiceEscaladasNode`):

1. **Abas e Contadores**:
   - Primeira aba fixa `Setores`, seguida pelas abas das modalidades existentes no pico (`Esportivas`, `Boulders`, `Móveis`, `Multienfiadas`, `Highlines`).
   - Os títulos das abas exibem `(total)` sem filtro ativo ou `(filtradas/total)` com filtro ativo.
2. **Filtros (`PainelFiltrosIndice`)**:
   - Compartilha uma instância de `EstadoFiltrosUnificado` no escopo do croqui (`GerenciadorFiltrosCroqui`).
   - Na aba `Setores`, filtra modalidades, faixas de grau por modalidade, grupos, conquistadores e vias clássicas.
   - Nas abas de modalidade, aplica o intervalo de grau da modalidade ativa, setores, grupos, conquistadores e clássicas.
3. **Ordenação (`BarraOrdenacaoExploracao`)**:
   - Opções `[ PADRÃO | GRAU | ALFABÉTICO ]` com inversão `[ ▲ / ▼ ]`.
   - Na aba `Setores`, a ordenação por grau usa a mediana dos pesos das escaladas filtradas de cada setor.
4. **Ocultação Contextual e Virtualização**:
   - Setores sem escaladas compatíveis com o filtro ativo são omitidos da lista.
   - Tanto a aba `Setores` quanto as abas de modalidade utilizam `SliverList.builder` (com pré-agrupamento em `O(V)` das escaladas filtradas por setor/grupo) para construir apenas os cartões visíveis na viewport.

---

## 2. Demais Subpáginas

| Arquivo | Responsabilidade |
| :--- | :--- |
| `regras_pico_page.dart` | Conteúdo base inline opcional (`Croqui.paginas.regras.conteudo`) seguido pelas subpáginas de `Croqui.paginas.regras.subpaginas` na ordem do Protobuf (quando há apenas o conteúdo base ou apenas 1 subpágina sem base, o Hub abre o `TextNode` diretamente). |
| `explorar_local_page.dart` | Conteúdo base inline opcional (`Croqui.paginas.explorar.conteudo`), botão `"Abrir no Google Maps"` em primeiro lugar (usando `urlGoogleMaps` ou coordenadas `localizacao`), seguido pelos cards de `Croqui.paginas.explorar.subpaginas` na ordem do Protobuf. |
| `comunidade_pico_page.dart` | Conteúdo base inline opcional (`Croqui.paginas.comunidade.conteudo`), subpáginas de `Croqui.paginas.comunidade.subpaginas` na ordem do Protobuf (incluindo créditos e patrocinadores) e card estruturado de associação local quando configurado (quando há apenas o conteúdo base ou apenas 1 subpágina sem base e sem associação local, o Hub abre o `TextNode` diretamente). |
| `apoie_pico_page.dart` | Chaves Pix e informações de manutenção de vias e acessos do pico. |
