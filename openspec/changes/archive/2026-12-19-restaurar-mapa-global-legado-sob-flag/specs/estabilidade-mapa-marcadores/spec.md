## ADDED Requirements

### Requirement: Exclusividade do Mapa Global Clássico sob a Flag do Mapa 3D
O sistema SHALL manter o Mapa Global clássico e o novo Mapa 3D experimental mutuamente exclusivos sob o controle da preferência experimental de exploração e clima.

#### Scenario: Mapa 3D experimental desativado exibe acesso ao Mapa Global clássico
- **WHEN** a flag do Mapa 3D experimental estiver desativada (`false`) e o usuário estiver na aba `Explorar`
- **THEN** a listagem clássica DEVE exibir o botão para abrir o Mapa Global clássico com os picos filtrados atualmente na lista e permitir a navegação para a tela do Mapa Global.

#### Scenario: Mapa 3D experimental ativado oculta e bloqueia o Mapa Global clássico
- **WHEN** a flag do Mapa 3D experimental estiver ativada (`true`)
- **THEN** a aba `Explorar` DEVE exibir exclusivamente o novo Mapa 3D (sem o botão do Mapa Global clássico) e qualquer tentativa de navegação para o Mapa Global clássico DEVE ser ignorada.

#### Scenario: Ativação da flag em tempo de execução poda nó ativo do Mapa Global clássico
- **WHEN** a flag do Mapa 3D experimental transitar de `false` para `true` enquanto existir um nó de Mapa Global clássico na pilha ativa da árvore de navegação
- **THEN** o sistema DEVE remover esse nó da pilha de navegação, retornando ao ancestral válido anterior.

## MODIFIED Requirements

### Requirement: Resolução Resiliente de Marcadores no Mapa Global
O sistema SHALL resolver os dados geográficos e renderizar os marcadores no Mapa Global a partir de identificadores em texto dos picos filtrados na exploração, consultando o repositório de dados ativo para extrair as coordenadas geográficas válidas.

#### Scenario: Abertura do Mapa Global a partir da lista de cartões de exploração
- **WHEN** o usuário toca no botão de visualização em mapa a partir da listagem clássica da aba `Explorar` (com ou sem filtros e busca aplicados)
- **THEN** o sistema encaminha os identificadores dos picos atualmente visíveis na lista ao Mapa Global, resolve suas coordenadas junto ao catálogo ativo e plota os marcadores de todos os picos correspondentes que possuam coordenadas geográficas válidas.

#### Scenario: Fallback automático para catálogo completo
- **WHEN** a navegação para o Mapa Global fornecer uma lista vazia ou que não resulte em nenhum marcador com coordenadas válidas
- **THEN** o sistema DEVE recorrer automaticamente a todos os picos com coordenadas válidas disponíveis no catálogo do dispositivo, garantindo que o mapa não seja exibido vazio.
