# Design

## Context

Veja [proposal.md](proposal.md) para a motivação e escopo. Na Fase 1, `aresta_api` (`dd87e5b`) introduziu `PaginasCroqui` (`capa`, `regras`, `explorar`, `comunidade`) e `PaginaTexto` (`uid`, `titulo`, `subtitulo`, `conteudo`) em `Croqui.paginas = 33`, enquanto `aresta_db` (`035237c7`) migrou todos os 44 croquis publicados para esse contrato (mantendo dual-write apenas nos artefatos compilados `v4` para clientes antigos).

No `aresta_app`, toda a lógica de leitura de textos do croqui ainda estava acoplada ao campo deprecado `Croqui.botoes` via `categorizacao_pico.dart` (`categorizeBotao`, `PicoCategorizedData`), `regras_bottom_sheet.dart`, `TextCarouselNode` / `TextCarouselModalContent`, `consulta_dataset.dart` (`TipoEntidadeResolved.botao`), `extrator_metadados_croqui.dart` e helpers mortos em `pico_functions.dart`.

## Goals / Non-Goals

**Goals:**
- Eliminar completamente qualquer leitura de `Croqui.botoes`, `Botao` e `DestinoBotao` no código de produção (`frontend/lib/` fora de `lib/aresta_api/`), sem fallbacks temporários (Princípio VIII — corte limpo).
- Renderizar `Croqui.paginas` fielmente na ordem declarada no Protobuf, mantendo 1 página por card e abertura direta para seções de item único em `Regras` e `Comunidade`.
- Preservar todos os campos estruturados existentes do `Pico` (`urlGoogleMaps`, `localizacao`, `descricao`, `nomeAssociacao`, `urlFiliacaoAssociacao`, `chavePixManutencao`, `patrocinadores`) intactos.
- Garantir cobertura comportamental de 100% e espelhamento 1:1 (`_test.dart`) em todos os módulos novos e alterados.

**Non-Goals:**
- Alterar o contrato `.proto` ou os dados em `aresta_db` (já concluídos na Fase 1).
- Mover ou redesenhar campos estruturados de `Pico` (como associação local, Pix ou mapas).
- Alterar o carrossel de mapas (`MapasCarrosselNode` / `MapasCarrosselPage`).

## Decisions

### 1. Módulo puro `lib/utils/paginas_croqui.dart` substituindo `categorizacao_pico.dart`
Em vez de manter um wrapper de compatibilidade sobre `PicoCategorizedData`, substituímos `categorizacao_pico.dart` por um conjunto enxuto de funções puras em português em `lib/utils/paginas_croqui.dart`:
- `resolverUrlGoogleMapsPico(Pico pico)`
- `temCapaCroqui(Croqui croqui)`
- `obterPaginasRegras(Croqui croqui)` / `obterPaginasExplorar(Croqui croqui)` / `obterPaginasComunidade(Croqui croqui)`
- `listarTodasPaginasTexto(Croqui croqui)`
- `temConteudoRegras(Croqui croqui)` / `temConteudoExplorarLocal(Croqui croqui, Pico pico)` / `temAssociacaoLocal(Pico pico)` / `temConteudoComunidade(Croqui croqui, Pico pico)`

*Alternativa descartada:* manter `PicoCategorizedData` adaptada para `PaginasCroqui`. Rejeitada por criar uma camada intermediária desnecessária sobre uma estrutura que já vem tipada e ordenada no Protobuf (Princípio VI — anti-abstração).

### 2. Abertura direta vs. Submenu em `Regras` e `Comunidade`, e submenu fixo em `Explorar Local`
- **Regras**:
  - `regras.isEmpty` → card oculto no Hub.
  - `regras.length == 1` → toque no Hub abre diretamente `TextNode` único (`icon: Icons.warning_amber_rounded`), sem passar por submenu.
  - `regras.length > 1` → toque no Hub navega para `RegrasPicoNode` → `RegrasPicoPage`, que lista um `PicoMenuCard` por `PaginaTexto` na ordem do Protobuf.
