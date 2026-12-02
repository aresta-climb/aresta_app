# Guia Oficial de Mudança: Polígonos de Clima e Fogo como Fonte da Verdade

**Ecossistema Aresta Climb (`aresta_app`)**
**Data:** Dezembro de 2026 • **Status:** Em implementação — Fase 0 concluída, Fase 1 parcialmente concluída (ver seção 7) • **Última atualização:** 02/12/2026 • **Substitui parcialmente:** seções 5–7 de [`arquitetura_unificada_explorar_globo_lods_e_clima.md`](arquitetura/mds/arquitetura_unificada_explorar_globo_lods_e_clima.md)

---

## 1. Motivação

Hoje os polígonos de chuva e fogo exibidos no mapa da aba `Explorar` são uma **ilustração aproximada**: misturam radar com previsão numérica (Open-Meteo/GFS), passam por interpolação de grade grossa, suavização Chaikin e núcleos gaussianos que deslocam bordas em quilômetros. Em paralelo, o estado de umidade de cada pico (`chuva_por_pico`) é calculado por um caminho diferente (histórico horário de modelo). Isso gera três problemas:

1. **Mapa e cartão do pico podem discordar** — o pico pode aparecer seco dentro de uma mancha de chuva, ou o contrário.
2. **Não há como verificar se acertamos** — cada execução sobrescreve os dois slots (`atual` / `copia_seguranca`) e nenhuma observação bruta fica armazenada.
3. **O índice de precisão exibido no app não é auditável** — os valores (`~85%` e o `~91%` introduzido em 01/12/2026) foram digitados à mão no Dart. O `~91%` foi derivado de um benchmark parcialmente circular (o "radar" foi simulado a partir da própria reanálise ERA5 usada como gabarito). **Ambos foram removidos do app em 02/12/2026.**

**Objetivo desta mudança:** os polígonos passam a ser **a decisão real**. Todo polígono representa uma observação física; o estado de cada pico é derivado exclusivamente desses polígonos; e o índice de precisão só é exibido quando gerado por um pipeline de validação reprodutível contra verdade terrestre independente.

---

## 2. Achados que Motivam a Mudança (Auditoria de 01–02/12/2026)

| Achado | Evidência | Situação |
|---|---|---|
| Polaridade invertida da máscara RainViewer `/v2/coverage` | Pixels sobre SP, RJ, BH, Juiz de Fora e NYC têm `alpha = 0`; oceano e Saara têm `alpha = 255`. Ou seja, **transparente = coberto por radar** | ✅ Corrigido e implantado (02/12/2026) |
| Inflação de FRP por varreduras repetidas do `GOES-19` | CSV INPE de 02/12/2026: `312,5 MW` somados vs `166,0 MW` reais após deduplicação em células de `650 m` | ✅ Corrigido e implantado (02/12/2026) |
| Filtros WMO de garoa reduziram o CSI | Benchmark NWP-only (`N = 5.133`, GFS vs ERA5): CSI caiu de `73,4%` (antigo) para `70,6%` (corte `1,0 mm`) e `64,6%` (corte `1,5 mm`) | Limiares de produção atuais nunca foram medidos isoladamente |
| Fallbacks silenciosos | RainViewer indisponível → usa modelo sem avisar; tile com falha → área aparece seca; vento falha → `270° / 14 km/h` inventado; FIRMS falha → INPE sem registro | ✅ Removidos na Edge Function e no app (`saude_fontes` exibido na UI e vento `0 km/h` sem direção inventada na pluma) |
| Risco de limite de CPU da Edge Function | Decodificação PNG em JavaScript puro de tiles `z=7` + grade `136×136` por região | Não medido em produção |
| ERA5 não é verdade terrestre | Reanálise de `~31 km`, suaviza exatamente as células convectivas que importam | Validação precisa de pluviômetros/satélite observacional |

---

## 3. Princípios Obrigatórios dos Polígonos

