# Tasks

## 1. Validador Puro de Confirmação de Exclusão de Conta (TDD)

- [x] 1.1 Criar `frontend/test/utils/validador_confirmacao_exclusao_conta_test.dart` (Red) e implementar `frontend/lib/utils/validador_confirmacao_exclusao_conta.dart` (Green/Refactor) cobrindo normalização case-insensitive, remoção de diacríticos/acentos (pré-compostos e combinantes Unicode), colapso de espaços, aceitação opcional dos emojis originais (incluindo ZWJ, VS16, bandeiras, modificadores de pele e keycaps), rejeição de emojis extras/repetidos e fallback automático para palavra-chave localizada quando o nome público não possuir texto digitável; verificar com `flutter test test/utils/validador_confirmacao_exclusao_conta_test.dart` (100% de cobertura comportamental).

## 2. Traduções nos 5 Idiomas e ViewModel de Exclusão de Conta (TDD)

- [x] 2.1 Adicionar as novas chaves em `frontend/lib/idioma/tradutor_app.dart` e traduções correspondentes em `dicionario_pt.dart`, `dicionario_en.dart`, `dicionario_es.dart`, `dicionario_de.dart` e `dicionario_nl.dart` (removendo chaves obsoletas caso não sejam mais usadas) para a tela dedicada de exclusão de conta e o botão no modal *Dados e Privacidade*; verificar integridade de todos os 5 idiomas com `flutter test test/idioma/`.
- [x] 2.2 Criar `frontend/test/view/view_models/excluir_conta_view_model_test.dart` (Red) e implementar `frontend/lib/view/view_models/excluir_conta_view_model.dart` (Green/Refactor) gerenciando estado do checkbox de ciência, texto digitado, validação via `validador_confirmacao_exclusao_conta.dart`, estado bloqueante `excluindo`, captura de erro inline sem vazamento após `dispose` e disparo da ação de exclusão; verificar com `flutter test test/view/view_models/excluir_conta_view_model_test.dart`.

## 3. Tela Dedicada de Zona de Perigo e Novo Ponto de Entrada em Dados e Privacidade (TDD)

- [x] 3.1 Criar `frontend/test/pages/excluir_conta_test.dart` (Red) e implementar `frontend/lib/pages/excluir_conta.dart` (`PaginaExcluirConta`) exibindo banner vermelho de irreversibilidade, lista detalhada do que será apagado (com contagens reais de cadenas/tentativas/vias quando > 0), nota sobre contribuições desidentificadas ODbL e croquis offline, trava dupla (`checkbox_ciencia_exclusao_conta` + `campo_confirmacao_exclusao_conta`), botão `btn_confirmar_exclusao_conta` desabilitado até ambas as travas passarem, `PopScope(canPop: !excluindo)` com loading bloqueante e `banner_erro_exclusao_conta` inline; verificar com `flutter test test/pages/excluir_conta_test.dart`.
- [x] 3.2 Atualizar `ModalDadosPrivacidade` e `exibirModalDadosPrivacidade` em `frontend/lib/widgets/perfil/dialogos_hub_perfil.dart` para exibir `btn_abrir_exclusao_conta` discretamente no rodapé quando `aoSolicitarExclusaoConta != null`, remover o diálogo legado `DialogoConfirmarExclusaoConta` / `exibirDialogoConfirmarExclusaoConta` e atualizar `frontend/test/widgets/perfil/dialogos_hub_perfil_test.dart`; verificar com `flutter test test/widgets/perfil/dialogos_hub_perfil_test.dart`.
- [x] 3.3 Remover `onConfirmarExclusaoConta` / `item_menu_excluir_conta` de `buildMenuOpcoesHub` em `frontend/lib/view/function_library/funcoes_hub_perfil_caderneta.dart`, conectar `HubPerfilCadernetaPage` (`frontend/lib/pages/hub_perfil_caderneta.dart`) para encadear *Dados e Privacidade* → `PaginaExcluirConta` passando contagens reais da caderneta e nome público, e atualizar `frontend/test/view/function_library/funcoes_hub_perfil_caderneta_test.dart` e `frontend/test/pages/hub_perfil_caderneta_test.dart`; verificar com `flutter test test/view/function_library/funcoes_hub_perfil_caderneta_test.dart test/pages/hub_perfil_caderneta_test.dart`.

## 4. Atualização do Smoke CI e Verificação Global

- [x] 4.1 Atualizar `frontend/lib/services/smoke_ci/executor_jornada_smoke.dart` (e seus testes em `frontend/test/services/smoke_ci/`) para percorrer o novo caminho real de exclusão (`item_menu_dados_privacidade` → `btn_abrir_exclusao_conta` → `checkbox_ciencia_exclusao_conta` → preenchimento de `campo_confirmacao_exclusao_conta` → `btn_confirmar_exclusao_conta`), preservando as verificações de logout já existentes; verificar com `flutter test test/services/smoke_ci/`.
- [x] 4.2 Executar `flutter analyze --fatal-infos --fatal-warnings` e `flutter test` completos em `frontend/`, além de `openspec validate confirmacao-reforcada-exclusao-conta`, garantindo zero avisos, 100% de aprovação na suíte (incluindo conformidade SPDX e espelhamento 1:1) e validação dos artefatos OpenSpec.

## Workflow follow-up

- Sincronizar delta specs com as specs principais e arquivar a mudança via `openspec-archive-change`.
- Assinar commit com DCO (`git commit -s`), enviar a branch e abrir/integrar Pull Request com dispensa explícita de PEA.
