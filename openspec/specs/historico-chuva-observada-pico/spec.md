# historico-chuva-observada-pico Specification

## Purpose

Define a exibição offline-first do histórico de 14 dias de chuva medida por pluviômetro no cartão do pico, o cálculo do selo de umidade exclusivamente com observações reais e as animações climáticas sem direção inventada no globo do Explorar.

## Requirements

### Requirement: Histórico de 14 Dias de Chuva Medida no Cartão do Pico
O cartão de condição hídrica da página do Pico DEVE (MUST) exibir um gráfico de 14 barras diárias de chuva medida por pluviômetro, do dia mais antigo até ontem, com o total do período, a quantidade de dias medidos, a estação e a distância, sem jamais converter dias não medidos em `0 mm`.

#### Scenario: Pico com pluviômetro e dias medidos
- **WHEN** o histórico sincronizado do pico possui registros `medido`
- **THEN** o sistema DEVE exibir as barras proporcionais aos milímetros medidos, o total do período informando quantos dias foram medidos e a etiqueta da estação com a distância

#### Scenario: Dia sem medição
- **WHEN** um dia do período está registrado como `sem_medicao` ou ainda não possui registro
- **THEN** o sistema DEVE exibir a barra desse dia em estado de ausência de medição, sem valor numérico

#### Scenario: Pico sem pluviômetro próximo
- **WHEN** o registro mais recente do pico é `sem_pluviometro`
- **THEN** o sistema DEVE substituir o gráfico pelo aviso de pluviômetro indisponível para o pico

#### Scenario: Histórico ainda em formação
- **WHEN** o primeiro registro do pico é posterior ao início da janela de 14 dias
- **THEN** o sistema DEVE informar a data a partir da qual o histórico está sendo formado

### Requirement: Histórico Disponível Offline
O sistema DEVE (MUST) persistir localmente o histórico de chuva sincronizado e exibi-lo sem internet com a data da última atualização, sincronizando novamente no máximo a cada 6 horas.

#### Scenario: Escalador sem sinal no pé da via
- **WHEN** o aplicativo está offline e há histórico salvo
- **THEN** o cartão DEVE exibir o histórico salvo com a data da última atualização, sem dados fabricados

### Requirement: Selo de Umidade Somente com Dados Observados
O selo de umidade DEVE (MUST) derivar exclusivamente de dias medidos por pluviômetro, do acumulado de 24 h medido e da presença de célula de chuva do radar sobre o pico, exibindo `Sem medição` quando não houver nenhuma dessas observações.

#### Scenario: Pico sob célula de chuva do radar
- **WHEN** o pico consta em `picos_sob_radar`
- **THEN** o selo DEVE indicar `Possivelmente úmido` com a janela completa de secagem

#### Scenario: Pico sem nenhuma medição
- **WHEN** o pico não possui dia medido na janela, nem acumulado de 24 h medido, nem célula de radar
- **THEN** o selo DEVE indicar `Sem medição` em vez de `Seco`

### Requirement: Animação Climática sem Direção Inventada
O globo do `Explorar` DEVE (MUST) deslocar as bolhas de chuva apenas pelo deslocamento medido pelo radar e animar a fumaça dos incêndios com balanço simétrico sem direção líquida.

#### Scenario: Bolha sem deslocamento medido
- **WHEN** a bolha de chuva possui `fonte_deslocamento = indisponivel`
- **THEN** o sistema DEVE desenhá-la parada e sem trilha retroprojetada

#### Scenario: Fumaça de incêndio
- **WHEN** um incêndio ativo é desenhado
- **THEN** a pluma DEVE subir na vertical com balanço suave cuja média lateral em um período é nula
