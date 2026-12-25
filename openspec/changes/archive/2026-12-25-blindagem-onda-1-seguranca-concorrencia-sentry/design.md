# Design: Blindagem de Segurança, Contratos, Sincronização Concorrente e Sentry — Onda 1 (PEA-0018)

## Context

Este design detalha a **Onda 1** da `PEA-0018` (`Status: Aprovada` em `frontend/lib/aresta_api/peas/PEA-0018-blindagem-seguranca-estabilidade-arquitetura-app.md`; ver `proposal.md` para motivação e `peas/anexos/PEA-0018-anexo-tecnico.md` Seções 1 e 2 para o inventário diagnóstico). Atualmente:
- `PerfilEscalador.toMap()` serializa `access_token` e `refresh_token` em `SharedPreferences`, com `allowBackup` padrão ativo no Android;
- `SyncIsolate`, `SyncService`, `ServicoCroquiOnline`, `GerenciadorArquivosLocais` e `OfflineMarkdown` concatenam `picoId` e caminhos relativos sem jaula canônica `p.isWithin`;
- `ProvedorImagemAresta._baixarESalvarNoCache` grava bytes sob `.$hashEsperado` sem calcular `sha256` em memória, e `RepositorioCatalogo.substituirBancoCompleto` troca `catalogo.db` sem checagem estrutural prévia em background;
- `EditorDeCroqui.resolverUrlHibrida` chama `/info` com parser manual `MetadadosPrevia` e sonda `local_url` sem restringir a faixas privadas RFC-1918;
- `RepositorioCadernetaLocal.sincronizarComNuvem`, `DespachanteFilaInteracoes.drenar` e `ServicoAutenticacaoLocal.renovarSessaoComRefreshToken` operam sem exclusão mútua;
- `SentryFlutter.init` roda após o bootstrap inicial de `main()`, e `AppLogger.isFalhaConexaoOuTimeout` faz `msg.contains('502'|'503'|'504'|'429')` bruto sobre URLs contendo hashes SHA-256.

## Goals / Non-Goals

**Goals:**
- Confinar segredos de sessão em Keystore/Keychain via interface injetável com Fake determinístico testado (`*_fake.dart` + `*_fake_test.dart`), mantendo zero mocks internos (Princípio V).
- Garantir atomicidade e zero perda de escritas locais concorrentes em `RepositorioCadernetaLocal`, `DespachanteFilaInteracoes` e `ServicoAutenticacaoLocal`.
- Bloquear path traversal, SSRF em descoberta LAN e gravação de binários corrompidos (`ProvedorImagemAresta` e snapshots completos de `catalogo.db`) sem afetar a sincronização incremental por deltas com Cloudflare D1 nem o orçamento de meio frame da UI (Princípio IX).
- Tornar o Sentry ativo desde a primeira linha de `main()` com redação automática de PII/segredos e eliminar o falso-positivo de substrings hexadecimais no `AppLogger`.

**Non-Goals:**
- Mudanças visuais na árvore de navegação, modais de confirmação de prévia, retorno pós-login para `ViaPage` e guardas `.clamp()` (reservados à **Onda 2** da `PEA-0018`).
- Remoção da altitude fallback `920 m` e offloading do Marching Squares do Globo 3D (reservados à **Onda 3**).
- Decomposição dos 13 monólitos `> 650` linhas e remoção geral de código morto (reservados à **Onda 4**, exceto a exclusão imediata de `MetadadosPrevia` substituído pelo DTO gerado de `previa.yaml`).

## Decisions

1. **Abstração `ArmazenamentoSeguroSessao` + Migração Única Limpa (em vez de manter fallback dual-read permanente)**:
   - Criamos `ArmazenamentoSeguroSessao` (com implementação real sobre `flutter_secure_storage`: `EncryptedSharedPreferences` no Android e `first_unlock_this_device` no iOS) e `ArmazenamentoSeguroSessaoFake` em `test/` com `armazenamento_seguro_sessao_fake_test.dart`.
   - `PerfilEscalador.toMap()` deixa imediatamente de emitir `access_token` e `refresh_token`. Apenas na leitura inicial de `ArmazenamentoLocalCaderneta.carregarPerfil()`, se o JSON antigo ainda contiver essas chaves, os valores são gravados no cofre seguro e o JSON é regravado limpo na mesma operação. Se o JSON estiver corrompido, reportamos `AppLogger.logError` sem sobrescrever o armazenamento com perfil vazio novo.

