# Spec Delta

## ADDED Requirements

### Requirement: Validação Pós-Build de Espaço Ocupado, Ordenação e Modo de Seleção em Meus Croquis
O servidor local e a jornada pós-build SHALL publicar metadado real de tamanho em bytes no índice do croqui de smoke e validar na tela *Meus Croquis* (com o guia efetivamente baixado em disco) a renderização do selo de tamanho, a alternância de ordenação e o cancelamento do modo de seleção pelo primeiro acionamento de Voltar preservando o croqui salvo para as etapas offline subsequentes.

#### Scenario: Inspeção de tamanho, ordenação e cancelamento de seleção em Meus Croquis durante o smoke
- **WHEN** a jornada pós-build conclui o download offline do croqui de smoke antes do fluxo de carência de exclusão de conta e abre a tela *Meus Croquis*
- **THEN** o aplicativo exibe o cartão do croqui salvo com seu selo de tamanho formatado real, alterna entre os modos de ordenação, entra no modo de seleção múltipla, cancela o modo de seleção no primeiro toque em Voltar permanecendo na tela *Meus Croquis* e retorna ao Perfil no segundo Voltar mantendo o croqui salvo em disco.
