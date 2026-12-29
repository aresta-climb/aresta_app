# Design

## Context

Veja `proposal.md` para motivação e inventário das 299 linhas descobertas (30 arquivos) e 41 blocos `catch (_) {}` remanescentes na suíte após a Onda 2.

## Goals / Non-Goals

**Goals:**
- Garantir restauração determinística global de singletons e plataformas em `frontend/test/flutter_test_config.dart`.
- Zerar os 41 blocos `catch (_) {}` em `frontend/test/` (39 substituições por `excluirDiretorioTemporarioSeguro` e 2 substituições de testes sem asserção por testes comportamentais de contrato real).
- Remover as 30 esperas arbitrárias `Future.delayed` em `busca_global_test.dart` (migrando para `databaseFactoryFfiNoIsolate` e sincronização por condição determinística).
- Atingir exatamente `100,00%` de cobertura comportamental em todos os arquivos não gerados de `frontend/lib/`, removendo a última diretiva `coverage:ignore` em `lib/`.

**Non-Goals:**
- Ativar o gate de CI `--minimo=100` em `.github/workflows/pr-code-validator.yml`, adicionar guardas arquiteturais extras de `coverage:ignore`/`catch (_) {}`, consolidar arquivos de teste órfãos ou higienizar nomes legados em inglês — tudo reservado para a **Onda 4**.

## Decisions

1. **Restauração global centralizada em `flutter_test_config.dart`:**
   - Captura as instâncias originais de `PathProviderPlatform`, `UrlLauncherPlatform`, `SharedPreferencesStorePlatform` e `HttpOverrides.current` antes de cada teste e restaura no `tearDown` global junto aos resets dos singletons internos (`AppLogger.resetForTesting()`, `TelemetryService.resetForTesting()`, `RemoteConfigService.resetForTesting()`, `RepositorioCadernetaLocal.resetarParaTestes()`, `ServicoAutenticacaoLocal.resetarParaTestes()`, `RepositorioInteracoesViaMemoria.resetarParaTestes()`, `ServicoClimaAltimetria.resetarParaTestes()`, `GerenciadorNotificacaoDownload.instancia = null`, `ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria()`).
   - *Alternativa descartada:* manter resets ad-hoc duplicados em cada arquivo (propenso a esquecimentos e vazamento entre testes).
2. **Resolução de cobertura pelo design (`AGENTS.md`, Princípio IV):**
   - Classes puramente estáticas (`DeepLinkRouteParser`, `FormatadorTamanho`) viram `abstract final class`, eliminando construtores privados inalcançáveis e removendo o único `// coverage:ignore-start/end` do projeto.
   - `SyncService.dispose()` vazio sem efeito observável é removido (ou substituído apenas onde haja recursos reais a liberar).
   - `main.dart` extrai `Future<void> inicializarAplicativo(...)` com parâmetros opcionais de injeção de fronteiras externas (`workmanager`, `executarApp`, `inicializarFirebase`, `carregarTema`, `obterPreferencias`, `detectarRoboLoja`, `obterMetadadosCommit`, `executarComSentry`, etc.), mantendo `void main() => inicializarAplicativo();` como linha única trivial (e testando 100% do fluxo de boot real sem rede ou plugins nativos).
   - Em `feedback_metadata_collector.dart`, onde ramos `Platform.isAndroid` / `Platform.isIOS` são mutuamente exclusivos no mesmo SO hospedeiro, injetar `TargetPlatform? plataformaOverride` (ou `bool Function()? ehAndroidOverride` / `ehIosOverride` / `DeviceInfoPlugin` via função de coleta) ou simplificar a bifurcação para manter 100% testável em Windows/Linux CI.
3. **Limpeza determinística de diretórios temporários:**
   - Reutilizar `excluirDiretorioTemporarioSeguro` de `frontend/test/fakes/path_provider_platform_fake.dart` em todos os `tearDown` que hoje usam `try { dir.deleteSync(recursive: true); } catch (_) {}`.
4. **Determinismo em `busca_global_test.dart`:**
   - Trocar `databaseFactoryFfi` por `databaseFactoryFfiNoIsolate` (evitando latência de isolate separado sob `FakeAsync`) e usar helper determinístico baseado em condição de tela/estado (`aguardarCondicaoWidget`) em vez de `Future.delayed(80ms)` cegos.

## Risks / Trade-offs

- **Risco:** `tearDown` global em `flutter_test_config.dart` executar antes ou depois de `tearDown` local de um arquivo que espere manter algo em `setUpAll` → **Mitigação:** validar cuidadosamente `setUpAll` vs `setUp`/`tearDown` rodando toda a suíte integral (`flutter test`) logo após atualizar `flutter_test_config.dart` e preservando `AppLinksPlatformFake`/`TestFlutterSecureStoragePlatform` configurados no escopo global.
- **Risco:** `main.dart` próximo ao teto de 650 linhas (atualmente 638 linhas) → **Mitigação:** manter `main.dart` estritamente `<= 650` linhas (extrair helper de boot para `inicializacao_app.dart` se necessário, mantendo 100% de cobertura e `isolamento_mvvm_modulos_test.dart` verde).
