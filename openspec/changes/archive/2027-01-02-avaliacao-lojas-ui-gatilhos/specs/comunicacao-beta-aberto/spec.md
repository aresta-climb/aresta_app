## ADDED Requirements

### Requirement: Atalho Secundário de Avaliação na Loja no Modal de Beta
O modal informativo de Beta Aberto (`ModalBetaAberto`) DEVE (MUST) oferecer um botão secundário discreto e neutro convidando o escalador a avaliar o aplicativo na loja oficial (`origem: 'modal_beta'`), mantendo o modal aberto e seguro quanto ao ciclo de vida do contexto montado.

#### Scenario: Toque no botão de avaliação na loja dentro do Modal Beta Aberto
- **WHEN** o usuário abre `ModalBetaAberto` e toca no botão `btn_avaliar_loja_modal_beta`
- **THEN** o aplicativo registra clique manual de 365 dias, abre a página oficial da loja com fallback HTTPS no Android ou `action=write-review` no iOS, emite `acao_avaliacao_loja` (`abrir_loja_manual`, `origem: 'modal_beta'`) e preserva o modal aberto sem erro de contexto.
