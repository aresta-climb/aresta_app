# conexao-editor-qr Specification

## Purpose

Fluxo de conexão com o Editor Desktop via leitura de QR Code em tela cheia com auto-conexão imediata e suporte a cancelamento.

## Requirements

### Requirement: Scanner de QR Code cobre completamente a tela e oculta o diálogo
O aplicativo DEVE abrir a tela de escaneamento de QR Code (`QRScannerPage`) no Root Navigator sobre o diálogo "Conectar Editor", garantindo que a visualização da câmera ocupe 100% da viewport e que a caixa de diálogo não fique visível nem sobreponha a câmera durante o escaneamento.

#### Scenario: Abertura do scanner a partir do diálogo
- **WHEN** o usuário toca no botão "ESCANEAR QR CODE" dentro do diálogo "Conectar Editor"
- **THEN** a tela de escaneamento é exibida em tela cheia no topo da pilha de rotas e a rota do diálogo deixa de ser a rota ativa (`isCurrent == false`)

### Requirement: Auto-conexão imediata após leitura de QR Code
Ao detectar um código QR válido nas Configurações, o sistema MUST fechar o scanner e rotear o destino: links oficiais de compartilhamento ou placas físicas MUST fechar o diálogo e abrir diretamente a entidade oficial sem ativar o Modo Experimental; já sessões de prévia ou servidores do Editor Desktop MUST exigir confirmação explícita com o código ou host antes de ativar o Modo Experimental.

#### Scenario: Leitura de QR Code com sucesso
- **WHEN** a câmera detecta um código QR apontando para uma sessão de prévia ou URL de servidor do Editor Desktop
- **THEN** o scanner fecha, a URL é atribuída ao campo do diálogo e o aplicativo apresenta a confirmação explícita exibindo o código ou host antes de iniciar a conexão

#### Scenario: Usuário recusa confirmação de entrada no Modo Experimental
- **WHEN** o modal de confirmação de prévia experimental é apresentado e o usuário cancela a confirmação
- **THEN** o aplicativo permanece conectado à base oficial sem ativar o Modo Experimental e sem baixar dados do servidor externo

#### Scenario: Leitura de QR Code oficial de placa ou cartão `aresta.cc` nas Configurações
- **WHEN** o usuário utiliza o leitor de QR Code das Configurações para escanear um link oficial (`https://aresta.cc/...`, `https://arestaclimb.com/croquis/<uid>` ou placa física oficial)
- **THEN** o sistema reconhece a rota oficial, fecha o diálogo de conexão ao editor e navega diretamente para a entidade correspondente na base oficial

#### Scenario: Sucesso na conexão automática
- **WHEN** o usuário confirma a conexão experimental após o escaneamento e o servidor do editor responde com sucesso (código 200 e índice válido)
- **THEN** o diálogo é fechado e o aplicativo navega automaticamente para o croqui ou catálogo correspondente

#### Scenario: Falha na conexão automática
- **WHEN** o usuário confirma a conexão experimental após o escaneamento mas o servidor falha ou a URL é inacessível
- **THEN** o diálogo permanece aberto exibindo mensagem de erro e a URL lida permanece no campo de texto para edição manual

### Requirement: Cancelamento do escaneamento
Se o usuário retornar da tela de escaneamento sem ler nenhum QR Code, o sistema DEVE retornar ao diálogo preservando seu estado anterior.

#### Scenario: Usuário cancela ou volta da câmera
- **WHEN** o usuário fecha a tela do scanner sem escanear nenhum código
- **THEN** o diálogo "Conectar Editor" volta a ser a rota ativa no topo e o conteúdo prévio do campo de texto não é alterado
