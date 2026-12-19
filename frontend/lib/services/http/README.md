# Módulo HTTP e Sincronização (`lib/services/http/`)

Este diretório reúne o cliente HTTP compartilhado e as classes de sincronização e download de croquis, catálogo e atualizações.

---

## Arquivos

| Arquivo | Responsabilidade |
|---|---|
| `cliente_http_aresta.dart` | Cliente HTTP único do código de produção (`ClienteHttpAresta.instancia`, e `ClienteHttpAresta.paraTestes` em testes) com pool TCP/TLS Keep-Alive de 120s. `isolamento_cliente_http_test.dart` bloqueia uso direto de `package:http` fora deste arquivo. |
| `servico_croqui_online.dart` | Baixa croquis sob demanda com `?v=<sha256>`, valida o SHA-256 em memória, grava via `.tmp` em `/temp_cache/<picoId>/compilado.binarypb.<sha256>`, remove versões anteriores e executa polling de ETag (pausado quando o WebSocket de Live Reload está conectado). |
| `sync_service.dart` | Coordena a sincronização em duas fases sob exclusão mútua de ciclo completo (`Fase 1 + Fase 2`) e serialização bidirecional por `picoId` com `downloadCrag` (livre de deadlock mesmo durante `retentativaInterna`): Fase 1 valida `indice.binarypb` e sincroniza `catalogo.db` com retorno rápido; Fase 2 baixa miniaturas (máx. 4 simultâneas com curto-circuito em queda de rede e validação SHA-256 em memória), atualiza picos salvos via `Isolate`, efetiva `.tmp` de forma atômica, coalesce pedidos `forceBypassCache: true` em fila única após o término da Fase 2 corrente e executa retentativa interna por divergência real de integridade (`SHA-256` ou `HTTP 4xx`) no mesmo ciclo sem deadlock. |
| `sync_isolate.dart` | Executa downloads em lote (máx. 4 simultâneos com curto-circuito em queda de conectividade) e verificação SHA-256 em memória em `Isolate` separado, reaproveitando mídias já presentes em `temp_cache`, inspecionando mídias já persistidas em `/downloads` de forma somente-leitura (sem deleção pré-commit), preservando exceção e `StackTrace` originais caso a leitura/decodificação de `compilado.binarypb.tmp` falhe e gravando o croqui como `compilado.binarypb`. |
| `sync_rede.dart` | Realiza chamadas HTTP de sincronização de índice, downloads diagnosticados (`ResultadoDownloadArquivo`), controle de concorrência limitada (`executarLoteComConcorrenciaLimitada`), consultas incrementais do catálogo e validação de ETag (`304 Not Modified`). |
| `sync_armazenamento.dart` | Gerencia gravação temporária (`.tmp`), verificação somente-leitura de integridade (`verificarIntegridadeArquivoExistente`), validação de `.tmp` retomáveis e commit atômico *Fail-Fast* (`applyAtomicFileUpdates`) com pré-validação de todos os `.tmp`, promoção de mídias antes de `compilado.binarypb` via `rename` direto (sem deleção prévia) e limpeza protegida. |
| `servico_download_segundo_plano.dart` | Executa downloads de croquis acoplados ao serviço de notificações nativas. |
| `baixador_atualizacoes.dart` | Verifica e baixa atualizações de APK (OTA). |

---

## Ordem de Resolução de Croquis

1. **RAM**: Instância já carregada em `GerenciadorSessaoOnline` ou `activeDataset`.
2. **Downloads (`downloads/`)**: Arquivo local `compilado.binarypb`.
3. **Cache Temporário (`temp_cache/`)**: Arquivo `compilado.binarypb.<sha256>` correspondente ao hash do índice.
4. **Rede (CDN)**: Download via `ServicoCroquiOnline` com `?v=<sha256>`, gravação em `temp_cache/` e limpeza de hashes anteriores.
