# Design: Seções Simétricas com Conteúdo Base em `Croqui.paginas`

## Context

Com a migração 0009 no `aresta_db` e o novo contrato `croqui.proto` no `aresta_api` (`017cbdd`), `PaginasCroqui` deixa de ter um campo especial `capa` separado e passa a modelar três seções uniformes do tipo `SecaoPaginas` (`conteudo: ArquivoMarkdown`, `subpaginas: repeated PaginaTexto`): `regras`, `explorar` e `comunidade`.

## Decisions

### 1. Projeções puras em `lib/utils/paginas_croqui.dart`
- Centralizar toda leitura de `Croqui.paginas` com helpers simétricos:
  - `obterConteudoBaseRegras`, `obterConteudoBaseExplorar`, `obterConteudoBaseComunidade` (retornam o Markdown original quando `trim().isNotEmpty`, senão `''`).
  - `temConteudoBaseRegras`, `temConteudoBaseExplorar`, `temConteudoBaseComunidade`.
  - `obterPaginasRegras`, `obterPaginasExplorar`, `obterPaginasComunidade` (retornam `secao.subpaginas` ou `const []`).
  - `listarTodasPaginasTexto` itera `subpaginas` das três seções para o `DatasetResolver`.
  - Visibilidade no Hub:
    - `temConteudoRegras`: `temConteudoBaseRegras || subpaginas.isNotEmpty`.
    - `temConteudoExplorarLocal`: `temConteudoBaseExplorar || subpaginas.isNotEmpty || descricao.isNotEmpty || urlGoogleMaps != null`.
    - `temConteudoComunidade`: `temConteudoBaseComunidade || subpaginas.isNotEmpty || temAssociacaoLocal`.
- Remover `temCapaCroqui` (corte limpo — Princípio VIII).

### 2. Regra de abertura direta vs. submenu no `PicoViewModel`
- **`resolverAberturaRegras()`**:
  - Apenas `conteudo` base (`temBase && subpaginas.isEmpty`) → `AbrirPaginaTextoDiretaPico(titulo: tr(ChaveTexto.picoRegrasTitulo), conteudo: base)`.
  - Apenas 1 subpágina sem base (`!temBase && subpaginas.length == 1`) → `AbrirPaginaTextoDiretaPico(titulo: unica.titulo, conteudo: unica.conteudo.conteudo)`.
  - Qualquer outra combinação (base + ≥1 subpágina, ou ≥2 subpáginas) → `AbrirSubpaginaSecaoPico()`.
- **`resolverAberturaComunidade()`**:
  - Apenas `conteudo` base e sem associação (`temBase && subpaginas.isEmpty && !temAssociacaoLocal`) → `AbrirPaginaTextoDiretaPico(titulo: tr(ChaveTexto.picoSubComunidadeTitulo), conteudo: base)`.
  - Apenas 1 subpágina sem base e sem associação (`!temBase && subpaginas.length == 1 && !temAssociacaoLocal`) → `AbrirPaginaTextoDiretaPico(titulo: unica.titulo, conteudo: unica.conteudo.conteudo)`.
  - Caso contrário → `AbrirSubpaginaSecaoPico()`.
- **`Explorar Local`**: sempre abre `ExplorarLocalPage` (onde `conteudo` base aparece inline no topo seguido do Google Maps e das subpáginas).

### 3. Dumb UI MVVM nas três subpáginas
- `SubpaginasPicoViewModel` expõe simetricamente `exibirConteudoBase{Regras,Explorar,Comunidade}`, `conteudoBase{Regras,Explorar,Comunidade}` e `paginas{Regras,Explorar,Comunidade}`.
- `RegrasPicoPage` passa a receber `(pico, cragId, croqui, viewModel?)` — alinhado com `ExplorarLocalPage` e `ComunidadePicoPage` — renderizando `OfflineMarkdown` no topo quando `exibirConteudoBaseRegras` for verdadeiro, seguido pelos cards de `vm.paginasRegras`.
- `ExplorarLocalPage` renderiza `OfflineMarkdown` de `conteudoBaseExplorar` no topo → botão `"Abrir no Google Maps"` → cards de `vm.paginasExplorar` → card `"Sobre o local"`.
- `ComunidadePicoPage` renderiza `OfflineMarkdown` de `conteudoBaseComunidade` no topo → cards de `vm.paginasComunidade` → card `"Associação Local"`.
- `ExtratorMetadadosCroqui.extrairCapaPathFromMarkdown` passa a ler `obterConteudoBaseExplorar(croqui)`.
