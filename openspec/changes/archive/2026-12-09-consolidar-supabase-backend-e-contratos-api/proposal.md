# Proposal

## Why

A adição histórica da Edge Function `sincronizar-clima-picos` em `aresta_app/supabase/` e dos scripts DDL PostgreSQL em `aresta_app/docs/arquitetura/sql/` deixou código de servidor fora do pipeline de testes Deno e deploy automatizado do `aresta_backend`, além de espalhar DTOs JSON, decodificadores Protobuf manuais e URLs hardcoded (incluindo o domínio obsoleto `gawgqiqzptckwghgqypt.supabase.co`) fora da fonte única de contratos `aresta_api`. Consolidar 100% da infraestrutura Supabase em `aresta_backend`, formalizar todos os contratos HTTP/PostgREST/Auth em `aresta_api/openapi/` e instituir travas arquiteturais automatizadas no CI elimina duplicações silenciosas entre Dart, TypeScript e Python sem alterar nenhum comportamento funcional observável pelo escalador.

**Governança PEA**: Refatoração arquitetural e higienização técnica de passivo (Dispensa explícita de PEA prévia conforme regras de via rápida para refatorações sem alteração de produto, preservando 100% do comportamento funcional e protocolos existentes em produção).

## What Changes

- **Gerador Multi-Linguagem e Contratos Canônicos (`aresta_api`)**:
  - Evolução de `src/gerador_openapi.py` (com 100% de cobertura TDD) para suportar mapas tipados (`additionalProperties` mapeados para `dict[str, V]`, `Map<String, V>` e `Record<string, V>`), listas aninhadas (`array` de `array`, como `[[lon, lat]]`) e omissão de campos opcionais nulos na serialização `toJson()` em Dart (preservando cláusulas `DEFAULT` do PostgreSQL/PostgREST em inserções).
  - Criação de 4 contratos OpenAPI 3.1 segregados por consumidor em `openapi/` e geração determinística dos artefatos em `openapi/generated/{python,dart,ts}/`:
    - `openapi/clima.yaml`: tabelas `estado_clima_picos`, `snapshots_altimetria_picos` e `snapshots_malha_viaria_picos`, RPCs `rotacionar_*` e Edge Function `/functions/v1/sincronizar-clima-picos`.
    - `openapi/perfil.yaml`: rotas do Supabase Auth (`/auth/v1/*`), tabela `perfis`, bucket Storage `avatars` e RPC `excluir_minha_conta` (compartilhado entre `aresta_app`, Editor `aresta_db` e futuramente `fixalog`).
    - `openapi/caderneta.yaml`: tabela privada `cadenas` exclusiva da caderneta esportiva do `aresta_app`.
    - `openapi/interacoes_comunidade.yaml`: tabela `fila_interacoes` (votos de grau, comentários de beta e alertas rápidos de segurança).
  - Evolução de `src/validador_pea.py`, `peas/PEA-modelo.md`, `peas/PEA-0001-processo-evolucao-pea.md` e das skills `skills/explorar-pea/SKILL.md` e `skills/propor-pea/SKILL.md` exigindo declaração explícita dos contratos `aresta_api` na Seção 5 de toda PEA aprovada e proibindo infraestrutura de servidor fora do `aresta_backend`.
- **Consolidação Integral do Supabase (`aresta_backend`)**:
  - Migração de `sincronizar-clima-picos` (código e suíte de testes Deno 1:1) para `supabase/functions/sincronizar-clima-picos/`, registrando-a em `supabase/config.toml` (`verify_jwt = false`), na matriz de `.github/workflows/deploy-functions.yml` e em `validador_cabecalhos_spdx_test.ts`.
  - Remoção do parser manual `decodificador_indice_protobuf.ts` e das interfaces duplicadas em `tipos_clima.ts`, passando a importar diretamente `decodificarIndice` de `aresta_api/proto/generated/ts/indice.ts` e os contratos gerados de `aresta_api/openapi/generated/ts/clima.ts`.
  - Conversão de `supabase_contas_cadenas_interacoes.sql` e `supabase_clima_e_altimetria_picos.sql` em migrations timestampadas 100% idempotentes em `supabase/migrations/` (preservando intactos os dados existentes e o agendamento `pg_cron` ativo de 10 minutos) e movimentação de `powersync_sync_rules.yaml` para `supabase/powersync_sync_rules.yaml`.
