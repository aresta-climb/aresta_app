## 1. Primitivas Compartilhadas por Composição (`services/http/`)

- [x] 1.1 Tornar `SyncStorage.writeLocalIndice` e `SyncStorage.writeETag` atômicos via `.tmp` exclusivo + `flush: true` + `rename` com testes em `sync_armazenamento_test.dart`.
- [x] 1.2 Criar `buscador_indice_etag_test.dart` (TDD Red) e implementar `buscador_indice_etag.dart` (stateless, ETag/304 RFC 9110, `forceBypassCache`, `retries`, `timeoutPorTentativa`, `tratarErrosComoExperimental`, `rejeitar304SemEtag`), compondo-o em `SyncNetwork` e `ClienteClimaAltimetriaSupabase`.
- [x] 1.3 Criar `armazem_artefato_sha256_test.dart` (TDD Red) e implementar `armazem_artefato_sha256.dart` (100% I/O assíncrono, `.tmp` exclusivo + coalescência em voo, `validarBytes` anti-portal-cativo, `garantirOffline` com reaproveitamento de `.tmp`/`temp_cache`, `obterComCacheOnline` com expurgo e salva-vidas, `sincronizarLoteOffline` com curto-circuito e `removerOffline`), compondo-o em `ServicoCroquiOnline` e `SyncService` e removendo `baixador_atualizacoes.dart` + `baixador_atualizacoes_test.dart`.

## 2. Decodificador Seguro e `SyncDinamicoService`

- [x] 2.1 Evoluir `decodificador_indice_dinamico_test.dart` (TDD Red) e `decodificador_indice_dinamico.dart` para decodificar `IndiceDinamicoDecodificado` (`SnapshotClimaAltimetria` + `resumos_picos` com `arquivos` tipados) e `PrevisaoPicoDetalhada` em `Isolate.run`, validando `pico_id`, unicidade, `caminho_relativo` (anti-traversal), `checksum_sha256` (`^[0-9a-f]{64}$`), `ResumoDinamicoPico` e `unknownFields` (somente `varints` não vazios para tipos futuros; rejeição Fail-Fast de `INDEFINIDO = 0` ou wire corrompido).
- [x] 2.2 Criar `sync_dinamico_service_test.dart` (TDD Red, micro-servidor HTTP local + `Directory.systemTemp`, zero mocks internos) e implementar `sync_dinamico_service.dart`: isolamento em `<docs>/dinamico/` e `<temp>/temp_cache/dinamico/`, descoberta oficial em `<docs>/downloads/`, serialização por `picoId` com revalidação de posse (sem zumbis), coalescência com fila única de `forcar: true`, retomada de artefatos em `HTTP 304`, retry único sem `If-None-Match` em divergência de SHA-256/4xx, `garantirArtefatosOfflinePico` (*best-effort*), `obterArtefatoPico`/`obterPrevisaoPico` (4 etapas + `Isolate.run` + `validarBytes` + hidratação sob demanda) e `removerArtefatosOfflinePico`.

## 3. Integração Reativa, 4 Ganchos de Ciclo de Vida e Smoke CI

- [x] 3.1 Integrar `ServicoClimaAltimetria` reativamente ao `SyncDinamicoService` (hidratando altimetria local antes de mesclar/persistir, delegando R2 ao `SyncDinamicoService` sem duplo GET/timer, preservando modo standalone em testes) e validar em `servico_clima_altimetria_test.dart`.
- [x] 3.2 Conectar os 4 ganchos independentes de `_preferenciaBeta.ativo` com `SyncDinamicoService` opcionalmente injetado: (1) `setupAppServices` + `MyApp` (`resumed` com cooldown TTL 10 min, cancelamento em `paused`/`inactive`/`hidden`/`detached`, guarda `isNetworkDisabled`/`!needsMigration`); (2) `handleManualSync`, `handleSyncServing` e `ExplorarViewModel.sincronizarClimaForcado` (mantendo `explorar_view_model.dart <= 650` linhas e `fakeClimaBeta.totalChamadas == 0` com beta desligado); (3) `SyncService.downloadCrag` oficial (ambos caminhos de sucesso, *best-effort*, ignorando Modo Experimental); (4) `DatasetRepository.deleteCrag` oficial (ignorando Modo Experimental), com testes comportamentais cobrindo cada gancho.
- [x] 3.3 Atualizar `ServidorSmokeCi`, `servidor_smoke_ci_test.dart`, `main_smoke_ci.dart`, `ExecutorJornadaSmoke` e `executor_jornada_smoke_test.dart` para servir e validar ponta a ponta `ResumoDinamicoPico.arquivos` (`PREVISAO`) e `obterPrevisaoPico('serra_smoke_ci')`.

## 4. Verificação, Revisão Adversarial (Portão 2) e Arquivamento

- [x] 4.1 Validar 100% de cobertura nos módulos novos/alterados, `flutter analyze --fatal-infos --fatal-warnings`, suíte completa `flutter test` e `fronteiras_contratos_aresta_api_test.dart`.
- [x] 4.2 Concluir revisão adversarial Portão 2 via Swarm (`CODIGO_APROVADO`), arquivar OpenSpec, sincronizar specs principais e atualizar PR `#81`.
