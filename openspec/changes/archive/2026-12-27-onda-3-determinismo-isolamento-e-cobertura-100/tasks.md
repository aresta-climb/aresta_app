# Tasks

## 1. Isolamento Global, Limpeza Determinística e Fim dos `catch (_) {}` em `test/`

- [x] 1.1 Evoluir `frontend/test/flutter_test_config.dart` com restauração centralizada de singletons e plataformas compartilhadas entre testes (`PathProviderPlatform`, `UrlLauncherPlatform`, `SharedPreferencesStorePlatform`, `HttpOverrides`, `AppLogger`, `TelemetryService`, `RemoteConfigService`, `RepositorioCadernetaLocal`, `ServicoAutenticacaoLocal`, `RepositorioInteracoesViaMemoria`, `ServicoClimaAltimetria`, `GerenciadorNotificacaoDownload` e `ControladorIdiomaApp`), validando com `flutter test test/fakes/ test/architecture/`
- [x] 1.2 Substituir todos os 39 blocos `try { dir.delete*(...) } catch (_) {}` nos arquivos `*_test.dart` por `excluirDiretorioTemporarioSeguro` e substituir os 2 testes sem asserção em `migracao_background_orchestrator_test.dart` e `despachante_segundo_plano_test.dart` por testes comportamentais reais sem `catch (_) {}`, verificando que restam 0 ocorrências de `catch (_) {}` em `test/` e executando os testes alterados
- [x] 1.3 Eliminar as esperas arbitrárias `Future.delayed` em `frontend/test/widgets/busca_global_test.dart` migrando para `databaseFactoryFfiNoIsolate` e sincronização determinística por condição, verificando `flutter test test/widgets/busca_global_test.dart`

## 2. Cobertura Comportamental 100% nos Maiores Déficits (`metadados_feedback`, `main`, `pintor_curvas_nivel_globo`, `pico_functions`, `feedback_metadata_collector`, `grupo`, `carrossel_picos_proximos`, `gerenciador_deep_links`)

- [x] 2.1 Cobrir 100% de `metadados_feedback.dart`, `pintor_curvas_nivel_globo.dart` e `feedback_metadata_collector.dart` (simplificando bifurcações de SO inalcançáveis pelo design e testando `==`/`hashCode`/`copyWith`, rótulos LOD > 3.05 e caminhos de erro/dispositivo), verificando os testes espelhados com `flutter test`
- [x] 2.2 Extrair/injetar inicialização testável de `lib/main.dart` (mantendo `<= 650` linhas) e cobrir 100% de `main.dart`, `pico_functions.dart`, `grupo.dart`, `carrossel_picos_proximos.dart` e `gerenciador_deep_links.dart` com testes comportamentais reais, verificando os testes espelhados com `flutter test`

## 3. Fechamento da Cauda de Cobertura (Demais 22 Arquivos e Remoção de `coverage:ignore`)

- [x] 3.1 Converter `DeepLinkRouteParser` (removendo o último `coverage:ignore` em `lib/`) e `FormatadorTamanho` em `abstract final class`, remover `SyncService.dispose()` vazio e fechar 100% de cobertura nos arquivos de utilitários, modelos e serviços restantes (`filtro_grau_escalada`, `consolidador_modalidades`, `estatisticas_pico`, `conjunto_dados_croqui`, `gerenciador_prioridade_picos`, `resumo_pico`, `configuracao_editor`, `catalogo_vias_caderneta`, `feedback_local_repository`, `sync_service`, `executor_isolate_download_croqui`), verificando com `flutter test`
- [x] 3.2 Fechar 100% de cobertura nos arquivos de ViewModels, páginas e UI restantes (`conta_exclusao_agendada_view_model`, `orquestrador_sincronizacao_abertura_view_model`, `mapa_pico_view_model`, `biblioteca_funcoes_comuns`, `funcoes_configuracoes`, `comunidade_functions`, `construtor_feedback_usuario`, `tela_migracao_banco`, `botao_voltar_com_retorno_inicio`, `setor`), verificando com `flutter test`

## 4. Verificação Integral de 100,00% de Cobertura e Zero Alertas

- [x] 4.1 Executar `flutter analyze --fatal-infos --fatal-warnings`, `flutter test --coverage` e auditoria sobre `coverage/lcov.info` confirmando `100,00%` de cobertura de linhas não geradas (`0` linhas descobertas), `0` diretivas `coverage:ignore` em `lib/` e `0` blocos `catch (_) {}` em `test/`

## Workflow follow-up

- Sincronizar delta spec em `openspec/specs/modularidade-mvvm-e-fidelidade-testes/spec.md`, validar com `openspec validate --specs` e arquivar a mudança `onda-3-determinismo-isolamento-e-cobertura-100`.
- Commitar com DCO (`git commit -s`), enviar branch `refactor/testes-onda-3-determinismo-cobertura-100` e abrir PR 3 empilhada sobre `refactor/testes-onda-2-servicos-reais`.
