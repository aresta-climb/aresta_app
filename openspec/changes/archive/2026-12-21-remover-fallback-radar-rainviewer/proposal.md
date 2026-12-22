# Proposal: Remover Fallback Legado `radar_rainviewer` e Sincronizar `aresta_api` (`PEA-0017` Fase 2)

## Governança PEA

- **PEA Aprovada:** `PEA-0017` (Fase 2 — corte limpo pós-migração para `dinamico.arestaclimb.com/v1/indice.binarypb`) e `PEA-0015` (Etapa 2).
- **Pré-requisito cumprido:** `aresta_api` PR #33 (`clima.yaml` `v2.0.0`) e `aresta_backend` PR #42/#43 (unificação canônica `rainviewer`/`cemaden` e remoção de `estado_clima_picos`).

## Why

O backend agora emite exclusivamente as chaves canônicas `rainviewer` e `cemaden` no `IndiceDinamico`, e não há usuários em produção com builds pré-PEA-0017. Conforme o Princípio VIII (corte limpo, proibição de fallbacks legados), devemos remover o fallback `?? saudeFontes['radar_rainviewer']` em `EstadoObservabilidadeClimaMapa.avaliar` e atualizar o submódulo `frontend/lib/aresta_api` para o contrato `v2.0.0` sem `estado_clima_picos`.

## What Changes

1. Atualizar submódulo `frontend/lib/aresta_api` para `b4de1e2` (`clima.yaml` `v2.0.0`).
2. Remover o fallback `?? saudeFontes['radar_rainviewer']` em `frontend/lib/data/modelos/modelos_clima_pico.dart`, lendo exclusivamente a chave canônica `rainviewer`.
3. Atualizar `modelos_clima_pico_test.dart` e reforçar `campos_clima_depreciados_test.dart` para impedir regressões de `radar_rainviewer` / `cemaden_pluviometros` em `lib/`.
4. Atualizar a especificação `transporte-indice-dinamico-r2`.

## Capabilities

### Modified Capabilities
- `transporte-indice-dinamico-r2`: remove o fallback legado para `radar_rainviewer` em `EstadoObservabilidadeClimaMapa.avaliar`.

## Impact

- `frontend/lib/aresta_api`
- `frontend/lib/data/modelos/modelos_clima_pico.dart`
- `frontend/test/data/modelos/modelos_clima_pico_test.dart`
- `frontend/test/architecture/campos_clima_depreciados_test.dart`
