# Design

## Context

Veja `proposal.md` para a motivação. No `aresta_app`, a árvore de navegação declarativa vive dentro de um `Navigator` aninhado em `TreeNavigationWrapper`, protegido na rota raiz `'/'` por um `PopScope(canPop: false)` que chama `treeController.goBack()` e minimiza o app quando chega à raiz. Todos os modais imperativos sobrepostos (`showModalBottomSheet`, `showDialog` e `Navigator.of(context, rootNavigator: true).push`) são empilhados no `Navigator` raiz para receberem diretamente os eventos nativos de retorno do sistema (`didPopRoute`) e para poderem ser descartados pelo `PortaoContaExclusaoAgendada` via `popUntil(isFirst)`. Apenas `abrirPaginaExcluirConta` ainda usava `Navigator.of(context).push(...)` sem `rootNavigator: true`.

No aspecto de interface, tanto `ModalDadosPrivacidade` quanto `PaginaExcluirConta` concentram textos longos em `10px`–`13px` e aplicam acentos vermelhos de *Zona de Perigo* já no modal de privacidade e no topo da tela de exclusão.

## Goals / Non-Goals

**Goals:**
- Garantir que `abrirPaginaExcluirConta` empilhe no `Navigator` raiz (`rootNavigator: true`) com regressão coberta em `TreeNavigationWrapper`.
- Reestruturar `PaginaExcluirConta` em 4 blocos progressivos (introdução neutra → o que será apagado neutro → o que continua neutro → *Zona de Perigo* com confirmação no rodapé), reduzindo o volume textual em cerca de 50% sem perder nenhuma garantia factual da `PEA-0036`.
- Tornar `ModalDadosPrivacidade` mais legível e sereno, com texto mais curto, tipografia ampliada, alça visual de bottom sheet, alvo de toque confortável e sem cabeçalho `ZONA DE PERIGO`.
- Manter 100% de paridade nos 9 idiomas do Slang (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), remover a chave obsoleta `excluirPerdaFoto` em corte limpo e preservar todas as `Key`s usadas pelos testes unitários e pelo `executor_jornada_smoke.dart`.

**Non-Goals:**
- Alterar a lógica de validação de nome/palavra-chave (`ExcluirContaViewModel`), o fluxo de agendamento remoto (`CoordenadorExclusaoConta`) ou a tela de carência (`PaginaContaExclusaoAgendada`).
- Alterar contratos OpenAPI em `aresta_api` ou políticas/RPCs em `aresta_backend`.

## Decisions

### 1. Empilhamento da `PaginaExcluirConta` no `Navigator` raiz
- **Decisão**: Alterar `abrirPaginaExcluirConta` para `Navigator.of(context, rootNavigator: true).push<bool>(...)`.
- **Alternativa descartada**: Interceptar rotas do `Navigator` aninhado dentro do `PopScope` do `TreeNavigationWrapper` via `GlobalKey<NavigatorState>`. Além de adicionar complexidade desnecessária, fugiria do padrão já adotado por todos os outros modais e diálogos do app e impediria o `PortaoContaExclusaoAgendada` de descartar a rota via `appNavigatorKey.currentState?.popUntil(isFirst)`.

### 2. Hierarquia visual calma-para-perigo na `PaginaExcluirConta`
- **Decisão**:
  - **Bloco 1 (Introdução)**: cartão neutro (`cores.caveShadow` + borda `cores.graniteEdge`) com título `20px` bold (`excluirIntroducaoTitulo`) e corpo `15px` (`height: 1.45`, cor `chalkWhite` com alta legibilidade) explicando o propósito da tela, os 7 dias de pausa reversível e o e-mail final.
  - **Bloco 2 (O que será apagado após 7 dias)**: cartão neutro (`cores.caveShadow` + borda `cores.graniteEdge`) com rótulo `13px` semibold e 3 itens concisos em `15px` (unificando conta, perfil e foto no ecossistema em um único item; interações no app; caderneta privada com totais reais quando `> 0`) usando ícones neutros (`cores.ashGrey`).
  - **Bloco 3 (O que continua)**: cartão neutro idêntico com rótulo `13px` semibold e 2 itens concisos em `15px` (croquis offline no aparelho; contribuições públicas no GitHub sob ODbL 1.0 / MPL 2.0).
  - **Bloco 4 (Zona de perigo — somente confirmação)**: cartão com fundo `_corPerigoEscuro` (`#2B1215`) e borda `_corPerigo` (`#EF4444` com `width: 1.4`), cabeçalho `privacidadeZonaPerigo` (`13px` bold em `_corPerigo` + ícone `warning_amber_rounded`), checkbox de ciência (`14.5px`), instrução de digitação (`14.5px`), caixa do alvo (`15px` bold), campo `TextField` (`15px`), banner inline de erro (quando houver) e botões finais (`Agendar exclusão em 7 dias` em destaque vermelho + `Cancelar` em `15px`).
- **Alternativa descartada**: Manter a borda vermelha no cartão "O que será apagado". Manteria metade da tela em tom de alarme antes da decisão final, contrariando a intenção de reservar o vermelho exclusivamente para o momento da confirmação.

### 3. Refinamento de leitura do `ModalDadosPrivacidade`
- **Decisão**:
  - Adicionar alça discreta de arrasto no topo do bottom sheet e melhorar o espaçamento interno (`padding: EdgeInsetsDirectional.fromSTEB(24, 12, 24, 24)`).
  - Elevar corpo (`privacidadeCorpo`) de `13px` para `15px` (`height: 1.5`, cor `chalkWhite.withValues(alpha: 0.88)`), encurtando a redação em ~50%.
  - Elevar rótulo do ID (`idPublicoLabel`) de `10px` para `12px` semibold e o valor monospace de `14px` para `15px`.
  - No rodapé (quando autenticado), remover o rótulo alarmista `privacidadeZonaPerigo` (`10px`) e exibir o botão `btn_abrir_exclusao_conta` com texto `15px` semibold, ícone `20px` e área de toque mínima confortável (`minHeight: 48`).

### 4. Corte limpo de chaves i18n nos 9 idiomas
- **Decisão**: Renomear `excluirAlertaIrreversivelTitulo`/`Corpo` para `excluirIntroducaoTitulo`/`Corpo`, remover a chave obsoleta `excluirPerdaFoto` (unificada em `excluirPerdaEcossistema`), ajustar `privacidadeZonaPerigo` de caixa alta agressiva para formato legível (`"Zona de perigo"`, `"Danger zone"`, etc.) e atualizar os textos concisos nos 9 arquivos `frontend/lib/i18n/*/perfil.i18n.yaml`, regerando `strings.g.dart` via Slang.

## Risks / Trade-offs

- **Overflow em telas ultracompactas com fontes maiores (15px–20px) em escala 1.5x** → Mitigação: validar explicitamente nos testes de widget em `320x568` com `TextScaler.linear(1.5)` tanto para `PaginaExcluirConta` quanto para `ModalDadosPrivacidade`, além da suíte existente `i18n_layout_overflow_smoke_test.dart` nos 9 idiomas (incluindo Árabe RTL e Japonês).
- **Quebra da jornada de smoke test por mudança de chaves** → Mitigação: preservar todas as `Key`s existentes (`btn_abrir_exclusao_conta`, `pagina_excluir_conta`, `btn_fechar_excluir_conta`, `checkbox_ciencia_exclusao_conta`, `campo_confirmacao_exclusao_conta`, `btn_confirmar_exclusao_conta`, `btn_cancelar_exclusao_conta`, `banner_erro_exclusao_conta`).
