# vitrine-web-croquis Specification

## Purpose

Expor uma vitrine pública, rápida e indexável em `https://arestaclimb.com/croquis` alimentada pelo banco Cloudflare D1 (`aresta-catalogo`) e protegida por cache agressivo na borda da CDN, oferecendo Mapão nacional de picos, busca textual client-side, `sitemap.xml` e páginas SSR de teaser hierárquicas que convertem buscas no Google e planejamentos no computador diretamente para o aplicativo móvel Aresta Climb.

## Requirements

### Requirement: Página Índice da Vitrine (`/croquis`) com Mapão Nacional e Diretório por Estado
O serviço DEVE (MUST) responder em `GET https://arestaclimb.com/croquis` (e redirecionar `/croquis/` com `301` para `/croquis`) com uma página HTML SSR (`200 OK`, cacheável na CDN por 7 dias) exibindo o campo de busca rápida, o Mapão interativo leve com os picos que possuem `latitude_e7` e `longitude_e7` (sem uso de chaves pagas do Google Maps JS API) e o diretório de croquis agrupado por unidade federativa com links canônicos `/croquis/<croqui_uid>/<slug>`.

#### Scenario: Renderização do diretório de croquis e dados dos pinos do Mapão
- **WHEN** um visitante ou robô de busca requisita `GET https://arestaclimb.com/croquis`
- **THEN** o serviço retorna `200 OK` com HTML contendo os croquis agrupados por estado (com nome, cidade, miniatura e contagens de setores e escaladas), os dados geográficos (`latitude_e7 / 1e7` e `longitude_e7 / 1e7`) para plotagem dos pinos no mapa client-side com tiles gratuitos e links clicáveis para cada croqui.

#### Scenario: Normalização de barra final em `/croquis/`
- **WHEN** um navegador requisita `GET https://arestaclimb.com/croquis/?utm_source=menu`
- **THEN** o serviço responde `301 Moved Permanently` redirecionando para `https://arestaclimb.com/croquis?utm_source=menu`.

### Requirement: Índice JSON Compacto para Busca Client-Side Sob Demanda (`/croquis/busca.json`)
O serviço DEVE (MUST) expor em `GET https://arestaclimb.com/croquis/busca.json` um payload JSON compacto (`200 OK`, `Cache-Control: public, max-age=14400, s-maxage=604800, stale-while-revalidate=86400`) contendo os croquis, grupos, setores e escaladas do catálogo para filtragem instantânea no navegador ao focar o campo de pesquisa em `/croquis`, sem disparar requisições ao Worker a cada tecla digitada.

#### Scenario: Consulta ao JSON compacto de busca
- **WHEN** a página `/croquis` carrega `GET https://arestaclimb.com/croquis/busca.json` após interação do usuário na barra de pesquisa
- **THEN** o endpoint retorna `200 OK` com lista compacta contendo `uid`, `tipo`, `nome`, `grau`, `modalidade`, `croqui_nome`, `localizacao` e `slug` canônico de cada entidade pesquisável.

### Requirement: Sitemap XML Dinâmico do Catálogo (`/croquis/sitemap.xml`)
O serviço DEVE (MUST) servir em `GET https://arestaclimb.com/croquis/sitemap.xml` um documento XML válido (`application/xml; charset=utf-8`, com `Cache-Tag: vitrine-indice`) listando `https://arestaclimb.com/croquis` e a URL canônica `https://arestaclimb.com/croquis/<uid>/<slug>` de todos os croquis, grupos, setores e escaladas com nome válido presentes no D1 (excluindo escaladas placeholder), incluindo `<lastmod>` ISO-8601 extraído de `v4/indice.binarypb` quando disponível e omitindo `<changefreq>` e `<priority>`.

#### Scenario: Rastreamento pelo Googlebot via `/croquis/sitemap.xml`
- **WHEN** um motor de busca requisita `GET https://arestaclimb.com/croquis/sitemap.xml`
- **THEN** o serviço retorna `200 OK` com `<urlset>` contendo `https://arestaclimb.com/croquis` e todas as entidades públicas elegíveis em suas URLs canônicas com `<lastmod>` correspondente à última atualização do croqui e sem escaladas de nome placeholder.

