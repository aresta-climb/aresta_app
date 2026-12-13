# Proposal

## Why

No carrossel de mapas interativos (`MapasCarrosselPage`), o usuário precisa tocar repetidamente nas setas `<` e `>` da barra superior para alternar entre as fotos dos croquis, pois o gesto de arrastar para a esquerda e para a direita (swipe) está desabilitado (`NeverScrollableScrollPhysics`). Isso gera fricção na navegação móvel na rocha, onde o gesto de deslizar fotos é o comportamento esperado em visualizadores de imagem.

*Governança PEA (dispensa explícita)*: esta alteração consiste em uma correção/refinamento local de usabilidade em um componente de visualização já existente (`MapasCarrosselPage` / `MapaInterativoPage`), sem criação de domínio novo, sem novos contratos em `aresta_api` e sem impacto em backend, enquadrando-se na via rápida de correções e refinamentos técnicos internos.

## What Changes

- Habilitar o gesto de arrastar horizontalmente (swipe) com 1 dedo para alternar entre fotos no `MapasCarrosselPage` sempre que o mapa ativo estiver em visão panorâmica (`scale <= 1.01`).
- Preservar o pan livre do `InteractiveViewer` sem trocas acidentais de página sempre que o mapa ativo estiver ampliado (`scale > 1.01`), reabilitando o swipe automaticamente ao retornar ao zoom panorâmico (via pinça, duplo toque ou botão de recentralizar).
- Garantir que o gesto de pinça com 2 dedos em `1.0x` cancele qualquer início de arrasto de página e faça zoom imediatamente, e que o swipe horizontal no card flutuante de múltiplas vias continue operando sem interferir no carrossel.
- Substituir o salto instantâneo (`jumpToPage`) dos botões `<` e `>` na barra superior por uma transição deslizante suave (`animateToPage`), sincronizando o indicador de paginação (`01 de N`) via `onPageChanged`.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capacidade criada; o comportamento evolui a capacidade existente de navegação multi-mapa. -->

### Modified Capabilities
- `multi-map-navigation`: permitir troca de mapa por swipe horizontal em visão panorâmica (`scale <= 1.01`) além dos botões explícitos `<` e `>`, mantendo bloqueio do swipe quando o mapa ativo está ampliado e adotando transição animada nas setas.

## Impact

- `frontend/lib/pages/mapas_carrossel.dart`: gerenciamento do arrasto encaminhado ao `PageController`, sincronização de `_currentIndex` via `onPageChanged` e transição animada nas setas `<` e `>`.
- `frontend/lib/pages/mapa_interativo.dart`: detecção reativa de estado ampliado (`scale > 1.01`) com `panEnabled` condicional no `InteractiveViewer` e encaminhamento limpo de arrasto horizontal de 1 dedo quando embutido no carrossel.
- `frontend/test/pages/mapas_carrossel_test.dart` e `frontend/test/pages/mapa_interativo_test.dart`: cobertura comportamental de 100% via TDD para swipe, zoom, pinça, recentralização, setas animadas e card flutuante.
- Nenhuma nova dependência externa, sem alterações de contrato em `aresta_api` e sem dados mockados em produção.
