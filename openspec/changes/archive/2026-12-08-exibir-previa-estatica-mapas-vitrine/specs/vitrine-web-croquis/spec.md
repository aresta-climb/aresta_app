# Spec Delta

## MODIFIED Requirements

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

## ADDED Requirements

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
