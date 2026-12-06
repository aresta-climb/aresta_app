# Tasks

## 1. Contratos Protobuf TypeScript e OpenAPI (`aresta_api`)

- [x] 1.1 Implementar por TDD `src/gerador_proto_ts.py` e `src/gerador_proto_ts_test.py` no `aresta_api`, integrar ao `build.py` + `openapi/app_links.yaml` (`POST /croquis/purgar-cache`), regerar stubs e validar 100% de cobertura no `pytest` e decodificação real no Deno.

## 2. Vitrine SSR Rica via `.binarypb`, Filtro de Placeholders e `Cache-Tag` (`aresta_backend`)

- [x] 2.1 Implementar por TDD com espelhamento 1:1 o leitor R2 `.binarypb` + Fake determinístico (`cliente_pacote_r2.ts` / `cliente_pacote_r2_fake.ts`), o renderizador Markdown seguro + extrator de ficha técnica/graus e a guarda de nomes placeholder em `cloudflare/app-links/`, verificando 100% de cobertura no Deno.
- [x] 2.2 Atualizar `cloudflare/app-links/src/renderizador_pagina_link.ts`, `renderizador_vitrine_indice.ts`, `index.ts`, `wrangler.jsonc` e `README.md` com SSR enriquecido, `noindex` + exclusão de placeholders do `sitemap.xml`, `<lastmod>` real, `Cache-Tag` e `POST /croquis/purgar-cache` via `cache.purge`, validando 100% de cobertura nos módulos tocados.
- [x] 2.3 Adicionar `X-Robots-Tag: noindex, nofollow` nos Workers técnicos `alertas`, `catalogo`, `feedback` e `previa` com cobertura nos respectivos testes Deno/Node.

## 3. Invalidação Automática no Deploy de Dados (`aresta_db`)

- [x] 3.1 Atualizar por TDD `serving/update_serving.py`, `serving/update_serving_test.py` e `.github/workflows/deploy.yml` para purgar automaticamente `vitrine-indice` e `croqui-<id_slug>` em `/croquis/purgar-cache` após atualização de `compilado.binarypb`, mantendo 100% de cobertura no `pytest`.
