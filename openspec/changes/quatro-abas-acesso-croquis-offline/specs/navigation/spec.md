# Spec Delta

## ADDED Requirements

### Requirement: Barra de Navegação Inferior Principal com Quatro Abas
A barra de navegação inferior principal do aplicativo DEVE (MUST) exibir exatamente quatro destinos fixos — `Início`, `Explorar`, `Comunidade` e `Perfil` — sem incluir uma aba dedicada a croquis baixados na barra inferior.

#### Scenario: Escalador autenticado alterna entre as quatro abas principais
- **WHEN** o escalador autenticado seleciona qualquer um dos quatro itens da barra inferior (`Início`, `Explorar`, `Comunidade` ou `Perfil`)
- **THEN** o sistema DEVE exibir a aba selecionada preservando o estado de rolagem das abas já visitadas e destacando o item correspondente na barra inferior.

#### Scenario: Escalador desautenticado toca na quarta aba Perfil
- **WHEN** o escalador sem sessão autenticada toca na quarta aba (`Perfil`) da barra inferior
- **THEN** o sistema DEVE abrir a tela de autenticação preservando a aba base ativa como destino de retorno e disponibilizando os atalhos offline sem conta para croquis salvos e configurações.

#### Scenario: Toque longo na quarta aba Perfil abre Configurações diretamente
- **WHEN** o escalador realiza um toque longo sobre o ícone da quarta aba (`Perfil`)
- **THEN** o sistema DEVE abrir diretamente a tela de configurações do aplicativo, independentemente do estado de autenticação.

### Requirement: Acesso Multi-Ponto e Retorno Declarativo da Página de Croquis Salvos Offline
A página de croquis salvos offline DEVE (MUST) operar como rota empilhada na árvore de navegação, acessível pelo menu do perfil autenticado, pela tela de login desautenticada e por uma seção condicional na tela inicial, oferecendo controle de retorno no cabeçalho e ação para explorar o catálogo quando vazia.

#### Scenario: Seção de croquis salvos exibida na tela inicial apenas quando há downloads locais
- **WHEN** o dispositivo possui um ou mais croquis salvos para leitura offline e o escalador acessa a tela inicial
- **THEN** a tela inicial DEVE exibir a seção de croquis salvos offline permitindo abrir diretamente um guia baixado ou acessar a página completa de croquis salvos.

#### Scenario: Omissão da seção na tela inicial quando não há croquis baixados
- **WHEN** o dispositivo não possui nenhum croqui salvo localmente (`0` guias baixados)
- **THEN** a tela inicial DEVE omitir integralmente a seção de croquis salvos offline, sem exibir cartões fictícios ou dados simulados.

#### Scenario: Acesso aos croquis salvos a partir do menu do Perfil e retorno pelo cabeçalho
- **WHEN** o escalador abre a página de croquis salvos offline a partir do item correspondente no menu do Perfil e aciona o botão voltar no cabeçalho
- **THEN** o sistema DEVE retroceder um nível na árvore de navegação retornando à tela do Perfil (ou diretamente à raiz `Início` em caso de toque longo no botão voltar).

#### Scenario: Estado vazio da página de croquis salvos direciona para a aba Explorar
- **WHEN** o escalador abre a página de croquis salvos offline sem nenhum guia baixado e aciona o botão de explorar croquis
- **THEN** o sistema DEVE navegar para a aba `Explorar` para descoberta e download de novos guias.
