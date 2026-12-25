# conexao-editor-qr Specification

## MODIFIED Requirements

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
