# Tasks: Tradução Offline-First de Croquis no App (PEA-0023 — Fase 2)

- [x] Atualizar submódulo `frontend/lib/aresta_api` para `23103d0` (PR `aresta_api#34` com BCP 47 e remoção de `ResumoCroqui.resumo`/`descricao`)
- [x] Executar corte limpo de `ResumoCroqui.resumo`/`descricao` e ativar guarda `contratos_protobuf_deprecados_test.dart`
- [x] Implementar `CamposTraducaoCroqui`, `ResolvedorTraducaoCroqui` (BCP 47 + `Isolate.run`), `GerenciadorTraducaoCroqui` e `ServicoCroquiOnline.carregarPacoteTraducaoRemoto`
- [x] Corrigir recuperação em `SyncIsolate` para sincronização íntegra dos pacotes `traducoes/<tagBcp47>.binarypb`
- [x] Adicionar namespace `traducao_croqui.i18n.yaml` nos 9 locales (`pt-BR`..`ar`), regenerar `slang` e integrar `SeloTransparenciaTraducao` em Via, Setor, Grupo, Mapa Interativo, Subpáginas do Pico e modais `TextNode`
- [x] Validar `flutter analyze --fatal-infos --fatal-warnings`, 100% de cobertura LCOV nos módulos novos e suíte completa `flutter test`
