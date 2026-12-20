## MODIFIED Requirements

### Requirement: Badge Clicável com Ícone Informativo e Mini Bottom Sheet Explicativo de Viagem
Nos cards de picos que possuem estimativa de tempo pela malha local, o badge de proximidade DEVE (MUST) exibir um ícone informativo `ⓘ` ao lado do tempo arredondado e interceptar o toque simples (`onTap`) sem disparar a abertura ou download do croqui, abrindo um Mini Bottom Sheet explicativo contendo o título do pico, o tempo médio estimado em fluxo normal, a distância estimada por estrada em quilômetros, o aviso de que o cálculo é realizado offline pela malha do OpenStreetMap sem trânsito em tempo real e — quando o pico possuir coordenadas válidas — um botão de atalho **"Ver trânsito no Google Maps"** que abre a rota de direção no Google Maps até o estacionamento do pico.

#### Scenario: Toque simples no badge de tempo abre o Mini Bottom Sheet sem abrir o croqui
- **WHEN** o usuário toca no badge de tempo (`~1h` com ícone `ⓘ`) de um card de pico com distância por estrada de `54.1 km`
- **THEN** o callback de abertura/download do card NÃO é acionado e o aplicativo exibe um Mini Bottom Sheet apresentando o tempo médio estimado (`~1h`), a distância por estrada (`54.1 km`) e a explicação sobre o cálculo offline sem trânsito em tempo real.

#### Scenario: Atalho Ver trânsito no Google Maps no Mini Bottom Sheet quando o pico possui coordenadas válidas
- **WHEN** o Mini Bottom Sheet explicativo de viagem é exibido para um pico com coordenada válida `(-19.55345, -43.98989)` e o usuário toca no botão **"Ver trânsito no Google Maps"**
- **THEN** o aplicativo abre a URI externa `https://www.google.com/maps/dir/?api=1&destination=-19.55345,-43.98989&travelmode=driving` (e omite o botão caso o pico não possua coordenadas válidas).

#### Scenario: Badge apenas com quilometragem não exibe ícone informativo nem intercepta abertura do card
- **WHEN** o pico está fora da malha local de tempo e exibe apenas quilometragem no badge (ex.: `425.0 km`)
- **THEN** o badge é renderizado sem o ícone `ⓘ` e tocar sobre o card ou sobre o badge executa normalmente a ação do card.
