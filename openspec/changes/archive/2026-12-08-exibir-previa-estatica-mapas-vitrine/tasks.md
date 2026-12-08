# Tasks

## 1. Extração de Prévia Estática de Mapa, Geometria SVG e Banner MapaThumbnail

- [x] 1.1 Criar por TDD `cloudflare/app-links/src/extrator_previa_mapa_vitrine.ts` com testes espelhados 1:1 em `cloudflare/app-links/test/extrator_previa_mapa_vitrine_test.ts` e integrar em `src/enriquecedor_entidade_binarypb.ts` (+ `test/enriquecedor_entidade_binarypb_test.ts`), validando com `deno test` (100% de cobertura comportamental) a resolução de URLs `https://serving.arestaclimb.com/v4/<id_slug>/<caminho>?v=<checksum_sha256>` via `Croqui.arquivos_externos`, a seleção determinística de 1 mapa na escalada (`Escalada.mapas` → `Setor.mapas` → `Grupo.mapas` → `Pico.mapas_gerais`), a geometria de máscara *spotlight*, linhas/marcadores compilados e formas, a contagem de mapas no banner `MapaThumbnail` e os textos de conversão singular/plural com `"zoom"` e contagem de betas.

## 2. Renderização SSR HTML/CSS/SVG, Testes de Integração e Documentação

- [x] 2.1 Atualizar por TDD `cloudflare/app-links/src/renderizador_pagina_link.ts`, `test/renderizador_pagina_link_test.ts`, `test/cliente_serving_cdn_fake.ts`, `test/cliente_serving_cdn_fake_test.ts`, `test/worker_test.ts` e `cloudflare/app-links/README.md` para renderizar o `<figure>` proporcional com `<svg>` *spotlight* + barra de conversão nas escaladas e o banner escurecido `MapaThumbnail` em pico/grupo/setor (mantendo `og:image` `600x600`), verificando 100% de cobertura com `deno coverage`, cabeçalhos SPDX (`validador_cabecalhos_spdx_test.ts`) e `npx wrangler deploy --dry-run`.

## Workflow follow-up

- Sincronizar a delta spec em `openspec/specs/vitrine-web-croquis/spec.md` e arquivar a change após validação integral dos testes e cobertura.
- Realizar `git commit -s` e `git push` nas branches de `aresta_backend` e `aresta_app`.
