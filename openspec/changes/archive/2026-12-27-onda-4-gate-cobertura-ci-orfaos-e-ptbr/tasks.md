# Tasks

## 1. Gate de Cobertura 100% no CLI e Workflow de Pull Request

- [x] 1.1 Evoluir `frontend/tool/coverage_report.dart` (excluindo `lib/aresta_api/`, `*.g.dart` e `firebase_options.dart`, adicionando `--minimo=<num>`, listagem de arquivos/linhas descobertas e `exitCode = 1` ao violar o mínimo ou faltar `lcov.info`) e cobrir integralmente em `frontend/test/tool/coverage_report_test.dart`, validando com `flutter test test/tool/coverage_report_test.dart`
- [x] 1.2 Atualizar `.github/workflows/pr-code-validator.yml` para executar `flutter test --coverage` seguido de `dart run tool/coverage_report.dart --minimo=100` e validar com `flutter test test/architecture/pipeline_release_arquitetura_test.dart`

## 2. Consolidação dos 16 Arquivos Órfãos e Classificação em `test/integration/`

- [x] 2.1 Mesclar os 12 testes órfãos de módulo único em seus respectivos arquivos espelhados 1:1 (`editor_croqui_test.dart`, `sync_service_test.dart`, `biblioteca_funcoes_comuns_test.dart`, `pico_functions_test.dart`, `via_functions_test.dart`, `funcoes_explorar_test.dart`, `temas_test.dart`, `main_test.dart`, `arvore_navegacao_test.dart` e `nos_pico_test.dart`), remover os 12 arquivos dispersos e validar todos os 10 arquivos de destino com `flutter test`
- [x] 2.2 Mover as 4 suítes de integração multi-módulo para `frontend/test/integration/` (`fluxo_indice_escaladas_test.dart`, `roteamento_navegacao_test.dart`, `i18n_layout_overflow_smoke_test.dart` e `integracao_traducao_croqui_test.dart`), ajustando imports relativos e validando com `flutter test test/integration/`

## 3. Guardas Arquiteturais Permanentes e Higiene Linguística PT-BR

- [x] 3.1 Endurecer `frontend/test/architecture/isolamento_mvvm_modulos_test.dart` para proibir permanentemente `coverage:ignore` em `lib/` não gerado, blocos vazios `catch (...) {}` em `test/` e arquivos `*_test.dart` órfãos fora dos diretórios transversais canônicos (`architecture`, `fakes`, `caos`, `integration`, `smoke_ci`, `tool`, `legal` e `protobuf`), validando com `flutter test test/architecture/`
- [x] 3.2 Traduzir para PT-BR os títulos de `group(...)` legados em inglês ou contendo `"Mock"` em `frontend/test/` e eliminar identificadores `mock*` residuais em `app_logger_test.dart` e `coverage_report_test.dart`, validando com `flutter analyze --fatal-infos --fatal-warnings`

## 4. Verificação Integral Final com Gate `--minimo=100`

- [x] 4.1 Executar `flutter analyze --fatal-infos --fatal-warnings`, `flutter test --coverage` e `dart run tool/coverage_report.dart --minimo=100` confirmando 0 alertas, 100% dos testes verdes e `exitCode == 0` com `100,00%` de cobertura não gerada

## Workflow follow-up

- Sincronizar delta spec em `openspec/specs/modularidade-mvvm-e-fidelidade-testes/spec.md`, validar com `openspec validate --specs` e arquivar a mudança `onda-4-gate-cobertura-ci-orfaos-e-ptbr`.
- Commitar com DCO (`git commit -s`), enviar branch `refactor/testes-onda-4-gate-cobertura-ci-higiene` e abrir PR 4 empilhada sobre `refactor/testes-onda-3-determinismo-cobertura-100`.