### Requirement: URLs Canônicas com UID Primeiro (`/croquis/<uid>/<slug>`) e Redirecionamento de Slugs
O serviço DEVE (MUST) resolver qualquer entidade pública (`croqui`, `grupo`, `setor` ou `escalada`) em `/croquis/<uid>/<slug>` exclusivamente pelos 14 caracteres de `<uid>`. Caso a requisição omita `<slug>` (`/croquis/<uid>`) ou informe um `<slug>` divergente do slug canônico atual derivado do banco D1, o serviço DEVE responder `301 Moved Permanently` para `/croquis/<uid>/<slug-canonico>` preservando integralmente a query string.

#### Scenario: Acesso com slug omitido ou antigo após renomeação de via
- **WHEN** um visitante requisita `GET https://arestaclimb.com/croquis/x8siJek3FiG3aB/nome-antigo?utm_source=blog` para uma entidade cujo slug canônico atual é `mg-pedra-rachada-feijao-com-linguica`
- **THEN** o serviço responde `301 Moved Permanently` com `Location: https://arestaclimb.com/croquis/x8siJek3FiG3aB/mg-pedra-rachada-feijao-com-linguica?utm_source=blog`.

#### Scenario: Acesso a UID inexistente em `/croquis/<uid>/<slug>`
- **WHEN** um visitante requisita `GET https://arestaclimb.com/croquis/UidInexistente/qualquer-slug`
- **THEN** o serviço responde `404 Not Found` com página HTML no Design System do Aresta Climb e atalho para explorar `/croquis`.

### Requirement: Teaser Hierárquico com Breadcrumbs, Filhos Clicáveis, Google Maps e Proteção do Acervo
A página `GET /croquis/<uid>/<slug>` DEVE (MUST) incluir `<link rel="canonical">` sem query string, JSON-LD `BreadcrumbList`, trilha clicável (`Croquis › Pico › Grupo › Setor`), botão para o Google Maps quando houver coordenadas, metadados de `compilado.binarypb`, subentidades ou vias irmãs e prévia visual limitada (1 mapa estático com *spotlight* na escalada e banner escurecido em pico/grupo/setor), mantendo interatividade, zoom, carrossel e vídeos de beta exclusivos do aplicativo.

#### Scenario: Visualização de teaser de um Setor no computador ou celular sem o app
- **WHEN** um usuário acessa `GET https://arestaclimb.com/croquis/<setor_uid>/<slug>`
- **THEN** a página exibe o breadcrumb clicável até o croqui pai, a descrição e logística do setor, o banner escurecido anunciando a quantidade de mapas interativos do setor no aplicativo (quando houver mapas), o botão do Google Maps, a lista clicável das escaladas do setor, os selos das lojas e, no mobile, o link `aresta://arestaclimb.com/croquis/<setor_uid>/<slug>` repassando os parâmetros CGI.

### Requirement: Ficha Técnica Rica via Pacote `.binarypb` e Exclusão de Vias Placeholder
O Worker DEVE (MUST) consultar `v4/indice.binarypb` na CDN para obter `checksum_sha256_croqui` e buscar `v4/<id_slug>/compilado.binarypb?v=<checksum_sha256_croqui>` com cache imutável de 1 ano compartilhado com o `aresta_app`, enriquecendo o HTML SSR com descrições Markdown (`<small>`), logística, créditos, ficha técnica, equivalência BR/FR/YDS, prévia de mapa, vias irmãs e `noindex, follow` em vias placeholder.

#### Scenario: Renderização de página de escalada enriquecida com dados do `.binarypb` e vias irmãs
- **WHEN** um visitante ou motor de busca requisita `GET /croquis/<uid>/<slug>` em HTML Cache MISS para uma escalada cujo croqui consta em `v4/indice.binarypb`
- **THEN** o Worker requisita `https://serving.arestaclimb.com/v4/<id_slug>/compilado.binarypb?v=<checksum_sha256_croqui>` na CDN e renderiza a descrição Markdown, a ficha técnica, a equivalência de graus, a prévia estática de 1 único mapa com highlight da via (quando disponível) e as demais vias do setor, mantendo zoom interativo, mapas adicionais e vídeos de beta exclusivos do aplicativo.

