# Proposal

## Why

Após erradicar mocks dinâmicos (Onda 1) e Fakes/subclasses de serviços internos (Onda 2), a suíte de testes ainda apresenta três lacunas estruturais perante os Princípios III, IV, V e VIII do `AGENTS.md`:
1. 299 linhas não cobertas em 30 arquivos de produção não gerados (`99,23%` de cobertura), incluindo uma diretiva `coverage:ignore` em `lib/navigation/analisador_rotas_deep_link.dart`, construtores privados mortos e fluxo de inicialização em `lib/main.dart` sem injeção para teste comportamental;
2. 41 blocos `catch (_) {}` vazios em `test/` — sendo 39 limpezas manuais de diretórios temporários sujeitas a falhas silenciosas no Windows e 2 testes de preenchimento artificial de cobertura sem asserções (`migracao_background_orchestrator_test.dart` e `despachante_segundo_plano_test.dart`);
3. Dependência de esperas arbitrárias (`Future.delayed`) em testes reativos (notadamente 30 ocorrências em `busca_global_test.dart`) e ausência de restauração centralizada de singletons/plataformas em `flutter_test_config.dart`.

**Governança PEA:** **Dispensa PEA** — refatoração interna de determinismo, isolamento e cobertura comportamental da suíte de testes, sem alteração de produto ou contrato externo (`AGENTS.md`, Princípio XII).

## What Changes

- **Isolamento global em `test/flutter_test_config.dart` e limpeza segura de diretórios temporários**: adicionar `tearDown` centralizado restaurando singletons e plataformas compartilhadas entre testes (`PathProviderPlatform`, `UrlLauncherPlatform`, `SharedPreferencesStorePlatform`, `AppLogger`, `TelemetryService`, `HttpOverrides`, `RemoteConfigService`, `RepositorioCadernetaLocal`, `ServicoAutenticacaoLocal`, `RepositorioInteracoesViaMemoria`, `ServicoClimaAltimetria`, `GerenciadorNotificacaoDownload`, `ControladorIdiomaApp`) e substituir todos os 39 blocos `try { dir.delete*(...) } catch (_) {}` em `test/` por `excluirDiretorioTemporarioSeguro`.
- **Erradicação de testes sem asserção (`catch (_) {}`) e eliminação de esperas arbitrárias em testes reativos**: substituir os testes com `try { ... } catch (_) {}` em `migracao_background_orchestrator_test.dart` e `despachante_segundo_plano_test.dart` por asserções comportamentais reais sobre o contrato de canal/orquestração, e eliminar as esperas `Future.delayed` em `busca_global_test.dart` (trocando para `databaseFactoryFfiNoIsolate` e sincronização determinística) e demais testes reativos críticos.
- **Fechamento integral para 100,00% de cobertura comportamental real (0 linhas descobertas)**:
  - Simplificar código morto/inalcançável pelo design (`AGENTS.md`, Princípio IV): converter `DeepLinkRouteParser` (removendo a última marcação `coverage:ignore` em `lib/`) e `FormatadorTamanho` em `abstract final class`, remover `SyncService.dispose()` vazio e simplificar ramos redundantes/inalcançáveis detectados durante o fechamento.
  - Extrair rotina injetável de inicialização (`inicializarAplicativo`) em `lib/main.dart` permitindo testar 100% do fluxo de boot real sem alterar o comportamento em produção.
  - Adicionar testes comportamentais genuínos cobrindo todos os ramos públicos restantes nos 30 arquivos abaixo de 100% (`metadados_feedback.dart`, `main.dart`, `pintor_curvas_nivel_globo.dart`, `pico_functions.dart`, `feedback_metadata_collector.dart`, `grupo.dart`, `carrossel_picos_proximos.dart`, `gerenciador_deep_links.dart` e cauda de 1–8 linhas).

## Capabilities

### New Capabilities

_(Nenhuma nova capacidade de produto introduzida.)_

### Modified Capabilities

- `modularidade-mvvm-e-fidelidade-testes`: ampliar o requisito de sincronização determinística e fidelidade para exigir restauração global entre testes (`flutter_test_config.dart`), proibição de blocos `catch (_) {}` e testes sem asserção, proibição de `coverage:ignore` em código de produção e atingimento integral de 100,00% de cobertura comportamental nas unidades não geradas de `lib/`.

## Impact

- `frontend/test/flutter_test_config.dart` e ~35 arquivos `*_test.dart` (limpeza determinística, eliminação de `catch (_) {}` e redução de `Future.delayed`).
- Pequenas refatorações de design para testabilidade/remoção de código morto em `frontend/lib/` (`main.dart`, `analisador_rotas_deep_link.dart`, `formatador_tamanho.dart`, `sync_service.dart` e ramos inalcançáveis identificados).
- Novos testes comportamentais nos arquivos `*_test.dart` espelhados correspondentes aos 30 arquivos com linhas descobertas, elevando a cobertura global de `99,23%` para `100,00%`.
