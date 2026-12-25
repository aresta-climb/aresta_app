# Módulo HTTP e Sincronização (`lib/services/http/`)

Este diretório reúne o cliente HTTP compartilhado e as classes de sincronização e download de croquis, catálogo e atualizações.

---

## Arquivos

| Arquivo | Responsabilidade |
|---|---|
| `cliente_http_aresta.dart` | Cliente HTTP único do código de produção (`ClienteHttpAresta.instancia`, e `ClienteHttpAresta.paraTestes` em testes) com pool TCP/TLS Keep-Alive de 120s. `isolamento_cliente_http_test.dart` bloqueia uso direto de `package:http` fora deste arquivo. |
| `buscador_indice_etag.dart` | Primitiva HTTP stateless compartilhada por composição (`SyncNetwork`, `SyncDinamicoService` e `ClienteClimaAltimetria`) para busca condicional de índices binários via `ETag`/`If-None-Match` (RFC 9110), com suporte a `forceBypassCache`, `retries`, `timeoutPorTentativa`, `tratarErrosComoExperimental` e `rejeitar304SemEtag`. |
| `armazem_artefato_sha256.dart` | Primitiva 100% assíncrona compartilhada por composição (`ServicoCroquiOnline`, `SyncService` e `SyncDinamicoService`) para baixar, validar SHA-256 em memória (e callback `validarBytes` anti-portal-cativo), gravar via `.tmp` exclusivo + `flush: true` + `rename`, coalescer leituras concorrentes em voo, expurgar hashes obsoletos com salva-vidas e sincronizar lotes offline com curto-circuito. |
| `sync_dinamico_service.dart` | Orquestrador reativo de sincronização do índice dinâmico (`dinamico.arestaclimb.com/v1/indice.binarypb`) e contrato `LeitorComunidadeDinamica` para artefatos dinâmicos tipados por pico (`previsao.binarypb` e `comunidade.binarypb` sob ODbL 1.0) com isolamento estrito em `<docs>/dinamico/` e `<temp>/temp_cache/dinamico/`, descoberta de picos baixados oficiais em `<docs>/downloads/`, serialização por `picoId` com revalidação de posse, purga integral sem vestígios (offline + `.tmp` + `temp_cache` + RAM) quando `COMUNIDADE` é omitido do índice carregado, retomada em `HTTP 304`, curto-circuito de conectividade em `garantirArtefatosOfflinePico`, propagação de `teveFalhaConectividade` (distinguindo `IndiceEtagOffline` de erros HTTP do servidor R2), retry único sem `If-None-Match` em divergência de integridade com reporte via `AppLogger.logError` ao Sentry quando a divergência persistir após o bypass, e leitura online/offline em 4 etapas via `Isolate.run`. |
| `servico_croqui_online.dart` | Baixa croquis sob demanda compondo `ArmazemArtefatoSha256` e `ValidadorCaminhoConfinado` (`?v=<sha256>`, validação SHA-256 em memória, gravação atômica em `/temp_cache/<picoId>/compilado.binarypb.<sha256>`, expurgo de versões anteriores) e executa polling de ETag (pausado quando o WebSocket de Live Reload está conectado). |
| `sync_service.dart` | Coordena a sincronização em duas fases sob exclusão mútua de ciclo completo (`Fase 1 + Fase 2`), confinamento de caminhos via `ValidadorCaminhoConfinado`, monitoramento das portas `onError`/`onExit` do `Isolate.spawn` de download e serialização bidirecional por `picoId` com `downloadCrag` (livre de deadlock mesmo durante `retentativaInterna`): Fase 1 valida `indice.binarypb` e sincroniza `catalogo.db` com retorno rápido; Fase 2 baixa miniaturas via `ArmazemArtefatoSha256` (máx. 4 simultâneas com curto-circuito em queda de rede e validação SHA-256 em memória), pula `_checkForUpdates` quando as miniaturas falharem por conectividade e interrompe o laço de croquis offline no primeiro pico sem rede, atualiza picos salvos via `Isolate`, efetiva `.tmp` de forma atômica, dispara atualização *best-effort* de artefatos dinâmicos em `downloadCrag` oficial, coalesce pedidos `forceBypassCache: true` em fila única após o término da Fase 2 corrente e executa retentativa interna por divergência real de integridade (`SHA-256` ou `HTTP 4xx`) no mesmo ciclo sem deadlock. |
| `sync_isolate.dart` | Executa downloads em lote (máx. 4 simultâneos com curto-circuito em queda de conectividade) e verificação SHA-256 em memória em `Isolate` separado, confinando caminhos via `ValidadorCaminhoConfinado`, reaproveitando mídias já presentes em `temp_cache`, inspecionando mídias já persistidas em `/downloads` de forma somente-leitura (sem deleção pré-commit), preservando exceção e `StackTrace` originais caso a leitura/decodificação de `compilado.binarypb.tmp` falhe e gravando o croqui como `compilado.binarypb`. |
| `sync_rede.dart` | Composição sobre `BuscadorIndiceEtag` para busca do índice estático (`serving.arestaclimb.com/indice.binarypb`), além de downloads diagnosticados (`ResultadoDownloadArquivo`), controle de concorrência limitada (`executarLoteComConcorrenciaLimitada`) e consultas incrementais do catálogo. |
| `sync_armazenamento.dart` | Gerencia gravação atômica de índice e `.etag` (`.tmp` exclusivo + `flush: true` + `rename`), verificação somente-leitura de integridade (`verificarIntegridadeArquivoExistente`), validação de `.tmp` retomáveis e commit atômico *Fail-Fast* (`applyAtomicFileUpdates`) com pré-validação de todos os `.tmp`, confinamento de raiz (`ValidadorCaminhoConfinado`), promoção de mídias antes de `compilado.binarypb` via `rename` direto (sem deleção prévia) e limpeza protegida. |
| `servico_download_segundo_plano.dart` | Executa downloads de croquis acoplados ao serviço de notificações nativas. |

---

## Ordem de Resolução de Croquis

1. **RAM**: Instância já carregada em `GerenciadorSessaoOnline` ou `activeDataset`.
2. **Downloads (`downloads/`)**: Arquivo local `compilado.binarypb`.
3. **Cache Temporário (`temp_cache/`)**: Arquivo `compilado.binarypb.<sha256>` correspondente ao hash do índice.
4. **Rede (CDN)**: Download via `ServicoCroquiOnline` com `?v=<sha256>`, gravação em `temp_cache/` e limpeza de hashes anteriores.
