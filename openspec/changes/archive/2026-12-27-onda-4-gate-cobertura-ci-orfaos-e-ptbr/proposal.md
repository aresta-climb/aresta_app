# Proposal

## Why

Após atingir **100,00% de cobertura comportamental** (`38.733 / 38.733` linhas não geradas), zero `coverage:ignore` em `lib/` e zero `catch (_) {}` em `test/` na Onda 3, restam quatro lacunas estruturais para blindar definitivamente esses ganhos contra regressões e concluir a aderência integral ao `AGENTS.md`:
1. O workflow de PR (`.github/workflows/pr-code-validator.yml`) ainda executa apenas `flutter test` sem `--coverage` nem gate automatizado — qualquer PR futura pode regredir a cobertura abaixo de 100% silenciosamente; além disso, `frontend/tool/coverage_report.dart` ainda não ignora `*.g.dart` e `firebase_options.dart` nem suporta o parâmetro `--minimo=<valor>` com falha explícita;
2. A guarda arquitetural (`frontend/test/architecture/isolamento_mvvm_modulos_test.dart`) ainda não impede reintrodução de `coverage:ignore` em `lib/`, blocos vazios `catch (_) {}` em `test/` ou novos arquivos `*_test.dart` órfãos fora dos diretórios transversais reconhecidos;
3. Existem 16 arquivos `*_test.dart` órfãos que não seguem o espelhamento 1:1 com `lib/` (12 testes de módulo único dispersos fora de seu `*_test.dart` espelhado e 4 suítes genuínas de integração transversal alocadas fora de `test/integration/`);
4. Ainda persistem ~35 títulos de `group(...)` legados em inglês ou contendo `"Mock"` na suíte de testes (violando o Princípio I — Tudo em Português — e a terminologia pós-erradicação de mocks).

**Governança PEA:** **Dispensa PEA** — refatoração interna de qualidade, governança de testes e gate de CI, sem alteração de funcionalidade de produto ou contrato externo (`AGENTS.md`, Princípio XII).

## What Changes

- **Gate permanente de 100% de cobertura no CLI e no CI**:
  - Evoluir `frontend/tool/coverage_report.dart` (e seus testes em `frontend/test/tool/coverage_report_test.dart`) para alinhar os filtros de arquivos gerados com `isolamento_mvvm_modulos_test.dart` (excluindo `lib/aresta_api/`, `*.g.dart` e `firebase_options.dart`), suportar a flag `--minimo=<percentual>` (ex.: `--minimo=100`), listar arquivos/linhas descobertas e encerrar com `exitCode = 1` caso a cobertura fique abaixo do mínimo ou o `lcov.info` esteja ausente quando `--minimo` for exigido.
  - Atualizar `.github/workflows/pr-code-validator.yml` para executar `flutter test --coverage` seguido de `dart run tool/coverage_report.dart --minimo=100` em toda Pull Request.
- **Guardas arquiteturais permanentes em `frontend/test/architecture/isolamento_mvvm_modulos_test.dart`**:
  - Proibir permanentemente `coverage:ignore` em qualquer arquivo não gerado de `lib/`.
  - Proibir permanentemente blocos vazios `catch (_) {}` (ou `catch (...) {}`) em arquivos `test/**/*.dart`.
  - Proibir permanentemente arquivos `*_test.dart` órfãos sem módulo correspondente em `lib/` fora dos diretórios transversais canônicos (`test/architecture/`, `test/fakes/`, `test/caos/`, `test/integration/`, `test/smoke_ci/`, `test/tool/`, `test/legal/`, `test/protobuf/`).
- **Consolidação dos 16 arquivos de teste órfãos**:
  - Mesclar os 12 testes de módulo único nos seus respectivos arquivos espelhados 1:1 (`editor_croqui_test.dart`, `sync_service_test.dart`, `biblioteca_funcoes_comuns_test.dart`, `pico_functions_test.dart`, `via_functions_test.dart`, `funcoes_explorar_test.dart`, `temas_test.dart`, `main_test.dart`, `arvore_navegacao_test.dart` e `nos_pico_test.dart`) removendo os arquivos dispersos.
  - Mover as 4 suítes de integração multi-módulo para `frontend/test/integration/` (`fluxo_indice_escaladas_test.dart`, `roteamento_navegacao_test.dart`, `i18n_layout_overflow_smoke_test.dart`, `integracao_traducao_croqui_test.dart`).
- **Higiene linguística PT-BR na suíte de testes (`AGENTS.md`, Princípio I)**:
  - Traduzir os títulos de `group(...)` legados em inglês ou com `"Mock"` em `frontend/test/` para português brasileiro natural e eliminar identificadores residuais `mock*` nos arquivos tocados (`app_logger_test.dart`, `coverage_report_test.dart`, entre outros).

## Capabilities

### New Capabilities

_(Nenhuma nova capacidade de produto introduzida.)_

### Modified Capabilities

- `modularidade-mvvm-e-fidelidade-testes`: formalizar o gate automático de 100% de cobertura em Pull Requests, a proibição arquitetural permanente de `coverage:ignore` em `lib/`, de `catch (_) {}` em `test/` e de arquivos `*_test.dart` órfãos fora dos diretórios transversais canônicos.

## Impact

- `.github/workflows/pr-code-validator.yml`, `frontend/tool/coverage_report.dart` e `frontend/test/tool/coverage_report_test.dart`.
- `frontend/test/architecture/isolamento_mvvm_modulos_test.dart`.
- 16 arquivos órfãos consolidados/movidos e seus arquivos espelhados de destino em `frontend/test/`.
- Arquivos `*_test.dart` com títulos de `group(...)` legados em inglês ou terminologia `Mock`.
