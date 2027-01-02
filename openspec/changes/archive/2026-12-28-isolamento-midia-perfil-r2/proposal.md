# Proposal

## Why

A **PMA-0057** aprovada na `main` do `aresta_api` isola as fotos de perfil dos escaladores no bucket dedicado `aresta-perfil` (`https://perfil.arestaclimb.com/{autor_id_publico}/avatar.webp?v={sha256}`), removendo o acoplamento com `serving.arestaclimb.com/perfil/`. O aplicativo móvel (`aresta_app`) precisa atualizar o submódulo `frontend/lib/aresta_api`, repassar explicitamente `baseUrl` para `extrairEnderecoMidiaPerfilDeUrl` (mantendo o Smoke CI local funcional), atualizar o micro-servidor de Smoke CI e endurecer o teste arquitetural contra hardcoding do novo domínio.

## What Changes

- **Submódulo `frontend/lib/aresta_api`**: atualiza o ponteiro para o commit `f1d68d5` (`aresta-climb/aresta_api#67`).
- **BREAKING — Consumo canônico de mídia de perfil**:
  - `frontend/lib/services/autenticacao/sincronizador_perfil_supabase.dart`: passa `baseUrl: baseMidia` em `extrairEnderecoMidiaPerfilDeUrl(fotoFinal, baseUrl: baseMidia)`.
  - `frontend/lib/services/smoke_ci/etapas_conta_e_catalogo_smoke.dart`: passa `baseUrl: configuracao.uriBase.toString()` nas validações de upload/edição de avatar do Smoke CI.
  - `frontend/tool/release_tools/servidor_smoke_ci.dart`: substitui o roteamento legado `caminho.startsWith('/perfil/')` por validação via `extrairEnderecoMidiaPerfilDeUrl` sobre a origem local, servindo `GET /{autor_id_publico}/avatar.webp`.
- **Guardrail arquitetural**: atualiza `frontend/test/architecture/fronteiras_contratos_aresta_api_test.dart` (e `frontend/test/architecture/README.md`) para proibir hardcoding de `'perfil.arestaclimb.com'` (mantendo também `'serving.arestaclimb.com/perfil/'` proibido).
- **Testes e documentação**: atualiza `perfil_escalador.dart` (doc), `docs/recursos/README.md`, `frontend/README.md` e as suítes de testes unitários e de smoke afetadas.

## Capabilities

### New Capabilities
<!-- Nenhuma nova capability; alteração atualiza duas specs canônicas existentes. -->

### Modified Capabilities
- `fronteiras-contratos-aresta-api`: Atualiza o endereço canônico de mídia de perfil para `https://perfil.arestaclimb.com/{autor_id_publico}/avatar.webp?v={sha256}` e inclui `perfil.arestaclimb.com` na fiscalização estática de strings proibidas fora de `aresta_api`.
- `perfil-publico-e-midia-r2`: Atualiza o host de upload/leitura de avatares para `perfil.arestaclimb.com/{autor_id_publico}/avatar.webp?v={sha256}` (prefixo `{autor_id_publico}/` sem `/perfil/`) e remove o requisito obsoleto de `Disallow: /perfil/` em `serving.arestaclimb.com` (migrado para o `aresta_backend` sob `perfil.arestaclimb.com`).

## Impact

- **Governança**: Implementa a **PMA-0057** aprovada na `main` de `aresta_api` (dependente do merge de `aresta-climb/aresta_api#67`).
- **Offline-first e UI**: Zero alteração visual ou no comportamento offline (fallback neutro permanece idêntico).