- **Remoção do Passivo, Consumo de Stubs e Travas de CI (`aresta_app`, `aresta_db` e `AGENTS.md` do ecossistema)**:
  - Exclusão completa de `aresta_app/supabase/`, de `aresta_app/docs/arquitetura/sql/` e da URL legada `gawgqiqzptckwghgqypt.supabase.co` em `constantes_rede.dart` (alinhando o fallback de feedback a `openapi/generated/dart/feedback.dart`).
  - Refatoração da camada de transporte HTTP em `aresta_app` (`cliente_clima_altimetria_supabase.dart`, `servico_malha_viaria_offline.dart`, `cliente_supabase_autenticacao.dart`, `sincronizador_perfil_supabase.dart`, `cliente_cadenas_supabase.dart`, `cliente_fila_interacoes_supabase.dart` e `feedback_network_service.dart`) e em `aresta_db` (`editor/core/cliente_auth_supabase.py`) para consumir exclusivamente URLs, rotas e DTOs gerados em `aresta_api/openapi/generated/`, convertendo de/para os modelos ricos de domínio no Flutter.
  - Adição do novo Princípio de **Fronteiras de Repositório e Contratos Canônicos em `aresta_api`** nos `AGENTS.md` dos 6 repositórios (`aresta_api`, `aresta_backend`, `aresta_app`, `aresta_db`, `fixalog` e `arestaclimb.com`) e criação de suítes de testes estáticos de arquitetura em `aresta_app` e `aresta_db` proibindo diretórios `supabase/` ou `cloudflare/` locais e URLs/rotas próprias do ecossistema hardcoded fora dos artefatos gerados de `aresta_api` *(a migração dos `.proto` e clientes HTTP legados do `fixalog` permanece fora de escopo desta entrega, reservada para PEA dedicada)*.

## Capabilities

### New Capabilities
- `fronteiras-contratos-aresta-api`: Confinamento obrigatório de código serverless/migrations em `aresta_backend`, geração e consumo sem duplicação manual dos contratos OpenAPI/Protobuf/SQL compartilhados a partir de `aresta_api`, e fiscalização estática automatizada de fronteiras de rede e repositórios no CI.

### Modified Capabilities
- `governanca-pea`: Exigência estrutural validada por `validador_pea.py` de declaração explícita de contratos `aresta_api` na Seção 5 de PEAs aprovadas e verificação obrigatória de fronteiras entre processos nas skills `/explorar-pea` e `/propor-pea`.

## Impact

- `aresta_api`: `src/gerador_openapi.py`, `src/gerador_openapi_test.py`, `src/validador_pea.py`, `src/validador_pea_test.py`, `openapi/clima.yaml`, `openapi/perfil.yaml`, `openapi/caderneta.yaml`, `openapi/interacoes_comunidade.yaml`, `openapi/generated/{python,dart,ts}/*`, `peas/PEA-modelo.md`, `peas/PEA-0001-processo-evolucao-pea.md`, `skills/explorar-pea/SKILL.md`, `skills/propor-pea/SKILL.md`, `AGENTS.md` e `README.md`.
- `aresta_backend`: `supabase/functions/sincronizar-clima-picos/*`, `supabase/migrations/*_esquema_contas_cadenas_interacoes.sql`, `supabase/migrations/*_esquema_clima_altimetria_malha_viaria.sql`, `supabase/powersync_sync_rules.yaml`, `supabase/config.toml`, `supabase/functions/compartilhado/validador_cabecalhos_spdx_test.ts`, `.github/workflows/deploy-functions.yml`, submódulo `aresta_api`, `AGENTS.md` e `README.md`.
- `aresta_app`: remoção de `supabase/` e `docs/arquitetura/sql/`, atualização do submódulo `frontend/lib/aresta_api`, refatoração dos clientes HTTP/Supabase e conversores de DTO em `frontend/lib/`, novo teste `frontend/test/architecture/fronteiras_contratos_aresta_api_test.dart`, atualização de `docs/recursos/README.md` e `AGENTS.md`.
- `aresta_db`: atualização do submódulo `aresta_api`, refatoração de `editor/core/cliente_auth_supabase.py` + `editor/core/codigo_sessao.py` sobre `aresta_api.openapi.generated.python`, teste arquitetural de fronteiras e atualização de `AGENTS.md`.
- `fixalog` e `arestaclimb.com`: atualização de `AGENTS.md` e do submódulo `aresta_api`.