- **Explorar Local**:
  - Sempre navega para `ExplorarLocalNode` → `ExplorarLocalPage` quando `temExplorarLocal` é verdadeiro.
  - Ordem interna: `paginas.capa` inline (se houver) → card **Abrir no Google Maps** (se `resolverUrlGoogleMapsPico(pico) != null`) → cards de `paginas.explorar` na ordem do Protobuf → card estruturado de `pico.descricao` (se preenchido).
- **Comunidade**:
  - `comunidade.isEmpty && !temAssociacaoLocal` → card oculto no Hub.
  - `comunidade.length == 1 && !temAssociacaoLocal` → toque no Hub abre diretamente `TextNode` único (`icon: Icons.people_outline`).
  - Caso contrário (`comunidade.length > 1` ou `temAssociacaoLocal`) → navega para `ComunidadePicoNode` → `ComunidadePicoPage`, listando os cards de `paginas.comunidade` na ordem exata do Protobuf e o card estruturado `Associação Local` quando presente.

*Alternativa descartada:* manter `RegrasBottomSheet` para o caso de 1 item em Regras. Rejeitada porque o `TextNode` já é o modal unificado da árvore declarativa (com feedback contextual, limpeza de título duplicado via `MarkdownUtils.cleanModalContent` e suporte a retorno via `TreeNavigationController`).

### 3. Remoção completa de `TextCarouselNode` e `TextCarouselModalContent`
Com cada `PaginaTexto` sendo sempre 1 card individual, o agrupamento horizontal por `PageView` perde totalmente o sentido. Removemos `TextCarouselData`, `TextCarouselNode`, `TextCarouselModalContent` e todos os ramos em `construtor_view_arvore.dart` e `wrapper_navegacao_arvore.dart`.

### 4. Subtítulo opcional no `PicoMenuCard`
Como `PaginaTexto.subtitulo` é opcional no contrato `aresta_api`, `PicoMenuCard` passa a aceitar `String subtitle = ''` e só renderiza o espaçamento e `Text(subtitle)` quando `subtitle.trim().isNotEmpty`, preservando o alinhamento limpo tanto para cards com subtítulo quanto sem subtítulo.

### 5. Indexação de `PaginaTexto` por UID no `DatasetResolver`
Substituímos `TipoEntidadeResolved.botao` / `ResolvedDataset.botao` por `TipoEntidadeResolved.pagina` / `ResolvedDataset.pagina` (`PaginaTexto?`), indexando todas as `PaginaTexto` de `croqui.paginas.regras`, `croqui.paginas.explorar` e `croqui.paginas.comunidade`. No `LocalizadorDestinoUid`, a resolução de `TipoEntidadeResolved.pagina` retorna `PicoNode` com `tipoDestino: 'pico'` e `nomeEntidade` igual ao título da página (mantendo conformidade com a taxonomia de telemetria de deep links).

### 6. Proteção arquitetural contra regressão
Adicionamos teste estático em `frontend/test/architecture/contratos_protobuf_deprecados_test.dart` bloqueando o uso de `.botoes`, `Botao` e `DestinoBotao` em `frontend/lib/` (fora de `lib/aresta_api/`).

## Risks / Trade-offs

- **[Risco] Croquis em cache offline antigos sem `Croqui.paginas` preenchido** → Os croquis recompilados em `v4` já incluem `Croqui.paginas` em produção após o merge do `aresta_db` #123; croquis sincronizados atualizam automaticamente pelo delta de `checksum_sha256`. Conforme decisão explícita do produto e Princípio VIII, não mantemos fallback para `botoes`.
- **[Risco] Testes legados acoplados à assinatura antiga (`PicoCategorizedData`, `TextCarouselNode`, `Botao`)** → Todos os testes afetados serão atualizados no mesmo ciclo TDD para exercitar `Croqui.paginas` e o comportamento real das novas páginas.
- **[Risco] Links externos em `ComunidadePicoPage` (Associação Local)** → Injetamos callback opcional `aoAbrirLinkExterno` (com padrão `abrirLinkExterno` de `comunidade_functions.dart`), seguindo o mesmo padrão testável já adotado em `ExplorarLocalPage`.
