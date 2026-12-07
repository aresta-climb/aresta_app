# Design

## Context

Conforme detalhado em `proposal.md`, o Worker `aresta-app-links` mantém `Cache-Tag` de 7 dias no HTML externo (garantindo zero execuções do Worker em HTML Cache HIT), mas em HTML Cache MISS lia `compilado.binarypb` via R2 Binding (`SERVING_BUCKET`) e buscava miniaturas em `serving.arestaclimb.com/v4/thumbnails/<id_slug>.webp` sem `?v=<sha256>`. O aplicativo móvel `aresta_app` já consome `https://serving.arestaclimb.com/v4/<caminho_relativo>?v=<checksum_sha256_croqui>` e `https://serving.arestaclimb.com/v4/thumbnails/<id_slug>.webp?v=<checksum_sha256_thumbnail>` guiado por `v4/indice.binarypb` (que é purgado na CDN pelo `update_serving.py` a cada deploy).

## Goals / Non-Goals

**Goals:**
- Unificar todo o acesso do Worker `aresta-app-links` aos artefatos de `serving.arestaclimb.com/v4/` em um único módulo desacoplado (`src/cliente_serving_cdn.ts`) com Fake determinístico testado 1:1 (`test/cliente_serving_cdn_fake.ts`).
- Garantir paridade exata de URLs `?v=<sha256>` com o `aresta_app` tanto para `compilado.binarypb` quanto para `thumbnails/<id_slug>.webp`, compartilhando Cache HITs de 1 ano na CDN da Cloudflare.
- Forçar renovação de preview externo no WhatsApp/Telegram versionando a URL `og:image` (`https://aresta.cc/og/<id_slug>.webp?v=<12_primeiros_hex_do_sha256>`) e marcando `/og/<id_slug>.webp` com `Cache-Tag: croqui-<id_slug>`.
- Remover integralmente o R2 Binding `SERVING_BUCKET` e os arquivos `cliente_pacote_r2.ts` / `bucket_r2_fake.ts` (Princípio VIII — corte limpo sem dual-read).

**Non-Goals:**
- Alterar o modelo de `Cache-Tag` + `POST /croquis/purgar-cache` das respostas HTML públicas (que permanece ativo para economizar invocações do Worker).
- Modificar `aresta_db` ou `aresta_app`.

## Decisions

1. **Subrequests `fetch` com `cf: { cacheEverything: true }` para `serving.arestaclimb.com/v4/`:**
   - `indice.binarypb`: `GET https://serving.arestaclimb.com/v4/indice.binarypb` com `cf: { cacheTtl: 604800, cacheEverything: true }`. Como `update_serving.py` executa purge explícito dessa URL exata no final de cada deploy, o Worker obtém CDN HIT local (~1 ms) em operação normal e vê novos hashes imediatamente após cada deploy.
   - `compilado.binarypb`: `GET https://serving.arestaclimb.com/v4/<caminho_relativo>?v=<checksum_sha256_croqui>` (usando `resumo.caminho_relativo` ou `<id_slug>/compilado.binarypb`) com `cf: { cacheTtl: 31536000, cacheEverything: true }` quando `checksum_sha256_croqui` estiver presente (ou `cacheTtl: 604800` caso o croqui não conste no índice).
   - `thumbnails/<id_slug>.webp`: `GET`/`HEAD` em `https://serving.arestaclimb.com/v4/thumbnails/<id_slug>.webp?v=<checksum_sha256_thumbnail>` com `cf: { cacheTtl: 31536000, cacheEverything: true }` quando o hash estiver no índice.
2. **Cache Busting da URL pública `og:image` para crawlers sociais (WhatsApp / Telegram):**
   - O WhatsApp cacheia agressivamente a imagem associada à URL exata declarada em `<meta property="og:image">`. Ao anexar `?v=<primeiros_12_chars_do_checksum_thumbnail>` em `https://aresta.cc/og/<id_slug>.webp?v=...` nas páginas SSR (`/croquis` e `/croquis/<uid>/<slug>`), qualquer troca de thumbnail muda a URL `og:image` assim que o HTML sofre purga de `Cache-Tag`, obrigando o WhatsApp a baixar a imagem nova.
   - Além disso, a rota `/og/<id_slug>.webp` passa a emitir `Cache-Tag: croqui-<id_slug>`, invalidando também acessos legados sem `?v=`.
3. **Fail-Fast em falhas HTTP de `indice.binarypb` / `compilado.binarypb`:**
   - Respostas `404` retornam `null` (permitindo renderizar entidade recém-inserida no D1 cujo pacote ainda não exista), enquanto erros `5xx` ou falhas de rede lançam exceção reportada ao Sentry com resposta `500` (`Cache-Control: no-store`), impedindo envenenamento do cache de 7 dias com HTML incompleto.

## Risks / Trade-offs

- **[Duas subrequests locais em HTML Cache MISS (`indice.binarypb` + `compilado.binarypb`)]** → Ambas atingem o cache de borda do mesmo PoP da Cloudflare (~1–3 ms) e podem até evitar ir à região de armazenamento do R2 (~30–80 ms), reduzindo >95% das leituras Class B quando várias vias do mesmo croqui são rastreadas.
