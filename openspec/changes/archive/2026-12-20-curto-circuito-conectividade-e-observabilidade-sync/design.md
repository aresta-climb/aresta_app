# Design

## Context

Veja `proposal.md` para a motivação completa. Em `main` (`b625ee78`), o ecossistema de sincronização do aplicativo divide-se entre:
- **Sync Estático (`SyncService`):** baixa `indice.binarypb`, `catalogo.db` (via Cloudflare Workers + D1), miniaturas (`.webp`) e croquis offline (`compilado.binarypb` + mídias via `downloadIsolateMain`).
- **Sync Dinâmico (`SyncDinamicoService` + `BuscadorIndiceEtag` + `ArmazemArtefatoSha256` + `ServicoClimaAltimetria`):** baixa `v1/indice.binarypb` e `v1/picos/<id>/previsao.binarypb` do Cloudflare R2 (`dinamico.arestaclimb.com`) e complementa altimetria SRTM (`snapshots_altimetria_picos`) e histórico observado de 14 dias (`historico_chuva_picos`) no Supabase.

Ambos compartilham `SyncNetwork.baixarArquivoComDiagnostico`, `executarLoteComConcorrenciaLimitada` e `ArmazemArtefatoSha256`.

## Goals / Non-Goals

**Goals:**
- Eliminar trabalho de rede, sockets e spawns de `Isolate` desperdiçados após detecção de falha de conectividade nas duas pipelines de sincronização.
- Distinguir claramente falha de conectividade do dispositivo (`teveFalhaConectividade == true`) de erro HTTP de origem R2 (`HTTP 500` / `404` / `503` em `IndiceEtagErroServidor`, `teveFalhaConectividade == false`) ao coordenar o Supabase em `ServicoClimaAltimetria`.
- Fechar o ponto cego de observabilidade no Sentry/Crashlytics quando divergência de SHA-256 no Sync Dinâmico persiste após a retentativa forçada (`bypassSemEtag: true`).
- Padronizar todas as mensagens de log remanescentes de `ArmazemArtefatoSha256.baixarParaTmpValidado` e `SyncNetwork.baixarArquivoComDiagnostico` em português brasileiro fiel ao diagnóstico tipado (Princípio I e VII).

**Non-Goals:**
- Migrar `snapshots_altimetria_picos` ou `historico_chuva_picos` para fora do Supabase (escopo de eventual PEA futura).
- Alterar contratos OpenAPI/Protobuf em `aresta_api` ou comportamento de UI.

## Decisions

### 1. Curto-circuito em dois níveis na Fase 2 do `SyncService`
- **Decisão:** Em `_executarAtualizacaoMidiasEmSegundoPlano`, só executar `_checkForUpdates` quando `!thumbUpdates.teveFalhaConectividade`. Dentro de `_checkForUpdates`, encerrar o laço (`break`) assim que `updates.teveFalhaConectividade` se tornar `true` (tanto após `_downloadOrUpdatePico` quanto após aguardar `downloadManualAtivo` cujo diagnóstico indicou `falhaConectividade`).
- **Alternativa descartada:** Pular `_checkForUpdates` para qualquer `thumbUpdates.hasErrors`. Descartada porque em erro definitivo de servidor (ex.: HTTP `500` numa única miniatura) ou divergência de integridade (HTTP `404`), o comportamento atual preserva a coordenação com `downloadCrag` e o reaproveitamento de `.tmp` válidos; apenas falha de conectividade torna novas tentativas de rede inúteis.
- **Impacto em testes existentes:** O teste `downloadCrag deve prosseguir com download proprio quando a Fase 2 que reservou o pico falhar por erro em outra miniatura` em `sync_service_test.dart` usa HTTP `503` (classificado como `DownloadArquivoFalhaConectividade`) na miniatura para provocar erro da Fase 2 enquanto o croqui baixa. Será atualizado para HTTP `500` (erro de servidor não-conectividade), preservando exatamente a intenção do cenário testado.

### 2. Propagação de `teveFalhaConectividade` em `ResultadoSyncDinamico` e curto-circuito seletivo no `ServicoClimaAltimetria`
- **Decisão:** Adicionar `final bool teveFalhaConectividade;` (padrão `false`) a `ResultadoSyncDinamico`.
  - Na Fase 1 de `SyncDinamicoService._executarRodada`: `IndiceEtagOffline()` define `teveFalhaConectividade: true`; `IndiceEtagErroServidor()` (ex.: `500`, `502`, `503`, `504`, `404`) define `teveFalhaConectividade: false`, pois houve resposta HTTP do servidor de origem R2 (o aparelho tem rede).
  - Na Fase 2 de `SyncDinamicoService._executarRodada`: propaga `lote.teveFalhaConectividade`.
  - Em `ServicoClimaAltimetria._executarSincronizacaoAcoplada`: se `sincronizarIndiceDinamico` retornar `resDinamico.teveFalhaConectividade == true`, interromper antes de chamar `buscarAltimetriaRemota()` e `_sincronizarHistoricoSeNecessario()`, notificando e retornando `false`. Se `resDinamico.sucesso == false` com `teveFalhaConectividade == false` (ex.: HTTP `500` do R2), prosseguir normalmente com as consultas devidas ao Supabase.
