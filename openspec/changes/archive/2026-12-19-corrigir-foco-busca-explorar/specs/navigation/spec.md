## ADDED Requirements

### Requirement: Desfoco Automático da Busca da Aba Explorar em Interações Externas e Transições de Navegação
O sistema DEVE (MUST) des-selecionar imediatamente a caixa de texto de busca da aba `Explorar` ao interagir fora dela, iniciar rolagem/arrasto, submeter pelo teclado ou sair da aba, preservando o termo digitado e sem reabrir o teclado ao retornar. Ao acionar o botão limpar (`X`), o sistema DEVE (MUST) limpar o texto mantendo o estado de foco vigente.

#### Scenario: Toque em elemento externo na aba Explorar des-seleciona a busca preservando o texto
- **WHEN** o usuário digita um termo na caixa de busca da aba `Explorar` mantendo o campo focado
- **AND** toca em outro elemento da interface (como card de pico, pílula de modalidade, botão de filtros ou área externa)
- **THEN** a caixa de texto perde o foco imediatamente
- **AND** o termo digitado permanece preenchido na barra de busca mantendo a filtragem ativa

#### Scenario: Retorno à aba Explorar após abrir outra página ou trocar de aba não reabre o teclado
- **WHEN** o usuário foca a caixa de busca na aba `Explorar` e digita um termo
- **AND** navega para outra aba da barra inferior (ex: `Início`, `Comunidade` ou `Perfil`) ou empilha uma rota filha (ex: página de um Pico ou Mapa Global)
- **AND** retorna para a aba `Explorar`
- **THEN** a aba `Explorar` preserva o termo digitado na caixa de busca
- **AND** a caixa de texto permanece des-selecionada sem reabrir o teclado automaticamente

#### Scenario: Acionamento do botão limpar preserva o estado de foco da caixa de busca
- **WHEN** há texto preenchido na caixa de busca da aba `Explorar` e o usuário toca no botão limpar (`X`) enquanto a caixa está focada
- **THEN** o texto é limpo e a caixa de texto permanece focada para nova digitação
- **WHEN** há texto preenchido na caixa de busca da aba `Explorar` e o usuário toca no botão limpar (`X`) enquanto a caixa está des-selecionada
- **THEN** o texto é limpo e a caixa de texto permanece des-selecionada

#### Scenario: Rolagem da lista ou interação no globo des-seleciona a caixa de busca
- **WHEN** a caixa de busca da aba `Explorar` está focada
- **AND** o usuário inicia arrasto vertical na lista de picos, na alça da gaveta ou gesto de navegação no globo 3D
- **THEN** a caixa de texto perde o foco e recolhe o teclado preservando o termo buscado
