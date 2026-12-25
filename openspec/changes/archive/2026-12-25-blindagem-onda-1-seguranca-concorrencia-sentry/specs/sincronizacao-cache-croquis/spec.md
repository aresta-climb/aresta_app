# sincronizacao-cache-croquis Specification

## ADDED Requirements

### Requirement: Confinamento Canônico contra Path Traversal em Downloads e Mídias Markdown
Todo `picoId` e caminho relativo de arquivo em downloads ou imagens Markdown MUST exigir slug estrito (`^[a-z0-9_-]+$`), rejeitar `..`, barras invertidas e caminhos absolutos e permanecer contido na raiz autorizada; links Markdown MUST permitir apenas esquemas `https` e `http`.

#### Scenario: Arquivo externo ou picoId contendo segmento de escape de diretório é bloqueado
- **WHEN** um índice ou pacote de croqui declara `picoId` ou caminho de mídia contendo `../`, caminho absoluto ou escape para fora de `downloads/`
- **THEN** o sistema MUST abortar imediatamente a operação de arquivo sem tocar fora da pasta autorizada e registrar erro na observabilidade

#### Scenario: Imagem ou link Markdown com caminho fora do diretório do pico ou esquema não-web é recusado
- **WHEN** um texto Markdown referencia `![img](../../shared_prefs/...)` ou um link com esquema `tel:`/`intent:`/`file:`
- **THEN** o componente MUST recusar a leitura fora do diretório do pico e ignorar o acionamento externo do esquema não autorizado

### Requirement: Verificação Obrigatória de Hash SHA-256 Antes da Gravação de Imagens Online
Ao baixar uma imagem sob demanda em modo online, o provedor MUST calcular o hash SHA-256 sobre os bytes recebidos em memória e confirmar igualdade com o `checksumSha256` esperado antes de persistir no cache local, descartando respostas divergentes.

#### Scenario: Resposta HTTP corrompida ou de portal cativo ao carregar imagem online
- **WHEN** o download online de uma foto retorna status `200`, mas o SHA-256 dos bytes recebidos diverge do `checksumSha256` do croqui
- **THEN** o sistema MUST descartar os bytes sem gravar arquivo no cache local e registrar a falha de integridade na observabilidade

### Requirement: Descoberta de Atalho LAN da Prévia Restrita a Redes Privadas RFC-1918 com Fallback pelo Relay
Na prévia remota (`GET /{codigo}/meta`), o atalho direto `urlLocal` MUST ser aceito apenas para IPv4 privado RFC-1918 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) em origem `http://{ip}:{porta}` limpa com `/handshake` válido; caso contrário, a sessão MUST seguir pelo túnel `previa.arestaclimb.com`.

#### Scenario: Computador e celular no mesmo Wi-Fi doméstico usam conexão direta LAN
- **WHEN** `GET /{codigo}/meta` informa um IP privado RFC-1918 e `/handshake` responde dentro do timeout confirmando o serviço do Editor
- **THEN** o aplicativo MUST ativar a conexão direta pela LAN local economizando banda do túnel

#### Scenario: Endereço loopback ou público anunciado em urlLocal ou Wi-Fi público isolado cai para o relay
- **WHEN** `urlLocal` aponta para `127.0.0.1`, `169.254.169.254`, host público externo ou sofre timeout de `/handshake` em Wi-Fi público isolado/4G
- **THEN** o sistema MUST descartar o atalho local sem sondar endereços não-RFC-1918 e manter a sessão pelo túnel `https://previa.arestaclimb.com/{codigo}`

### Requirement: Resiliência contra Terminação Abrupta do Isolate de Sincronização e Preservação do Singleton
O sincronizador MUST monitorar portas `onError` e `onExit` do Isolate de download para destravar filas em falhas abruptas, gravar a URL experimental antes de notificar troca de modo e reutilizar sua instância singleton ao abrir prévias por deep link.

#### Scenario: Morte inesperada do Isolate de download não trava fila pelo restante da sessão
- **WHEN** o Isolate de download encerra abruptamente ou lança erro fatal fora do canal normal de mensagens
- **THEN** o serviço principal MUST capturar o evento pelas portas `onError`/`onExit`, registrar o erro na observabilidade e liberar o mutex de download