1. **Somente observações geram polígonos.** Nenhuma chuva de modelo de previsão (Open-Meteo, GFS, ECMWF, ICON) entra em polígono. Modelos ficam restritos a vento (animação e rumo das partículas).
2. **Resolução nativa da fonte.** Nenhuma suavização, simplificação ou interpolação pode deslocar uma borda em mais de **1 pixel da fonte** (`~1,1 km` no radar `z=7`, `375 m` no VIIRS, `~10 km` no IMERG).
3. **Zonas cegas são explícitas.** Onde não há cobertura de radar, o mapa desenha uma área hachurada "sem radar" — nunca preenche com estimativa de modelo.
4. **Proveniência obrigatória.** Todo polígono carrega `fonte`, `observado_em`, `resolucao_m` e `quadros` (número de varreduras agregadas), exibidos ao tocar.
5. **O estado do pico é derivado do polígono.** Úmido/seco = teste ponto-no-polígono sobre o histórico de polígonos das últimas N horas/dias. Mapa e cartão concordam por construção.
6. **Fail-fast.** Falha de fonte é registrada e exibida ("radar indisponível desde 18:20"). Proibido substituir silenciosamente por outra fonte de natureza diferente.

---

## 4. Camadas e Fontes

| Camada | Fonte primária | Complemento | Resolução / Latência | Decide umidade? |
|---|---|---|---|---|
| **Chovendo agora** | Radar Doppler composto (RainViewer `z=7`) | Avaliar **REDEMET/DECEA** como primária oficial brasileira | `~1,1 km` / `10 min` | Sim (últimas 2 h) |
| **Choveu nas últimas 24 / 48 / 96 h** | Arquivo próprio de quadros de radar (todos os `~13` quadros de 10 min capturados a cada execução de 30 min) | **NASA GPM IMERG Early** nas zonas cegas de radar | `~1,1 km` (radar) / `~10 km`, `~4 h` (IMERG) | **Sim (principal)** |
| **Fogo ativo** | **NASA FIRMS VIIRS** CSV (`VIIRS_SNPP_NRT`, `VIIRS_NOAA20_NRT`, `VIIRS_NOAA21_NRT`) | INPE BDQueimadas **apenas** se FIRMS falhar, com o fallback registrado na proveniência | `375 m` / passagens orbitais | — |
| **Vento / animação** | Open-Meteo | — | `~9–25 km` / `1 h` | **Não** |

**Notas sobre formatos:**
- A API de área do FIRMS (`/api/area/csv/<KEY>/<SENSOR>/<bbox>/<dias>`) retorna **CSV**, já suportado pelo parser atual. Basta configurar o segredo `NASA_FIRMS_MAP_KEY`. Os grânulos brutos VNP14IMG (NetCDF4/HDF5) **não** devem ser consumidos diretamente.
- IMERG é distribuído em GeoTIFF/HDF5 e exige login gratuito NASA Earthdata — reforça a necessidade de ingestão fora da Edge Function (seção 5).
- **Antes de depender do RainViewer como fonte primária, revisar os termos e limites vigentes da API gratuita.**

**Polígonos de fogo:** desenhar a união das pegadas reais dos pixels de `375 m` agrupados (casco/contorno dos pixels), substituindo o núcleo gaussiano de `σ ≈ 2,4 km`. Exigir confirmação em **2 passagens** para perímetros persistentes; focos de passagem única aparecem como ponto, não polígono.

---

## 5. Arquitetura Alvo

```mermaid
flowchart LR
    subgraph Ingestao["Ingestão (GitHub Actions cron, Python)"]
        R["Radar 10 min<br/>(RainViewer / REDEMET)"]
        I["GPM IMERG Early<br/>(zonas cegas)"]
        F["FIRMS VIIRS CSV"]
        W["Open-Meteo<br/>(somente vento)"]
    end
    subgraph Supabase["Supabase (PostgreSQL)"]
        O["observacoes_picos<br/>(série bruta por pico)"]
        P["historico_poligonos_clima<br/>(polígonos observados)"]
        S["estado_clima_picos<br/>(snapshot atual + copia_seguranca)"]
        Sa["saude_fontes_clima"]
    end
    App["App Flutter<br/>(somente leitura)"]
    V["Pipeline de validação<br/>(INMET / CEMADEN / IMERG)"]

    R & I & F & W --> O
    O --> P --> S
    R & I & F --> Sa
    S --> App
    P --> V --> App
```

