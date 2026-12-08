# Design

## Context

Veja `proposal.md` para a motivação de produto e conversão. Atualmente o Worker `aresta-app-links` (`aresta_backend/cloudflare/app-links`) já decodifica `Croqui` (`compilado.binarypb`) via `ClienteServingCdn` compartilhando o cache CDN `?v=<checksum_sha256_croqui>` com o `aresta_app`, mas ignora `Croqui.arquivos_externos`, `Mapa` (`Setor.mapas`, `Grupo.mapas`, `Pico.mapas_gerais`, `Escalada.mapas`), `caminho_imagem_capa` e `Escalada.betas`.

## Goals / Non-Goals

**Goals:**
- Construir um módulo puro e testável isoladamente (`src/extrator_previa_mapa_vitrine.ts`) que extraia do `Croqui` os metadados da prévia estática de 1 único mapa para `escalada` (geometria SVG + *spotlight* + texto de conversão) ou do banner escurecido estilo `MapaThumbnail` para `croqui`, `grupo` e `setor`.
- Garantir que **100% das URLs de imagens** emitidas apontem para `https://serving.arestaclimb.com/v4/<id_slug>/<caminho>?v=<checksum_sha256>` usando o hash exato de `Croqui.arquivos_externos` (0 invocações de Worker e cache hit de 1 ano compartilhado com o `aresta_app`).
- Reproduzir em SVG SSR estático (`pointer-events: none`) tanto `LinhaTrajeto` (`compilado.caminho_svg` + estilos `TRACEJADO`/`SOLIDO`/`PONTILHADO`/`CAMINHADA` + `MarcadorCompilado` + halo `#FFD600`/`#FF6D00`) quanto formas geométricas (`circulo`, `quadrado`, `retangulo` com `angulo_graus_x100`, `poligono`) e máscara `<mask>` de *spotlight*.
- Diferenciar rigorosamente singular (`1`) e plural (`> 1`) em todos os textos de mapas e betas, usando `"zoom"` (sem `"HD"`).

**Non-Goals:**
- Não adicionar interatividade de mapa na web (sem pan/zoom JS, sem carrossel de múltiplos mapas e sem links clicáveis nas vias vizinhas sobre a foto).
- Não expor URLs ou players dos vídeos de `Escalada.betas` na página web (apenas anunciar a contagem para conversão ao app).
- Não alterar schemas Protobuf (`croqui.proto`, `beta.proto`), SQL D1 ou OpenAPI.

## Decisions

### 1. Pipeline de Resolução de Imagem e Seleção de Mapa
```mermaid
flowchart TD
    Croqui["Croqui decodificado (.binarypb)"] --> IndexHash["Indexar arquivos_externos: Map<caminho, sha256>"]
    IndexHash --> Tipo{"Tipo da entidade?"}
    Tipo -- "escalada" --> BuscaVia["1. Escalada.mapas[0] valido\n2. 1a referencia alvo_uid em Setor.mapas -> Grupo.mapas -> Pico.mapas_gerais"]
    Tipo -- "setor / grupo / croqui" --> BuscaBanner["Contar mapas unicos do escopo + escolher capa ou 1o mapa com sha256"]
    BuscaVia --> ValidarHash{"Possui mapa + sha256?"}
    BuscaBanner --> ValidarHash
    ValidarHash -- "Sim" --> Render["Emitir URL serving.arestaclimb.com/v4/<id_slug>/<caminho>?v=<sha256>"]
    ValidarHash -- "Não" --> Omitir["Retornar null (bloco omitido sem fallback inventado)"]
```
- **Racional**: Priorizar `Escalada.mapas` → `Setor.mapas` → `Grupo.mapas` → `Pico.mapas_gerais` evita selecionar mapas panorâmicos gerais do pico quando existe foto aproximada do setor, sem exigir campo extra de override no `.proto`.
- **Alternativa descartada**: Adicionar campo `caminho_mapa_principal` no `croqui.proto` (descartado por adicionar complexidade de edição quando a ordem natural do Editor já resolve o caso real).

