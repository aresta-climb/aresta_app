## ADDED Requirements

### Requirement: Barra Superior da Via com Acionador Contextual de Feedback Sem Estouro Visual
A barra superior da página de detalhes da via DEVE (MUST) exibir o botão de feedback ao lado das ações de reporte de alerta de segurança e compartilhamento, preservando o truncamento em linha única do nome do pico em telas compactas de 320 pontos lógicos de largura nos nove idiomas oficiais (incluindo leiaute da direita para a esquerda) sem estouro horizontal.

#### Scenario: Renderização simultânea das três ações e título longo em tela estreita
- **WHEN** uma via autenticada com identificador único e pico de nome extenso é exibida em uma janela de 320 pontos lógicos de largura em qualquer idioma suportado
- **THEN** os botões de alerta de segurança, compartilhamento e feedback permanecem visíveis e acionáveis na barra superior sem erro de estouro de leiaute.
