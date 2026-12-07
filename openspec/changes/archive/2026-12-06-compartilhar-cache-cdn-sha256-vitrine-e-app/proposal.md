# Proposal

## Why

> **Governança PEA:** Otimização técnica interna de performance e cache de borda sem alteração de contratos de API ou funcionalidades de produto (dispensa explícita de PEA conforme Princípio X do `AGENTS.md`).

Atualmente, nos momentos de HTML Cache MISS (ou após purga de `Cache-Tag`), o Worker `aresta-app-links` lê `v4/<id_slug>/compilado.binarypb` diretamente pelo R2 Binding (`SERVING_BUCKET`), gerando até centenas de leituras Class B repetidas no R2 quando um crawler rastreia todas as vias de um mesmo pico, além de servir a miniatura OpenGraph `/og/<id_slug>.webp` sem versionamento por hash SHA-256 (podendo reter capa antiga no WhatsApp e na CDN por até 7 dias). Ao substituir o acesso direto ao bucket por requisições HTTP à CDN pública `https://serving.arestaclimb.com/v4/` parametrizadas com `?v=<checksum_sha256>` extraído de `indice.binarypb`, o Worker passa a compartilhar bidirecionalmente os mesmos Cache HITs imutáveis de 1 ano com o aplicativo móvel `aresta_app`, eliminando >95% das leituras ao R2 e garantindo invalidação instantânea das miniaturas de WhatsApp.

## What Changes

- Substituir o R2 Binding `SERVING_BUCKET` em `cloudflare/app-links` por um cliente HTTP de borda (`ClienteServingCdn`) que consulta `https://serving.arestaclimb.com/v4/indice.binarypb` (cacheado na CDN e já purgado pelo `update_serving.py`), resolve `checksum_sha256_croqui`, `checksum_sha256_thumbnail` e `timestamp_update`, e busca `compilado.binarypb?v=<checksum_sha256_croqui>` com cache imutável de 1 ano (`cacheTtl: 31536000`, `cacheEverything: true`), compartilhando a chave de cache exata usada pelo `aresta_app`.
- Atualizar o proxy de miniaturas OpenGraph `GET /og/<id_slug>.webp` e as URLs `og:image` / miniaturas HTML da vitrine para usar `?v=<checksum_sha256_thumbnail>` na busca em `https://serving.arestaclimb.com/v4/thumbnails/<id_slug>.webp?v=<sha256>` (com cache imutável de 1 ano na CDN), anexar `?v=<checksum_curto>` na meta tag `og:image` (forçando o crawler do WhatsApp/redes sociais a renovar a capa quando alterada) e marcar a resposta `/og/<id_slug>.webp` com `Cache-Tag: croqui-<id_slug>`.
- Remover integralmente o código e binding legados de leitura direta do R2 (`SERVING_BUCKET` em `wrangler.jsonc`, `cliente_pacote_r2.ts` e `bucket_r2_fake.ts`), mantendo o `Cache-Tag` de 7 dias no HTML externo para preservar zero execuções do Worker em HTML Cache HIT.

## Capabilities

### New Capabilities

### Modified Capabilities

- `vitrine-web-croquis`: Atualiza o requisito de ficha técnica via `.binarypb` e invalidação por `Cache-Tag` para consumir `indice.binarypb` e `compilado.binarypb?v=<checksum_sha256_croqui>` via CDN (`serving.arestaclimb.com`) com cache imutável compartilhado com o `aresta_app`.
- `worker-app-links`: Atualiza a resolução de miniaturas OpenGraph (`/og/<id_slug>.webp` e `og:image`) para utilizar `?v=<checksum_sha256_thumbnail>` derivado de `indice.binarypb` e `Cache-Tag: croqui-<id_slug>`.

## Impact

- `aresta_backend/cloudflare/app-links/`: substituição de `cliente_pacote_r2.ts` + `ClienteThumbnailHttp` por `src/cliente_serving_cdn.ts` (+ Fake determinístico `test/cliente_serving_cdn_fake.ts` e testes espelhados 1:1 com 100% de cobertura), atualização de `src/index.ts`, `src/renderizador_pagina_link.ts`, `src/renderizador_vitrine_indice.ts`, `wrangler.jsonc` e `README.md`.
- `aresta_app/openspec/`: sincronização e arquivamento dos deltas em `vitrine-web-croquis` e `worker-app-links`.