### 2. Renderização SVG Estática com Máscara *Spotlight* na Escalada
- **Decisão**:
  - Para mapas compartilhados (onde a escalada é destacada via `Mapa.referencias`), calcular o envelope (`BoundingBox`) unindo todos os `PontoDeInteresse` referenciados em `pontos_uids` (usando `linha.compilado.caixa_delimitadora`, `linha.conteudo.nos`, ou a geometria de `circulo`/`quadrado`/`retangulo`/`poligono`), expandido por uma margem proporcional (`~8%` da maior dimensão do mapa, mínimo de `48px`).
  - Gerar uma `<mask>` SVG com fundo branco (`fill-opacity="1"` aplicando overlay escuro `rgba(0,0,0,0.44)`) e um `<rect rx="...">` preto desfocado (`feGaussianBlur`) abrindo a janela nítida sobre a via selecionada. Quando o mapa vier de `Escalada.mapas` sem referências a outras vias, o mapa já é dedicado à escalada e dispensa o escurecimento *spotlight*.
  - Desenhar os elementos da via selecionada com casing escuro para contraste, halo translúcido (`#FF6D00` quando a cor base for `#FFD600`, caso contrário `#FFD600`, espelhando `PincelDestaqueMapa` do `aresta_app`) e traço principal/marcadores (`CIRCULO_IDENTIFICADOR`, `INICIO_AGACHADO`, `FIM_TOP`, `TOP_PARADA`, `PARADA_INTERMEDIARIA`, `PROTECAO_FIXA`, `CRUX`, etc.).
- **Alternativa descartada**: Pré-renderizar imagens rasterizadas com highlight no pipeline Python do `aresta_db` (multiplicaria em milhares de arquivos `.webp` o armazenamento no R2 para 3.700+ escaladas, enquanto o `<svg>` inline adiciona menos de 1,5 KB ao HTML SSR e reaproveita a exata mesma imagem `.webp` do `aresta_app`).

### 3. Layout da Página da Escalada vs. `og:image` e Banner `MapaThumbnail`
- **Decisão**:
  - Na página de **Escalada** que possuir prévia estática de mapa, o bloco `.hero-midia` exibe o `<figure class="previa-mapa-escalada">` com `aspect-ratio: <largura_mapa> / <altura_mapa>` (sem corte `1:1`) e a barra de conversão clicável abaixo da foto (`href="aresta://arestaclimb.com/croquis/<uid>/<slug>?mapa=1"` no mobile / âncora para `#bannerDownloadApp` no desktop). As meta tags `og:image` / `twitter:image` permanecem na miniatura `600x600` (`https://aresta.cc/og/<id_slug>.webp?v=<hash_curto>`) para manter o enquadramento quadrado do WhatsApp.
  - Nas páginas de **Pico, Grupo e Setor** com `N >= 1` mapas válidos, exibir o componente `.banner-mapa-thumbnail` (`max-height: 220px`, `filter: blur(3px) brightness(0.58)`) com o botão central terracota anunciando o singular (`1 mapa interativo`) ou plural (`os {N} mapas interativos`).

## Risks / Trade-offs

- **[Risco] Mapa referenciado no `.binarypb` sem entrada correspondente em `arquivos_externos`** → **Mitigação**: Validação estrita Fail-Fast na extração; caminhos sem `checksum_sha256` não geram URL não-versionada e retornam `null` (omitindo a prévia).
- **[Risco] Via vertical muito alta em layout desktop de duas colunas** → **Mitigação**: Limitar `max-height` visual da figura com `object-fit: contain` / container centralizado proporcional para que o `<svg>` mantenha alinhamento 1:1 milimétrico com a `<img>` em qualquer proporção de tela (celular vertical ou monitor largo).

## Migration Plan

1. Implementar e validar 100% de cobertura por TDD em `aresta_backend/cloudflare/app-links`.
2. Sincronizar e arquivar a change OpenSpec em `aresta_app` e abrir/enviar os commits assinados com DCO (`-s`).
3. Rollback simples via reversão da versão do Worker `aresta-app-links`, pois não há migração de banco ou alteração de arquivos no R2.
