# Design: Remoção do Fallback Legado `radar_rainviewer` (`PEA-0017` Fase 2)

## Context

`EstadoObservabilidadeClimaMapa.avaliar` mantinha `saudeFontes['rainviewer'] ?? saudeFontes['radar_rainviewer']` apenas durante a transição para a PEA-0017. Com o backend unificado em `rainviewer`/`cemaden` e a remoção de `estado_clima_picos`, esse fallback tornou-se código morto.

## Decisions

1. Ler exclusivamente `saudeFontes['rainviewer']` em `EstadoObservabilidadeClimaMapa.avaliar`.
2. Incluir `radar_rainviewer` e `cemaden_pluviometros` nos padrões proibidos de `campos_clima_depreciados_test.dart` para blindar o app contra regressão de chaves legadas.
3. Atualizar `frontend/lib/aresta_api` para o commit pós-PR #33 (`clima.yaml` `v2.0.0`).