#### Scenario: Marcação `noindex` em via com nome placeholder
- **WHEN** uma escalada possui nome genérico como `?`, `sem nome` ou `(via inacabada)`
- **THEN** a página `/croquis/<uid>/<slug>` continua acessível para links compartilhados mas inclui `<meta name="robots" content="noindex, follow">`.

### Requirement: Prévia Estática de Mapa com Spotlight na Escalada e Banner MapaThumbnail nos Demais Níveis
O Worker DEVE (MUST) resolver URLs de imagens via `Croqui.arquivos_externos` (`https://serving.arestaclimb.com/v4/<id_slug>/<caminho>?v=<checksum_sha256>`), exibindo na escalada 1 mapa estático proporcional com *spotlight* e highlight SVG mais barra de conversão (`"zoom"`, singular/plural e contagem de betas), e em pico/grupo/setor um banner escurecido com o total de mapas interativos no app (omitindo o bloco sem mapa ou hash).

#### Scenario: Seleção do primeiro mapa da escalada com highlight SVG, spotlight e cache busting SHA-256
- **WHEN** uma página de escalada é renderizada e a escalada possui mapa próprio em `Escalada.mapas` ou referência na ordem `Setor.mapas` → `Grupo.mapas` → `Pico.mapas_gerais` cujo arquivo consta em `Croqui.arquivos_externos`
- **THEN** o HTML SSR exibe apenas a primeira imagem correspondente (`?v=<checksum_sha256>`) na proporção `largura_mapa / altura_mapa` (preservando `og:image` `600x600` para o WhatsApp), sobreposta por um `<svg>` não-interativo com máscara *spotlight* (quando o mapa for compartilhado com outras entidades) e o traçado/forma da escalada destacado.

#### Scenario: Barra de conversão da escalada com diferenciação singular e plural e contagem de vídeos de beta
- **WHEN** uma escalada com mapa estático aparece em `K` mapas (ou pertence a um setor com `M` outros mapas) e possui `B` mídias aprovadas em `Escalada.betas`
- **THEN** a barra abaixo da foto utiliza `"zoom"` (sem `"HD"`), diferencia estritamente singular (`"mais 1 mapa"`, `"1 vídeo de beta"` / `"1 beta"`) e plural (`"mais N mapas"`, `"N vídeos de beta"` / `"N betas"`) e direciona para a abertura com `?mapa=1` ou download do aplicativo.

#### Scenario: Banner escurecido MapaThumbnail em Pico, Grupo e Setor e omissão quando não há mapa ou hash
- **WHEN** uma página de `croqui`, `grupo` ou `setor` possui `N >= 1` mapas válidos com `checksum_sha256` em `arquivos_externos`
- **THEN** o HTML SSR exibe uma faixa escurecida com leve desfoque e botão central com `"🗺 Abrir 1 mapa interativo deste {pico|grupo|setor} no App"` quando `N = 1` ou `"🗺 Abrir os {N} mapas interativos deste {pico|grupo|setor} no App"` quando `N > 1`, omitindo completamente o bloco caso `N = 0` ou falte o hash SHA-256 da imagem.

### Requirement: Invalidação Cirúrgica de Cache via `Cache-Tag`
O Worker DEVE (MUST) incluir `Cache-Tag: croqui-<id_slug>` nas respostas HTML das entidades da vitrine e nas miniaturas `/og/<id_slug>.webp`, `Cache-Tag: vitrine-indice` nas rotas `/croquis`, `/croquis/busca.json` e `/croquis/sitemap.xml`, e expor `POST /croquis/purgar-cache` acionando `cache.purge({ tags })` no Workers Caching quando invocado pelo pipeline de deploy do `aresta_db`.

#### Scenario: Purga autenticada de tags após atualização de croqui no R2
- **WHEN** o deploy do `aresta_db` envia `POST /croquis/purgar-cache` com token Bearer válido e `{"tags": ["vitrine-indice", "croqui-br_mg_serra_do_cipo"]}`
- **THEN** o Worker executa a purga das tags informadas no Workers Cache (invalidando tanto o HTML das entidades quanto a miniatura `/og/br_mg_serra_do_cipo.webp`) e responde `200 OK`, rejeitando com `401` requisições sem credencial válida.
