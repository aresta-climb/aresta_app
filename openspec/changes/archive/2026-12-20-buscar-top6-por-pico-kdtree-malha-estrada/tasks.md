## 1. Testes Automatizados (TDD - Red)

- [x] 1.1 Adicionar testes em `test/utils/calculadora_distancia_estrada_test.dart` validando: (a) `ArvoreKdNosEstrada.buscarNoRaio` retorna todos os nós dentro de `25 km` ordenados por distância; (b) 6+ nós locais de outros picos a `< 3 km` não impedem um pico do Anel 3 a `8 km`/`18 km` de encontrar seu melhor nó e retornar estimativa de tempo; (c) um pico local com 6 nós próximos não avalia um 7º nó distante a `24 km` (evitando teleporte sobre serras).

## 2. Implementação (Green & Refactor)

- [x] 2.1 Implementar `ArvoreKdNosEstrada.buscarNoRaio` e atualizar `CalculadoraDistanciaEstrada.buscarNosProximos` e `calcularEstimativaViagem` para limitar os até `quantidadeVizinhos = 6` nós mais próximos por `identificadorCroqui` em `lib/utils/calculadora_distancia_estrada.dart`.
- [x] 2.2 Executar `flutter analyze` e `flutter test --coverage` garantindo 100% de cobertura em `lib/utils/calculadora_distancia_estrada.dart`.
