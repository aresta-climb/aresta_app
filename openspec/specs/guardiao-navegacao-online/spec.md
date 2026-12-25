## Purpose

Define os mecanismos visuais e de interceptação de saída para conscientização e proteção do escalador durante a navegação em croquis no modo online.

## Requirements

### Requirement: Banner Flutuante de Modo Online
Ao visualizar as telas de um croqui que não se encontra salvo localmente, a interface DEVE (MUST) exibir um banner/pílula visual indicando claramente o "Modo Online". O banner DEVE incluir um botão de ação primária com texto dinâmico exibindo o tamanho total (ex: "Salvar pra Pedra (18 MB)"). Ao ser acionado, o botão DEVE iniciar o download e exibir feedback de progresso, transitando para o estado "Salvo Offline" após a conclusão.

#### Scenario: Visualização do banner em croqui não baixado
- **WHEN** o usuário abre a página de detalhes de um pico em modo online
- **THEN** o banner flutuante é renderizado no topo com ícone de nuvem e botão de download com o tamanho formatado.

#### Scenario: Acionamento do download pelo banner
- **WHEN** o usuário toca no botão "Salvar pra Pedra" no banner
- **THEN** o download em background é iniciado
- **AND** o botão passa a exibir o estado de download em andamento com porcentagem.

### Requirement: Guardião de Saída (Confirmação ao Sair sem Salvar)
Ao tentar sair da subárvore de um pico em modo online (via retorno nativo, barra superior ou atalho direto ao início), o sistema MUST interceptar a saída antes da desmontagem e exibir o Guardião de Saída ("Salvar Offline" ou "Sair sem Salvar"), preservando o interceptador em navegações internas, concluindo o destino alvo após a decisão e exibindo o modal no máximo uma vez por dia local na sessão.

#### Scenario: Intercepção de saída após exploração online
- **WHEN** o usuário navega por setores ou vias de um croqui online por mais de 10 segundos
- **AND** aciona o comando de voltar para a página inicial ou explorador
- **THEN** o sistema bloqueia o pop imediato e exibe o modal de confirmação do Guardião de Saída.

#### Scenario: Usuário opta por salvar no Guardião de Saída
- **WHEN** o usuário escolhe "Salvar Offline" no modal de confirmação
- **THEN** o sistema despacha o download para o serviço de background
- **AND** prossegue com a navegação de saída originalmente solicitada.

#### Scenario: Usuário opta por sair sem salvar
- **WHEN** o usuário escolhe "Sair sem Salvar" no modal de confirmação
- **THEN** o modal é fechado e a navegação de saída originalmente solicitada é concluída imediatamente sem iniciar downloads.

#### Scenario: Interceptação ao acionar retorno direto ao Início a partir de subpágina de croqui online
- **WHEN** o usuário está em uma subpágina interna de um croqui online (como Setor, Grupo ou Via) após mais de 10 segundos de leitura
- **AND** aciona o retorno direto à tela inicial (ex.: segurando o botão voltar)
- **THEN** o sistema intercepta a saída mantendo a subpágina atual montada sob o modal do Guardião de Saída
- **AND** após o usuário escolher "Salvar Offline" ou "Sair sem Salvar", o sistema navega diretamente para a tela inicial (`Home`).

#### Scenario: Interceptação de saída pelo botão voltar da barra superior após exclusão do guia local
- **WHEN** o usuário exclui o guia offline na página de detalhes do pico (transitando a visualização para o modo online)
- **AND** aciona o botão voltar da barra superior da página
- **THEN** o sistema intercepta a saída mantendo a página de detalhes do pico montada sob o modal de confirmação
- **AND** ao tocar em "Sair sem Salvar" ou "Salvar Offline", o sistema fecha o modal e retorna à tela anterior na árvore sem lançar erro de estado desmontado.

#### Scenario: Interceptação preservada após retorno de subpágina ou modal interno do croqui
- **WHEN** o usuário abre um pico em modo online
- **AND** entra em uma subpágina ou modal interno do mesmo croqui (como Explorar Local, Setores, Via, Mapa ou modal textual) e retorna para a página principal do pico
- **AND** aciona o botão voltar nativo do sistema operacional ou o botão voltar da barra superior para sair do pico
- **THEN** o retorno interno não remove o interceptador de saída
- **AND** ao sair do pico o sistema intercepta a navegação mantendo a página do pico montada sob o modal de confirmação do Guardião de Saída.

#### Scenario: Proteção contra remoção antecipada da página por gesto nativo ou pop no navegador interno
- **WHEN** o usuário está na página principal de um pico em modo online
- **AND** dispara um retorno nativo do sistema operacional, gesto de retorno preditivo ou tentativa de `maybePop` na pilha interna
- **THEN** a página principal do pico não é desempilhada visualmente antes da decisão do usuário
- **AND** o modal de confirmação do Guardião de Saída é exibido sobre a página do pico ainda montada.

#### Scenario: Exibição única por sessão do aplicativo com reinício automático ao mudar o dia local
- **WHEN** o Guardião de Saída já foi exibido em uma data local na sessão em memória atual
- **AND** o usuário sai de um croqui online novamente no mesmo dia local
- **THEN** o sistema não exibe o modal novamente e conclui o retorno diretamente
- **WHEN** o aplicativo permanece em memória até o dia local seguinte e o usuário tenta sair de um croqui online
- **THEN** o controle de exibição é reiniciado automaticamente pela mudança de dia local e o modal volta a ser exibido.

### Requirement: Indicador de Atualização em Tempo Real (Pílula de Atualização)
Quando o polling de ETag detectar uma nova versão do `.binarypb` no servidor remoto enquanto a tela estiver aberta, a interface DEVE (MUST) exibir uma notificação visual não intrusiva (pílula flutuante ou barra superior) informando sobre as atualizações. Tocar na notificação DEVE recarregar a tela com os novos dados sem perder o contexto de navegação.

#### Scenario: Notificação de atualização durante leitura
- **WHEN** o servidor remoto emite status 200 para a verificação de ETag de um pico aberto
- **THEN** uma pílula informativa "Novas informações disponíveis • Recarregar" surge na tela
- **AND** ao ser clicada, atualiza a visualização com o novo protobuf.
