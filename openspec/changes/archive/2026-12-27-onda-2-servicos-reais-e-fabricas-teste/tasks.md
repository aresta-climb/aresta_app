# Tasks

## 1. Consolidação de Fakes de Fronteira e Fábricas de Serviços Reais (`test/fakes/`)

- [x] 1.1 Mover `armazenamento_seguro_sessao_fake.dart`, `cliente_cadenas_supabase_fake.dart`, `cliente_interacoes_comunidade_supabase_fake.dart` e `leitor_comunidade_dinamica_fake.dart` (+ respectivos `*_fake_test.dart`) para `test/fakes/` atualizando todos os imports, e criar `fonte_malha_viaria_fake.dart`, `provedor_imagem_teste_fake.dart` e `backend_auth_http_fake.dart` (+ `*_fake_test.dart`), verificando `flutter test test/fakes/`
- [x] 1.2 Evoluir `google_maps_platform_fake.dart`, `cliente_clima_altimetria_fake.dart` (`ArmazenamentoClimaMemoriaFake`) e `plugin_notificacoes_locais_fake.dart` com os ganchos determinísticos de fronteira necessários (erro em `animateCamera`, erro/contagem em armazenamento de clima, bloqueador `Completer` de permissão/show), verificando `flutter test test/fakes/`
- [x] 1.3 Criar `test/fakes/fabrica_servicos_reais_teste.dart` (+ `fabrica_servicos_reais_teste_test.dart`) fornecendo fábricas de instâncias reais acopladas exclusivamente a Fakes de fronteira para `RemoteConfigService`, `SyncService`/`DatasetRepository`, `ServicoAutenticacaoLocal`, `RepositorioInteracoesViaMemoria`, `ServicoClimaAltimetria`, `LocalizadorGpsUsuario`, `GerenciadorNotificacaoDownload` e `ServicoMalhaViariaOffline`, verificando `flutter test test/fakes/`

## 2. Eliminação dos Fakes de Serviços Internos e Migração de Consumidores

- [x] 2.1 Migrar todos os 8 `FakeRemoteConfigService` inline (`main_test.dart`, `comunidade_test.dart`, `sobre_time_test.dart`, `sync_service_test.dart`, `verificador_versao_app_view_model_test.dart`, `modal_beta_aberto_test.dart`, `verificador_versao_app_test.dart`, `widget_test.dart`) para `criarRemoteConfigRealTeste`, verificando os testes afetados com `flutter test`
- [x] 2.2 Migrar todos os consumidores de `RepositorioInteracoesViaFake` (15 arquivos) e `GerenciadorNotificacaoDownloadFake` (+ 2 subclasses inline) para `criarInteracoesViaRealTeste` e `criarNotificacaoDownloadRealTeste`, removendo `repositorio_interacoes_via_fake*.dart` e `gerenciador_notificacao_download_fake*.dart` e verificando com `flutter test`
- [x] 2.3 Migrar todos os consumidores de `ServicoAutenticacaoFake` (22 arquivos + 5 subclasses inline + `_ServicoAutenticacaoComLatenciaUpload`) para `criarAutenticacaoRealTeste` com `ServicoAutenticacaoLocal` real + `BackendAuthHttpFake`, removendo `servico_autenticacao_fake*.dart` e verificando com `flutter test`

## 3. Eliminação de Subclasses Inline de `SyncService`, `DatasetRepository` e Demais Serviços Internos

- [x] 3.1 Migrar todas as subclasses inline de `SyncService` (11 classes) e `DatasetRepository` (6 classes) para instâncias reais via `criarSyncEDatasetReaisTeste` + `ClienteHttpFake`/`PathProviderPlatformFake`/`RemoteConfigService` real, verificando os arquivos afetados com `flutter test`
- [x] 3.2 Migrar as subclasses inline restantes (`LocalizadorGpsUsuario`, `ServicoClimaAltimetria`, `RepositorioCatalogo`, `EditorDeCroqui`, `SyncStorage`, `ServicoMalhaViariaOffline`, `ServicoCroquiOnline`, `SubmitFeedbackUseCase`, `_GoogleMapsPlatformFalhaCamera`, `_ArmazenamentoContado`, `_ProvedorImagemTesteSincrono`, `ProvedorImagemComFalha`), renomear `mockIsolateSpawn` → `executorIsolateDownload` e `clienteMock` → `clienteFake` em `lib/`, verificando os arquivos afetados com `flutter test`

## 4. Guarda Arquitetural Permanente e Validação Completa

- [x] 4.1 Endurecer `test/architecture/isolamento_mvvm_modulos_test.dart` para proibir permanentemente `extends Fake` fora de `test/fakes/*_fake.dart`, qualquer `*_fake.dart` fora de `test/fakes/` e qualquer subclasse/implementação inline de serviços internos (`lib/services/` e `lib/application_managers/`) em `*_test.dart`, verificando `flutter test test/architecture/`
- [x] 4.2 Executar `flutter analyze --fatal-infos --fatal-warnings` e a suíte integral `flutter test` em `frontend/` confirmando zero alertas e 100% de aprovação

## Workflow follow-up

- Sincronizar delta spec em `openspec/specs/modularidade-mvvm-e-fidelidade-testes/spec.md`, validar com `openspec validate --specs` e arquivar a mudança `onda-2-servicos-reais-e-fabricas-teste`.
- Commitar com DCO (`git commit -s`), enviar branch `refactor/testes-onda-2-servicos-reais` e abrir PR 2 empilhada sobre `refactor/testes-onda-1-fakes-fronteira`.
