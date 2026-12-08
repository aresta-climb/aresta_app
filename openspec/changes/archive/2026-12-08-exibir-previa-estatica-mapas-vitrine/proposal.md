# Proposal

## Why

Atualmente todas as páginas de vias, setores, grupos e picos na vitrine pública (`https://arestaclimb.com/croquis/<uid>/<slug>`) repetem a mesma miniatura quadrada de capa do croqui (`og/<id_slug>.webp`), ocultando por completo o maior diferencial visual do Aresta Climb (as fotos reais das paredes com traçados vetoriais) e desperdiçando tráfego orgânico do Google Imagens. Exibir uma prévia estática de **1 único mapa** com efeito *spotlight* e highlight SVG exclusivamente na página da escalada — combinada a um banner escurecido estilo `MapaThumbnail` nas páginas de pico, grupo e setor anunciando quantos mapas interativos existem no aplicativo — comprova imediatamente o valor do guia para novos visitantes, ajuda na consulta rápida da linha e impulsiona a conversão para o app (onde ficam o zoom interativo, os demais mapas, os vídeos de beta e a navegação 100% offline), reutilizando os arquivos `.webp` da CDN com cache busting `?v=<checksum_sha256>` extraído do `.binarypb` (dispensa explícita de PEA autorizada pelo mantenedor enquanto o processo ainda está em implantação, sem alteração de schemas `.proto`, SQL ou OpenAPI).

## What Changes

- Extrair do `Croqui` (`compilado.binarypb`) em `cloudflare/app-links` o mapa de hashes `Croqui.arquivos_externos` (`caminho` → `checksum_sha256`) para montar URLs imutáveis `https://serving.arestaclimb.com/v4/<id_slug>/<caminho>?v=<checksum_sha256>` (compartilhando cache hit de 1 ano na CDN com o `aresta_app`, ou omitindo o bloco caso não exista mapa ou hash válido).
- Nas páginas de **Escalada** (`/croquis/<escalada_uid>/<slug>`):
  - Selecionar deterministicamente **1 único mapa** (1º mapa válido em `Escalada.mapas`, ou a 1ª imagem válida em que `escalada.uid` aparece referenciada na ordem `Setor.mapas` → `Grupo.mapas` → `Pico.mapas_gerais`).
  - Renderizar a foto na proporção original (`aspect-ratio: largura / altura`, mantendo `og:image` `600x600` para o WhatsApp) sobreposta por um `<svg>` estático (`pointer-events: none`) com máscara *spotlight* (`~42%` escurecida fora da caixa delimitadora expandida da via, exceto em mapas próprios exclusivos da via) e highlight vetorial (`LinhaTrajeto.compilado.caminho_svg` com estilos de traço, marcadores compilados e halo `#FFD600`/`#FF6D00`, além das formas `circulo`, `quadrado`, `retangulo` rotacionado e `poligono`).
  - Exibir barra de conversão abaixo da foto diferenciando rigorosamente singular (`1`) e plural (`> 1`) para mapas adicionais da escalada ou do setor, mencionando `"zoom"` (sem `"HD"`), contagem de vídeos/mídias de beta aprovados em `Escalada.betas` e modo offline no aplicativo.
- Nas páginas de **Pico (`Croqui`)**, **Grupo** e **Setor**:
  - Renderizar banner horizontal escurecido com leve `blur` estilo `MapaThumbnail` (`max-height: 220px`, usando capa ou 1º mapa disponível com `?v=<checksum_sha256>`) e botão central terracota com texto no singular (`"🗺 Abrir 1 mapa interativo deste {pico|grupo|setor} no App"`) ou plural (`"🗺 Abrir os {N} mapas interativos deste {pico|grupo|setor} no App"`).

## Capabilities

### New Capabilities
<!-- Nenhuma nova capability isolada; evolução direta de vitrine-web-croquis -->

### Modified Capabilities
- `vitrine-web-croquis`: Atualiza as regras de teaser e enriquecimento `.binarypb` e adiciona os requisitos de prévia estática de mapa com *spotlight* SVG na escalada, banner `MapaThumbnail` escurecido em pico/grupo/setor, URLs CDN com `?v=<checksum_sha256>` obrigatório e textos de conversão com singular/plural e contagem de betas.

## Impact

- **`aresta_backend/cloudflare/app-links`**:
  - Novo módulo desacoplado `src/extrator_previa_mapa_vitrine.ts` (+ `test/extrator_previa_mapa_vitrine_test.ts`) para resolução determinística de imagens SHA-256, seleção de mapa, geometria de *spotlight*/traçados SVG e textos de conversão singular/plural.
  - Integração em `src/enriquecedor_entidade_binarypb.ts`, `src/renderizador_pagina_link.ts` e `README.md` (+ testes espelhados com 100% de cobertura comportamental).
- **`aresta_api` / `aresta_db` / `aresta_app`**: Zero alterações em contratos `.proto`, OpenAPI ou código Flutter.
