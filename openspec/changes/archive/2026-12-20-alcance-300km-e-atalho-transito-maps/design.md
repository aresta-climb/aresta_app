## Context

A `v5` da malha rodoviária introduz um Anel 4 (`150–250 km` em linha reta, até `300 km` por estrada) com células de `0.36°` (`~40 km`). Como o `CalculadoraDistanciaEstrada` já avalia no máximo `quantidadeVizinhos = 6` nós mais próximos **por pico**, expandir o raio de captura da KD-Tree para `45 km` garante cobertura total do Anel 4 sem afetar picos locais de Anel 1/2 (que encerram a busca nos seus 6 nós mais próximos a `< 4 km`). Além disso, oferecer o atalho direto para abrir a rota no Google Maps dentro do Mini Bottom Sheet `ⓘ` resolve o caso de uso de trânsito em tempo real sem depender de APIs proprietárias com restrições de redistribuição.

## Goals / Non-Goals

**Goals:**
- Capturar com segurança nós do Anel 4 (`0.36°`) em até `45 km` mantendo o orçamento de meio frame da UI (`< 1 ms`).
- Refinar o tempo de acesso acima de `3 km` para `48 km/h` (reduzindo `~1,5–2,5 min` do overhead em acessos regionais de Anel 3/4).
- Permitir abrir a rota com trânsito ao vivo no Google Maps em 1 toque a partir da `FolhaEstimativaViagemPico`.

**Non-Goals:**
- Consumir APIs de trânsito em tempo real (TomTom/HERE/Google Routes) dentro do aplicativo ou do `dinamico.arestaclimb.com`.

## Decisions

### 1. Raio de Captura de `45 km` e Acesso Regional a `48 km/h`
- `CalculadoraDistanciaEstrada.raioCapturaMalhaMetros = 45000.0` e `raioMaximoMetros = 45000.0` como padrão em `ArvoreKdNosEstrada.buscarMaisProximos` e `ArvoreKdNosEstrada.buscarNoRaio`.
- `CalculadoraDistanciaEstrada.calcularTempoAcessoMinutos` mantém `24 km/h` nos primeiros `3000 m` e usa `48 km/h` (`48000.0 m/h`) para a distância excedente acima de `3000 m`.

### 2. Botão "Ver trânsito no Google Maps" na `FolhaEstimativaViagemPico`
- `CardCroquiViewModel` passa a expor `double? get latitudePico` e `double? get longitudePico` (populados a partir de `MetadadosIndice`, `ResumoPico`, `Croqui` e `PicoProximoViewModel` quando coordenadas válidas estão presentes).
- `FolhaEstimativaViagemPico` recebe `double? latitudePico`, `double? longitudePico` e um callback opcional `Future<bool> Function(Uri)? aoAbrirUri` (padrão `url_launcher` com `LaunchMode.externalApplication`, permitindo testes comportamentais determinísticos sem mocks).
- Quando ambas as coordenadas são válidas (não nulas e não `(0, 0)`), exibe o botão secundário com ícone de mapa/trânsito que abre `https://www.google.com/maps/dir/?api=1&destination=<lat>,<lon>&travelmode=driving`.
- Nova chave de tradução `ChaveTexto.viagemSheetVerTransitoMapsBtn` adicionada aos 5 dicionários (`pt`, `en`, `es`, `de`, `nl`).

## Risks / Trade-offs

- **[Risco] Mais nós dentro de `45 km` em regiões densas** → **Mitigação**: Mesmo em BH (`~200–350` nós no raio de `45 km`), a varredura com `break` após 6 nós por pico leva `< 0,5 ms`, muito abaixo do orçamento de meio frame (`4–8 ms`).