### 5.1. Ingestão fora da Edge Function
- Job agendado em **Python** (`numpy`, `rasterio`, `scikit-image`) executado por **GitHub Actions** a cada 10–30 min, substituindo a decodificação PNG manual em Deno.
- Dois estágios independentes e reexecutáveis: **(A) coletar e gravar dados brutos** → **(B) derivar polígonos e snapshot**. Falha em B não perde dados de A.
- A Edge Function `sincronizar-clima-picos` passa a ser apenas leitura/rotação, ou é desativada.

### 5.2. Novas tabelas (leitura pública, escrita `service_role`)

| Tabela | Conteúdo | Retenção |
|---|---|---|
| `observacoes_picos` | 1 linha por pico por quadro: `mm_h_radar`, `coberto_por_radar`, `mm_imerg`, `fonte`, `observado_em` | 90 dias |
| `historico_poligonos_clima` | Polígonos observados (chuva por limiar, fogo, zona cega) com proveniência | 30 dias |
| `saude_fontes_clima` | Último sucesso, última falha e mensagem por fonte | Corrente |
| `estado_clima_picos` | Mantém a rotação atômica `atual` / `copia_seguranca` existente, agora com `versao_algoritmo` e saúde das fontes | 2 slots |

### 5.3. Estado de umidade do pico
- Derivado de `historico_poligonos_clima` por ponto-no-polígono, acumulando milímetros observados.
- A curva de secagem existente (`CalculadoraUmidadePico`) continua, recebendo agora milímetros observados em vez de modelo.
- O cartão exibe a evidência: *"Dentro da célula de radar das 18:20 • 6 mm nas últimas 24 h"*.

### 5.4. Limiares versionados
- Todos os limiares em **um único módulo de configuração** com `VERSAO_ALGORITMO`, gravada em cada snapshot e polígono.
- Testes com **fixtures reais gravadas** (respostas de radar, IMERG e FIRMS), não apenas PNGs sintéticos.

---

## 6. Validação e Índice de Precisão

1. **Verdade terrestre independente:** estações automáticas **INMET** (horárias, API pública), pluviômetros **CEMADEN** (densos em MG) e, para áreas sem estação, **MERGE/CPTEC** diário.
2. **Pipeline versionado no repositório** (não em `scratch/`) que pontua os polígonos armazenados contra essa verdade e gera um arquivo de resultados datado (POD, precisão, CSI, IC 95% pela Tabela Z).
3. **A página `PaginaEstatisticasClima` lê esse arquivo.** Nenhum percentual é digitado à mão em Dart ou nos dicionários. Sem arquivo de resultados válido, a página e o diálogo de aviso não exibem percentual.
4. **Período mínimo:** 3–4 semanas de histórico observado antes de publicar o novo índice.

---

## 7. Plano de Implementação por Fases

| Fase | Entregas | Critério de conclusão | Status |
|---|---|---|---|
| **0. Correção imediata** | Remover percentual não auditável; implantar polaridade RainViewer e deduplicação GOES | App sem número não auditável; Edge Function correta em produção | ✅ Concluída |
| **1. Observabilidade** | `saude_fontes` no snapshot; remoção dos fallbacks silenciosos; exibição no app; alerta quando radar > 60 min sem atualizar | Toda falha de fonte visível no app e no alerta | 🟡 Servidor e app concluídos; alerta externo (Sentry/ntfy) pendente |
| **2. Arquivo bruto** | Job Python estágio A; tabela `observacoes_picos`; captura de todos os quadros de radar | 7 dias contínuos sem lacunas | ⏳ Pendente |
| **3. Polígonos-verdade** | Estágio B; polígonos na resolução nativa; zonas cegas hachuradas; fogo por pegada VIIRS + 2 passagens; Open-Meteo restrito a vento | Princípios da seção 3 verificados por testes | ⏳ Pendente |
| **4. Umidade por polígono** | Estado do pico derivado do histórico de polígonos; evidência no cartão | Mapa e cartão concordam em 100% dos casos de teste | ⏳ Pendente |
| **5. Validação** | Pipeline INMET/CEMADEN/IMERG; página de estatísticas lendo o arquivo gerado | Índice publicado com data, `N` e IC 95% reproduzíveis | ⏳ Pendente |

