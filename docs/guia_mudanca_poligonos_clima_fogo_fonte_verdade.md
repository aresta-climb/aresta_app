# Guia Oficial de Mudança: Polígonos de Clima e Fogo como Fonte da Verdade

**Ecossistema Aresta Climb (`aresta_app`)**
**Data:** Dezembro de 2026 • **Status:** Proposta aprovada para implementação • **Substitui parcialmente:** seções 5–7 de [`arquitetura_unificada_explorar_globo_lods_e_clima.md`](arquitetura/mds/arquitetura_unificada_explorar_globo_lods_e_clima.md)

---

## 1. Motivação

Hoje os polígonos de chuva e fogo exibidos no mapa da aba `Explorar` são uma **ilustração aproximada**: misturam radar com previsão numérica (Open-Meteo/GFS), passam por interpolação de grade grossa, suavização Chaikin e núcleos gaussianos que deslocam bordas em quilômetros. Em paralelo, o estado de umidade de cada pico (`chuva_por_pico`) é calculado por um caminho diferente (histórico horário de modelo). Isso gera três problemas:

1. **Mapa e cartão do pico podem discordar** — o pico pode aparecer seco dentro de uma mancha de chuva, ou o contrário.
2. **Não há como verificar se acertamos** — cada execução sobrescreve os dois slots (`atual` / `copia_seguranca`) e nenhuma observação bruta fica armazenada.
3. **O índice de precisão exibido no app não é auditável** — os valores (`~85%` e o `~91%` introduzido em 01/12/2026) foram digitados à mão no Dart. O `~91%` foi derivado de um benchmark parcialmente circular (o "radar" foi simulado a partir da própria reanálise ERA5 usada como gabarito) e **deve ser revertido**.

**Objetivo desta mudança:** os polígonos passam a ser **a decisão real**. Todo polígono representa uma observação física; o estado de cada pico é derivado exclusivamente desses polígonos; e o índice de precisão só é exibido quando gerado por um pipeline de validação reprodutível contra verdade terrestre independente.

---

## 2. Achados que Motivam a Mudança (Auditoria de 01–02/12/2026)

| Achado | Evidência | Situação |
|---|---|---|
| Polaridade invertida da máscara RainViewer `/v2/coverage` | Pixels sobre SP, RJ, BH, Juiz de Fora e NYC têm `alpha = 0`; oceano e Saara têm `alpha = 255`. Ou seja, **transparente = coberto por radar** | Corrigido localmente (`alpha < 90`), ainda não implantado |
| Inflação de FRP por varreduras repetidas do `GOES-19` | CSV INPE de 02/12/2026: `312,5 MW` somados vs `166,0 MW` reais após deduplicação em células de `650 m` | Corrigido localmente, ainda não implantado |
| Filtros WMO de garoa reduziram o CSI | Benchmark NWP-only (`N = 5.133`, GFS vs ERA5): CSI caiu de `73,4%` (antigo) para `70,6%` (corte `1,0 mm`) e `64,6%` (corte `1,5 mm`) | Limiares de produção atuais nunca foram medidos isoladamente |
| Fallbacks silenciosos | RainViewer indisponível → usa modelo sem avisar; tile com falha → área aparece seca; vento falha → `270° / 14 km/h` inventado; FIRMS falha → INPE sem registro | Violam o Princípio VIII do `AGENTS.md` |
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

| Fase | Entregas | Critério de conclusão |
|---|---|---|
| **0. Correção imediata** | Reverter `~91%` para o índice anterior (ou remover o percentual); implantar correções já testadas (polaridade RainViewer, deduplicação GOES) | App sem número não auditável; Edge Function com polaridade correta em produção |
| **1. Observabilidade** | `saude_fontes_clima`; remoção dos fallbacks silenciosos; proveniência no snapshot; alerta via Sentry/ntfy quando radar > 60 min sem atualizar | Toda falha de fonte visível no app e no alerta |
| **2. Arquivo bruto** | Job Python estágio A; tabela `observacoes_picos`; captura de todos os quadros de radar | 7 dias contínuos sem lacunas |
| **3. Polígonos-verdade** | Estágio B; polígonos na resolução nativa; zonas cegas hachuradas; fogo por pegada VIIRS + 2 passagens; Open-Meteo restrito a vento | Princípios da seção 3 verificados por testes |
| **4. Umidade por polígono** | Estado do pico derivado do histórico de polígonos; evidência no cartão | Mapa e cartão concordam em 100% dos casos de teste |
| **5. Validação** | Pipeline INMET/CEMADEN/IMERG; página de estatísticas lendo o arquivo gerado | Índice publicado com data, `N` e IC 95% reproduzíveis |

---

## 8. Riscos e Decisões em Aberto

- **Zonas cegas ficam visivelmente cegas** até a chegada do IMERG (`~4 h`). Hoje os 29 picos estão dentro da cobertura de radar, então o impacto é sobretudo na visão regional.
- **Termos de uso:** confirmar limites da API gratuita do RainViewer e condições de acesso da REDEMET/DECEA.
- **Custo do GitHub Actions:** cron a cada 10 min consome minutos de execução; avaliar frequência de 30 min com captura dos `~13` quadros passados.
- **Armazenamento:** estimado em poucos MB/mês com polígonos simplificados à resolução da fonte; monitorar limite do plano Supabase.

---

## 9. Conformidade com `AGENTS.md`

| Princípio | Aplicação |
|---|---|
| **III–IV. TDD e 100% de cobertura** | Toda mudança em Dart segue Red-Green-Refactor com espelhamento 1:1; o pipeline Python e a Edge Function têm testes com fixtures reais |
| **V. Anti-mocking** | Fontes externas testadas com micro-servidores locais e fixtures gravadas, sem mocks de código interno |
| **VIII. Fail-fast** | Remoção dos fallbacks silenciosos; fallback FIRMS → INPE mantido apenas por ser substituição de mesma natureza (focos orbitais) e sempre registrado |
| **IX. Orçamento de meio frame** | App permanece somente leitura; processamento pesado no job de ingestão |
