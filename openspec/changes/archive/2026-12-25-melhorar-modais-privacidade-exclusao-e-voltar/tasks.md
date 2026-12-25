# Tasks

## 1. Traduções concisas nos 9 idiomas (i18n / Slang)

- [x] 1.1 Atualizar os 9 arquivos `frontend/lib/i18n/*/perfil.i18n.yaml` com os textos reduzidos (~50% menores) para `ModalDadosPrivacidade` e `PaginaExcluirConta` (introdução neutra `excluirIntroducaoTitulo`/`excluirIntroducaoCorpo`, unificação da foto em `excluirPerdaEcossistema`, remoção em corte limpo de `excluirPerdaFoto`, `privacidadeZonaPerigo` em formato legível), regerar `frontend/lib/i18n/generated/strings.g.dart` com `dart run slang` e verificar com `flutter test test/architecture/paridade_i18n_test.dart`

## 2. Navegação de retorno nativo e layout calmo-para-perigo na `PaginaExcluirConta` (TDD)

- [x] 2.1 Adicionar teste de regressão em `frontend/test/navigation/wrapper_navegacao_arvore_test.dart` verificando que `abrirPaginaExcluirConta` acionada a partir do contexto da árvore fecha apenas o modal ao acionar `handlePopRoute()` sem alterar o nó da árvore nem minimizar o app (e bloqueia o retorno enquanto `excluindo == true`), confirmar falha (Red), corrigir `abrirPaginaExcluirConta` em `frontend/lib/pages/excluir_conta.dart` para usar `rootNavigator: true` e verificar aprovação (Green)
- [x] 2.2 Atualizar `frontend/test/pages/excluir_conta_test.dart` (Red) para validar a nova hierarquia progressiva (introdução neutra no topo, impactos neutros e enxutos no meio, *Zona de Perigo* exclusivamente no bloco de confirmação no rodapé, tipografia legível e zero overflow em `320x568` com escala `1.5x`), refatorar `frontend/lib/pages/excluir_conta.dart` mantendo todas as `Key`s e docstrings atualizadas e verificar aprovação com `flutter test test/pages/excluir_conta_test.dart`

## 3. Legibilidade e calma no modal `ModalDadosPrivacidade` (TDD)

- [x] 3.1 Atualizar `frontend/test/widgets/perfil/dialogos_hub_perfil_test.dart` (Red) para validar o texto conciso, ausência do cabeçalho alarmista `ZONA DE PERIGO` no modal informativo, preservação do botão `btn_abrir_exclusao_conta` apenas quando autenticado e zero overflow em `320x568` com escala `1.5x`; aprimorar tipografia, espaçamento e alça visual em `frontend/lib/widgets/perfil/dialogos_hub_perfil.dart` e verificar com `flutter test test/widgets/perfil/dialogos_hub_perfil_test.dart`

## 4. Verificação integrada, análise estática e cobertura 100%

- [x] 4.1 Executar `flutter analyze`, `flutter test test/pages/excluir_conta_test.dart test/widgets/perfil/dialogos_hub_perfil_test.dart test/pages/hub_perfil_caderneta_test.dart test/navigation/wrapper_navegacao_arvore_test.dart test/architecture/paridade_i18n_test.dart test/widgets/i18n_layout_overflow_smoke_test.dart` e validar 100% de cobertura comportamental nos arquivos alterados (`excluir_conta.dart` e `dialogos_hub_perfil.dart`)

## Workflow follow-up

- Arquivar a mudança `melhorar-modais-privacidade-exclusao-e-voltar` sincronizando o delta spec em `openspec/specs/autenticacao-escalador/spec.md`.
- Commitar, publicar a branch, abrir Pull Request, aguardar validação do CI e realizar merge na `main`.
