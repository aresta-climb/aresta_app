# Tasks

## 1. Cliente CDN `serving.arestaclimb.com` com Cache Busting SHA-256

- [x] 1.1 Implementar por TDD `src/cliente_serving_cdn.ts`, `test/cliente_serving_cdn_test.ts`, `test/cliente_serving_cdn_fake.ts` e `test/cliente_serving_cdn_fake_test.ts` em `cloudflare/app-links` (buscando `indice.binarypb`, `compilado.binarypb?v=<checksum_sha256_croqui>` e `thumbnails/<id_slug>.webp?v=<checksum_sha256_thumbnail>` com `cf.cacheEverything`), removendo `cliente_pacote_r2*`, `bucket_r2_fake*` e `cliente_thumbnail_fake*` e validando 100% de cobertura no Deno.

## 2. Integração SSR, Versionamento `og:image` para WhatsApp e Limpeza de Binding R2

- [x] 2.1 Atualizar por TDD `src/renderizador_pagina_link.ts`, `src/renderizador_vitrine_indice.ts`, `src/index.ts`, `wrangler.jsonc` e `README.md` para usar `ClienteServingCdn`, versionar URLs `og:image` com `?v=<hash_curto>`, emitir `Cache-Tag: croqui-<id_slug>` em `/og/<id_slug>.webp`, remover `SERVING_BUCKET` e validar 100% de cobertura em todos os módulos de `cloudflare/app-links` + `wrangler deploy --dry-run`.
