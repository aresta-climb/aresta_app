# malha-distancia-estrada-offline Specification

## Purpose
Define o contrato de armazenamento relacional esparso, deduplicação determinística em anéis concêntricos, indexação espacial 2D (KD-Tree) e estimativa offline de distância rodoviária até os picos de escalada no catálogo local.

## Requirements

### Requirement: Armazenamento Esparso de Nós Rodoviários e Distâncias no Catálogo SQLite
O banco SQLite do catálogo (`catalogo.db`) DEVE (MUST) armazenar os nós rodoviários compartilhados em `catalogo_nos_estrada` (`no_osm_id`, `latitude_e7`, `longitude_e7`) e os caminhos pré-computados por croqui em `catalogo_distancias_estrada` (`croqui_uid`, `no_osm_id`, `distancia_metros`, `na_borda`, `duracao_minutos`), permitindo atualização incremental isolada por `croqui_uid`.

#### Scenario: Deduplicação automática de nó compartilhado entre dois croquis
- **WHEN** dois croquis distintos da mesma região possuem caminhos pré-computadas a partir do mesmo `no_osm_id`
- **THEN** `catalogo_nos_estrada` armazena apenas um único registro para aquele `no_osm_id` e `catalogo_distancias_estrada` mantém uma linha para cada par `(croqui_uid, no_osm_id)` com seus respectivos `distancia_metros` e `duracao_minutos`.

#### Scenario: Atualização seletiva da malha de um único croqui
- **WHEN** a malha rodoviária de um croqui específico é atualizada ou removida no catálogo
- **THEN** apenas os registros daquele `croqui_uid` em `catalogo_distancias_estrada` são substituídos ou excluídos, preservando intactas as distâncias e durações dos demais croquis.

### Requirement: Amostragem Determinística em 3 Anéis Concêntricos e Inclusão do Estacionamento
A malha pré-computada de cada pico DEVE (MUST) cobrir até 180 km em 3 anéis concêntricos ancorados na grade global (`0.02°` de 0 a 15 km, `0.06°` de 15 a 60 km e `0.18°` de 60 a 180 km), elegendo o nó vencedor de cada célula exclusivamente pela prioridade intrínseca `(rank_rodovia, -grau_cruzamento, hash_id)` e incluindo o próprio estacionamento com `distancia_metros = 0` e `duracao_minutos = 0`.

#### Scenario: Coincidência determinística de nó vencedor entre Anel 2 e Anel 3 de picos distintos
- **WHEN** uma mesma região geográfica cai no Anel 2 (`0.06°`) do Pico A e no Anel 3 (`0.18°`, bloco $3 \times 3$ de `0.06°`) do Pico B
- **THEN** o nó vencedor eleito para o bloco de `0.18°` do Pico B é obrigatoriamente idêntico ao vencedor de uma das 9 células de `0.06°` do Pico A, sem criar nós duplicados adjacentes.

#### Scenario: Usuário posicionado no próprio estacionamento do pico
- **WHEN** o usuário encontra-se nas imediações do estacionamento de um pico cadastrado
- **THEN** o nó do estacionamento consta na malha com `distancia_metros = 0` e `duracao_minutos = 0` para aquele pico, resultando no tempo e distância imediatos de aproximação local sem desviar até uma rodovia distante.

### Requirement: Indexação Espacial 2D em KD-Tree e Cálculo Regional pelos Vizinhos Mais Próximos
O aplicativo DEVE (MUST) indexar os nós de `catalogo_nos_estrada` em uma árvore de particionamento espacial 2D (KD-Tree) em memória e, para uma coordenada do usuário, consultar em $O(\log N + M)$ os nós contidos no raio máximo de 45 km ordenados por distância crescente, avaliando para cada pico presente nesse raio os **até 6 nós mais próximos pertencentes àquele pico** e selecionando o nó $K$ que minimiza o tempo total estimado $\text{TempoAcesso}(U \to K) + \text{duracao\_minutos}(K \to P)$ (retornando tanto a duração total em minutos quanto a distância correspondente $\text{dist\_reta}(U, K) \times 1{,}25 + \text{dist\_estrada}(K \to P)$).

#### Scenario: Usuário dentro da malha regional com barreira geográfica entre ele e o pico
- **WHEN** o usuário está a 14 km em linha reta de um pico situado atrás de uma serra, mas os nós rodoviários a até 45 km do usuário registram 42 km (48 min) de estrada até o pico
- **THEN** o cálculo retorna o tempo e a distância rodoviária estimados combinando a aproximação até o melhor nó vizinho com o tempo e a distância de estrada pré-computados.

#### Scenario: Seleção do nó vizinho na direção favorável de saída
- **WHEN** o usuário está entre dois nós rodoviários próximos ($K_{\text{norte}}$ a 1,0 km e $K_{\text{sul}}$ a 1,4 km) e o pico fica ao sul
- **THEN** a minimização entre os até 6 nós mais próximos daquele pico seleciona $K_{\text{sul}}$ por produzir o menor tempo total até o pico ao sul, evitando retorno em sentido contrário.

