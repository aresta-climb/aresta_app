## 1. Testes Automatizados (TDD - Red)

- [x] 1.1 Atualizar `test/utils/calculadora_distancia_estrada_test.dart` validando raio padrão de captura de `45 km` (incluindo nós do Anel 4 entre `25 km` e `45 km` e exclusão além de `45 km`) e velocidade de acesso de `48 km/h` acima de `3 km`.
- [x] 1.2 Atualizar `test/widgets/folha_estimativa_viagem_pico_test.dart`, `test/widgets/card_pico_test.dart` e testes de `CardCroquiViewModel` / `PicoProximoViewModel` validando a exposição de `latitudePico`/`longitudePico`, renderização do botão "Ver trânsito no Google Maps" (oculto quando sem coordenadas válidas) e disparo da URI de rota do Google Maps.

## 2. Implementação (Green & Refactor)

- [x] 2.1 Atualizar `raioCapturaMalhaMetros = 45000.0`, padrão `raioMaximoMetros = 45000.0` e velocidade de acesso `48 km/h` acima de `3 km` em `lib/utils/calculadora_distancia_estrada.dart`.
- [x] 2.2 Adicionar `ChaveTexto.viagemSheetVerTransitoMapsBtn` nos 5 dicionários de idioma (`pt`, `en`, `es`, `de`, `nl`), propagar `latitudePico`/`longitudePico` via `CardCroquiViewModel`/`PicoProximoViewModel`/`ExplorarViewModel`/`CragCard` e implementar o botão "Ver trânsito no Google Maps" em `lib/widgets/folha_estimativa_viagem_pico.dart`.
- [x] 2.3 Executar `flutter analyze`, `dart format` e `flutter test --coverage` garantindo 100% de cobertura comportamental nos arquivos alterados.
