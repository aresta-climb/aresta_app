# auditoria-mutacao-app Specification

## Purpose

Avaliar continuamente a força dos testes comportamentais do `aresta_app` nos módulos críticos de lógica/protocolo e nos arquivos alterados desde a última auditoria concluída, executando mutantes semânticos sob cadência condicional diária com piso semanal.

## Requirements

### Requirement: Auditoria de Mutation Testing Incremental em Dart
O repositório SHALL manter `frontend/tool/auditor_mutacao.dart` (com teste espelhado `frontend/test/tool/auditor_mutacao_test.dart`) e `.github/workflows/auditoria-mutacao-recorrente.yml` avaliando sempre os 6 módulos críticos do aplicativo acrescidos automaticamente dos arquivos `.dart` modificados em `lib/` que possuam teste espelhado 1:1 (`--base-sha`), com limiar mínimo de `80%` e cadência condicional diária com piso de 7 dias.

#### Scenario: Auditor combina módulos críticos e arquivos modificados sem duplicatas e reprova abaixo do limiar
- **WHEN** `auditor_mutacao.dart` recebe `--base-sha` ou `--arquivos-modificados` e executa os mutantes sobre os testes espelhados restaurando sempre os arquivos originais
- **THEN** o auditor reporta o Mutation Score global e cada mutante sobrevivente (arquivo, linha e mutação), retornando código `0` se score `>= 80%` e `1` caso contrário
