# Proposal

## Why

Atualmente ~2.372 páginas da vitrine `/croquis*` encontram-se represadas no Google Search Console ("Rastreada, mas não indexada" e "Detectada, mas não indexada") porque as páginas individuais de escaladas renderizam apenas os metadados mínimos do `catalogo.db` (~85 palavras com ~88% de texto *boilerplate*), além de o `sitemap.xml` listar vias sem nome real (`?`, `sem nome`, `(via inacabada)`) e carecer de `<lastmod>`. Ler os pacotes `compilado.binarypb` e `indice.binarypb` diretamente do bucket R2 `aresta-serving` sob demanda no Worker — mantendo o `catalogo.db` móvel intocado e invalidando cirurgicamente o cache único do Worker via `Cache-Tag` — transforma cada página em uma ficha técnica autoral rica com atualização imediata após deploys no `aresta_db`.

## What Changes

- **Geração de Contratos Protobuf em TypeScript (`aresta_api`)**: Extensão de `build.py` com um gerador determinístico sem dependências externas (`src/gerador_proto_ts.py`) emitindo tipos e decodificadores binários TypeScript em `proto/generated/ts/` para `croqui.proto`, `indice.proto`, `beta.proto`, `croqui_experimental.proto` e `serving.proto`, além da rota `POST /croquis/purgar-cache` em `openapi/app_links.yaml`.
- **SSR Enriquecido via R2 `.binarypb` (`aresta_backend/cloudflare/app-links`)**:
  - Adição do binding R2 `SERVING_BUCKET` (`aresta-serving`) em `wrangler.jsonc` para leitura *on-the-fly* em *Cache MISS* de `v4/<id_slug>/compilado.binarypb` e `v4/indice.binarypb`.
  - Nas páginas de **Escalada**: exibição de `descricao` (Markdown seguro com suporte a `<small>`), ficha técnica (`extensao`, proteções intermediárias/costuras e parada, `tipo_ancoragem`, `tipo_parede`, `exposicao`, `duracao`, proteções móveis/rack, `numero_enfiadas`, selo de `destaque`), `conquistadores` + datas de abertura/manutenção, equivalência de graus (BR/FR/YDS) e lista clicável **"Outras vias neste setor"** (preservando fotos traçadas, vídeos de beta e trilhas GPS exclusivos do aplicativo).
  - Nas páginas de **Croqui, Grupo e Setor**: exibição de `descricao` em Markdown, estatísticas por modalidade (`Precomputados*`), logística do setor (`sinal_de_celular`, `amigavel_a_criancas`, `amigavel_a_bebes`, `tempo_aproximacao`) e créditos, associação local e patrocinadores do pico.
  - **Qualidade de Indexação e Sitemap**: marcação `noindex, follow` e exclusão do `/croquis/sitemap.xml` para escaladas com nomes placeholder (`?`, `sem nome`, `via inacabada`, `via sem informacao`, `projeto`), remoção de `<changefreq>`/`<priority>` e inclusão de `<lastmod>` real extraído de `indice.binarypb`.
- **Invalidação Instantânea por `Cache-Tag` no Cache Único do Worker (`aresta_backend` + `aresta_db`)**:
  - Emissão de `Cache-Tag: croqui-<id_slug>` nas páginas de entidades e `Cache-Tag: vitrine-indice` em `/croquis`, `/croquis/busca.json` e `/croquis/sitemap.xml`, limpeza da documentação legada de Cache Rule de zona em `README.md` e novo endpoint autenticado `POST /croquis/purgar-cache` acionando `cache.purge({ tags })` no Workers Caching.
  - Disparo automático em `aresta_db/serving/update_serving.py` purgando apenas as tags dos croquis cujo `compilado.binarypb` foi adicionado, modificado ou removido no deploy.

## Capabilities

### New Capabilities

### Modified Capabilities
- `vitrine-web-croquis`: Enriquecimento SSR das páginas de croquis, grupos, setores e escaladas a partir de `compilado.binarypb` no R2, exclusão de vias sem nome do índice de busca orgânica (`noindex` + fora do `sitemap.xml`), `<lastmod>` real via `indice.binarypb` e purga cirúrgica por `Cache-Tag`.
- `worker-app-links`: Binding R2 `SERVING_BUCKET`, rota autenticada `POST /croquis/purgar-cache` via Workers Cache API (`cache.purge`) e cabeçalhos `X-Robots-Tag: noindex, nofollow` nos Workers técnicos de API do backend.

## Impact

- `aresta_api`: `src/gerador_proto_ts.py`, `src/gerador_proto_ts_test.py`, `openapi/app_links.yaml`, `build.py` e artefatos gerados em `proto/generated/ts/` e `openapi/generated/`.
- `aresta_backend`: `cloudflare/app-links/` (`wrangler.jsonc`, cliente R2 `.binarypb`, renderizador Markdown seguro, fichas técnicas SSR, filtro de placeholders, `Cache-Tag`, endpoint de purga e testes 100% cobertos) e cabeçalho `X-Robots-Tag` em `cloudflare/alertas`, `cloudflare/catalogo`, `cloudflare/feedback` e `cloudflare/previa`.
- `aresta_db`: `serving/update_serving.py`, `serving/update_serving_test.py` e `.github/workflows/deploy.yml`.
