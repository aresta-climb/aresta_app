# in-app-feedback-categorizacao Specification

## ADDED Requirements

### Requirement: Prioridade Global do Botão Voltar para Fechar o Painel de Feedback Sobre Modais
Quando a folha de captura e anotação de feedback in-app estiver aberta sobre qualquer rota imperativa (como diálogos, *bottom sheets* ou visualizadores de imagem em tela cheia), o acionamento do botão ou gesto Voltar do sistema operacional MUST fechar primeiramente o painel de feedback, preservando intocada a rota modal ou diálogo subjacente.

#### Scenario: Botão Voltar acionado com feedback aberto sobre um modal ou diálogo
- **WHEN** o usuário está visualizando um modal *bottom sheet* ou diálogo, abre a ferramenta de feedback e aciona o comando Voltar do sistema
- **THEN** o painel de feedback é recolhido emitindo o evento de descarte correspondente
- **AND** o modal ou diálogo subjacente permanece aberto e ativo na tela
