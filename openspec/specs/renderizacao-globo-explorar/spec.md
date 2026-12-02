# renderizacao-globo-explorar Specification

## Purpose

Garante que a renderização interativa do Globo Explorar (3D/2D) e a extração de curvas de nível operem de forma estritamente pura durante as fases de layout e construção da árvore de widgets, sincronizando metadados e malhas altimétricas exclusivamente fora do ciclo de `build`.

## Requirements

### Requirement: Pureza de Construção e Layout na Superfície do Globo Explorar
A consulta de curvas de nível visíveis e da malha viária durante a construção da interface (`build` / `LayoutBuilder`) DEVE (MUST) operar exclusivamente como leitura e memoização sem disparar notificações reativas (`notifyListeners`) ou reconstruções (`setState`) síncronas em widgets ancestrais.

#### Scenario: Renderização com malha altimétrica já disponível em memória
- **WHEN** a superfície do Globo Explorar constrói seu layout em um nível de detalhe com curvas de nível ativas (`LOD >= 2.70`) e o serviço de clima já possui cotas altimétricas carregadas para os picos do catálogo
- **THEN** as curvas de nível visíveis são calculadas utilizando as cotas reais sem disparar notificações síncronas durante o `build` e sem lançar `FlutterError` de `setState() or markNeedsBuild() called during build`.

#### Scenario: Atualização do catálogo de picos de referência fora do build
- **WHEN** a superfície do Globo Explorar é inicializada ou recebe uma nova lista de picos de referência em atualização de propriedades
- **THEN** as coordenadas de referência dos picos são sincronizadas em lote antes da fase de layout sem agendar reconstruções redundantes no mesmo quadro.

#### Scenario: Chegada assíncrona posterior de malhas altimétricas
- **WHEN** novas cotas altimétricas são recebidas assincronamente do serviço de clima após a montagem da superfície do Globo Explorar
- **THEN** o serviço de elevação incrementa sua versão de dados e notifica a cena fora da fase de `build`, atualizando suavemente as curvas de nível no próximo quadro.
