# renderizacao-globo-explorar Specification

## Purpose

Garante que a renderização interativa do Globo Explorar (3D/2D) e a extração de curvas de nível operem de forma estritamente pura durante as fases de layout e construção da árvore de widgets, sincronizando metadados e malhas altimétricas exclusivamente fora do ciclo de `build`.

## Requirements

### Requirement: Pureza de Construção e Layout na Superfície do Globo Explorar
A consulta de curvas de nível visíveis e da malha viária durante `build` e `paint` DEVE (MUST) operar exclusivamente como leitura síncrona `O(1)` de dados memoizados, sem executar `Marching Squares` no UI Isolate e sem disparar `notifyListeners()` ou `setState()` durante o `build`, agendando extrações faltantes em `Isolate.run` com troca atômica posterior.

#### Scenario: Renderização com malha altimétrica já disponível em memória
- **WHEN** a superfície do Globo Explorar constrói seu layout em um nível de detalhe com curvas de nível ativas (`LOD >= 2.70`) e os blocos de curvas já estão memoizados em memória
- **THEN** as curvas de nível visíveis são retornadas sincronamente sem disparar notificações durante o `build` e sem lançar `FlutterError`.

#### Scenario: Renderização inicial ou mudança de câmera com blocos de isolinhas ainda não extraídos
- **WHEN** a superfície do Globo Explorar consulta `obterCurvasNivelVisiveis` em `LOD >= 2.70` para blocos ainda ausentes no cache de tiles
- **THEN** o método retorna imediatamente um `ConjuntoCurvasNivelMundo` não nulo sem bloquear o UI Isolate nem acionar fallback síncrono em `paint()`, agenda a extração em `Isolate.run` e atualiza a cena atomicamente após a conclusão.

#### Scenario: Atualização do catálogo de picos de referência fora do build
- **WHEN** a superfície do Globo Explorar é inicializada ou recebe uma nova lista de picos de referência em atualização de propriedades
- **THEN** as coordenadas de referência dos picos são sincronizadas em lote antes da fase de layout sem agendar reconstruções redundantes no mesmo quadro.

#### Scenario: Chegada assíncrona posterior de malhas altimétricas
- **WHEN** novas cotas altimétricas são recebidas assincronamente do serviço de clima após a montagem da superfície do Globo Explorar
- **THEN** o serviço de elevação incrementa sua versão de dados, invalida os blocos obsoletos e reconstrói as isolinhas em `Isolate.run` fora da fase de `build`.

### Requirement: Superfície Terrestre Plana Sem Relevo nem Curvas Sintéticas Quando Ausente Grade DEM Real
Quando um pico não possuir grade altimétrica medida (`!pico.temGradeDemReal`) e não houver cota SRTM real na coordenada amostrada, a cena do Globo Explorar DEVE (MUST) renderizar superfície terrestre plana opaca, sem domos gaussianos procedurais, escarpas artificiais, anéis concêntricos nem rótulos de metros inventados.

#### Scenario: Visualização próxima no Globo 3D de pico ainda sem grade DEM SRTM
- **WHEN** o usuário aproxima a câmera no Globo Explorar sobre um pico terrestre com `temGradeDemReal == false` e sem grade regional SRTM carregada
- **THEN** o terreno terrestre ao redor do pico permanece plano e opaco (sem vazar cor de oceano sob o continente), sem colinas procedurais, sem anéis de curvas de nível e sem rótulos `"400 m"`/`"600 m"`.
