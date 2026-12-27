# Proposal

## Why

Após a Onda 1 centralizar 100% das fronteiras externas em `test/fakes/*_fake.dart`, a suíte de testes ainda contém **35+ subclasses/stubs inline de serviços internos** (`11× SyncService`, `8× RemoteConfigService`, `6× DatasetRepository`, `3× LocalizadorGpsUsuario`, `2× ServicoClimaAltimetria`, `2× RepositorioCatalogo`, `2× EditorDeCroqui`, `SyncStorage`, `ServicoMalhaViariaOffline`, `ServicoCroquiOnline`, `SubmitFeedbackUseCase`) e bibliotecas que reimplementam lógica de domínio interna em vez de usar instâncias reais (`ServicoAutenticacaoFake` com 360 linhas + 5 subclasses inline, `RepositorioInteracoesViaFake` com 379 linhas e `GerenciadorNotificacaoDownloadFake`), além dos últimos 7 usos de `extends Fake` fora de `test/fakes/*_fake.dart`.

Esta é a **Onda 2** do plano de 4 ondas (**Dispensa PEA** pelo Princípio XII do `AGENTS.md`: refatoração técnica interna de testes e fábricas de composição sem alterar produto ou contratos externos).

## What Changes

- Criar a biblioteca central **`frontend/test/fakes/fabrica_servicos_reais_teste.dart`** (+ **`fabrica_servicos_reais_teste_test.dart`**) fornecendo fábricas reutilizáveis que montam **instâncias reais de todos os serviços internos** acopladas exclusivamente a Fakes de fronteira (`test/fakes/*_fake.dart`), incluindo:
  - `criarRemoteConfigRealTeste` (`RemoteConfigService` real + `FirebaseRemoteConfigFake`);
  - `criarSyncEDatasetReaisTeste` (`EditorDeCroqui`, `RepositorioCatalogo`, `DatasetRepository`, `SyncService` reais + `PathProviderPlatformFake` + `ClienteHttpFake` + `sqflite_common_ffi`);
  - `criarAutenticacaoRealTeste` (`ServicoAutenticacaoLocal` real + `ClienteHttpFake` com `BackendAuthHttpFake` determinístico + `ArmazenamentoSeguroSessaoFake` + `ClienteCadenasFake` + `AutenticadorNativoFake`);
  - `criarInteracoesViaRealTeste` (`RepositorioInteracoesViaMemoria` real + `ClienteInteracoesComunidadeFake` + `SharedPreferences`);
  - `criarClimaRealTeste` (`ServicoClimaAltimetria` real + `ClienteClimaAltimetriaFake` + `ArmazenamentoClimaMemoriaFake`);
  - `criarLocalizadorGpsRealTeste` (`LocalizadorGpsUsuario` real + `GeolocatorPlatformFake`);
  - `criarNotificacaoDownloadRealTeste` (`GerenciadorNotificacaoDownload` real + `PluginNotificacoesLocaisFake`);
  - `criarMalhaViariaRealTeste` (`ServicoMalhaViariaOffline` real + `FonteMalhaViariaFake`).
- Consolidar os Fakes de fronteira restantes (`armazenamento_seguro_sessao_fake.dart`, `cliente_cadenas_supabase_fake.dart`, `cliente_interacoes_comunidade_supabase_fake.dart`, `leitor_comunidade_dinamica_fake.dart`) em `frontend/test/fakes/` e adicionar `fonte_malha_viaria_fake.dart` e `provedor_imagem_teste_fake.dart` (+ respectivos `*_fake_test.dart`).
- Migrar todos os consumidores de `ServicoAutenticacaoFake` (22 arquivos + 5 subclasses inline), `RepositorioInteracoesViaFake` (15 arquivos) e `GerenciadorNotificacaoDownloadFake` (3 arquivos + 2 subclasses inline) para instâncias reais via `fabrica_servicos_reais_teste.dart`, removendo definitivamente os 3 Fakes de serviço interno.
- Migrar todas as subclasses/fakes inline de `RemoteConfigService`, `SyncService`, `DatasetRepository`, `LocalizadorGpsUsuario`, `ServicoClimaAltimetria`, `RepositorioCatalogo`, `EditorDeCroqui`, `SyncStorage`, `ServicoMalhaViariaOffline`, `ServicoCroquiOnline` e `SubmitFeedbackUseCase` para instâncias reais apoiadas em Fakes de fronteira.
- Remover nomenclatura residual de mock em código de produção (`SyncService.mockIsolateSpawn` → `executorIsolateDownload`; `ClienteHttpAresta.paraTestes(http.Client clienteFake)`).
- Endurecer `frontend/test/architecture/isolamento_mvvm_modulos_test.dart` para proibir permanentemente **qualquer** `extends Fake` fora de `test/fakes/*_fake.dart`, **qualquer** `*_fake.dart` fora de `test/fakes/`, e **qualquer** subclasse/implementação inline de serviços internos (`lib/services/` e `lib/application_managers/`) em `*_test.dart`.

## Capabilities

### New Capabilities

_(Nenhuma nova capacidade de produto.)_

### Modified Capabilities

- `modularidade-mvvm-e-fidelidade-testes`: Ampliar o requisito de fidelidade de testes para vedar integralmente `extends Fake` fora de `test/fakes/*_fake.dart`, exigir que todas as bibliotecas `*_fake.dart` residam em `test/fakes/` e proibir subclasses/fakes de serviços internos do projeto em favor de instâncias reais montadas sobre Fakes de fronteira.

## Impact

- **Código de produção (`frontend/lib/`)**: renomeação interna `@visibleForTesting` (`mockIsolateSpawn` → `executorIsolateDownload`, parâmetro `clienteMock` → `clienteFake`) e eventual abertura de DI limpa onde necessária para injetar fronteira externa sem quebrar encapsulamento; zero mudança de comportamento de produto.
- **Suíte de testes (`frontend/test/`)**: criação de `fabrica_servicos_reais_teste.dart`, eliminação dos 3 Fakes de serviço interno (~850 linhas duplicadas) e de todas as ~35 subclasses inline de serviços internos, e endurecimento do guarda em CI.
