# Tasks

## 1. Diagnóstico Contextual e Paridade Física no Decodificador

- [x] 1.1 Escrever testes TDD em `frontend/test/services/clima/decodificador_indice_dinamico_test.dart` (Red) verificando: (a) contexto diagnóstico (`pico`, `data`, `campo`, `valor`) nas `FormatException` de `ResumoDiaPrevisao` sem disparar falso código HTTP em `AppLogger.gerarFingerprintFalhaSync`, (b) rejeição Fail-Fast com contexto (`pico`, `fonte`, `campo`, `valor`) em `SeriePrevisaoFonte` para `chuva_mm`, `vento_kmh`, `rajada_kmh`, `radiacao_solar_wm2`, `indice_uv`, `indice_uv_ceu_limpo` `< 0`, percentuais (`umidade_pct`, `prob_chuva_pct`, `neblina_pct`) fora de `0..100` e `vento_dir_graus` fora de `0..360`, preservando `NaN` e temperaturas negativas; confirmar falha inicial com `flutter test`.
- [x] 1.2 Implementar o diagnóstico contextual e a validação física em `frontend/lib/services/clima/decodificador_previsao_dinamica.dart` (com teste espelhado 1:1 `frontend/test/services/clima/decodificador_previsao_dinamica_test.dart`) e integrá-lo em `frontend/lib/services/clima/decodificador_indice_dinamico.dart` (Green + Refactor), mantendo validação Fail-Fast estrita em `Isolate.run`.
- [x] 1.3 Atualizar `frontend/lib/services/README.md` refletindo a paridade física e o diagnóstico contextual de `DecodificadorPrevisaoDinamica` / `DecodificadorIndiceDinamico`.

## 2. Verificação Integral e Cobertura

- [x] 2.1 Executar `flutter analyze --fatal-infos --fatal-warnings`, `flutter test --coverage` em `frontend/` e verificar 100% de cobertura comportamental em `decodificador_previsao_dinamica.dart` e `decodificador_indice_dinamico.dart`, além de zero regressões na suíte completa.

## Workflow follow-up

- Arquivar a mudança OpenSpec (`openspec-archive-change`), sincronizando o delta em `openspec/specs/transporte-indice-dinamico-r2/spec.md`.
- Commitar com DCO (`git commit -s`), abrir PR com `Dispensa PEA` referenciando `Fixes #103` e `Fixes #106`, aguardar CI verde e mesclar somente após a cura confirmada do `aresta_backend` em `dinamico.arestaclimb.com`.
