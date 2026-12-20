## MODIFIED Requirements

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

### Requirement: Estimativa de Tempo de Conexão Inicial do Usuário ao Nó da Malha
O cálculo do tempo de acesso inicial $\text{TempoAcesso}(U \to K)$ sobre a distância estimada $d_{U \to K} = \text{dist\_reta}(U, K) \times 1{,}25$ DEVE (MUST) aplicar velocidade média de `24 km/h` para os primeiros `3 km` (saída urbana/local com semáforos e cruzamentos) e `48 km/h` para a distância excedente acima de `3 km`.

#### Scenario: Usuário a 8 km estimados de estrada até o nó da malha
- **WHEN** a distância de acesso $d_{U \to K} = \text{dist\_reta}(U, K) \times 1{,}25$ até o nó $K$ é de `8000` metros (`8 km`)
- **THEN** o tempo de acesso inicial até $K$ é calculado como $7{,}5\text{ min}$ (primeiros `3 km` a `24 km/h`) $+ 6{,}25\text{ min}$ (`5 km` restantes a `48 km/h`) $= 13{,}75\text{ min}$, somado ao `duracao_minutos` de $K$ até o pico.
