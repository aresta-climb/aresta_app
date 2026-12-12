# coleta-clima-e-resiliencia-backend Specification

## Purpose

Garantir que o coletor periódico de meteorologia, altimetria, malha viária e focos de incêndio dos picos opere dentro das cotas diárias de APIs externas, preserve janelas móveis determinísticas de 5 dias de precipitação e aplique backoff persistido entre invocações sem degradar silenciosamente observações físicas.

## ADDED Requirements

### Requirement: Orçamento Enxuto da Malha Mesoescala de Vento e Zonas Cegas
O coletor meteorológico SHALL amostrar a malha sinótica de vento a 10 metros e precipitação em zonas sem cobertura de radar utilizando no máximo uma grade `6x6` (`36` coordenadas por região sinótica), mantendo o consumo diário combinado com o histórico horário abaixo de `60%` da cota gratuita de `10.000` requisições diárias do provedor meteorológico.

#### Scenario: Amostragem sinótica dentro do orçamento diário em ciclos de 10 minutos
- **WHEN** o coletor meteorológico executar a etapa de fusão de contornos de chuva ao vivo para uma região sinótica contendo os picos monitorados
- **THEN** o coletor DEVE requisitar no máximo `36` coordenadas na malha mesoescala daquela região e interpolar bilinearmente os vetores reais de vento sobre os contornos extraídos do radar e dos pluviômetros.

### Requirement: Diagnóstico HTTP Detalhado e Backoff Persistido de 60 Minutos no Open-Meteo
Quando a API do provedor meteorológico retornar erro HTTP (incluindo `HTTP 429`), o coletor SHALL extrair o motivo textual/JSON do corpo da resposta para diagnóstico e respeitar um backoff persistido de `60 minutos` baseado no timestamp `verificado_em` da falha gravada no snapshot anterior antes de realizar nova tentativa externa.

#### Scenario: Captura do motivo real de rate-limit e entrada em backoff
- **WHEN** uma requisição de histórico horário ou de malha mesoescala receber resposta não-2xx com corpo explicativo (como limite por minuto ou diário excedido)
- **THEN** o coletor DEVE incluir o status HTTP e o motivo retornado no registro de saúde da fonte e preservar os dados físicos válidos sem inventar vetores de vento.

#### Scenario: Supressão de chamadas durante janela ativa de backoff entre isolates
- **WHEN** uma nova execução periódica de 10 minutos iniciar e o snapshot anterior indicar `status: "falha"` na fonte meteorológica com `verificado_em` há menos de `60 minutos`
- **THEN** o coletor NÃO DEVE emitir requisições HTTP para aquela fonte nessa execução, preservando o timestamp original da falha até que a janela de `60 minutos` expire para nova sondagem.

### Requirement: Poda Determinística da Janela Móvel de 5 Dias de Precipitação
Antes de rotacionar o estado consolidado de clima dos picos, o coletor SHALL remover de todos os picos quaisquer eventos de precipitação com data civil local (`America/Sao_Paulo`) anterior à janela móvel dos últimos 5 dias completos mais o dia corrente, independentemente de o histórico horário ter sido atualizado, reutilizado ou mantido em contingência.

#### Scenario: Poda de datas expiradas durante contingência do histórico horário
- **WHEN** o coletor operar reutilizando `chuva_por_pico` do snapshot anterior durante backoff do histórico horário na data local `2026-12-12`
- **THEN** eventos anteriores a `2026-12-07` DEVEM ser removidos antes da persistência, mantendo apenas datas dentro da janela móvel válida e removendo chaves de picos cuja lista fique vazia.

### Requirement: Seleção Condicional Limpa entre NASA FIRMS e INPE BDQueimadas
O coletor de focos orbitais de incêndio SHALL utilizar os sensores `VIIRS 375m` da NASA FIRMS como fonte primária sempre que a chave `NASA_FIRMS_MAP_KEY` estiver configurada (acionando contingência para o INPE BDQueimadas apenas em falha real de consulta), e operar diretamente via INPE BDQueimadas sem registrar falha falsa quando a chave estiver ausente.

#### Scenario: Execução com chave NASA FIRMS configurada e saudável
- **WHEN** o coletor executar com `NASA_FIRMS_MAP_KEY` preenchida e os endpoints dos satélites VIIRS responderem com sucesso
- **THEN** os contornos de incêndio DEVEM ser gerados a partir dos focos VIIRS de 375m e a fonte `nasa_firms` DEVE constar como `ok` no estado de saúde.

#### Scenario: Execução em ambiente sem chave NASA FIRMS configurada
- **WHEN** o coletor executar com `NASA_FIRMS_MAP_KEY` vazia ou não definida no ambiente
- **THEN** o coletor DEVE consultar diretamente o catálogo diário do INPE BDQueimadas sem registrar status `falha` para `nasa_firms`.
