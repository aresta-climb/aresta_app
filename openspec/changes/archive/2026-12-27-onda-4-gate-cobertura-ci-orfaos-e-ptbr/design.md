# Design

## Context

Com a conclusão da Onda 3 (`100,00%` de cobertura em `38.733 / 38.733` linhas não geradas, 0 `coverage:ignore` em `lib/` e 0 `catch (_) {}` em `test/`), a Onda 4 transforma essas garantias em portões automatizados permanentes no CI e na suíte de arquitetura, além de encerrar a dívida organizacional (16 testes órfãos) e linguística (títulos de `group(...)` legados em inglês ou com `"Mock"`). Ver `proposal.md` para motivação completa.

## Goals / Non-Goals

**Goals:**
- Estender `frontend/tool/coverage_report.dart` com filtro consistente de arquivos gerados (`aresta_api/`, `.g.dart`, `firebase_options.dart`) e flag `--minimo=<num>` que retorna status e falha o processo (`exitCode = 1`) quando a cobertura ficar abaixo do mínimo ou o `lcov.info` estiver ausente.
- Ativar `flutter test --coverage` + `dart run tool/coverage_report.dart --minimo=100` em `.github/workflows/pr-code-validator.yml`.
- Endurecer `frontend/test/architecture/isolamento_mvvm_modulos_test.dart` com guardas permanentes contra `coverage:ignore` em `lib/` não gerado, `catch (...) {}` vazio em `test/` e arquivos `*_test.dart` órfãos fora dos diretórios transversais canônicos.
- Consolidar os 12 testes órfãos de módulo único em seus arquivos espelhados 1:1 e mover as 4 suítes de integração multi-módulo para `frontend/test/integration/`.
- Traduzir para PT-BR os ~40 títulos de `group(...)` legados em inglês ou com `"Mock"` e eliminar identificadores residuais `mock*` em `app_logger_test.dart` e `coverage_report_test.dart`.

**Non-Goals:**
- Não alterar comportamento de produto em `frontend/lib/`.
- Não reescrever nomes individuais de centenas de `test()` legados fora dos `group(...)` alvo e arquivos consolidados, mantendo o diff focado e revisável.
- Não impor limite de 650 linhas sobre arquivos de teste (`test/`), que legitimamente agregam cenários comportamentais de um módulo.

## Decisions

1. **Alinhamento de exclusões de código gerado entre `coverage_report.dart` e `isolamento_mvvm_modulos_test.dart`**:
   - Ambos passam a ignorar exatamente `lib/aresta_api/`, `*.g.dart` e `firebase_options.dart`, normalizando separadores `/` e `\` (Windows/Linux CI).
   - `generateReport` passa a retornar um registro tipado (`({bool arquivoEncontrado, int linhasEncontradas, int linhasCobertas, double percentual, List<({String arquivo, List<int> linhasDescobertas})> arquivosDescobertos})`) para permitir testes unitários 100% comportamentais sem depender apenas de `exitCode` do processo.
   - Em `main(List<String> args)`, `--minimo=<valor>` (aceitando também `--lcov=<caminho>` e `--html=<caminho>` opcionais para testes CLI) valida o percentual obtido e define `exitCode = 1` caso `!resultado.arquivoEncontrado || resultado.percentual < minimo` (ou `linhasDescobertas.isNotEmpty` quando `minimo >= 100`).
2. **Taxonomia canônica para diretórios transversais em `frontend/test/`**:
   - Todo arquivo `*_test.dart` fora de `test/architecture/`, `test/fakes/`, `test/caos/`, `test/integration/`, `test/smoke_ci/`, `test/tool/`, `test/legal/` e `test/protobuf/` DEVE mapear 1:1 para um arquivo `.dart` existente em `frontend/lib/`.
   - Dos 16 órfãos atuais:
     - 12 pertencem a um único módulo em `lib/` e serão fundidos diretamente no `*_test.dart` espelhado correspondente:
       - `test/services/experimental_mode_test.dart` → `test/services/editor_croqui_test.dart`
       - `test/services/sync_status_timer_test.dart` → `test/services/http/sync_service_test.dart`
       - `test/view/function_library/fuzzy_search_test.dart` → `test/view/function_library/biblioteca_funcoes_comuns_test.dart`
       - `test/view/function_library/pico_functions_widget_test.dart` e `pico_search_online_test.dart` → `test/view/function_library/pico_functions_test.dart`
       - `test/view/function_library/via_functions_widget_test.dart` → `test/view/function_library/via_functions_test.dart`
       - `test/widgets/crag_list_item_test.dart` → `test/view/function_library/funcoes_explorar_test.dart`
       - `test/widgets/temas_botoes_test.dart` → `test/theme/temas_test.dart`
       - `test/widgets/widget_test.dart` → `test/main_test.dart`
       - `test/navigation/navigation_test.dart` → `test/navigation/arvore_navegacao_test.dart`
       - `test/navigation/arvore/indice_escaladas_node_test.dart` e `setores_node_test.dart` → `test/navigation/arvore/nos_pico_test.dart`
     - 4 são jornadas transversais multi-módulo e serão movidos para `test/integration/`:
       - `test/navigation/fluxo_indice_escaladas_test.dart` → `test/integration/fluxo_indice_escaladas_test.dart`
       - `test/navigation/navigation_routing_test.dart` → `test/integration/roteamento_navegacao_test.dart`
       - `test/widgets/i18n_layout_overflow_smoke_test.dart` → `test/integration/i18n_layout_overflow_smoke_test.dart`
       - `test/widgets/traducao/integracao_traducao_croqui_test.dart` → `test/integration/integracao_traducao_croqui_test.dart`
3. **Execução no Ubuntu CI (`pr-code-validator.yml`)**:
   - `flutter test --coverage` no Ubuntu gera `coverage/lcov.info` com separador `/`; `dart run tool/coverage_report.dart --minimo=100` lê `coverage/lcov.info`, imprime o resumo (e eventuais linhas faltantes) e encerra com código `0` somente se 100% das linhas não geradas estiverem cobertas.

## Risks / Trade-offs

- **Risco**: Conflitos de nomes auxiliares (`_criar*`, `setUp`) ao fundir dois arquivos de teste no mesmo arquivo espelhado → **Mitigação**: encapsular cada bloco migrado em seu próprio `group(...)` isolado com `setUp`/`tearDown` locais, mantendo cobertura e zero regressão.
- **Risco**: Imports relativos (`../fakes/...`) quebrarem ao mover as 4 suítes de integração para `test/integration/` → **Mitigação**: ajustar os caminhos relativos para `../fakes/...` e validar imediatamente com `flutter analyze --fatal-infos --fatal-warnings` e `flutter test test/integration/`.
- **Risco**: `pr-code-validator.yml` aumentar o tempo de CI com `--coverage` → **Mitigação**: a suíte completa com `--coverage` já leva ~2 minutos (bem abaixo do `timeout-minutes: 20`).
