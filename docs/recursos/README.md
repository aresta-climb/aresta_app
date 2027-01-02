# Recursos, Fontes de Dados, APIs e Infraestrutura (`aresta_app`)

Este documento é a **referência central e exaustiva de todos os recursos externos e internos** utilizados pelo aplicativo móvel **Aresta Climb** (`aresta_app`) e por suas rotinas acopladas de backend e compilação: APIs públicas científicas e governamentais, bases cartográficas e altimétricas, provedores meteorológicos, serviços em nuvem, contratos de rede, submódulos Git, ativos embarcados, fontes tipográficas, pacotes de terceiros e respectivas **licenças e atribuições obrigatórias**.

---

## Sumário

1. [Visão Geral do Fluxo de Dados e Fronteiras](#1-visão-geral-do-fluxo-de-dados-e-fronteiras)
2. [Fontes Geoespaciais, Cartográficas, Altimétricas e Viárias](#2-fontes-geoespaciais-cartográficas-altimétricas-e-viárias)
3. [Fontes Meteorológicas e Motor `RainTracker`](#3-fontes-meteorológicas-e-motor-raintracker)
4. [Infraestrutura Própria e APIs do Ecossistema Aresta](#4-infraestrutura-própria-e-apis-do-ecossistema-aresta)
5. [Autenticação, Integridade de Dispositivo e Armazenamento em Nuvem](#5-autenticação-integridade-de-dispositivo-e-armazenamento-em-nuvem)
6. [Observabilidade, Telemetria e Roteamento Operacional de Alertas](#6-observabilidade-telemetria-e-roteamento-operacional-de-alertas)
7. [Repositórios Acoplados e Submódulos Git](#7-repositórios-acoplados-e-submódulos-git)
8. [Ativos Embarcados (`assets/`), Tipografia (`fonts/`) e Cópia de Segurança](#8-ativos-embarcados-assets-tipografia-fonts-e-cópia-de-segurança)
9. [Dependências Dart/Flutter, Canais Nativos e Ferramentas de CI/CD](#9-dependências-dartflutter-canais-nativos-e-ferramentas-de-cicd)
10. [Matriz Consolidada de Licenciamento e Atribuições](#10-matriz-consolidada-de-licenciamento-e-atribuições)

---

## 1. Visão Geral do Fluxo de Dados e Fronteiras

Por operar sob arquitetura **Offline-First** (escaladores utilizam o aplicativo na base de falésias sem cobertura celular) e com custo operacional próximo de zero, o projeto **nunca expõe APIs científicas ou meteorológicas brutas diretamente ao tráfego individual dos celulares**. Os recursos externos são ingeridos em duas fronteiras controladas antes de chegarem ao dispositivo:

```mermaid
flowchart TD
  subgraph B["1. Tempo de Build e Compilação de Dados (CLI e Pipeline aresta_db)"]
    B1["IBGE API v3 + Natural Earth 110m + NASA Blue Marble + NASA SRTM 30m"] --> B2["gerar_malha_geografica_offline.dart -> frontend/assets/{geometria,dados}/"]
    B3["OpenStreetMap / Overpass API + Croquis YAML + Fotos WebP"] --> B4["aresta_db -> indice.binarypb + catalogo.db + croquis -> CDN serving.arestaclimb.com/v4"]
  end

  subgraph S["2. Ingestão Periódica no Servidor (aresta_backend • Cron Supabase Edge Function)"]
    S1["RainViewer Doppler Radar + CEMADEN + Open-Meteo + INPE/NASA FIRMS + NASA SRTM 30m + public.interacoes_comunidade"] --> S2["aresta_backend/supabase/functions/atualizar-dados-dinamicos/index.ts"]
    S2 --> S3["Cloudflare R2 (dinamico.arestaclimb.com): v1/indice.binarypb, v2/consenso/shards/sXX.binarypb, comunidade.binarypb/.yaml e LICENCA.txt + PostgreSQL (altimetria/historico_chuva)"]
  end

  subgraph A["3. Aplicativo Móvel em Campo (aresta_app • Contratos Gerados de aresta_api)"]
    A1["CDN Oficial (serving.arestaclimb.com) -> SyncService / SyncIsolate"]
    A2["Dados Dinâmicos e Comunidade Aberta (dinamico.arestaclimb.com, ODbL 1.0) -> SyncDinamicoService / LeitorComunidadeDinamica"]
    A3["Gateway Delta (catalogo.arestaclimb.com) -> Deltas SQLite via Cloudflare D1"]
    A4["Supabase Autenticado (perfil.yaml, caderneta.yaml, interacoes_comunidade.yaml, clima.yaml, feedback.yaml)"]
    A5["Links e Relay (aresta.cc / previa.arestaclimb.com) + Observabilidade (Firebase + Sentry)"]
  end

  B --> S --> A
```

---

## 2. Fontes Geoespaciais, Cartográficas, Altimétricas e Viárias

| Recurso / Conjunto de Dados | Provedor & Endpoint Oficial | Onde é Usado no Repositório | Modo de Coleta e Papel Funcional | Licença e Atribuição |
|---|---|---|---|---|
| **Malha Territorial do Brasil, 27 UFs e Sedes Municipais** | **IBGE** — API de Serviços de Dados v3 (`servicodados.ibge.gov.br/api/v3/malhas/paises/BR`) e Cadastro Oficial de Municípios Brasileiros | `frontend/tool/gerar_malha_geografica_offline.dart` $\rightarrow$ `frontend/assets/geometria/malha_globo_brasil.bin` $\rightarrow$ `malha_relevo_lod.dart` / `superficie_globo_explorar.dart` | Coletado em tempo de ferramenta/build, simplificado via Ramer-Douglas-Peucker e compilado em binário compacto `Float32` (`ARMB`) embarcado offline para desenhar a costa brasileira, as divisas estaduais e as **283 cidades e vilas reais** próximas às regiões de escalada sobre o terreno contínuo. | **Domínio Público / Dados Abertos Governamentais (Brasil)** — Fonte: IBGE. |
| **Massas Continentais Globais (`1:110m Land`) e Rodovias Arteriais (`OSM`)** | **Natural Earth** (`1:110m Land`) e **OpenStreetMap / Overpass API** (`motorway`, `trunk`, `primary`, `secondary`) | `frontend/assets/geometria/malha_globo_brasil.bin` $\rightarrow$ `malha_relevo_lod.dart` / `servico_malha_viaria_offline.dart` | Compilado em binário compacto `Float32` (`~431 KB`) com sincronização offline-first em 2 slots (`atual` / `copia_seguranca`) no Supabase para os polígonos continentais e os corredores arteriais contínuos nas regiões de escalada. | **Domínio Público** (*Natural Earth*) e **ODbL 1.0** (`© Contribuidores do OpenStreetMap`). |
| **Geoide Terrestre (`WGS84` + `NASA GSFC EGM96`)** | **NASA Goddard Space Flight Center / NGA** (*Earth Gravitational Model 1996* + Elipsoide Oblato `WGS84` $f = 1/298,257$) | `frontend/lib/widgets/explorar/controlador_camera_globo.dart` (`raioNormalizadoGeoide` e `construirCaminhoSilhuetaGeoide`) | Modela o achatamento polar e as anomalias gravitacionais reais da Terra (Baixa do Oceano Índico `-106m`, Alta da Nova Guiné `+85m`, Atlântico Norte `+68m`, Cordilheira Andina `+42m` e Mar de Ross `-62m`) na silhueta e na malha 3D do planeta. | **Domínio Público** (*NASA GSFC / NGA*). |
| **Textura Esférica Fotorrealista da Terra (`4096×2048`)** | **NASA Visible Earth — Blue Marble** (espelhos CDN: `cdn.jsdelivr.net/npm/three-globe/example/img/earth-blue-marble.jpg` e `unpkg.com/three-globe/...`) | `frontend/tool/gerar_malha_geografica_offline.dart` $\rightarrow$ `frontend/assets/geometria/textura_globo_nasa.jpg` $\rightarrow$ `malha_relevo_lod.dart` / `superficie_globo_explorar.dart` | Embarcada no pacote do aplicativo (`~1,46 MB`, decodificada em resolução nativa `4096×2048` 4K sem *downsampling*) para projeção equiretangular esférica nítida no globo 3D e no mapa 2D com `0` requisições de *tiles* em tempo de execução. | **Domínio Público** (*NASA Earth Observatory / Visible Earth*). |
| **Modelo Digital de Elevação (DEM `30m` — NASA SRTM GL1 / NASADEM)** | **AWS Registry of Open Data — Mapzen Terrain Tiles** (`https://s3.amazonaws.com/elevation-tiles-prod/terrarium/12/{x}/{y}.png`, acessado apenas em tempo de build e pela Edge Function no servidor) | 1. Semente offline binária: `frontend/assets/dados/altimetria_picos_inicial.bin`<br>2. Coleta incremental no servidor (`aresta_backend`): `supabase/functions/atualizar-dados-dinamicos/index.ts` $\rightarrow$ `public.snapshots_altimetria_picos`<br>3. Consumo 100% offline/Supabase no cliente (`openapi/clima.yaml`): `servico_clima_altimetria.dart` e `servico_elevacao_offline.dart` | Decodifica *tiles* PNG `256×256` Terrarium (`elev_m = R*256 + G + B/256 - 32768`) extraindo `altitude_base_m`, `altitude_pico_m`, grade local `13×13` (`30m`) por pico e malha regional `Int16` (`328×344`, `~3,5 km`) em binário `ARAL` (`~246 KB`), alimentando o relevo contínuo e curvas sólidas de `400m`, `200m`, `100m` e `50m` sem nenhuma requisição direta do celular ao S3 da AWS. | **Domínio Público / Dados Abertos** — Dados primários NASA/USGS SRTM; compilação Terrain Tiles por Mapzen/Tilezen no AWS Open Data. |
| **Malha Viária para Distância e Tempo de Viagem Offline** | **OpenStreetMap (OSM) & Overpass API** (processado no repositório irmão `aresta_db` por `gerar_malha_estrada_lib.py` e compilado em `catalogo.db`) | `frontend/assets/preload/catalogo.db` (`catalogo_nos_estrada` e `catalogo_distancias_estrada`) $\rightarrow$ `repositorio_catalogo.dart` $\rightarrow$ `calculadora_distancia_estrada.dart` | Pré-calcula por Dijkstra os caminhos mais rápidos sem trânsito (ponderando `highway`, `maxspeed` e `surface`) em raio de até `~200 km` de cada pico. No celular, uma KD-Tree em memória estima em `< 1 ms` e 100% offline o tempo (`~40 min`, `~1h 20min`) e a distância rodoviária real a partir do GPS do usuário. | **ODbL 1.0** (*Open Database License* — `© Contribuidores do OpenStreetMap`). |
| **Navegação Veicular Externa até o Estacionamento/Pico** | **Google Maps Universal Cross-Platform URLs** (`https://www.google.com/maps/search/?api=1&query=<lat>,<lon>` ou link curto salvo no croqui) | `frontend/lib/utils/categorizacao_pico.dart` (`resolverUrlGoogleMapsPico`) e subpágina `Explorar Local` em `pico.dart` | Acionado via `url_launcher` apenas quando o usuário toca para abrir rotas no aplicativo de mapas do sistema, evitando o peso de memória e chaves pagas de SDKs nativos de mapa embarcado. | Termos padrão de abertura de links públicos do navegador/SO (sem SDK embarcado). |

---

## 3. Fontes Meteorológicas e Motor `RainTracker`

O subsistema climático avalia tanto **tempestades ao vivo em curso** quanto a **umidade residual da rocha nos últimos 5 dias** sem expor os dispositivos móveis a chamadas diretas de APIs meteorológicas externas.

| Recurso | Provedor & Endpoint | Onde é Processado e Consumido | Detalhamento Técnico | Licença e Atribuição |
|---|---|---|---|---|
| **Histórico Diário de Precipitação por Pico (5 dias)** | **Open-Meteo Forecast API** (`https://api.open-meteo.com/v1/forecast?latitude=...&longitude=...&daily=precipitation_sum&past_days=5&forecast_days=1&timezone=UTC`) | Coletado em lotes de até `45` picos por `aresta_backend/supabase/functions/atualizar-dados-dinamicos/index.ts` $\rightarrow$ publicado em `dinamico.arestaclimb.com` / `public.historico_chuva_picos` $\rightarrow$ avaliado localmente por `calculadora_umidade_pico.dart` e exibido por `selo_umidade_pico.dart` | Alimenta a curva determinística de secagem de 5 dias: precipitação $\ge 15\text{ mm}$ inicia em **Muito molhado** (`2d` $\rightarrow$ Molhado `2d` $\rightarrow$ Levemente molhado `1d` $\rightarrow$ Seco); $5\text{–}15\text{ mm}$ inicia em **Molhado** (`3d` totais); $1\text{–}5\text{ mm}$ inicia em **Levemente molhado** (`1d`). Exibido nos cards de `Explorar`, nas pílulas expandidas da lupa no globo e na tela `PicoDetailsPage`. | **CC BY 4.0** — Dados meteorológicos por [Open-Meteo.com](https://open-meteo.com/) (modelos públicos NOAA GFS, ECMWF IFS, DWD ICON e CPTEC/INPE). |
| **Malha Sinótica 2D de Tempestades ao Vivo, Rastro Histórico (`-6h` / `-3h`) e Vento (`10m`)** | **RainViewer Weather Maps v2** (`radar/nowcast` `z=7` `~1,1 km/px` + `coverage` `z=5`) + **Open-Meteo Forecast API** (`current=precipitation,rain,showers,weather_code,cloud_cover,wind_speed_10m,wind_direction_10m&hourly=precipitation,weather_code&past_hours=6`) | Coletado em `aresta_backend/supabase/functions/atualizar-dados-dinamicos/index.ts` $\rightarrow$ publicado em `dinamico.arestaclimb.com/v1/indice.binarypb` (`bolhas_chuva` + `rastros_passados`) $\rightarrow$ renderizado a `60fps` por `pintor_tempestade_globo.dart` | Dentro dos anéis ativos de radares Doppler terrestres (`alpha < 90` na máscara `z=5`, ex.: `DECEA/REDEMET` + `CEMADEN`), o eco real do radar (`0 mm/h = seco`) prevalece sobre estimativas de garoa/nebulosidade do modelo NWP (com válvula para tempestades severas `WMO >= 63`); em zonas cegas (`alpha >= 90`), exige confirmação física simultânea (`weather_code >= 51`, `cloud_cover >= 65%` e `>= 0,65 mm/h`). Extrai isoietas fechadas reais (`0,60 mm/h` para a frente externa, `2,2 mm/h` e `6,0 mm/h` para núcleos convectivos) em malha fina (`~8 km`) via **Marching Squares** + suavização **Chaikin** sem dilatação de células secas, expirando após `2h` sem atualização. | **RainViewer Free API** e **CC BY 4.0** — [Open-Meteo.com](https://open-meteo.com/). |
| **Monitoramento Orbital de Incêndios Florestais (`FRP MW` e Plumas de Fumaça)** | 1. **NASA FIRMS** (`https://firms.modaps.eosdis.nasa.gov/api/area/csv/<KEY>/VIIRS_SNPP_NRT/...` — sensor **VIIRS 375m**)<br>2. **INPE BDQueimadas** (`https://dataserver-coids.inpe.br/queimadas/queimadas/focos/csv/diario/Brasil/focos_diario_br_YYYYMMDD.csv` — sensores **NASA MODIS + NASA/NOAA VIIRS 375m + GOES-19**) | Coletado por `aresta_backend/supabase/functions/atualizar-dados-dinamicos/index.ts` $\rightarrow$ publicado em `dinamico.arestaclimb.com/v1/indice.binarypb` (`bolhas_incendio`) $\rightarrow$ renderizado por `pintor_incendio_globo.dart` | Tenta primariamente a API **NASA FIRMS (`VIIRS 375m`)** quando `NASA_FIRMS_MAP_KEY` está definida; caso ausente, alterna automaticamente para o Dataserver aberto do **INPE BDQueimadas** (sensores **NASA MODIS/VIIRS**). Descarta falsos positivos de baixa confiança (`confidence = l`), chaminés siderúrgicas/industriais (`id_area_industrial > 0`) e pixels sob precipitação ativa (`Open-Meteo` / `bolhas_chuva`), agrupa clusters reais (`\ge 3` focos ou `FRP \ge 20 MW`) em malha fina (`~2,2 km`) + **Marching Squares / Chaikin** e renderiza colunas volumétricas de fumaça a sotavento, chamas pulsantes e fagulhas ascendentes sem sobreposição com chuva. | **Domínio Público / Dados Abertos** — **NASA LANCE / FIRMS** e **INPE Programa Queimadas**. |

> [!NOTE]
> **Por que Open-Meteo em vez de NASA POWER para chuva?** A API satelital `NASA POWER` (`PRECTOTCORR`) apresenta latência de calibração de `2 a 3 dias` e grade espacial de `~55 km`, o que omitiria chuvas ocorridas na véspera ou na madrugada da escalada. Por isso, a **NASA (SRTM 30m)** é usada para a topografia estática de alta resolução e o **Open-Meteo** para precipitação e vento em tempo real.

---

## 4. Infraestrutura Própria e APIs do Ecossistema Aresta

Todos os contratos REST, SQL e binários abaixo são formalmente especificados no submódulo [`frontend/lib/aresta_api`](../../frontend/lib/aresta_api/README.md) (`proto/`, `sql/` e `openapi/`).

| Serviço / Domínio | Tecnologia Hospedeira | Contrato / Módulo Consumidor | Finalidade no Ecossistema |
|---|---|---|---|
| **`https://serving.arestaclimb.com/v4`**<br>*(fallback legado: `aresta-climb.github.io/aresta_serving`)* | **Cloudflare CDN / R2** | `proto/indice.proto`, `proto/croqui.proto` $\rightarrow$ `constantes_rede.dart`, `sync_service.dart`, `sync_isolate.dart`, `servico_croqui_online.dart` | Distribuição estática de `indice.binarypb`, snapshots completos `catalogo.db.gz`, pacotes `<picoId>/compilado.binarypb` e imagens WebP de setores/capas, com suporte a `ETag` (`HTTP 304`), consulta online sob demanda (`?v=<sha256>`) e validação criptográfica `SHA-256` em `Isolate`. |
| **`https://perfil.arestaclimb.com`** | **Cloudflare CDN / R2** (`aresta-perfil`) + Worker `app-links` | `openapi/midia_perfil.yaml`, `identidade_perfil.dart` $\rightarrow$ `sincronizador_perfil_supabase.dart`, `seletor_foto_perfil.dart` | Domínio e bucket R2 dedicados exclusivamente às fotos de perfil dos escaladores (`/<autor_id_publico>/avatar.webp?v=<sha256>`), com bloqueio total a buscadores (`Disallow: /`) e upload/remoção autenticados pelo titular. |
| **`https://dinamico.arestaclimb.com`** | **Cloudflare CDN / R2** | `openapi/clima_dinamico.yaml`, `proto/dinamico.proto` $\rightarrow$ `sync_dinamico_service.dart` (`LeitorComunidadeDinamica`), `decodificador_indice_dinamico.dart`, `decodificador_consenso_climatico.dart`, `sincronizador_leitura_interacoes.dart` | Distribuição pública em borda do índice dinâmico (`v1/indice.binarypb`), shards compartilhados de consenso climático ONNX (`v2/consenso/shards/{shard_id}.binarypb?v=<sha256>` e variantes `sem_wn3`), contribuições comunitárias abertas sob **ODbL 1.0** (`v1/picos/{pico_id}/comunidade.binarypb` e `comunidade.yaml`) e manifesto de licença (`/LICENCA.txt`), com `ETag`/`304`, validação `SHA-256` em `Isolate.run` e cache offline deduplicado por shard e por pico baixado. |
| **`https://catalogo.arestaclimb.com`** | **Cloudflare Workers + Cloudflare D1** (`aresta-catalogo`) | `openapi/catalogo.yaml`, `sql/catalogo_d1.sql` $\rightarrow$ `repositorio_catalogo.dart`, `sync_rede.dart` | Sincronização incremental (`GET /v1/catalogo/deltas?versao_local=...&versao_destino=...`) que condensa mutações de croquis, vias, setores e malha de estradas em payloads JSON de `~1,5 KB` (`apply_delta`) ou orienta `full_download` quando a defasagem excede a janela de deltas. |
| **`https://aresta.cc`** e **`https://arestaclimb.com/croquis`** | **Cloudflare Workers + Cloudflare Pages + D1** | `openapi/app_links.yaml` $\rightarrow$ `servico_compartilhamento.dart`, `analisador_rotas_deep_link.dart`, `servico_navegacao_deep_link.dart` | Encurtador canônico de 32 caracteres para **placas físicas de aço inox AISI 316L com QR Code V3 Nível H** (`/q/<uid>`, `/qm/<uid>`), compartilhamento no app (`/s/<uid>`, `/sm/<uid>`), vitrine web SSR indexável (`/croquis/<uid>/<slug>`) e hospedagem dos manifestos nativos `/.well-known/assetlinks.json` (Android App Links) e `/.well-known/apple-app-site-association` (iOS Universal Links). |
| **`https://previa.arestaclimb.com`** | **Cloudflare Workers + Durable Objects** (`WebSocket`) | `openapi/previa.yaml`, `proto/croqui_experimental.proto` $\rightarrow$ `editor_croqui.dart` | Retransmissor global de sessões de **Live Reload / Modo Experimental** pareadas por QR Code ou código de 8 caracteres (`K9X2-P83A`), conectando o **Aresta Editor Desktop** ao celular via LAN local ou túnel `wss://`. |
| **`https://feedback.arestaclimb.com`** | **Cloudflare Workers** (Proxy CDN sobre Supabase Storage) | `openapi/feedback.yaml` | Proxy público com cache imutável de 1 ano (`max-age=31536000, immutable`) para exibir capturas de tela (`/anexos/*`) nas Issues abertas no GitHub e redirecionar mantenedores autenticados aos diagnósticos restritos (`/diagnostico/{id}`). |
| **`https://alertas.arestaclimb.com`** | **Cloudflare Workers + Cloudflare KV** (`FILA_RETENTATIVAS_ALERTAS`) | Documentado em [`docs/guia_configuracao_observabilidade_e_alertas.md`](../guia_configuracao_observabilidade_e_alertas.md) | Roteador operacional autenticado via `HMAC-SHA256` para webhooks do Sentry e da organização GitHub `aresta-climb`, despachando notificações para `ntfy`, Discord, WAHA e Resend. |
| **`https://fixalog.app`** | **Cloudflare Workers + R2 (`fixalog-laudos`) + D1** | `openapi/fixalog.yaml`, `sql/fixalog_d1.sql` (no submódulo `aresta_api`) | API irmã do ecossistema para laudos periciais assinados criptograficamente (`ECDSA secp256r1` + atestado OIDC) de equipamentos e ancoragens em contêineres `.epub`. |

---

## 5. Autenticação, Integridade de Dispositivo e Armazenamento em Nuvem

### 5.1. Supabase (`https://yzkhiaoqtxvvcyyuwmqg.supabase.co`)
Todo o código de servidor e todas as migrations PostgreSQL residem exclusivamente em `aresta-climb/aresta_backend`, enquanto os contratos HTTP/REST consumidos pelo aplicativo são gerados a partir de `frontend/lib/aresta_api/openapi/{perfil,caderneta,interacoes_comunidade,clima,feedback}.yaml`:

| Subsistema Supabase | Tabelas / Rotas / Buckets | Módulos e Contratos | Responsabilidade e Segurança |
|---|---|---|---|
| **Supabase Auth (GoTrue)** | `/auth/v1/otp`, `/auth/v1/verify`, `/auth/v1/token?grant_type=id_token`, `/auth/v1/token?grant_type=refresh_token`, `/auth/v1/user` | `openapi/perfil.yaml` $\rightarrow$ `frontend/lib/services/autenticacao/` (`cliente_supabase_autenticacao.dart`, `autenticador_nativo.dart`, `servico_autenticacao.dart`) | Autenticação 100% **sem senha**:<br>• **Google Sign-In**: `CredentialManager` nativo no Android e `ASWebAuthenticationSession` no iOS (`id_token` + `nonce`).<br>• **Sign in with Apple**: `ASAuthorizationAppleIDProvider` nativo no iOS.<br>• **Código OTP de 6 dígitos por e-mail**: disparado via SMTP/Resend (`login.arestaclimb.com`). |
| **PostgreSQL + Row Level Security (RLS)** | • `public.perfis`<br>• `public.cadenas`<br>• `public.interacoes_comunidade`<br>• `public.historico_chuva_picos`<br>• `public.snapshots_altimetria_picos`<br>• `public.snapshots_malha_viaria_picos` | Migrations em `aresta_backend/supabase/migrations/`; contratos em `openapi/{perfil,caderneta,interacoes_comunidade,clima}.yaml`; clientes em `sincronizador_perfil_supabase.dart`, `cliente_cadenas_supabase.dart`, `cliente_interacoes_comunidade_supabase.dart`, `cliente_clima_altimetria.dart` e `servico_malha_viaria_offline.dart` | • `perfis`: vincula `auth.uid()` ao `autor_id_publico` (NanoID 14c), `autor_nome_publico`, `avatar_url`, `exclusao_agendada_em` e `idioma_preferido`.<br>• `cadenas`: backup privado da caderneta esportiva isolado por RLS (`auth.uid() = user_id`).<br>• `interacoes_comunidade`: fonte transacional autenticada de votos de grau, comentários de beta e alertas de segurança estilo Waze (`pico_id` obrigatório, sem `status`, leitura PostgREST restrita por RLS ao próprio autor para *Meus Alertas*; leitura pública servida 100% em borda via `dinamico.arestaclimb.com`).<br>• `historico_chuva_picos`, `snapshots_altimetria_picos` e `snapshots_malha_viaria_picos`: leitura pública `SELECT`, escrita exclusiva `service_role`. |
| **Cloudflare R2 + Supabase Storage** | • R2 `aresta-perfil` (`perfil.arestaclimb.com`)<br>• Bucket `feedback_anexos` | `openapi/midia_perfil.yaml`, `openapi/feedback.yaml` $\rightarrow$ `sincronizador_perfil_supabase.dart`, `seletor_foto_perfil.dart`, `feedback_network_service.dart` | • `<autorIdPublico>/avatar.webp`: foto de perfil recortada em quadrado `512×512`, corrigida por orientação EXIF e comprimida em WebP via Cloudflare R2.<br>• `feedback_anexos`: capturas de tela anotadas e snapshots `.binarypb` anexados a relatos de bug. |
| **Supabase Edge Functions (Deno)** | • `POST /functions/v1/atualizar-dados-dinamicos`<br>• `POST /functions/v1/app-feedback`<br>• `POST /functions/v1/git-proxy` & `create-pr`<br>• `POST /rest/v1/rpc/agendar_exclusao_minha_conta` & `cancelar_exclusao_minha_conta` | Hospedadas em `aresta_backend/supabase/functions/`; contratos em `openapi/{clima,clima_dinamico,feedback,colaboracao,perfil}.yaml` | • `atualizar-dados-dinamicos`: orquestrador unificado que consolida radar RainViewer + CEMADEN + INPE/NASA FIRMS + NASA SRTM 30m + malha OSM + estado de consenso ONNX (produzido por `aresta_pipelines`) e publica `v1/indice.binarypb`, `v2/consenso/shards/sXX.binarypb` e `comunidade.binarypb`/`.yaml` (ODbL 1.0) no R2 via `pg_cron`.<br>• `app-feedback`: valida **Firebase App Check**, grava diagnóstico restrito e abre Issue pública no GitHub.<br>• `git-proxy` / `create-pr`: permite que colaboradores enviem croquis pelo Editor Desktop sem precisar de chave SSH no GitHub. |

### 5.2. PowerSync (`powersync_sync_rules.yaml`)
- Regras declarativas de replicação mantidas em `aresta_backend/supabase/powersync_sync_rules.yaml` (`bucket_usuario`) sobre a publicação lógica `powersync` do PostgreSQL para sincronização offline-first das tabelas `perfis` e `cadenas`.

### 5.3. Atestação de Integridade de Hardware (Firebase App Check)
- **Android**: **Google Play Integrity API** (com `AndroidDebugProvider` restrito a builds locais de desenvolvimento).
- **iOS**: **Apple App Attest / DeviceCheck** (com `AppleDebugProvider` em desenvolvimento).
- Isolado em `frontend/lib/services/firebase/validador_app.dart` e exigido no cabeçalho `X-Firebase-AppCheck` pelos endpoints públicos sensíveis (como envio de feedbacks e registro de chaves).

---

## 6. Observabilidade, Telemetria e Roteamento Operacional de Alertas

Todo acesso a SDKs de telemetria e logs no cliente Flutter é arquiteturalmente confinado à pasta `frontend/lib/services/firebase/` (garantido pelos testes `firebase_isolation_test.dart` e `isolamento_logs_arquitetura_test.dart`).

| Plataforma / Serviço | Pacote / Integração | Papel no Projeto |
|---|---|---|
| **Sentry (Plano Open Source Patrocinado)** | `sentry_flutter` (`^10.2.0`) + `sentry_dart_plugin` (`^3.4.0`), org `aresta-climb`, projeto `aresta-app` | Captura de exceções não-fatais, crashes fatais, *breadcrumbs* de navegação/sincronização com fila offline, upload automático de símbolos Dart/nativos e *source maps* no CI (`SENTRY_AUTH_TOKEN`), *PII Data Scrubbing* sem retenção de IP e abertura/sincronização bidirecional automática de **GitHub Issues** em erros inéditos (*First Seen*). |
| **Firebase Crashlytics** | `firebase_crashlytics` (`^6.0.1`) | Monitoramento complementar de estabilidade nativa/Dart em Android e iOS, com upload automatizado de `dSYMs` (iOS) e `.symbols` / `mapping.txt` R8 (Android) nos workflows de release. |
| **Google Analytics for Firebase (GA4)** | `firebase_analytics` (`^13.0.1`) | Métricas anônimas de uso e navegação (eventos e parâmetros em português em `telemetria.dart`), desativadas automaticamente em `kDebugMode`. |
| **Firebase Performance Monitoring** | `firebase_performance` (`^0.12.1`) | Medição de *traces* críticas (`cold_start_home`, `cold_start_deep_link`, `sync_index_fase1`, `sync_index_fase2`, `abrir_croqui`, `abrir_mapa_interativo`) e fluidez de quadros (`fluidez_sessao_tela`) segmentadas por faixa de RAM do aparelho (`ClassificadorDispositivo`). |
| **Firebase Remote Config** | `firebase_remote_config` (`^7.0.1`) | Configuração remota com cache de 12h e valores locais padrão imediatos para `supabase_url`, `supabase_anon_key`, `feedback_edge_function_url` e `serving_base_url`. |
| **Umami Analytics (Web)** | Autohospedado em **Vercel** (`https://analytics.arestaclimb.com`) + PostgreSQL Supabase | Telemetria web anônima e sem cookies (`< 2 KB`, aderente à LGPD/GDPR sem banner de cookies) utilizada no portal institucional `arestaclimb.com` e na vitrine web `/croquis`. |
| **`ntfy` (`https://ntfy.sh`)** | Push HTTP via `aresta-alertas-worker` | Pager móvel imediato para a equipe de engenharia (prioridade máxima `5` para emergências e `3` para bugs/feedbacks, com botões diretos para Sentry, GitHub e Discord). |
| **Discord (Webhooks & Comunidade)** | Webhooks via `aresta-alertas-worker` + convite público em `constantes_rede.dart` | Mural técnico somente-leitura (`#🚨-emergencias` e `#🛠️-bugs-e-feedbacks`) para auditoria de incidentes e servidor aberto da comunidade de desenvolvedores. |
| **WAHA (`devlikeapro/waha:noweb`) + GCP `e2-micro` + Cloudflare Tunnel** | Docker Compose + `cloudflare/cloudflared` | Gateway WhatsApp autohospedado sem portas públicas expostas, mantido provisionado em *standby* na camada gratuita (*Always Free*) do Google Cloud Compute Engine. |
| **Resend (`https://resend.com`)** | Domínio autenticado `login.arestaclimb.com` | Disparo transacional dos e-mails de código OTP do Supabase Auth e canal automático de contingência (`alerta@login.arestaclimb.com` $\rightarrow$ `contato@arestaclimb.com`) caso os canais primários de alerta sofram indisponibilidade. |

---

## 7. Repositórios Acoplados e Submódulos Git

Este repositório integra dois **submódulos Git** declarados em [`.gitmodules`](../../.gitmodules) e opera em conjunto com outros dois repositórios da organização [`github.com/aresta-climb`](https://github.com/aresta-climb):

| Caminho / Repositório | URL Oficial | Relação com `aresta_app` |
|---|---|---|
| **`frontend/lib/aresta_api`** *(submódulo Git)* | `https://github.com/aresta-climb/aresta_api.git` | **Fonte Única de Verdade** dos contratos `.proto` (`croqui.proto`, `indice.proto`, `dinamico.proto`, `beta.proto`, `croqui_experimental.proto`, `serving.proto`), schemas SQL (`catalogo.sql`, `catalogo_d1.sql`, `fixalog_d1.sql`) e especificações OpenAPI 3.1 (`catalogo.yaml`, `clima_dinamico.yaml`, `app_links.yaml`, `previa.yaml`, `colaboracao.yaml`, `feedback.yaml`, `clima.yaml`, `perfil.yaml`, `midia_perfil.yaml`, `caderneta.yaml`, `interacoes_comunidade.yaml`, `fixalog.yaml`), incluindo o código Dart gerado. |
| **`frontend/legal/repo`** *(submódulo Git)* | `https://github.com/aresta-climb/arestaclimb.com.git` | Portal institucional web e fonte canônica dos arquivos `public/docs/termos-de-uso.md` e `public/docs/politica-de-privacidade.md` embarcados no app e atualizados automaticamente via `.github/workflows/update_legal_terms.yml`. |
| **`aresta-climb/aresta_db`** *(repositório irmão)* | `https://github.com/aresta-climb/aresta_db` | Base comunitária de croquis em YAML, **Aresta Editor Desktop** (Python/PySide6) e pipeline que compila `.binarypb`, `catalogo.db` (incluindo malha Overpass/OSM) e publica no R2/D1. |
| **`aresta-climb/aresta_backend`** *(repositório irmão)* | `https://github.com/aresta-climb/aresta_backend` | Único repositório autorizado a hospedar infraestrutura de backend: Cloudflare Workers (`catalogo`, `dinamico`, `app-links`, `previa`, `feedback`, `alertas`, `fixalog`), todas as Supabase Edge Functions (incluindo `atualizar-dados-dinamicos` e `app-feedback`), migrations PostgreSQL (`supabase/migrations/`) e regras PowerSync. |

---

## 8. Ativos Embarcados (`assets/`), Tipografia (`fonts/`) e Cópia de Segurança

### 8.1. Tipografia Embarcada (`frontend/fonts/`)
Para garantir fidelidade visual offline e padronização tipográfica em todas as telas sem depender de downloads de fontes em tempo de execução:
- **Montserrat** (`Montserrat-Thin.ttf` `300`, `Montserrat-Regular.ttf` `400`, `Montserrat-Medium.ttf` `500`, `Montserrat-SemiBold.ttf` `600`, `Montserrat-Bold.ttf` `700`) — família principal do tema claro e escuro (`temas.dart`). Autoria: *Julieta Ulanovsky et al.* (Google Fonts). Licença: **SIL Open Font License 1.1 (OFL-1.1)**.
- **Bebas Neue** (`BebasNeue-Regular.ttf` `400`) — utilizada em títulos de impacto visual. Autoria: *Ryoichi Tsunekawa / Dharma Type* (Google Fonts). Licença: **SIL Open Font License 1.1 (OFL-1.1)**.

### 8.2. Sementes de Dados Pré-Embarcadas e Protocolo `atual` + `copia_seguranca`
Para que o aplicativo funcione integralmente desde o primeiro segundo após a instalação (mesmo aberto pela primeira vez sem internet) e resista a indisponibilidades de APIs externas (IBGE, NASA, Open-Meteo):

| Caminho em `frontend/assets/` | Origem | Função |
|---|---|---|
| `assets/preload/indice.binarypb` e `indice.etag` | Pipeline `aresta_db` (`serving.arestaclimb.com/v4`) | Índice mestre inicial dos picos disponíveis e ETag correspondente para sincronização diferencial na Fase 1. |
| `assets/preload/catalogo.db` | Pipeline `aresta_db` | Banco SQLite pré-populado com todos os NanoIDs (`14c`), vias, setores, faixas de graduação e nós de distância rodoviária para busca global e resolução imediata de QR Codes offline. |
| `assets/preload/thumbnails/*.webp` | Acervo autoral Aresta / Conquistadores | Miniaturas WebP compactas dos picos para exibição imediata dos cards antes da primeira sincronização de rede. |
| `assets/geometria/malha_globo_brasil.bin` + `.seguranca.bin` | IBGE API v3 + Natural Earth 110m + OpenStreetMap | Malha vetorial binária (`ARMB`) dos continentes, costa brasileira, 27 UFs e rodovias arteriais contínuas protegida por cópia única de segurança. |
| `assets/geometria/textura_globo_nasa.jpg` + `.seguranca.jpg` | NASA Visible Earth (Blue Marble) | Textura equiretangular do globo protegida por cópia única de segurança binária. |
| `assets/dados/altimetria_picos_inicial.bin` + `.seguranca.bin` | NASA SRTM 30m (AWS Terrarium `z=9`/`z=12`) | Cotas de base, cume, grade DEM `13×13` por pico e malha regional SRTM em binário `ARAL` protegidas por cópia única de segurança. |
| `assets/logo_*.{png,jpg,svg}` e `assets/team/*.webp` | Equipe Aresta Climb | Identidade visual do aplicativo, ícone adaptativo Android/iOS, *splash screen* nativa e fotos da página *Sobre o Time*. |

---

## 9. Dependências Dart/Flutter, Canais Nativos e Ferramentas de CI/CD

### 9.1. Pacotes Principais (`frontend/pubspec.yaml`)

| Categoria | Pacotes (`pub.dev`) | Uso no Aplicativo |
|---|---|---|
| **Serialização, Criptografia e Banco Local** | `protobuf`, `fixnum`, `sqflite`, `shared_preferences`, `path_provider`, `path`, `archive`, `crypto`, `yaml`, `uuid` | Leitura de `.binarypb`, catálogo relacional SQLite (`catalogo.db`), cache local de preferências/filas offline, extração de pacotes, cálculo de hashes `SHA-256` em `Isolate` e desafios PKCE `S256`. |
| **Rede, Deep Links e Compartilhamento** | `http`, `http_parser`, `connectivity_plus`, `app_links`, `url_launcher`, `share_plus` | Pool HTTP Keep-Alive único (`ClienteHttpAresta`), detecção de conectividade, interceptação de links `aresta.cc` / `arestaclimb.com` / OAuth callback e compartilhamento nativo. |
| **Sensores, Câmera, Mídia e Segundo Plano** | `geolocator`, `mobile_scanner`, `flutter_image_compress`, `flutter_local_notifications`, `workmanager`, `device_info_plus`, `package_info_plus` | Posição GPS real do escalador (`LocalizadorGpsUsuario`), leitura óptica de placas QR Code nas vias, compressão WebP de avatares e anexos, notificações de progresso de download e classificação de RAM do dispositivo. |
| **Interface, Vetores, Busca e Feedback** | `flutter_svg`, `path_drawing`, `flutter_markdown_plus`, `markdown`, `fuzzy`, `feedback`, `google_fonts`, `cupertino_icons` | Traçados vetoriais de vias nos croquis (`SOLIDO`, `TRACEJADO`, `PONTILHADO`), renderização de descrições e termos legais em Markdown, busca *fuzzy* tolerante a acentos e captura anotada de tela para relatos de problemas. |
| **Segurança e Observabilidade** | `firebase_core`, `firebase_analytics`, `firebase_crashlytics`, `firebase_performance`, `firebase_remote_config`, `firebase_app_check`, `sentry_flutter` | Isolados em `lib/services/firebase/` para atestação de hardware, métricas de performance/uso e diagnóstico de falhas. |
| **Qualidade, Testes e Build (`dev_dependencies`)** | `flutter_test`, `flutter_lints`, `sqflite_common_ffi`, `fake_async`, `flutter_launcher_icons`, `flutter_native_splash`, `sentry_dart_plugin` | Execução determinística da suíte comportamental em máquina host (SQLite FFI em memória/disco temporário), geração de ícones/splash e upload de símbolos de desofuscação. |

### 9.2. Canais Nativos Próprios (`MethodChannel` — Kotlin & Swift)
- **Autenticação Nativa**: `MainActivity.kt` (Android `androidx.credentials.CredentialManager` + Google ID) e `AppDelegate.swift` (iOS `AuthenticationServices` para Apple ID e `ASWebAuthenticationSession` para OAuth).
- **Seletor Nativo de Mídia (`app.escalada.croquis/seletor_midia`)**: seleção nativa de imagem de perfil sem exigir permissões amplas de galeria (`Android Photo Picker` / `PHPickerViewController`).

### 9.3. Pipeline de CI/CD e Distribuição (`.github/workflows/`)
- **GitHub Actions**: compilação automatizada em runners Ubuntu/macOS (`subosito/flutter-action`, `actions/setup-java`, `gradle/actions/setup-gradle`, `maxim-lobanov/setup-xcode`, `ruby/setup-ruby`, `dart-lang/setup-dart`).
- **Smoke Test Pós-Build (`frontend/tool/release_tools/servidor_smoke_ci.dart` + Google `bundletool 1.17.2`)**: valida o artefato real compilado contra micro-servidor local antes de autorizar publicação nas lojas.
- **Publicação Transacional nas Lojas**:
  - **Google Play Store**: upload de `.aab` assinado via **Google Play Developer API** (`r0adkll/upload-google-play`).
  - **Apple App Store / TestFlight**: upload de `.ipa` assinado e submissão via **App Store Connect API** (`.p8` JWT / Fastlane / `altool`).
- **Automação de Documentos Legais (`update_legal_terms.yml`)**: sincroniza atualizações do submódulo `arestaclimb.com` e regenera `legal_version.g.dart` via PR assinado pelo **GitHub App Aresta Climb Bot** (`actions/create-github-app-token`).

---

## 10. Matriz Consolidada de Licenciamento e Atribuições

| Ativo / Camada | Licença Aplicável | Titularidade / Atribuição Obrigatória |
|---|---|---|
| **Código-fonte de `aresta_app`, `aresta_api` e `aresta_backend`** | **Mozilla Public License 2.0 (`MPL-2.0`)** + DCO v1.1 (`Signed-off-by`) | `Copyright (C) 2026 Aresta Climb Contributors` ([`LICENSE`](../../LICENSE)). |
| **Marcas `"Aresta"`, `"Aresta Climb"`, logotipos e ícones** | **Todos os direitos reservados** (não cobertos pela MPL-2.0) | Mantenedores do projeto Aresta Climb. Forks devem substituir nome e identidade visual. |
| **Croquis, fotografias de parede, topos e descrições autorais** | **Direitos Autorais Reservados** (uso concedido no aplicativo conforme Termos de Uso) | Conquistadores, autores locais de guias e Aresta Climb. |
| **Interações comunitárias abertas (votos de grau, betas, alertas) e malha viária OSM** | **Open Database License (`ODbL 1.0`)** | Comunidade Aresta Climb (`https://dinamico.arestaclimb.com/LICENCA.txt`) e `© Contribuidores do OpenStreetMap` ([openstreetmap.org/copyright](https://www.openstreetmap.org/copyright)). |
| **Dados de precipitação e vento (`RainTracker`)** | **Creative Commons Attribution 4.0 (`CC BY 4.0`)** | Dados meteorológicos por [Open-Meteo.com](https://open-meteo.com/). |
| **Malhas territoriais (Brasil, 27 UFs e continentes)** | **Domínio Público / Dados Abertos** | **IBGE** (Malhas Territoriais API v3) e **Natural Earth** (`1:110m Physical Vectors`). |
| **Textura global e modelo digital de elevação (`30m`)** | **Domínio Público / Open Data** | **NASA Visible Earth** (*Blue Marble*), **NASA/USGS** (*SRTM GL1 / NASADEM*) e **Mapzen/Tilezen** (*Terrain Tiles on AWS Open Data*). |
| **Fontes tipográficas (`Montserrat` e `Bebas Neue`)** | **SIL Open Font License 1.1 (`OFL-1.1`)** | *Julieta Ulanovsky et al.* (`Montserrat`) e *Ryoichi Tsunekawa / Dharma Type* (`Bebas Neue`). |
