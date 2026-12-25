# resiliencia-ciclo-vida-e-matematica-layout Specification

## Purpose

Garante proteção de ciclo de vida (`mounted` / `_descartado` / transferência limpa de listeners), aritmética de layout e gestos imune a limites invertidos ou valores não-finitos (`NaN`/`Infinity`) e supervisão obrigatória de tarefas assíncronas desacopladas (`AppLogger.supervisionar`).

## Requirements

### Requirement: Proteção de Ciclo de Vida em Retornos Assíncronos e Descarte de Controladores
Componentes visuais e controladores reativos MUST verificar se permanecem ativos/montados antes de mutar estado ou notificar ouvintes após operações assíncronas, MUST descartar exclusivamente os controladores que eles próprios instanciaram, MUST atualizar inscrições quando suas dependências mudarem em reconstruções e MUST NOT instanciar controladores reativos ou operações assíncronas novas a cada quadro de renderização.

#### Scenario: Desmontagem da tela de Termos de Uso durante carregamento ou gravação assíncrona
- **WHEN** a leitura dos documentos jurídicos ou a persistência do aceite conclui após a tela correspondente já ter sido desmontada
- **THEN** o componente MUST abortar qualquer atualização de estado visual sem lançar erro de elemento desmontado, preservando o registro de falhas reais de leitura na observabilidade

#### Scenario: Fechamento de diálogo ou página de perfil com operação assíncrona pendente
- **WHEN** o usuário fecha a edição de perfil enquanto o seletor de foto está aberto ou sai do hub de perfil enquanto uma operação remota de conta está em andamento
- **THEN** o controlador descartado MUST ignorar notificações subsequentes aos ouvintes sem lançar exceção de uso após descarte

#### Scenario: Troca ou injeção externa de dependências em páginas e componentes reativos
- **WHEN** uma página de croqui, carrossel de proximidade, banner experimental ou seção de caderneta recebe um controlador injetado externamente ou tem sua dependência substituída em atualização da árvore
- **THEN** o componente MUST transferir seus ouvintes para a nova instância sem vazamento e MUST descartar apenas controladores criados internamente por ele próprio

#### Scenario: Fechamento com animação do diálogo de conexão ao servidor experimental
- **WHEN** o diálogo de conexão manual ao servidor experimental é fechado durante ou após digitação no campo de endereço
- **THEN** o controlador de texto MUST permanecer válido durante toda a animação de saída da rota e ser descartado automaticamente ao final da desmontagem do diálogo

#### Scenario: Reconstrução de telas com conteúdo Markdown ou banner de download
- **WHEN** uma tela contendo texto Markdown com imagens ou banner de modo online sofre reconstrução visual sem alteração do conteúdo subjacente
- **THEN** o sistema MUST reutilizar as resoluções assíncronas e notificadores existentes sem reiniciar indicadores de carregamento nem vazar ouvintes em memória

### Requirement: Aritmética de Layout Segura sob Limites Invertidos e Valores Não-Finitos
Todo cálculo geométrico de posicionamento, dimensionamento, gestos de zoom/arrasto, arremesso de carrossel, interpolação de cabeçalhos expansíveis e desserialização de métricas climáticas/altimétricas MUST tratar limites invertidos (`maximo < minimo`), divisores nulos ou negativos e números não-finitos (`NaN`, `Infinity`) de forma determinística, impedindo falhas de renderização (`ArgumentError` ou `UnsupportedError`).

#### Scenario: Posicionamento de marcadores e gaveta do Globo 3D em janelas compactas ou recolhidas
- **WHEN** a aba Explorar é renderizada em janela dividida, teclado aberto ou viewport estreita onde a margem disponível fica menor que o piso nominal do marcador ou da gaveta
- **THEN** o cálculo de posição e altura MUST limitar o valor com segurança ao espaço disponível sem lançar `ArgumentError` e sem propagar `NaN` em gestos de arrasto com altura nula

#### Scenario: Gesto de pinça ou rolagem com fator de escala degenerado no Globo 3D
- **WHEN** um quadro multitoque ou evento de ponteiro informa escala menor ou igual a zero ou valor não-finito
- **THEN** a câmera do Globo 3D MUST ignorar o fator inválido mantendo o nível de zoom e coordenadas anteriores íntegros

#### Scenario: Arremesso em carrossel de mapas vazio ou cabeçalho com faixa colapsada
- **WHEN** o cálculo de página alvo de fling ocorre sem mapas carregados ou o cabeçalho expansível de setor/grupo opera com altura expandida menor ou igual à altura colapsada
- **THEN** o sistema MUST retornar índice zero e fator de interpolação zero de forma determinística sem lançar erro aritmético

#### Scenario: Desserialização Fail-Fast de leituras climáticas ou altimétricas com valores não-finitos
- **WHEN** um payload climático, histórico de chuva, cota altimétrica ou fenômeno regional contém `NaN`, `Infinity` ou distância negativa
- **THEN** o parser MUST rejeitar imediatamente o registro com `FormatException` explícita em vez de falhar em arredondamentos posteriores ou propagar coordenadas inválidas

### Requirement: Supervisão Obrigatória de Tarefas Assíncronas Desacopladas
Toda operação assíncrona disparada em segundo plano sem bloqueio da interface (`fire-and-forget`) MUST capturar exceções inesperadas e reportá-las à observabilidade com `StackTrace` completo (classificando quedas puras de conectividade como aviso quando aplicável), impedindo erros assíncronos órfãos na zona raiz.

#### Scenario: Falha inesperada de disco ou canal nativo em rotina assíncrona em segundo plano
- **WHEN** uma tarefa desacoplada de hidratação climática, construção de malha em segundo plano, atualização de catálogo da caderneta, confirmação diferida de alerta ou cópia para área de transferência falha com exceção não-offline
- **THEN** o erro MUST ser capturado, destravar eventuais sinalizadores de execução em andamento e ser registrado na observabilidade sem derrubar o loop de eventos da interface
