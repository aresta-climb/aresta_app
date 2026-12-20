## Why

1. Com a evolução da malha rodoviária para `v5` (Anel 4 de `150–250 km` em linha reta com passo `0.36°` ≈ `40 km` cobrindo até `300 km` por estrada, destravando destinos como Arcos e Diamantina), o raio de captura de `25 km` da KD-Tree no aplicativo não alcançaria com segurança a diagonal de uma célula de `0.36°`.
2. O tempo de acesso acima de `3 km` (`40 km/h`) introduzia `~2 min` extras em nós do Anel 3/4 situados a `7–15 km` em vias expressas/arteriais.
3. No Mini Bottom Sheet explicativo da badge de viagem (`FolhaEstimativaViagemPico`), escaladores precisam conferir rapidamente o trânsito em tempo real antes de sair — um atalho direto para abrir a rota pronta no Google Maps resolve 99% do problema com custo zero e sem dependência de APIs restritas.

## What Changes

- Eleva `raioCapturaMalhaMetros` (e o padrão `raioMaximoMetros` da `ArvoreKdNosEstrada`) de `25.000 m` (`25 km`) para **`45.000 m` (`45 km`)** em `lib/utils/calculadora_distancia_estrada.dart`, cobrindo integralmente células de `0.36°` do Anel 4 preservando o teto `top-6` por pico.
- Ajusta a velocidade de acesso acima de `3 km` em `CalculadoraDistanciaEstrada.calcularTempoAcessoMinutos` de `40 km/h` para **`48 km/h`** (mantendo `24 km/h` nos primeiros `3 km` urbanos).
- Expõe `latitudePico` e `longitudePico` em `CardCroquiViewModel` / `PicoProximoViewModel` / `CragCard` e adiciona o botão **"Ver trânsito no Google Maps"** na `FolhaEstimativaViagemPico` (traduzido nos 5 idiomas suportados), abrindo `https://www.google.com/maps/dir/?api=1&destination=<lat>,<lon>&travelmode=driving` via `url_launcher`.

## Capabilities

### New Capabilities
*(nenhuma)*

### Modified Capabilities
- `malha-distancia-estrada-offline`: amplia o raio de captura da KD-Tree para `45 km` (compatível com o Anel 4 `0.36°` até `300 km` de estrada) e ajusta o trecho coletor de acesso acima de `3 km` para `48 km/h`.
- `descoberta-picos-proximidade`: adiciona o botão "Ver trânsito no Google Maps" no Mini Bottom Sheet explicativo de viagem (`FolhaEstimativaViagemPico`) quando as coordenadas do pico estiverem disponíveis.

## Impact

- `frontend/lib/utils/calculadora_distancia_estrada.dart` e `frontend/test/utils/calculadora_distancia_estrada_test.dart`
- `frontend/lib/view/view_models/card_croqui_view_model.dart`, `frontend/lib/view/view_models/pico_proximo_view_model.dart`, `frontend/lib/view/view_models/explorar_view_model.dart`
- `frontend/lib/widgets/card_pico.dart` e `frontend/lib/widgets/folha_estimativa_viagem_pico.dart` (e seus testes espelhados)
- `frontend/lib/idioma/modelo_idioma_app.dart` e dicionários `dicionario_{pt,en,es,de,nl}.dart`
