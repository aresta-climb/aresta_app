# auditoria-mutacao-app Specification

## Purpose

Avaliar continuamente a força dos testes comportamentais do `aresta_app` nos módulos críticos de lógica/protocolo e nos arquivos alterados desde a última auditoria concluída, executando mutantes semânticos sob cadência condicional diária com piso semanal.

## Requirements

### Requirement: Auditoria de Mutation Testing Incremental em Dart
O repositório SHALL manter `frontend/tool/auditor_mutacao.dart` (com teste espelhado `frontend/test/tool/auditor_mutacao_test.dart`), `frontend/tool/baseline_mutacao.json`, `.github/workflows/auditoria-mutacao-recorrente.yml` e o job paralelo de PR em `.github/workflows/pr-code-validator.yml`, avaliando os 6 módulos críticos do aplicativo acrescidos dos arquivos `.dart` modificados em `lib/` com teste espelhado 1:1 (excluindo artefatos gerados, submódulo `aresta_api` e o harness `lib/services/smoke_ci/`), com piso mínimo global de `80%`, trava positiva (*ratchet*) que aceita apenas aumentos e bloqueia reduções por módulo/críticos, e cadência condicional diária ancorada na última execução bem-sucedida com piso de 7 dias.

#### Scenario: Auditor combina módulos críticos e arquivos modificados sem duplicatas e reprova abaixo do limiar ou do ratchet
- **WHEN** `auditor_mutacao.dart` recebe `--base-sha` ou `--arquivos-modificados` junto a `--baseline tool/baseline_mutacao.json` e executa os mutantes encerrando toda a árvore de processos filhos em timeout e restaurando sempre os arquivos originais
- **THEN** o auditor reporta o Mutation Score global ordenado do pior para o melhor módulo e cada mutante sobrevivente, retorna `1` se houver violação do piso de `80%` ou regressão abaixo do baseline travado, e só eleva `baseline_mutacao.json` (com `--atualizar-baseline`) quando todas as verificações passam com ganho positivo

#### Scenario: Validação anti-regressão do baseline em Pull Request bloqueia reduções manuais
- **WHEN** `auditor_mutacao.dart --validar-ratchet-git <ref-base> --baseline tool/baseline_mutacao.json` compara o baseline do PR com a branch base
- **THEN** retorna `0` apenas se todos os pisos e módulos ativos mantiveram ou elevaram seus valores (permitindo remoção apenas de arquivos excluídos de `lib/`), e `1` em qualquer tentativa de redução ou remoção indevida

#### Scenario: Gate bloqueante de PR aplica orçamento de tempo com priorização de risco sobre o diff
- **WHEN** `auditor_mutacao.dart` executa com `--somente-modificados --orcamento-segundos <N>` estritamente sobre os módulos adicionados ou modificados pelo PR (sem incluir arquivos intocados)
- **THEN** prioriza módulos novos (ainda não travados no baseline), seguidos dos módulos críticos e depois dos demais módulos já travados no baseline; ao atingir o orçamento antes de iniciar o próximo arquivo, encerra sem falhar por timeout registrando os módulos adiados para a auditoria diária na `main`, mas ainda retorna `1` caso qualquer módulo avaliado tenha regredido abaixo do ratchet ou do piso mínimo de `80%`
