# Proposta: Histórico de 14 Dias de Chuva Observada no App (PEA-0015)

## Why

A PEA-0015 (`frontend/lib/aresta_api/peas/PEA-0015-historico-chuva-observada-sem-open-meteo.md`, `Status: Aprovada`) foi implantada no backend (`aresta_backend` PR #28): a Edge Function passou a publicar apenas dados observados — `historico_chuva_picos` (fechamento diário por pluviômetro CEMADEN), `chuva_24h_por_pico`, `picos_sob_radar` e o deslocamento das células de chuva medido entre quadros do radar — e deixou de consultar o Open-Meteo. O app ainda:

- calcula o selo de umidade a partir de `chuva_por_pico` (campo agora depreciado, mantido só para versões antigas);
- não exibe a quantidade de chuva medida nem o histórico de 14 dias;
- anima bolhas de chuva e fumaça de incêndio com campos de vento depreciados;
- lista o Open-Meteo entre as fontes de dados.

## What Changes

- **Histórico de 14 dias no cartão de condição hídrica do Pico**: gráfico de 14 barras diárias (dia mais antigo à esquerda até ontem), total do período, dias medidos, maior acumulado diário, estação e distância, acumulado das últimas 24 h, estado `Sem medição` por dia (barra hachurada, nunca `0 mm`), aviso `Sem pluviômetro próximo` e `Histórico em formação desde DD/MM`.
- **Resumo compacto na gaveta do `Explorar`**: linha com o total medido do período quando houver histórico.
- **Cache offline**: o histórico (`GET /rest/v1/historico_chuva_picos`, últimos 14 dias) é sincronizado no máximo a cada 6 h e persistido em disco; sem internet, exibe os últimos dados salvos com a data da atualização.
- **Selo de umidade só com dados observados**: `Possivelmente úmido` derivado de dias `medido` (≥ `0,2 mm`) nos últimos 4 dias, do acumulado de 24 h medido e da presença de célula de radar sobre o pico; sem nenhuma medição, novo estado `Sem medição` em vez de `Seco`.
- **Mapa**: bolhas de chuva usam `deslocamento_*`; sem deslocamento medido, a bolha fica parada e sem trilha retroprojetada. A fumaça dos incêndios sobe na vertical com **balanço suave e simétrico** (animação puramente decorativa, sem direção líquida), sem acoplar direção de vento às fontes termais de satélite.
- **Corte limpo dos campos depreciados no app**: nenhum código em `frontend/lib/` (fora de `aresta_api/`) lê `chuva_por_pico`, `EventoChuvaJson` ou `vento_*`; teste de arquitetura impede regressões.
- **Fontes**: o Open-Meteo sai da página de estatísticas/fontes e dos 5 dicionários.

## Capabilities

### New Capabilities
- `historico-chuva-observada-pico`: histórico de 14 dias, acumulado de 24 h, estados explícitos de ausência de medição e cache offline.

### Modified Capabilities
- Nenhuma spec principal existente descreve o selo de umidade ou a animação climática do globo.

## Impact

- Submódulo `frontend/lib/aresta_api` em `0f5d2b1` (bindings `clima.yaml` `1.1.0`).
- `frontend/lib/data/modelos/` (`modelos_clima_pico.dart`, `modelos_fenomenos_clima.dart`, `modelos_estatisticas_clima.dart`).
- `frontend/lib/services/clima/` (cliente, armazenamento, serviço, calculadora; novo projetor do histórico).
- `frontend/lib/view/view_models/` (`pico_view_model.dart`, `explorar_view_model.dart`).
- `frontend/lib/widgets/clima/` (selo e novo gráfico) e `frontend/lib/widgets/explorar/` (pintores e gaveta).
- `frontend/lib/idioma/` (5 dicionários).
