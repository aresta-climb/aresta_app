# Design

## Context

Veja `proposal.md` para a motivação de SEO e arquitetura. A vitrine `arestaclimb.com/croquis*` utiliza exclusivamente o Cloudflare Workers Caching (`"cache": { "enabled": true }` em `wrangler.jsonc`), e todos os pacotes `compilado.binarypb` (~1,84 MB somados nos 46 croquis, ~42 KB em média) e `indice.binarypb` já residem no bucket R2 `aresta-serving` na mesma conta Cloudflare.

## Goals / Non-Goals

**Goals:**
- Gerar interfaces e decodificadores Protobuf binários TypeScript sem dependências npm externas diretamente no `aresta_api/build.py`.
- Ler `v4/<id_slug>/compilado.binarypb` e `v4/indice.binarypb` via R2 Binding (`SERVING_BUCKET`) apenas em *Cache MISS*, enriquecendo páginas de croquis, grupos, setores e escaladas.
- Invalidar cirurgicamente apenas os croquis modificados via `Cache-Tag` no `update_serving.py`.

**Non-Goals:**
- Adicionar campos descritivos ou técnicos ao `catalogo.db` SQLite sincronizado com o aplicativo móvel.
- Expor na web fotos de paredes com linhas traçadas (`Mapa` / `LinhaTrajeto`), vídeos de beta ou coordenadas ponto-a-ponto de trilhas.

## Decisions

### 1. Gerador Protobuf TypeScript Zero-Dependency em `aresta_api`
- **Escolha**: Invocar `grpc_tools.protoc --descriptor_set_out` em `build.py` para obter o `FileDescriptorSet` oficial (com suporte nativo a `edition = "2023"`) e emitir em `proto/generated/ts/` um leitor wire enxuto (`leitor_wire.ts`) + módulos tipados (`croqui.ts`, `indice.ts`, etc.).
- **Alternativas consideradas**:
  - *`@bufbuild/protoc-gen-es` via Node/npm*: Exigiria Node.js instalado em todos os ambientes Python (`aresta_api` / `aresta_db`) e adicionaria dependência runtime npm aos Workers Deno.

### 2. Geração *On-the-Fly* no Worker + Workers Cache com `Cache-Tag`
- **Escolha**: Manter renderização SSR *on-the-fly* em `aresta-app-links` lendo `env.SERVING_BUCKET` em *Cache MISS*, etiquetando respostas com `Cache-Tag: croqui-<id_slug>` (ou `vitrine-indice`) e expondo `POST /croquis/purgar-cache` autenticado por `VITRINE_CACHE_PURGE_TOKEN` que executa `cache.purge({ tags })` da API `cloudflare:workers`.
- **Alternativas consideradas**:
  - *Job estático pré-gerando milhares de `.html`*: Exigiria reprocessamento em lote a cada mudança de CSS/layout, bateria no limite de 20k arquivos do Cloudflare Pages e continuaria exigindo Worker para redirecionamentos `301` de slugs renomeados.

```mermaid
flowchart TD
    subgraph Leitura["Acesso Web / Googlebot (GET /croquis/UID/slug)"]
        Req["Requisição HTTP"] --> Hit{"Workers Cache?"}
        Hit -- "HIT" --> Rapido["HTML pronto (~15ms)"]
        Hit -- "MISS" --> D1["D1: resolve UID -> id_slug"]
        D1 --> R2["R2 (SERVING_BUCKET): lê v4/{id_slug}/compilado.binarypb"]
        R2 --> SSR["Renderiza Markdown + Ficha Técnica + Vias Irmãs<br/>Cache-Tag: croqui-{id_slug}"]
    end

    subgraph Escrita["Deploy de Dados (aresta_db/serving/update_serving.py)"]
        Up["Upload R2 de compilado.binarypb alterados"] --> Purge["POST /croquis/purgar-cache<br/>tags: vitrine-indice + croqui-{id_slug}"]
        Purge --> Api["Worker chama cache.purge({ tags })"]
    end
```

### 3. Sanitização de Markdown e Filtro de Escaladas Placeholder
- **Escolha**: Implementar um conversor Markdown SSR seguro que escapa HTML arbitrário preservando `<small>...</small>`, parágrafos, títulos, listas, negrito/itálico e links `http(s)://`, e classificar nomes placeholder (`?`, `sem nome`, `via inacabada`, `via sem informacao`, `projeto`) para receberem `<meta name="robots" content="noindex, follow">` e serem omitidos de `/croquis/sitemap.xml`.

## Risks / Trade-offs

- **[Token de purga ausente em ambientes parciais]** $\rightarrow$ Mitigação: Em `update_serving.py`, se `VITRINE_CACHE_PURGE_TOKEN` estiver configurado, executa o POST de purga falhando ruidosamente em erro HTTP; no Worker, requisições sem token válido recebem `401 Unauthorized`.
- **[Croqui recém-inserido no D1 sem `.binarypb` em testes isolados]** $\rightarrow$ Mitigação: Se `SERVING_BUCKET` não estiver injetado ou o objeto `.binarypb` não existir no bucket fake de testes legados, renderizar a ficha básica do D1 sem quebrar; quando `SERVING_BUCKET` falhar com erro de I/O, relatar ao Sentry.
