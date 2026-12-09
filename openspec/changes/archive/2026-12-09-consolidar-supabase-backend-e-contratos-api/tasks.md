# Tasks

## 1. Gerador OpenAPI, Contratos Canônicos e Governança PEA (`aresta_api`)

- [x] 1.1 Escrever em TDD os testes comportamentais em `src/gerador_openapi_test.py` cobrindo mapas tipados (`additionalProperties` para objeto e lista), matrizes aninhadas (`array` de `array`) e omissão de chaves opcionais nulas em `toJson()` no Dart (Red), e evoluir `src/gerador_openapi.py` até atingir 100% de cobertura em `uv run pytest`, `uv run ruff check .` e `uv run mypy .` (Green).
- [x] 1.2 Escrever em TDD os testes em `src/validador_pea_test.py` exigindo `- **Contratos aresta_api**:` preenchido na Seção `5. Impacto em Contratos e Repositórios` para PEAs com `Status: Aprovada` (Red), atualizar `src/validador_pea.py`, `peas/PEA-modelo.md`, `peas/PEA-0001-processo-evolucao-pea.md`, `skills/explorar-pea/SKILL.md` e `skills/propor-pea/SKILL.md`, e verificar sucesso com `uv run python -m src.validador_pea peas/` e `uv run pytest` (Green).
- [x] 1.3 Criar os 4 contratos OpenAPI 3.1 `openapi/clima.yaml`, `openapi/perfil.yaml`, `openapi/caderneta.yaml` e `openapi/interacoes_comunidade.yaml`, executar `uv run python build.py -f` para gerar os artefatos Python, Dart e TypeScript e verificar a compilação limpa e `uv run pytest` com 100% de cobertura.
- [x] 1.4 Atualizar `AGENTS.md` e `README.md` do `aresta_api` com o Princípio de Fronteiras de Repositório e Contratos Canônicos, assinar commit (`git commit -s`), abrir Pull Request e integrar na branch `main` de `aresta-climb/aresta_api`, confirmando CI verde.

## 2. Consolidação da Edge Function e Migrations Supabase (`aresta_backend`)

- [x] 2.1 Atualizar o submódulo `aresta_api` em `aresta_backend` para o novo commit de `origin/main` e adicionar as migrations idempotentes `supabase/migrations/*_esquema_contas_cadenas_interacoes.sql` e `supabase/migrations/*_esquema_clima_altimetria_malha_viaria.sql` junto com `supabase/powersync_sync_rules.yaml`, verificando aprovação no escopo `escopo migracoes SQL` de `validador_cabecalhos_spdx_test.ts`.
- [x] 2.2 Migrar `sincronizar-clima-picos` (código e testes 1:1) para `supabase/functions/sincronizar-clima-picos/`, substituir `decodificador_indice_protobuf.ts` e as interfaces duplicadas de `tipos_clima.ts` pelos artefatos gerados `aresta_api/proto/generated/ts/indice.ts` e `aresta_api/openapi/generated/ts/clima.ts`, e verificar 100% dos testes da função com `deno test -A --config supabase/functions/deno.json supabase/functions/sincronizar-clima-picos/`.
- [x] 2.3 Registrar `sincronizar-clima-picos` em `supabase/config.toml` (`verify_jwt = false`), na matriz de `.github/workflows/deploy-functions.yml` e em `supabase/functions/compartilhado/validador_cabecalhos_spdx_test.ts`, atualizar `AGENTS.md` e `README.md` do `aresta_backend`, rodar toda a suíte `deno test` do repositório e publicar/integrar o Pull Request em `aresta-climb/aresta_backend`.

## 3. Alinhamento de Repositórios Irmãos (`aresta_db`, `fixalog` e `arestaclimb.com`)

- [x] 3.1 Em worktree limpa de `aresta_db` (preservando alterações locais não relacionadas em `database/` e `generated/`): atualizar o submódulo `aresta_api`, escrever em TDD `tests/fronteiras_contratos_aresta_api_test.py` (bloqueando pastas `supabase/`/`cloudflare/`, `.proto` locais e URLs/rotas próprias hardcoded fora de `aresta_api`), refatorar `editor/core/cliente_auth_supabase.py` e `editor/core/codigo_sessao.py` para importar os stubs Python gerados, atualizar `AGENTS.md`, validar `uv run pytest` nos módulos afetados + `uv run ruff check` e publicar/integrar o Pull Request em `aresta-climb/aresta_db`.
- [x] 3.2 Em `fixalog` e `arestaclimb.com`: atualizar o submódulo `aresta_api` e adicionar o novo Princípio de Fronteiras de Repositório e Contratos Canônicos em `AGENTS.md`, validando as suítes de conformidade locais e publicando/integrando os respectivos Pull Requests.

## 4. Remoção do Passivo Supabase, Refatoração dos Clientes e Trava de CI (`aresta_app`)

- [x] 4.1 Atualizar o submódulo `frontend/lib/aresta_api` em `aresta_app`, remover integralmente os diretórios `supabase/` e `docs/arquitetura/sql/`, e escrever em TDD `frontend/test/architecture/fronteiras_contratos_aresta_api_test.dart` proibindo diretórios `supabase/`/`cloudflare/`, arquivos `.proto` fora de `aresta_api` e strings literais de hosts/rotas próprios do ecossistema (`*.supabase.co`, `/rest/v1/`, `/functions/v1/`, `/auth/v1/`, `/storage/v1/`) fora dos módulos gerados, constatando a falha inicial (Red).
- [x] 4.2 Refatorar `constantes_rede.dart`, `feedback_network_service.dart`, `cliente_clima_altimetria_supabase.dart`, `servico_malha_viaria_offline.dart` (preservando `Isolate.run`) e conversores de `modelos_clima_pico.dart` / `modelos_rede_viaria_aresta.dart` para utilizar exclusivamente as constantes e DTOs gerados em `openapi/generated/dart/{feedback,clima}.dart` (eliminando `gawgqiqzptckwghgqypt.supabase.co`), verificando aprovação dos testes 1:1 correspondentes.
- [x] 4.3 Refatorar `cliente_supabase_autenticacao.dart`, `sincronizador_perfil_supabase.dart`, `cliente_cadenas_supabase.dart`, `cliente_fila_interacoes_supabase.dart` e conversores de `cadena.dart` / `item_fila_interacao.dart` para serializar exclusivamente via `openapi/generated/dart/{perfil,caderneta,interacoes_comunidade}.dart`, verificando aprovação de todos os testes 1:1 e de `fronteiras_contratos_aresta_api_test.dart` (Green).
- [x] 4.4 Atualizar `AGENTS.md` e `docs/recursos/README.md` do `aresta_app` refletindo o novo Princípio XIII e a centralização do Supabase em `aresta_backend`, e executar `flutter analyze --fatal-infos --fatal-warnings` e `flutter test` em `frontend/` confirmando zero avisos e 100% dos testes aprovados.

## Workflow follow-up

- Sincronizar as especificações delta (`fronteiras-contratos-aresta-api` e `governanca-pea`) para `openspec/specs/` e arquivar a mudança `consolidar-supabase-backend-e-contratos-api` com `/openspec-archive-change`.
- Assinar commit (`git commit -s`), abrir Pull Request em `aresta-climb/aresta_app`, aguardar aprovação das verificações de CI e concluir o merge na branch `main`.
