## Why

Na busca regional da `CalculadoraDistanciaEstrada`, a KD-Tree retornava apenas os **6 nós mais próximos do usuário no catálogo inteiro** (`limite = 6` global num raio de `25 km`). Quando existem múltiplos picos próximos (Anel 1 `0.02°` e Anel 2 `0.06°` densos ao redor de uma cidade como Belo Horizonte), esses nós locais ocupam quase todas as 6 vagas da busca, expulsando os nós de Anel 3 (`0.18°`) de picos a `60–200 km` — forçando picos como Ouro Preto e São João del Rei a usarem um único nó na direção oposta (`+9,7 min` de acesso extra) ou até perderem completamente a estimativa de tempo se o usuário morar a `< 3 km` de um pico local.

## What Changes

- **Busca por raio completo na KD-Tree (`ArvoreKdNosEstrada.buscarNoRaio`)**:
  - Retorna todos os nós dentro do raio de `25 km` ordenados por distância crescente ao usuário em $O(\log N + M)$.
- **Seleção de até 6 vizinhos mais próximos por pico individual (`CalculadoraDistanciaEstrada`)**:
  - `buscarNosProximos` passa a retornar os nós no raio de `25 km` ordenados por distância.
  - `calcularEstimativaViagem` avalia no máximo os `quantidadeVizinhos = 6` nós mais próximos **pertencentes àquele croqui específico**, evitando tanto o entupimento de picos do Anel 3 por picos locais quanto atalhos artificiais ("teleporte" de `25 km` em linha reta) em picos do Anel 1/2.

## Capabilities

### New Capabilities
- Nenhuma nova capability.

### Modified Capabilities
- `malha-distancia-estrada-offline`: Atualiza a busca regional na KD-Tree para coletar os nós no raio de `25 km` e avaliar até 6 vizinhos mais próximos pertencentes a cada pico individualmente.

## Impact

- **`aresta_app/frontend`**: `lib/utils/calculadora_distancia_estrada.dart` e `test/utils/calculadora_distancia_estrada_test.dart`.
