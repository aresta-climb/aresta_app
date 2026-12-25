# Proposal

## Why

Ao abrir a tela de exclusão de conta (`PaginaExcluirConta`) a partir do Hub de Perfil, o botão/gesto **Voltar** do sistema operacional fecha/minimiza o aplicativo em vez de fechar o modal, porque a rota está sendo empilhada no `Navigator` aninhado do `TreeNavigationWrapper` em vez do `Navigator` raiz. Além disso, tanto o modal **Dados e Privacidade** quanto a tela de **Excluir conta** apresentam tipografia muito pequena (`10px`–`13px`), excesso de texto (~1.330 caracteres na exclusão) e uma hierarquia visual intimidadora que estampa uma caixa vermelha de *Zona de Perigo* logo no topo, antes mesmo de explicar calmamente ao escalador o que é a tela e que nada é apagado na hora.

**Governança PEA**: Esta mudança tem dispensa explícita de nova PEA conforme o Princípio XII do `AGENTS.md`, pois trata de correção de bug de navegação e refinamento de usabilidade/legibilidade sobre o fluxo já aprovado e integrado pela `PEA-0036`, sem alterar contratos em `aresta_api`, backend ou regras de negócio.

## What Changes

- **Correção do botão Voltar em `PaginaExcluirConta`**: empilhar a rota modal de tela cheia no `Navigator` raiz (`rootNavigator: true`), garantindo que o botão/gesto Voltar nativo do SO feche apenas o modal (ou seja bloqueado durante o envio em andamento) sem alterar o nó da árvore nem fechar/minimizar o app, e permitindo fechamento automático pelo `PortaoContaExclusaoAgendada`.
- **Reorganização visual e de tom na `PaginaExcluirConta`**:
  - Substituir o banner vermelho de alerta no topo por uma introdução calma e neutra explicando o que é a tela e que nada é apagado imediatamente (carência reversível de 7 dias, com e-mail final após o prazo).
  - Apresentar os blocos informativos (*O que será apagado após 7 dias* e *O que continua*) com visual neutro, listas enxutas (unificando conta, perfil e foto em um único item) e aproximadamente metade dos caracteres anteriores (~660 vs. ~1.330), preservando integralmente todos os fatos exigidos pela `PEA-0036`.
  - Concentrar o destaque visual de **Zona de perigo** exclusivamente no bloco de confirmação lá embaixo (checkbox de ciência, campo de digitação do nome/palavra-chave e botão destrutivo).
  - Elevar a escala tipográfica para leitura confortável no celular (`14px`–`15px` no corpo/itens, `12px`–`13px` nos rótulos de seção e `20px` no título introdutório), mantendo compatibilidade com telas ultracompactas (`320x568`) e escala de fonte `1.5x`.
- **Melhoria de legibilidade e calma no modal anterior (`ModalDadosPrivacidade`)**:
  - Enxugar o texto explicativo (~50% menor) e elevar a tipografia (corpo em `15px`, rótulo do ID em `12px`, ID em `15px`, ação de excluir conta com alvo de toque confortável e texto em `15px`).
  - Remover o cabeçalho alarmista `"ZONA DE PERIGO"` em `10px` desse modal informativo, reservando a Zona de Perigo exclusivamente para o momento de confirmação dentro da tela de exclusão.
- **Atualização integral de i18n nos 9 idiomas**: atualizar as chaves em `frontend/lib/i18n/*/perfil.i18n.yaml` (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), remover chaves obsoletas em corte limpo (`excluirPerdaFoto`) e regerar `strings.g.dart`.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capacidade criada -->

### Modified Capabilities
- `autenticacao-escalador`: ajustar o requisito `Confirmação Reforçada e Ponto de Entrada Resguardado para Exclusão de Conta` para refletir o empilhamento no `Navigator` raiz (fechamento pelo botão Voltar do SO sem fechar o app), o modal **Dados e Privacidade** mais legível sem cabeçalho alarmista e a hierarquia progressiva da tela de exclusão (introdução e impactos neutros e enxutos no topo/meio; *Zona de Perigo* concentrada exclusivamente no bloco de confirmação no rodapé).

## Impact

- `frontend/lib/pages/excluir_conta.dart` e `frontend/test/pages/excluir_conta_test.dart`
- `frontend/lib/widgets/perfil/dialogos_hub_perfil.dart` e `frontend/test/widgets/perfil/dialogos_hub_perfil_test.dart`
- `frontend/test/navigation/wrapper_navegacao_arvore_test.dart` (teste de regressão do botão Voltar do SO na `PaginaExcluirConta` sobre `TreeNavigationWrapper`)
- `frontend/lib/i18n/*/perfil.i18n.yaml` (9 idiomas) e `frontend/lib/i18n/generated/strings.g.dart`
- Sem impacto em `aresta_api`, `aresta_backend`, PowerSync ou chaves (`Key`) usadas pelo `executor_jornada_smoke.dart`.
