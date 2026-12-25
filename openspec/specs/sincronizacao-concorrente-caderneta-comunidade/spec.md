# sincronizacao-concorrente-caderneta-comunidade Specification

## Purpose

Garante serialização concorrente, preservação de mutações locais em trânsito, isolamento multiusuário da fila e do overlay comunitário no encerramento ou exclusão de conta e codificação estruturada de filtros PostgREST e links `mailto:` para caderneta e comunidade.

## Requirements

### Requirement: Exclusão Mútua e Preservação de Ascensões Pendentes na Sincronização da Caderneta
A sincronização da caderneta com a nuvem MUST operar sob exclusão mútua e preservar incondicionalmente todas as ascensões locais com envio ou remoção pendente, mesmo quando criadas ou alteradas enquanto uma listagem remota está em trânsito.

#### Scenario: Registro de nova ascensão durante download concorrente da caderneta remota
- **WHEN** uma consulta remota de ascensões já está em voo e o escalador registra localmente uma nova ascensão em via do catálogo
- **THEN** a mesclagem do retorno remoto MUST manter a nova ascensão na memória, no disco e na fila de envio pendente sem perda de dados

#### Scenario: Exclusão local de ascensão durante sincronização em trânsito
- **WHEN** o escalador remove localmente uma ascensão enquanto uma listagem remota anterior ainda está em trânsito
- **THEN** a resposta remota desatualizada MUST NOT ressuscitar a ascensão marcada para remoção pendente

#### Scenario: Chamadas simultâneas de sincronização da caderneta compartilham a mesma execução
- **WHEN** múltiplos gatilhos disparam a sincronização da caderneta simultaneamente
- **THEN** o sistema MUST serializar ou coalescer as chamadas sem executar escritas concorrentes sobre o estado local

### Requirement: Inicialização Atômica e Drenagem Serializada da Fila Comunitária
A fila local de interações comunitárias MUST concluir a leitura inicial do disco antes de liberar acessos concorrentes, MUST serializar a drenagem remota contra envios duplicados e MUST converter edições ou exclusões sobre itens em voo em operações remotas subsequentes, preservando novos itens enfileirados durante a janela de rede.

#### Scenario: Dois gatilhos simultâneos de drenagem não duplicam publicação remota
- **WHEN** a drenagem da fila comunitária é acionada concorrentemente pela abertura de uma via e pela restauração de conectividade
- **THEN** cada item pendente MUST ser enviado ao servidor exatamente uma vez

#### Scenario: Edição ou remoção de comentário enquanto sua inserção inicial está em trânsito
- **WHEN** o escalador edita ou exclui um comentário recém-criado enquanto o `POST` inicial aguarda resposta da rede
- **THEN** o sistema MUST despachar a operação subsequente de edição (`PATCH`) ou remoção (`DELETE`) logo após a confirmação da inserção

#### Scenario: Novo item enfileirado durante drenagem em andamento é preservado
- **WHEN** um novo voto ou comentário é adicionado à fila enquanto um lote anterior está sendo enviado ao servidor
- **THEN** a conclusão do lote anterior MUST remover apenas os identificadores confirmados, mantendo o novo item intacto

### Requirement: Isolamento Multiusuário da Fila Comunitária no Encerramento ou Exclusão de Conta
Ao encerrar a sessão ou excluir a conta, o sistema MUST remover da fila offline os itens pendentes daquele autor, e a drenagem MUST NOT reatribuir interações criadas por uma conta anterior para outro usuário autenticado no mesmo dispositivo.

#### Scenario: Troca de conta em aparelho compartilhado não publica rascunhos do usuário anterior
- **WHEN** o Usuário A cria interações offline, encerra a sessão e o Usuário B autentica-se no mesmo dispositivo ao recuperar internet
- **THEN** nenhuma interação criada pelo Usuário A MUST ser publicada sob a identidade do Usuário B

### Requirement: Codificação Canônica de Parâmetros em Consultas Remotas e Links de Contato
Todas as consultas filtradas enviadas às APIs de caderneta, perfil e comunidade, bem como URIs `mailto:` geradas de croquis, MUST construir parâmetros via URI estruturada para impedir que caracteres especiais (`&`, `#`, `%`, `,`, `=`) corrompam filtros.

#### Scenario: Consulta de interações para via experimental com caracteres especiais no identificador sintético
- **WHEN** o aplicativo consulta interações de uma via cujo identificador sintético contém espaços, `&`, `#` ou acentuação
- **THEN** o parâmetro de filtro MUST ser percent-encoded integralmente como valor literal na query string
