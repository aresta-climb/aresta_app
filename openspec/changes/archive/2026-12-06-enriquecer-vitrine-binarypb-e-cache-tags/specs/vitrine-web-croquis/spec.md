# Spec Delta

## ADDED Requirements

### Requirement: Ficha Técnica Rica via Pacote `.binarypb` e Exclusão de Vias Placeholder
O Worker DEVE (MUST) ler sob demanda no bucket R2 `aresta-serving` o arquivo `v4/<id_slug>/compilado.binarypb` correspondente à entidade para enriquecer o HTML SSR com descrições Markdown sanitizadas (`Croqui`, `Pico`, `Grupo`, `Setor` e `Escalada`, suportando `<small>`), estatísticas por modalidade, logística do setor, créditos/associação/patrocinadores do pico, ficha técnica completa da escalada (extensão, proteções, parede, exposição, duração, conquistadores, datas, equivalência de graus BR/FR/YDS e selo de destaque) e lista clicável de outras vias do mesmo setor, marcando escaladas com nomes placeholder (`?`, `sem nome`, `via inacabada`, `via sem informacao`, `projeto`) com `<meta name="robots" content="noindex, follow">`.

#### Scenario: Renderização de página de escalada enriquecida com dados do `.binarypb` e vias irmãs
- **WHEN** um visitante ou motor de busca requisita `GET /croquis/<uid>/<slug>` para uma escalada cujo `compilado.binarypb` está disponível no R2
- **THEN** o HTML SSR exibe a descrição Markdown da via, sua ficha técnica (extensão, proteções/costuras, inclinação, conquistadores, data de abertura e equivalência de graus) e a seção clicável com as demais vias do setor, mantendo fotos traçadas e vídeos de beta exclusivos do aplicativo.

#### Scenario: Marcação `noindex` em via com nome placeholder
- **WHEN** uma escalada possui nome genérico como `?`, `sem nome` ou `(via inacabada)`
- **THEN** a página `/croquis/<uid>/<slug>` continua acessível para links compartilhados mas inclui `<meta name="robots" content="noindex, follow">`.

### Requirement: Invalidação Cirúrgica de Cache via `Cache-Tag`
O Worker DEVE (MUST) incluir o cabeçalho `Cache-Tag: croqui-<id_slug>` nas respostas HTML das entidades da vitrine, `Cache-Tag: vitrine-indice` nas rotas `/croquis`, `/croquis/busca.json` e `/croquis/sitemap.xml`, e expor o endpoint autenticado `POST /croquis/purgar-cache` acionando `cache.purge({ tags })` no Workers Caching quando invocado pelo pipeline de deploy do `aresta_db`.

#### Scenario: Purga autenticada de tags após atualização de croqui no R2
- **WHEN** o deploy do `aresta_db` envia `POST /croquis/purgar-cache` com token Bearer válido e `{"tags": ["vitrine-indice", "croqui-br_mg_serra_do_cipo"]}`
- **THEN** o Worker executa a purga das tags informadas no Workers Cache e responde `200 OK`, rejeitando com `401` requisições sem credencial válida.

## MODIFIED Requirements

### Requirement: Sitemap XML Dinâmico do Catálogo (`/croquis/sitemap.xml`)
O serviço DEVE (MUST) servir em `GET https://arestaclimb.com/croquis/sitemap.xml` um documento XML válido (`application/xml; charset=utf-8`, com `Cache-Tag: vitrine-indice`) listando `https://arestaclimb.com/croquis` e a URL canônica `https://arestaclimb.com/croquis/<uid>/<slug>` de todos os croquis, grupos, setores e escaladas com nome válido presentes no D1 (excluindo escaladas placeholder), incluindo `<lastmod>` ISO-8601 extraído de `v4/indice.binarypb` quando disponível e omitindo `<changefreq>` e `<priority>`.

#### Scenario: Rastreamento pelo Googlebot via `/croquis/sitemap.xml`
- **WHEN** um motor de busca requisita `GET https://arestaclimb.com/croquis/sitemap.xml`
- **THEN** o serviço retorna `200 OK` com `<urlset>` contendo `https://arestaclimb.com/croquis` e todas as entidades públicas elegíveis em suas URLs canônicas com `<lastmod>` correspondente à última atualização do croqui e sem escaladas de nome placeholder.

### Requirement: Teaser Hierárquico com Breadcrumbs, Filhos Clicáveis, Google Maps e Proteção do Acervo
A página `GET /croquis/<uid>/<slug>` DEVE (MUST) incluir `<link rel="canonical">` sem query string, JSON-LD `BreadcrumbList`, trilha de navegação clicável (`Croquis › Pico › Grupo › Setor`), botão externo para o Google Maps (quando o croqui possuir `url_google_maps` ou coordenadas `latitude_e7`/`longitude_e7`), metadados enriquecidos e descrições autorais de `compilado.binarypb` e lista clicável das subentidades filhas ou vias irmãs do setor, omitindo fotos de paredes traçadas e vídeos de beta para direcionar a conversão ao aplicativo móvel.

#### Scenario: Visualização de teaser de um Setor no computador ou celular sem o app
- **WHEN** um usuário acessa `GET https://arestaclimb.com/croquis/<setor_uid>/<slug>`
- **THEN** a página exibe o breadcrumb clicável até o croqui pai, a descrição e logística do setor (quando presentes no `.binarypb`), o botão de localização no Google Maps do pico (se disponível), a lista clicável das escaladas daquele setor com suas graduações e modalidades, os selos da App Store e Google Play e, no mobile, o link `aresta://arestaclimb.com/croquis/<setor_uid>/<slug>` repassando os parâmetros CGI da barra de endereços via JavaScript.
