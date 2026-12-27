## ADDED Requirements

### Requirement: Ciclo de Vida Determinístico dos Modelos de Apresentação nas Subpáginas do Pico
As subpáginas informativas e de apoio do Hub do Pico DEVEM (MUST) instanciar, atualizar e descartar seu modelo de apresentação dentro dos marcos de ciclo de vida de estado do componente (inicialização, atualização de propriedades e descarte), jamais recriando o modelo de apresentação ou disparando carregamento assíncrono de traduções durante a função de construção visual de quadros.

#### Scenario: Reconstruções visuais sucessivas em subpágina do pico
- **WHEN** uma subpágina de Regras, Explorar Local, Comunidade ou Apoie sofre múltiplas reconstruções visuais por mudança de tema, mídia/insets ou notificação de idioma sem mudança do croqui alvo
- **THEN** a mesma instância do modelo de apresentação é preservada sem reexecutar carregamentos redundantes durante o desenho do quadro e é descartada limpidamente ao desmontar a página (quando criada internamente).
