# Proposal

## Why

Ao rejeitar `v1/indice.binarypb` devido a `chuva_min_mm = -0.12` emitido pelo modelo `open_meteo_ecmwf_aifs` (Issues `#103` / `ARESTA-APP-Y` e `#106` / `ARESTA-APP-Z`), `DecodificadorIndiceDinamico._validarResumoDiaPrevisao` lançou uma `FormatException` genérica sem informar `pico_id`, `data_local`, campo ou valor violado — atrasando a identificação da causa raiz no Sentry. Além disso, `_validarSeriePrevisao` em `PrevisaoPicoDetalhada` checava apenas `isInfinite` e `codigo_wmo`, deixando passar valores fisicamente inválidos (como `chuva_mm: -0.02` em 4 picos) em assimetria com `ResumoDiaPrevisao`.

> **Governança PEA:** **Dispensa PEA** — correção técnica (bugfix ligado às issues `#103` e `#106` / Sentry `ARESTA-APP-Y` e `ARESTA-APP-Z`) que melhora observabilidade de erro e alinha a validação Fail-Fast já prevista na especificação `transporte-indice-dinamico-r2`, sem alterar contratos públicos nem comportamento de produto.

## What Changes

- Enriquecer as mensagens de `FormatException` em `DecodificadorPrevisaoDinamica` (delegado por `DecodificadorIndiceDinamico`) para `ResumoDiaPrevisao` e `SeriePrevisaoFonte` com contexto diagnóstico estruturado (`pico`, `data`/`fonte`, `campo` e `valor`), evitando padrões que possam ser confundidos com código HTTP por `AppLogger.gerarFingerprintFalhaSync`.
- Alinhar a validação de `SeriePrevisaoFonte` (em `PrevisaoPicoDetalhada`) às invariantes físicas do contrato, rejeitando sob Fail-Fast valores finitos fora de faixa (`chuva_mm`, `vento_kmh`, `rajada_kmh`, `radiacao_solar_wm2`, `indice_uv`, `indice_uv_ceu_limpo` `< 0`; `umidade_pct`, `prob_chuva_pct`, `neblina_pct` fora de `0..100`; `vento_dir_graus` fora de `0..360`), preservando `NaN` como ausência honesta.
- Extrair a validação de previsão (`DecodificadorPrevisaoDinamica`) em biblioteca modular simétrica a `DecodificadorComunidadeDinamica`, mantendo `decodificador_indice_dinamico.dart` dentro do teto arquitetural (`<= 650` linhas) e preservando integralmente a política Fail-Fast sem degradação silenciosa na decodificação de `v1/indice.binarypb` (Princípio VIII).
- Atualizar `frontend/lib/services/README.md` e cobrir todos os novos fluxos em TDD com 100% de cobertura comportamental em `decodificador_previsao_dinamica_test.dart` e `decodificador_indice_dinamico_test.dart`.

## Capabilities

### New Capabilities
- *(nenhuma)*

### Modified Capabilities
- `transporte-indice-dinamico-r2`: enriquece o diagnóstico contextual das rejeições Fail-Fast em `ResumoDiaPrevisao`/`SeriePrevisaoFonte` e alinha a validação física de `PrevisaoPicoDetalhada` em `Isolate.run`.

## Impact

- `frontend/lib/services/clima/decodificador_indice_dinamico.dart`.
- `frontend/lib/services/clima/decodificador_previsao_dinamica.dart`.
- `frontend/test/services/clima/decodificador_indice_dinamico_test.dart`.
- `frontend/test/services/clima/decodificador_previsao_dinamica_test.dart`.
- `frontend/lib/services/README.md`.
- Ordem de entrega: mesclar e implantar primeiro o PR de sanitização e guarda no `aresta_backend`, confirmar a cura dos artefatos no R2 público e então mesclar este PR no `aresta_app` (encerrando `#103` e `#106`).