### 7.1. Estado em 02/12/2026

**Entregue e em produção**
- Polaridade correta da máscara de cobertura RainViewer (`alpha < 90` = coberto) e tile de radar ausente tratado como "sem dado", não como "seco".
- Deduplicação de focos `GOES-19` em células de `650 m`; FIRMS só cede lugar ao INPE em **falha**, não quando retorna zero focos; falha do INPE aborta a rotação em vez de publicar "nenhum foco".
- Chuva de radar gravada no pico usando a **data civil local** (`America/Sao_Paulo`), não UTC.
- `RegistroSaudeFontes` (`saude_fontes.ts`) com status `ok` / `parcial` / `falha` por fonte, gravado em `estado_clima_picos.saude_fontes` e devolvido na resposta da função.
- Leituras de snapshots falham explicitamente (antes um `403` virava "sem dados" e a altimetria dos 31 picos era reextraída a cada execução); `GRANT SELECT ... TO anon, authenticated, service_role` sincronizado no SQL e aplicado em produção.
- Malha viária (`snapshots_malha_viaria_picos`) corrigida e preenchida em produção (`osm-br-v5-31-c92ec835`): failover automático entre espelhos Overpass (`overpass.private.coffee`, `maps.mail.ru`, `overpass-api.de`) com recorte por região sinótica e chaves indexadas `highway=motorway/trunk`, reduzindo o tempo total da Edge Function para `~3 s` nas execuções incrementais.
- Coleta multi-satélite VIIRS (`VIIRS_SNPP_NRT`, `VIIRS_NOAA20_NRT` e `VIIRS_NOAA21_NRT`) pronta na Edge Function, deduplicada em células de `650 m`; quando o vento do Open-Meteo falha, grava `vento_kmh: 0` em vez de inventar `270° / 14 km/h`, e `cloud_cover` ausente passa a valer `0%` (não `100%`).
- Agendamento único (`*/30 * * * *`, job `sincronizar-clima-altimetria-picos-30m`) autenticado por `CRON_SECRET`, com `timeout_milliseconds := 120000` para registrar o resultado real em `net._http_response`.
- App: percentual e estudo estatístico removidos; página `PaginaEstatisticasClima` exibe "validação em andamento" + 6 fontes nos 5 idiomas; `SnapshotClimaAltimetria` lê `saude_fontes`, o botão de clima no mapa exibe a pílula de idade/integridade (`Atualizado há X min`, `Dados defasados` `> 60 min` ou `Radar indisponível desde HH:MM`), e `PintorIncendioGlobo` dispersa a fumaça verticalmente quando `vento_kmh == 0`.

**Saúde das fontes verificada em produção (13:03 UTC de 02/12/2026)**

| Fonte | Status |
|---|---|
| RainViewer (`radar_rainviewer` e `cobertura_radar`) | ✅ ok (`24 tiles z=7`, `4 tiles z=5`) |
| Open-Meteo (`open_meteo_malha` e `open_meteo_historico`) | ✅ ok (`576 pontos`, `31 picos`) |
| INPE BDQueimadas (`inpe_bdqueimadas`) | ✅ ok |
| Altimetria e Malha Viária Supabase (`leitura_*` e `overpass_osm`) | ✅ ok (`31 picos`, `osm-br-v5-31-c92ec835`) |
| NASA FIRMS (`nasa_firms`) | ❌ aguardando segredo `NASA_FIRMS_MAP_KEY` (código multi-satélite já implantado) |

### 7.2. Próximos Objetivos (em ordem)