2. **`ValidadorCaminhoConfinado` centralizado em `lib/utils/`**:
   - Uma única função pura valida slugs (`^[a-z0-9_-]+$`), rejeita `..`, `\` e caminhos absolutos, e confirma `p.isWithin(p.normalize(raiz), p.normalize(alvo))`. Centralizar evita divergências entre o Isolate principal, o `SyncIsolate` e o renderizador Markdown.

3. **Validação estrutural SQLite (`header` + `PRAGMA quick_check`) em `Isolate.run` para `catalogo.db` (em vez de SHA-256 binário)**:
   - Conforme definido na revisão da `PEA-0018`, o `catalogo.db` aplica deltas lógicos contra o Cloudflare D1 (`versao_catalogo`), o que altera o layout binário de páginas SQLite sem alterar os dados. Validar os 16 bytes `"SQLite format 3\x00"` e `PRAGMA quick_check` via FFI `sqlite3` dentro de `Isolate.run` sobre o `.tmp` antes do swap atômico bloqueia 100% dos downloads truncados ou respostas HTML de Wi-Fi cativo sem conflitar com os deltas nem bloquear o UI Isolate.

4. **Filtro RFC-1918 em duas pontas (`cloudflare/previa` + `EditorDeCroqui`) com consumo direto de `openapi/generated/dart/previa.dart`**:
   - Validador de IPv4 privado (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) e porta `1024..65535` tanto no Worker quanto no cliente. Qualquer `urlLocal` fora desse padrão (ou timeout de `1000 ms` no `/handshake` em redes públicas com isolamento de clientes) é silenciosamente descartado em favor do túnel `https://previa.arestaclimb.com/{codigo}`, preservando a economia de banda em redes domésticas/escritório.

5. **Serialização Assíncrona Leve sem Pacotes Externos**:
   - Para `RepositorioCadernetaLocal`, `DespachanteFilaInteracoes` e `ServicoAutenticacaoLocal.renovarSessaoComRefreshToken`, usamos encadeamento determinístico de `Future` / `Completer` interno:
     - Em `renovarSessaoComRefreshToken`, chamadas simultâneas aguardam o mesmo `_renovacaoEmAndamento` `Future`, passando `sincronizarCaderneta: false` na gravação intermediária.
     - Em `RepositorioCadernetaLocal`, `mescladasPorId` reaplica por cima do snapshot remoto todos os itens locais presentes em `_idsUpsertPendentes` e filtra `_idsRemocaoPendentes`.
     - Em `DespachanteFilaInteracoes`, um conjunto `_idsEmVoo` identifica inserções em trânsito: se o usuário editar ou excluir o item durante o `POST`, o despachante agenda automaticamente o `PATCH` ou `DELETE` correspondente logo após a confirmação do `POST`, e remove da fila apenas os `idFila` efetivamente concluídos.

6. **Higienização de Hashes Hexadecimais antes de Heurística HTTP no `AppLogger` + Scrubber `beforeSend` no Sentry**:
   - Antes de verificar códigos transitórios em `error.toString()`, removemos sequências `\b[0-9a-f]{32,64}\b` (hashes MD5/SHA-256) e exigimos prefixo contextual (`http`, `status`, `code`, `erro`, `error`) próximo a `408|429|502|503|504`.
   - Em `main.dart`, `SentryFlutter.init` passa a envolver `setupAppServices` e `resolverDestinoInicialColdStart` via `appRunner`, aplicando um redator puro e testável (`RedatorEventosSentry`) em `beforeSend` e `beforeBreadcrumb`.

## Risks / Trade-offs

- **[Falha pontual do Keystore/Keychain em aparelhos Android antigos com keystore corrompido]** → Capturar `PlatformException` em `ArmazenamentoSeguroSessao`, reportar via `AppLogger.logError` ao Sentry e degradar apenas a sessão autenticada para estado deslogado seguro, preservando intacta toda a caderneta local em `SharedPreferences`.
- **[Ordem de atualização de submódulo `aresta_api`]** → A adição de `POST /auth/v1/logout` em `openapi/perfil.yaml` e das restrições RFC-1918 em `openapi/previa.yaml` deve ser mesclada primeiro em `aresta-climb/aresta_api` (com geração automática de bindings pelo bot) para que o `aresta_app` atualize o ponteiro do submódulo `frontend/lib/aresta_api` antes de compilar o cliente de logout e `GET /{codigo}/meta`.
- **[Latência extra do `PRAGMA quick_check` em `catalogo.db`]** → Com `catalogo.db` pesando ~`250–600 KB`, o `PRAGMA quick_check` em `Isolate.run` leva `< 5 ms` fora da thread de UI e só executa em downloads completos (`full_download` ou prévia experimental), tendo custo zero nos delta syncs rotineiros.

## Migration Plan

1. Submeter e mesclar PR de contratos em `aresta-climb/aresta_api` (`openapi/perfil.yaml` + `openapi/previa.yaml`) e PR de sanitização RFC-1918 em `aresta-climb/aresta_backend` (`cloudflare/previa`).
2. Atualizar o submódulo `frontend/lib/aresta_api` no `aresta_app` para o commit com os bindings Dart regenerados.
3. Implementar em TDD estrito (Red-Green-Refactor, 100% de cobertura LCOV nos arquivos tocados, espelhamento 1:1) os módulos da Onda 1 no `aresta_app` em commits atômicos assinados com DCO (`-s`).
4. Submeter PR da Onda 1 para `main` em `aresta-climb/aresta_app`.