#### Scenario: Usuário no Anel 3 a até 25 km do nó amostrado mais próximo
- **WHEN** o usuário está posicionado no Anel 3 (células de `0.18°` $\approx 20\text{ km}$) a 19 km do nó rodoviário amostrado mais próximo, mesmo cercado por 6 ou mais nós locais de outros picos de Anel 1/2 a menos de 5 km
- **THEN** a busca na KD-Tree com raio de 45 km e limite de até 6 vizinhos por pico captura os nós rodoviários do pico distante sem ser bloqueada pelos nós locais de outros picos e retorna a estimativa de tempo e distância pela malha viária.

#### Scenario: Usuário no Anel 4 (até 300 km por estrada) a até 45 km do nó amostrado mais próximo
- **WHEN** o usuário está posicionado no Anel 4 (células de `0.36°` $\approx 40\text{ km}$, cobrindo picos até `300 km` por estrada) a 38 km do nó rodoviário amostrado mais próximo
- **THEN** a busca na KD-Tree com raio de 45 km e limite de até 6 vizinhos por pico captura os nós do Anel 4 e retorna a estimativa de tempo e distância pela malha viária.

### Requirement: Estimativa de Longa Distância via Portais de Borda e Fallback Geodésico
Quando um pico não constar na lista esparsa dos nós vizinhos do usuário (distância $> 180\text{ km}$ ou usuário fora da malha), o sistema DEVE (MUST) estimar a distância minimizando $\text{dist\_reta}(U, B) \times 1{,}25 + \text{dist\_estrada}(B \to P)$ sobre os portais de borda (`na_borda = 1`) do pico, ou aplicar o fallback $\text{dist\_reta}(U, P) \times 1{,}25$ caso o pico ainda não possua malha cadastrada.

#### Scenario: Escolha do portal de borda ótimo evitando ponto bloqueado por serra ou represa
- **WHEN** o usuário está a mais de 180 km de um pico que possui um portal de borda $B_1$ (a 110 km em linha reta do usuário, mas a 95 km de volta sinuosa até o pico) e um portal $B_2$ (a 125 km em linha reta do usuário e a 35 km diretos de estrada até o pico)
- **THEN** o sistema avalia a soma total de ambos os portais e seleciona $B_2$ ($125 \times 1{,}25 + 35 = 191{,}25\text{ km} < 110 \times 1{,}25 + 95 = 232{,}5\text{ km}$).

#### Scenario: Croqui sem malha pré-computada (modo Editor ou banco ainda não sincronizado)
- **WHEN** um croqui possui coordenada válida de localização mas não possui registros em `catalogo_distancias_estrada`
- **THEN** o sistema calcula a distância estimada aplicando o fator de sinuosidade rodoviária sobre a distância geodésica ($\text{dist\_reta}(U, P) \times 1{,}25$).

### Requirement: Otimização por Menor Tempo de Direção Sem Trânsito no Grafo Viário
A geração da malha viária de cada pico DEVE (MUST) calcular o caminho de menor tempo de viagem sem trânsito (`duracao_minutos`) a partir do estacionamento usando velocidades livres estimadas por segmento OSM (`maxspeed` ajustado ou velocidade tabelada por `highway` e `surface`), armazenando no nó tanto `duracao_minutos` quanto a `distancia_metros` acumulada ao longo desse caminho mais rápido.

#### Scenario: Caminho por rodovia expressa mais longo em km porém mais rápido em minutos
- **WHEN** entre um nó rodoviário e o pico existem duas rotas: uma estrada secundária de terra de 35 km (`25 km/h`, ~84 min) e uma rodovia pavimentada de 48 km (`85 km/h`, ~34 min)
- **THEN** o algoritmo de Dijkstra seleciona a rota pela rodovia pavimentada e persiste `duracao_minutos = 34` e `distancia_metros = 48000` para aquele nó.

### Requirement: Estimativa de Tempo de Conexão Inicial do Usuário ao Nó da Malha
O cálculo do tempo de acesso inicial $\text{TempoAcesso}(U \to K)$ sobre a distância estimada $d_{U \to K} = \text{dist\_reta}(U, K) \times 1{,}25$ DEVE (MUST) aplicar velocidade média de `24 km/h` para os primeiros `3 km` (saída urbana/local com semáforos e cruzamentos) e `48 km/h` para a distância excedente acima de `3 km`.

#### Scenario: Usuário a 8 km estimados de estrada até o nó da malha
- **WHEN** a distância de acesso $d_{U \to K} = \text{dist\_reta}(U, K) \times 1{,}25$ até o nó $K$ é de `8000` metros (`8 km`)
- **THEN** o tempo de acesso inicial até $K$ é calculado como $7{,}5\text{ min}$ (primeiros `3 km` a `24 km/h`) $+ 6{,}25\text{ min}$ (`5 km` restantes a `48 km/h`) $= 13{,}75\text{ min}$, somado ao `duracao_minutos` de $K$ até o pico.
