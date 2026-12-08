# Supabase Edge Functions (`supabase/`)

Este diretório contém as **Supabase Edge Functions** (runtime Deno / TypeScript) mantidas diretamente junto ao repositório do aplicativo móvel.

> Para o inventário completo de todas as APIs, tabelas Supabase, políticas RLS, fontes científicas (NASA SRTM, IBGE, Open-Meteo, OpenStreetMap) e serviços em nuvem do projeto, consulte **[`docs/recursos/README.md`](../docs/recursos/README.md)**.

---

## Funções Disponíveis

### `functions/sincronizar-clima-picos/`
Coletor modular servidor-a-servidor acionado periodicamente a cada **10 minutos** (`3-59/10 * * * *` via `pg_cron` + `pg_net`, logo após o fechamento de cada janela de 10 min do CEMADEN/RainViewer, conforme [`docs/arquitetura/sql/supabase_clima_e_altimetria_picos.sql`](../docs/arquitetura/sql/supabase_clima_e_altimetria_picos.sql)):

| Módulo | Responsabilidade |
|---|---|
| `index.ts` | Ponto de entrada `Deno.serve`: autentica o disparo (`service_role` ou `CRON_SECRET`) e orquestra as etapas transacionais. |
| `saude_fontes.ts` | Registro de saúde por execução (`ok` / `parcial` / `falha`, horário e detalhe) de cada fonte externa, gravado em `estado_clima_picos.saude_fontes` para eliminar degradações silenciosas. |
| `tipos_clima.ts` | Constantes físicas/endpoints (`limiarTempestadeAoVivoMmHora = 0,60 mm/h`) e contratos tipados de altimetria, tempestades e incêndios. |
| `decodificador_indice_protobuf.ts` | Leitor zero-dependência de `indice.binarypb` (`Varint` + `ZigZag`). |
| `altimetria_srtm.ts` | Extração incremental de base, cume e malha DEM `13×13` (`30m`) a partir de *tiles* PNG `Terrarium z=12` (`NASA SRTM`) exclusivamente no servidor. |
| `geometria_contornos.ts` | Agrupamento sinótico enxuto (`margem 2,4°`), isolinhas via **Marching Squares**, suavização **Chaikin**, reamostragem e *point-in-polygon*. |
| `radar_chuva_rainviewer.ts` | Mosaico composto de radares Doppler terrestres (`RainViewer z=7`, `~1,1 km/px`) e máscara oficial de cobertura ativa (`z=5`, distinguindo alcance interno de feixe baixo `< ~212 km` e franja externa de feixe alto `~215–250 km`) decodificados nativamente via `DecompressionStream("deflate")`. |
| `pluviometros_cemaden.ts` | Leituras físicas telemétricas de 10 min dos pluviômetros de báscula do **CEMADEN** em solo (`311_24.json` + `getJson2.php`), filtradas por frescura (`<= 75 min`) e interpoladas por IDW local para detectar chuva quente/rasa sob o feixe alto do radar (ex.: RMBH). |
| `cliente_open_meteo.ts` | Cliente HTTP dedicado ao Open-Meteo: histórico horário observado de 5 dias (`timezone=auto`), malha mesoescala de vento a 10 m e zonas cegas, conversão física de `current.interval` (`900 s` $\rightarrow$ `mm/h`), retentativa em `HTTP 429` e zero fabricação de vento quando ausente. |
| `fusao_contornos_chuva.ts` | Motor *radar + pluviômetro-first* de fusão física (`RainViewer` + `CEMADEN` + zonas cegas `Open-Meteo`) sobre malha fina (`~8 km`), extração de contornos via Marching Squares / Chaikin e associação espacial de tempestades ativas aos picos. |
| `incendios_satelite.ts` | Coleta orbital de focos termais (`NASA FIRMS VIIRS 375m` $\rightarrow$ `INPE BDQueimadas`), deduplicação espacial em células de `650m` (`GOES/VIIRS`), filtragem contra áreas industriais e chuva confirmada (`>= 0,60 mm/h`), e extração de perímetros e núcleos termais aninhados (`20 MW` e `48 MW`). |
| `malha_viaria_osm.ts` | Extração incremental via Overpass API exclusivamente das rodovias federais principais (`BR-xxx`) na região de escalada sempre que o hash do catálogo de picos mudar. |
| `cliente_supabase_slots.ts` | Leitura de snapshots existentes (incluindo reutilização de `< 55 min` do histórico horário de 5 dias em `estado_clima_picos`) e invocação das RPCs PostgREST que rotacionam `atual` $\rightarrow$ `copia_seguranca` nas tabelas de clima, altimetria e malha viária. |

#### Variáveis de Ambiente Exigidas
| Variável | Obrigatória | Descrição |
|---|---|---|
| `SUPABASE_URL` | Sim | URL base do projeto Supabase (injetada automaticamente pelo runtime do Supabase). |
| `SUPABASE_SERVICE_ROLE_KEY` | Sim | Chave `service_role` autorizada a invocar as RPCs de rotação e autenticar o disparo. |
| `CRON_SECRET` | Não | Segredo alternativo opcional aceito no cabeçalho `Authorization: Bearer <token>`. |
| `ARESTA_SERVING_INDICE_URL` | Não | Sobrescreve a URL padrão de `indice.binarypb` (`https://serving.arestaclimb.com/v4/indice.binarypb`). |
| `NASA_FIRMS_MAP_KEY` | Não | Chave opcional da API NASA FIRMS (`VIIRS_SNPP_NRT`); quando ausente, a função utiliza automaticamente o feed aberto INPE BDQueimadas (sensores NASA MODIS/VIIRS). |

#### Deploy Manual (Requer `supabase login` ou `SUPABASE_ACCESS_TOKEN`)
```bash
npx supabase functions deploy sincronizar-clima-picos --project-ref yzkhiaoqtxvvcyyuwmqg
```
