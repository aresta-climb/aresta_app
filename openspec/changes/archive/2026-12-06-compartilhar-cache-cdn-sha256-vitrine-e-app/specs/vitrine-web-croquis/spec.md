# Spec Delta

## MODIFIED Requirements

### Requirement: Ficha Técnica Rica via Pacote `.binarypb` e Exclusão de Vias Placeholder
O Worker DEVE (MUST) consultar `v4/indice.binarypb` na CDN (`serving.arestaclimb.com`) para obter `checksum_sha256_croqui` e buscar `v4/<id_slug>/compilado.binarypb?v=<checksum_sha256_croqui>` com cache imutável de 1 ano (compartilhando chave de cache com o `aresta_app`), enriquecendo o HTML SSR com descrições Markdown (`<small>`), logística, créditos, ficha técnica da via, equivalência BR/FR/YDS, vias irmãs do setor e `<meta name="robots" content="noindex, follow">` em vias placeholder.

#### Scenario: Renderização de página de escalada enriquecida com dados do `.binarypb` e vias irmãs
- **WHEN** um visitante ou motor de busca requisita `GET /croquis/<uid>/<slug>` em HTML Cache MISS para uma escalada cujo croqui consta em `v4/indice.binarypb`
- **THEN** o Worker requisita `https://serving.arestaclimb.com/v4/<id_slug>/compilado.binarypb?v=<checksum_sha256_croqui>` na CDN e renderiza a descrição Markdown, a ficha técnica, a equivalência de graus e as demais vias do setor, mantendo fotos traçadas e vídeos de beta exclusivos do aplicativo.

#### Scenario: Marcação `noindex` em via com nome placeholder
- **WHEN** uma escalada possui nome genérico como `?`, `sem nome` ou `(via inacabada)`
- **THEN** a página `/croquis/<uid>/<slug>` continua acessível para links compartilhados mas inclui `<meta name="robots" content="noindex, follow">`.

### Requirement: Invalidação Cirúrgica de Cache via `Cache-Tag`
O Worker DEVE (MUST) incluir `Cache-Tag: croqui-<id_slug>` nas respostas HTML das entidades da vitrine e nas miniaturas `/og/<id_slug>.webp`, `Cache-Tag: vitrine-indice` nas rotas `/croquis`, `/croquis/busca.json` e `/croquis/sitemap.xml`, e expor `POST /croquis/purgar-cache` acionando `cache.purge({ tags })` no Workers Caching quando invocado pelo pipeline de deploy do `aresta_db`.

#### Scenario: Purga autenticada de tags após atualização de croqui no R2
- **WHEN** o deploy do `aresta_db` envia `POST /croquis/purgar-cache` com token Bearer válido e `{"tags": ["vitrine-indice", "croqui-br_mg_serra_do_cipo"]}`
- **THEN** o Worker executa a purga das tags informadas no Workers Cache (invalidando tanto o HTML das entidades quanto a miniatura `/og/br_mg_serra_do_cipo.webp`) e responde `200 OK`, rejeitando com `401` requisições sem credencial válida.
