# Design

## Context

Veja `proposal.md` para o contexto da **PMA-0057**. Com o submódulo `frontend/lib/aresta_api` no commit `f1d68d5`, `urlServidorPadraoMidiaPerfil` passou para `https://perfil.arestaclimb.com`, `construirChaveR2MidiaPerfil` passou a 2 segmentos (`{autor_id}/avatar.webp`) e `extrairEnderecoMidiaPerfilDeUrl(url, {baseUrl})` valida estritamente a origem `(scheme, host, porta efetiva)`.

## Goals / Non-Goals

**Goals:**
- Garantir que `SincronizadorPerfilSupabase`, `EtapasContaECatalogoSmoke` e `ServidorSmokeCi` operem sob o novo contrato de 2 segmentos e com validação de origem explícita (`baseUrl`).
- Proibir o hardcoding tanto de `perfil.arestaclimb.com` quanto de `serving.arestaclimb.com/perfil/` fora de `frontend/lib/aresta_api/`.
- Manter `flutter analyze --fatal-infos --fatal-warnings` e `flutter test` 100% verdes.

**Non-Goals:**
- Não altera telas, layout, compressão WebP ou lógica offline de fallback de avatar.

## Decisions

1. **Repasse explícito de `baseUrl` em `extrairEnderecoMidiaPerfilDeUrl`**:
   - Em `SincronizadorPerfilSupabase.sincronizarPerfilAtualizado`, passar `baseUrl: baseMidia`.
   - Em `EtapasContaECatalogoSmoke`, passar `baseUrl: configuracao.uriBase.toString()`.
2. **Fidelidade de origem em `BackendAuthHttpFake`**:
   - Em `frontend/test/fakes/backend_auth_http_fake.dart:405`, emitir `construirUrlPublicaMidiaPerfil(autor, hashHex, baseUrl: request.url.origin)` para que fluxos com `urlMidiaPerfil` customizada/loopback preservem coerência de origem em edições subsequentes, e atualizar `backend_auth_http_fake_test.dart` (usando `urlServidorPadraoMidiaPerfil` e validando tanto origem canônica quanto customizada).
3. **Roteamento `GET` de avatar em `ServidorSmokeCi` sem prefixo `/perfil/` e sem fallback silencioso**:
   - Reconstruir `path + query` (`req.uri.hasQuery ? '$caminho?${req.uri.query}' : caminho`) ao invocar `extrairEnderecoMidiaPerfilDeUrl('http://$hostReq$pathComQuery', baseUrl: 'http://$hostReq')`.
   - Retornar **`HTTP 404`** quando a chave `enderecoMidia.chaveR2` não existir em `_avataresPorCaminho` (removendo o fallback silencioso `?? bytesPngMapaSmoke`).
   - Retornar **`HTTP 404`** explícito para qualquer `GET` em `/perfil/*` (rota legada removida) ou `GET /{autor_id}/{arquivo}.webp` com `?v=` inválido (em vez de cair no catch-all `200 {'ok': true}`).

## Matriz de Integração Transversal

| Ponto de Integração no Repositório | Estado Atual | Ação Obrigatória neste PR |
| :--- | :--- | :--- |
| `frontend/lib/aresta_api` (submódulo) | Aponta para `63bcad0` | Atualizar para `f1d68d5` (PR #67) |
| `frontend/lib/services/autenticacao/sincronizador_perfil_supabase.dart` | Chama `extrairEnderecoMidiaPerfilDeUrl(fotoFinal)` sem `baseUrl`; docstrings linhas 30 e 500 citam `aresta-serving` e `perfil/{autor_id_publico}/*` | Passar `baseUrl: baseMidia` e atualizar docstrings para `aresta-perfil` e `{autor_id_publico}/*` |
| `frontend/lib/services/smoke_ci/etapas_conta_e_catalogo_smoke.dart` | Chama `extrairEnderecoMidiaPerfilDeUrl(...)` sem `baseUrl` (quebraria Smoke CI em `127.0.0.1`) | Passar `baseUrl: configuracao.uriBase.toString()` em ambos os pontos (linhas 407 e 446) |
| `frontend/tool/release_tools/servidor_smoke_ci.dart` | Serve `GET` apenas em `caminho.startsWith('/perfil/')` com fallback `?? bytesPngMapaSmoke` | Validar `path + query` via `extrairEnderecoMidiaPerfilDeUrl`, responder `404` quando ausente/deletado e `404` explícito para `/perfil/*` ou `?v=` inválido |
| `frontend/test/fakes/backend_auth_http_fake.dart` e `backend_auth_http_fake_test.dart` | Emite URL sem `baseUrl: request.url.origin`; teste usa `https://serving.arestaclimb.com` | Passar `baseUrl: request.url.origin` no Fake; atualizar teste para `urlServidorPadraoMidiaPerfil`, 2 segmentos sem `/perfil/` e origem customizada |
| `frontend/test/architecture/fronteiras_contratos_aresta_api_test.dart` | Bloqueia `'serving.arestaclimb.com/perfil/'` | Adicionar `'perfil.arestaclimb.com'` à lista de trechos proibidos (mantendo o legado também bloqueado) e atualizar `frontend/test/architecture/README.md` |
| `frontend/lib/data/modelos/perfil_escalador.dart`, `docs/recursos/README.md`, `frontend/README.md`, `frontend/lib/services/README.md` | Documentação cita `serving.arestaclimb.com/perfil/`, `aresta-serving/perfil/` e `256×256` | Atualizar para `perfil.arestaclimb.com`, `aresta-perfil` e `512×512` (incluindo tabela da Seção 4 de `docs/recursos/README.md`) |
| Testes unitários e de smoke (`frontend/test/**`) | Fixtures e asserções usam `https://serving.arestaclimb.com/perfil/...` | Atualizar para `https://perfil.arestaclimb.com/...`; adicionar em `sincronizador_perfil_supabase_test.dart` casos de preservação em `urlMidiaPerfil` loopback (`0` chamadas a mídia) e rejeição de `serving.arestaclimb.com/perfil/...`; validar em `servidor_smoke_ci_test.dart` `GET 200` pós-`PUT`, `GET 404` pós-`DELETE` e `GET 404` em `/perfil/*` |
| Harnesses de caos/escala UI | Sem novos widgets ou coleções na UI | `N/A` para escala UI; **Smoke Test pós-build (`servidor_smoke_ci.dart` + `etapas_conta_e_catalogo_smoke.dart`) integralmente atualizado e coberto por `servidor_smoke_ci_test.dart` e `executor_jornada_smoke_test.dart`** |

## Risks / Trade-offs

- **[Quebra silenciosa do Smoke CI local se `baseUrl` não for passado]** → Mitigado passando explicitamente `baseUrl` em `SincronizadorPerfilSupabase` e `EtapasContaECatalogoSmoke`, e cobrindo `GET /{autor_id}/avatar.webp` em `servidor_smoke_ci_test.dart`.
