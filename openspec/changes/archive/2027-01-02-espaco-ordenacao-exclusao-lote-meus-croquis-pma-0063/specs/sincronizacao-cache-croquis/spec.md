# Spec Delta

## ADDED Requirements

### Requirement: Exclusão em Lote Coalescida e Passiva de Croquis Offline
Ao excluir múltiplos croquis salvos offline em lote, o repositório MUST ignorar itens em download/atualização ativa, remover cada diretório permanente junto de seus artefatos dinâmicos e do cache passivo de traduções (sem desserializar binários do disco nem disparar requisições de rede), limpar a lista de prioridade uma única vez e emitir exatamente uma notificação no conjunto de dados ativo.

#### Scenario: Remoção de múltiplos croquis emite única notificação coalescida sem I/O ou rede espúrios
- **WHEN** uma exclusão em lote é executada para múltiplos croquis salvos offline sem downloads ativos nesses identificadores
- **THEN** o sistema remove os diretórios de download, os artefatos dinâmicos offline e as entradas de cache de tradução sem abrir Isolates de leitura nem chamadas HTTP, expurga seus identificadores da lista de prioridade em uma única gravação e emite exatamente uma notificação no conjunto de dados ativo preservando em memória os croquis restantes.

#### Scenario: Proteção contínua de itens em download ou commit atômico da Fase 2 contra exclusão
- **WHEN** um croqui salvo está em download manual ou reservado na Fase 2 da sincronização até a conclusão do commit atômico em disco
- **THEN** seu identificador permanece sinalizado como transferência em andamento durante toda a janela até o término do commit atômico e qualquer tentativa de exclusão individual ou em lote ignora esse croqui preservando seus arquivos `.tmp` e definitivos.