- **Alternativa descartada:** Tratar `HTTP 502/503/504` do R2 como `teveFalhaConectividade: true`. Descartada porque uma indisponibilidade do Cloudflare R2 não implica indisponibilidade do Supabase; somente erro de transporte local (`IndiceEtagOffline`: socket/DNS/timeout) indica que o dispositivo está sem rede.

### 3. Curto-circuito em `SyncDinamicoService.garantirArtefatosOfflinePico`
- **Decisão:** Adicionar `if (res.falhaConectividade) break;` dentro do laço sequencial `for (final artefato in artefatosSuportados)`, garantindo que em queda de conectividade nenhum artefato subsequente daquele pico abra novo socket.
- **Alternativa descartada:** Delegar para `sincronizarLoteOffline` com 4 workers. Descartada porque para um único pico em modo *best-effort* o laço sequencial com `break` evita disparar múltiplos sockets em paralelo quando a rede já está indisponível e mantém cobertura integral de linhas e ramificações sem alterar o construtor de `SyncDinamicoService`.

### 4. Reporte ao Sentry em divergência persistente de SHA-256 no `SyncDinamicoService`
- **Decisão:** Preservar `logAviso` em `ArmazemArtefatoSha256.garantirOffline` (evitando ruído no Sentry durante a 1ª tentativa com cache stale recuperável). Em `SyncDinamicoService._executarCicloCompleto`, após a retentativa forçada (`bypassSemEtag: true`), se `rodada.teveDivergenciaIntegridade` continuar `true` (e opcionalmente detalhando os artefatos com divergência de SHA-256 sem duplicar erro já reportado por HTTP `4xx`, ou reportando o diagnóstico definitivo da rodada com `AppLogger.instance.logError` e `StackTrace.current`), registrar explicitamente o erro no Sentry/Crashlytics.
- **Atenção ao Princípio IV (100% de cobertura):** O reporte em `_executarCicloCompleto` deve ser simples e linear: `if (rodada.teveDivergenciaIntegridade)` após o bypass -> `AppLogger.instance.logError('[SyncDinamicoService] Divergência de integridade persistente após bypass de cache (artefatos com falha: ${rodada.resultado.falhas...})', stackTrace: StackTrace.current);` — garantindo cobertura de 100% exercitada por teste real de SHA-256 divergente persistente!

### 5. Padronização em PT-BR dos logs de `ArmazemArtefatoSha256.baixarParaTmpValidado` e `SyncNetwork.baixarArquivoComDiagnostico`
- **Decisão:** Substituir todas as strings legadas em inglês em `ArmazemArtefatoSha256.baixarParaTmpValidado` (`Resumed existing .tmp...`, `Downloading file...`, `Failed to download ... (null returned)`, `Hash mismatch...`, `Exception downloading file...`) e o `logError` em `SyncNetwork.baixarArquivoComDiagnostico` (`[SyncNetwork] Failed to download ...`) por mensagens claras em português brasileiro, diferenciando explicitamente `DownloadArquivoFalhaConectividade` de `DownloadArquivoFalhaServidor(statusCode)`.

## Risks / Trade-offs

- **[Risco] Algum teste existente asserte strings literais antigas de log em inglês** → Mitigação: busca prévia em toda a suíte `frontend/test/` (já verificada para `baixarParaTmpValidado`; verificar também `SyncNetwork` antes da edição) e execução integral dos testes afetados + análise estática.
- **[Risco] `garantirArtefatosOfflinePico` hoje só tem `PREVISAO` em `tiposSuportados`, podendo deixar a linha `if (res.falhaConectividade) break;` sem cobertura se não houver cenário com >=2 artefatos** → Mitigação: verificar `dinamico.pb.dart` e, caso só exista um valor de enum suportado hoje, permitir configurar `tiposSuportados` no construtor de `SyncDinamicoService` (padrão `SyncDinamicoService.tiposSuportados`) ou validar com 2 entradas em `resumo.arquivos` com `PREVISAO` (respeitando invariantes de `DecodificadorIndiceDinamico`). Verificaremos `decodificador_indice_dinamico.dart` antes de escrever os testes para garantir 100% de cobertura real sem gambiarra.
