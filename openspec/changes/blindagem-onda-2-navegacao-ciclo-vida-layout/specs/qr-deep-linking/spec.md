# qr-deep-linking Specification

## ADDED Requirements

### Requirement: Portão de Aceite dos Termos de Uso Antes de Resolução de Deep Links no Cold Start
Quando o aplicativo for iniciado a frio com uma versão pendente dos Termos de Uso (`acceptedLegalVersion < kLegalVersion`), o sistema MUST reter qualquer link inicial recebido sem executar sincronização remota nem requisições HTTP de resolução até que o escalador aceite explicitamente os Termos de Uso, processando o link retido imediatamente após o aceite.

#### Scenario: Abertura de link externo na primeira execução antes do aceite dos Termos
- **WHEN** o usuário instala o aplicativo e o abre pela primeira vez através de um link externo (oficial ou de prévia)
- **THEN** o sistema exibe a tela bloqueante de Termos de Uso sem realizar downloads remotos da sessão ou do link
- **AND** assim que o usuário aceita os Termos de Uso, o aplicativo inicializa a sincronização e processa o link retido navegando para o destino correspondente

### Requirement: Confirmação Explícita Antes de Conexão via Deep Link de Prévia Experimental
Qualquer deep link apontando para uma sessão de prévia experimental (`previa.arestaclimb.com/<codigo>` ou `aresta://previa/<codigo>`, exceto links `/resumo/...` abertos no navegador externo) MUST exibir um diálogo explícito de confirmação com o código formatado da sessão antes de conectar-se ao servidor ou ativar o Modo Experimental, adiando essa confirmação no *Cold Start* até que a interface principal esteja montada.

#### Scenario: Toque em link de prévia com confirmação aceita pelo escalador
- **WHEN** o escalador abre um link de prévia experimental (em *Cold Start* ou *Warm Start*) e confirma a entrada no Modo Experimental no diálogo exibido
- **THEN** o aplicativo resolve a sessão híbrida, ativa o Modo Experimental e abre o croqui da prévia

#### Scenario: Toque em link de prévia recusado pelo escalador
- **WHEN** o escalador abre um link de prévia experimental e toca para cancelar no diálogo de confirmação
- **THEN** nenhuma conexão ao servidor de prévia é estabelecida e o aplicativo permanece íntegro na base oficial

### Requirement: Limpeza de Rotas Imperativas Sobrepostas em Deep Links de Warm Start
Ao processar um deep link válido com o aplicativo já aberto (*Warm Start*), o sistema MUST fechar quaisquer rotas imperativas sobrepostas no navegador raiz (como diálogos, folhas modais, leitor de QR Code ou busca global) antes de posicionar a árvore declarativa no nó de destino, garantindo que a tela navegada fique imediatamente visível.

#### Scenario: Recebimento de deep link enquanto um modal ou busca global está aberto
- **WHEN** o usuário está com a Busca Global, um modal informativo ou um diálogo aberto e aciona um link externo válido para o aplicativo
- **THEN** o sistema fecha as rotas imperativas sobrepostas até a rota raiz e exibe imediatamente a página da entidade de destino

### Requirement: Diagnóstico Explícito de Falta de Conexão para UIDs Inéditos Offline
Quando um deep link referenciar um identificador `uid` que ainda não consta no catálogo local do dispositivo e a tentativa de sincronização falhar por ausência de conexão com a internet, o sistema MUST informar explicitamente ao escalador que o aparelho está sem conexão para consultar o link, em vez de reportar que o código não existe no acervo.

#### Scenario: Abertura offline de link recém-publicado ausente do catálogo local
- **WHEN** o dispositivo está sem internet e o usuário toca em um link válido recém-criado cujo `uid` ainda não existe no `catalogo.db` local
- **THEN** o aplicativo exibe aviso claro de ausência de conexão com a internet e registra motivo de falha por falta de conexão, sem afirmar erroneamente que o link não foi encontrado