1. ✅ **Correção da altimetria confirmada em produção** (05:30 UTC de 02/12/2026): `GRANT` aplicado às 3 tabelas, `novos_picos_altimetria: 0`, `leitura_altimetria_supabase: ok (31 picos já gravados)`, job `5` com `200` em `net._http_response`.
2. 🟡 **Configurar `NASA_FIRMS_MAP_KEY` no Supabase**: ingestão paralela de `VIIRS_SNPP_NRT`, `VIIRS_NOAA20_NRT` e `VIIRS_NOAA21_NRT` já implementada e implantada; falta apenas cadastrar a chave gratuita da NASA (`npx supabase secrets set NASA_FIRMS_MAP_KEY=...`).
3. ✅ **Malha viária preenchida em produção** (13:00 UTC de 02/12/2026): failover entre espelhos Overpass + consulta regional indexada gravou `osm-br-v5-31-c92ec835` em `snapshots_malha_viaria_picos`.
4. ✅ **Fase 1 no app concluída**: `saude_fontes` lido em `SnapshotClimaAltimetria`, idade dos dados / defasagem `> 60 min` / `Radar indisponível desde HH:MM` exibidos junto ao botão do mapa nos 5 idiomas, e pluma de incêndio vertical sem direção inventada quando `vento_kmh == 0`.
5. **Fase 1 — alerta externo**: notificar via Sentry/ntfy no coletor quando `radar_rainviewer` estiver em `falha` ou quando o snapshot `atual` tiver mais de 60 min.
6. **Fase 2 — arquivo bruto**: tabela `observacoes_picos` e job Python (GitHub Actions) capturando os `~13` quadros de radar por execução.
7. **Fases 3–5** conforme a tabela acima. Só após 3–4 semanas de histórico observado publicar um novo índice de precisão.

### 7.3. Pendências Técnicas Conhecidas

| Item | Impacto | Fase |
|---|---|---|
| Chuva de radar gravada no pico é estimada (`intensidade × 0,5`, mínimo `1,5 mm`), não medida | Umidade do pico superestimada ou subestimada após tempestade | 4 (acúmulo real de quadros) |
| ~~`cloud_cover` ausente é tratado como `100%`~~ | ✅ Corrigido em 02/12/2026 (`cloud_cover ?? 0`) | Concluído |
| Limiares do filtro WMO em produção (`0,12` / `0,40` / `1,6 mm`) nunca foram medidos isoladamente | Precisão desconhecida do histórico de 5 dias | 5 |
| Possível estouro do limite de CPU da Edge Function (PNG `z=7` em JavaScript) | Execuções abortadas sem aviso | 2 (ingestão em Python) |
| Validação comparou contra ERA5 (`~31 km`) e foi parcialmente circular | Nenhum número de precisão confiável hoje | 5 |
| Catálogo passou de 29 para 31 picos | Documentos e benchmarks antigos citam 29 | Contínuo |

---

## 8. Riscos e Decisões em Aberto

- **Zonas cegas ficam visivelmente cegas** até a chegada do IMERG (`~4 h`). Hoje os 31 picos estão dentro da cobertura de radar, então o impacto é sobretudo na visão regional.
- **Termos de uso:** confirmar limites da API gratuita do RainViewer e condições de acesso da REDEMET/DECEA.
- **Custo do GitHub Actions:** cron a cada 10 min consome minutos de execução; avaliar frequência de 30 min com captura dos `~13` quadros passados.
- **Armazenamento:** estimado em poucos MB/mês com polígonos simplificados à resolução da fonte; monitorar limite do plano Supabase.
- **Chave `service_role` exposta:** a chave legada foi colada em canais de chat durante a configuração. Recomenda-se rotacioná-la e, quando nada mais depender de JWT legado, desativar as chaves legadas no painel.
- **Overpass bloqueado:** servidores públicos podem recusar IPs de nuvem; decidir entre servidor alternativo, instância própria ou extração no job Python.

---

## 9. Conformidade com `AGENTS.md`

| Princípio | Aplicação |
|---|---|
| **III–IV. TDD e 100% de cobertura** | Toda mudança em Dart segue Red-Green-Refactor com espelhamento 1:1; o pipeline Python e a Edge Function têm testes com fixtures reais |
| **V. Anti-mocking** | Fontes externas testadas com micro-servidores locais e fixtures gravadas, sem mocks de código interno |
| **VIII. Fail-fast** | Remoção dos fallbacks silenciosos; fallback FIRMS → INPE mantido apenas por ser substituição de mesma natureza (focos orbitais) e sempre registrado |
| **IX. Orçamento de meio frame** | App permanece somente leitura; processamento pesado no job de ingestão |
