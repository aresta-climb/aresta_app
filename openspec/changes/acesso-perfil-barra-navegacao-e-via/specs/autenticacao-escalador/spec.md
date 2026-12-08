# Spec Delta

## MODIFIED Requirements

### Requirement: Ponto de Entrada Principal de Autenticação e Perfil
O acesso primário à tela de login (quando desautenticado) e ao Hub de Perfil e Caderneta (quando autenticado) DEVE (MUST) ocorrer através da 5ª aba (`Perfil` / `btn_nav_perfil`) na barra de navegação inferior principal, mantendo a barra superior da tela inicial (`ArestaHomeAppBar`) enxuta apenas com ações de sincronização e feedback.

#### Scenario: Escalador desautenticado aciona a aba Perfil na barra inferior
- **WHEN** o escalador desautenticado toca na aba `Perfil` (`btn_nav_perfil`) na barra de navegação inferior
- **THEN** o sistema DEVE navegar para a tela de autenticação sem senha (`LoginNode`).
