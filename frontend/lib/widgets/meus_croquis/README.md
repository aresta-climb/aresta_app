# Widgets de Gestão de Armazenamento (`lib/widgets/meus_croquis/`)

Componentes visuais puros (*Dumb UI*) da tela **Meus Croquis** (`PMA-0063`):

- `BarraControleMeusCroquis`: exibe o resumo consolidado de espaço ocupado no aparelho, controles responsivos de seleção múltipla (*Selecionar*, *Selecionar todos*, *Cancelar*) e pílulas horizontais de ordenação em memória (*Abertos recentemente*, *Maior tamanho* e *Ordem alfabética*).
- `BarraInferiorExclusaoLoteMeusCroquis`: barra inferior fixa do modo de seleção somando ao vivo os guias marcados e os bytes que serão liberados, 100% compatível com viewports de `320 px` e escrita RTL (`*Directional`, zero `letterSpacing`).
