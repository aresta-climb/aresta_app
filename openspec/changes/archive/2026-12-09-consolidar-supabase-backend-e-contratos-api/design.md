# Design

## Context

Veja `proposal.md` para a motivação. Atualmente o projeto Supabase único (`yzkhiaoqtxvvcyyuwmqg.supabase.co`) possui código e DDL divididos entre dois repositórios: `aresta_backend` hospeda `app-feedback`, `git-proxy`, `create-pr` e 12 migrations SQL versionadas via `supabase db push` no GitHub Actions, enquanto `aresta_app` mantém localmente `supabase/functions/sincronizar-clima-picos/` (fora do CI de PR do app, que só executa Flutter) e dois scripts DDL manuais em `docs/arquitetura/sql/`. Além disso, `src/gerador_openapi.py` em `aresta_api` ainda não compila dicionários tipados (`additionalProperties`), matrizes aninhadas (`array` de `array`) nem omite chaves opcionais nulas no `toJson()` em Dart.

## Goals / Non-Goals

**Goals:**
- Unificar 100% das Edge Functions, migrations PostgreSQL/RLS/RPCs e configuração PowerSync em `aresta_backend` sob CI e deploy automatizados.
- Formalizar toda a superfície HTTP, PostgREST, Storage e Supabase Auth em `aresta_api/openapi/` em 4 módulos coesos (`clima.yaml`, `perfil.yaml`, `caderneta.yaml` e `interacoes_comunidade.yaml`), gerando código Python, Dart e TypeScript determinístico.
- Garantir zero duplicação manual de URLs, rotas, decodificadores Protobuf e DTOs JSON na camada de transporte, mantendo modelos ricos de domínio (`DateTime`, enums com comportamento visual e invariantes físicas) desacoplados na UI/domínio do Flutter.
- Impor travas estáticas automatizadas no CI e no `validador_pea.py` impedindo reincidências.

**Non-Goals:**
- Migração dos arquivos `registro.proto` e `wizard.proto` ou dos clientes HTTP legados do repositório `fixalog` (reservada para PEA dedicada, pois envolve adequação de enums e `oneof`s do domínio pericial).
- Movimentação de tabelas SQLite estritamente internas de estado local do dispositivo que nunca cruzam fronteiras entre processos.
- Formalização em `aresta_api` de APIs externas de terceiros (Open-Meteo, RainViewer, CEMADEN, INPE, Overpass, GitHub, Sentry, Resend) consumidas internamente pelo `aresta_backend`.

## Decisions

### 1. Evolução Recursiva de Tipos em `gerador_openapi.py` e Semântica de `toJson()` em Dart
- **Escolha**: Substituir o modelo plano atual de `PropriedadeOpenApi` (limitado a listas de 1 nível e `object` opaco) por um descritor recursivo de tipo (`TipoOpenApi`: primitivo, `ref`, `lista(item)` ou `mapa(valor)` extraído de `additionalProperties`), emitindo `dict[str, V]` em Python, `Map<String, V>` (com `Map.map` recursivo em `fromJson`/`toJson`) em Dart e `Record<string, V>` em TypeScript, além de suportar listas aninhadas (`List<List<double>>` / `number[][]` / `list[list[float]]`). No Dart, campos não obrigatórios (`!obrigatoria`) passam a usar `if (campo != null) 'chave': valor` em `toJson()`, enquanto payloads de `PATCH` que precisam limpar explicitamente colunas anuláveis (ex.: limpar `texto_comentario` de um alerta) usam DTO específico com propriedade `required` + `anulavel` (que emite `'texto_comentario': textoComentario`).
- **Alternativas descartadas**:
  - Manter `Map<String, dynamic>` para `chuva_por_pico`, `altimetria_por_pico` e `saude_fontes`: descartado porque forçaria parsing manual fora do `aresta_api`, violando a regra de zero duplicação manual.
  - Emitir sempre `'campo': null` para campos opcionais em Dart: descartado porque o PostgREST interpreta `"id": null` ou `"criado_em": null` como inserção explícita de `NULL`, ignorando `DEFAULT gen_random_uuid()` e `DEFAULT now()` do PostgreSQL.

### 2. Separação entre `aresta_api/openapi/` (Superfície HTTP/PostgREST) e `aresta_backend/supabase/migrations/` (DDL PostgreSQL)
- **Escolha**: Manter `aresta_api/sql/` dedicado exclusivamente a esquemas SQLite/Cloudflare D1 compartilhados entre processos (validados em `sqlite3` `:memory:`), posicionando todo o DDL físico PostgreSQL (`TIMESTAMPTZ`, `JSONB`, triggers PL/pgSQL, políticas RLS e buckets Storage) em migrations idempotentes em `aresta_backend/supabase/migrations/` e modelando os contratos de leitura/escrita PostgREST, RPCs, Auth e Storage em 4 especificações `aresta_api/openapi/` (`clima.yaml`, `perfil.yaml`, `caderneta.yaml`, `interacoes_comunidade.yaml`).
- **Alternativas descartadas**:
  - Colocar SQL PostgreSQL em `aresta_api/sql/`: descartado porque o `gerador_sql.py` valida e extrai metadados executando o DDL diretamente no motor SQLite nativo, incompatível com PL/pgSQL, `JSONB` e `CREATE POLICY`.
  - Unificar todos os endpoints Supabase em um único YAML monolítico: descartado para não acoplar tipos exclusivos da caderneta privada (`cadenas`) ao Editor Desktop Python (`aresta_db`), que consome apenas `perfil.yaml`, `colaboracao.yaml` e `previa.yaml`.

### 3. Fronteira DTO Gerado vs Modelo de Domínio Rico no Cliente MVVM
- **Escolha**: Na camada de transporte HTTP (`ClienteClimaAltimetriaSupabase`, `ClienteMalhaViariaSupabase`, `ClienteSupabaseAutenticacao`, `SincronizadorPerfilSupabase`, `ClienteCadenasSupabase`, `ClienteFilaInteracoesSupabase`, `FeedbackNetworkService` e `ClienteAuthSupabase` no Python), toda comunicação JSON e construção de rotas utiliza exclusivamente as constantes e classes geradas em `aresta_api/openapi/generated/`. No Flutter, modelos de domínio ricos (`Cadena`, `ItemFilaInteracao`, `CotaAltimetricaPico`, `SnapshotClimaAltimetria`, `SnapshotMalhaViariaOffline`) expõem conversores tipados de/para os DTOs gerados, mantendo `DateTime`, validações físicas (ex.: limites DEM `-50m..4500m`, desserialização pesada em `Isolate.run` preservando o orçamento `< 4ms`) e métodos visuais. Em `sincronizar-clima-picos` (Deno/TS), onde não há camada de UI, os módulos usam diretamente as interfaces geradas de `openapi/generated/ts/clima.ts` e `decodificarIndice` de `proto/generated/ts/indice.ts`.
- **Alternativas descartadas**:
  - Substituir as classes de domínio do Flutter diretamente pelos DTOs planos gerados: descartado por degradar a ergonomia reativa e espalhar parsing repetitivo de `DateTime` e invariantes físicas pelos ViewModels e widgets.

### 4. Fiscalização em Duas Camadas (`validador_pea.py` + Testes Estáticos de Arquitetura)
- **Escolha**:
  1. Em `aresta_api/src/validador_pea.py`: exigir que toda PEA com `Status: Aprovada` (ou `Substituída por PEA-NNNN`) contenha na Seção `5. Impacto em Contratos e Repositórios` o item `- **Contratos aresta_api**:` preenchido (listando os arquivos `proto/`, `sql/` ou `openapi/` ou declarando ausência explícita de comunicação entre processos), atualizando `PEA-modelo.md` e `PEA-0001`.
  2. Em `aresta_app` (`frontend/test/architecture/fronteiras_contratos_aresta_api_test.dart`) e `aresta_db` (`tests/fronteiras_contratos_aresta_api_test.py`): verificar em todo PR que não existem pastas `supabase/` ou `cloudflare/`, scripts DDL Supabase ou arquivos `.proto` locais fora do submódulo `aresta_api`, e que nenhum arquivo de produção declara literais de host `*.supabase.co` ou prefixos `/rest/v1/`, `/functions/v1/`, `/auth/v1/` e `/storage/v1/` fora dos módulos gerados em `aresta_api/openapi/generated/`.

```mermaid
flowchart TD
    Specs["aresta_api: proto/ + sql/ + openapi/{clima,perfil,caderneta,interacoes_comunidade,feedback}.yaml"]
    Build["aresta_api/build.py -> generated/{python,dart,ts}"]
    Backend["aresta_backend: supabase/functions/sincronizar-clima-picos + supabase/migrations/*"]
    Supa["Supabase (yzkhiaoqtxvvcyyuwmqg): Auth + Storage + PostgREST + pg_cron 10min"]
    App["aresta_app: Clientes HTTP (DTOs gerados) -> Modelos Ricos MVVM / Isolate.run"]
    Editor["aresta_db: ClienteAuthSupabase + ServicoSubmissao (Stubs Python)"]

    Specs --> Build
    Build --> Backend
    Build --> App
    Build --> Editor
    Backend -- "supabase db push + functions deploy" --> Supa
    App -- "HTTPS Keep-Alive (ClienteHttpAresta)" --> Supa
    Editor -- "HTTPS OTP / Git Proxy" --> Supa
```

## Risks / Trade-offs

- **[Aplicação de migrations sobre tabelas já existentes em produção no `supabase db push`]** → Todas as instruções em `*_esquema_contas_cadenas_interacoes.sql` e `*_esquema_clima_altimetria_malha_viaria.sql` serão estritamente idempotentes e não-destrutivas (`CREATE TABLE IF NOT EXISTS`, `ADD COLUMN IF NOT EXISTS`, `CREATE OR REPLACE FUNCTION`, `DROP POLICY IF EXISTS` seguido de `CREATE POLICY`, sem `DROP TABLE`), e não removerão o job ativo `pg_cron` de 10 minutos no banco.
- **[Desserialização de payloads grandes de malha viária/clima no UI Isolate ao adotar DTOs gerados]** → Manter a invocação de `fromJson` + conversão de domínio dentro de `Isolate.run` em `ClienteMalhaViariaSupabase.buscarSnapshotRemoto()`, respeitando estritamente o orçamento de meio frame (`< 4ms` a `120fps`).
- **[Ordem de atualização do submódulo Git `aresta_api` entre múltiplos repositórios]** → Publicar e integrar primeiro o PR do `aresta_api` na `main`, para que os PRs subsequentes de `aresta_backend`, `aresta_db`, `fixalog`, `arestaclimb.com` e `aresta_app` apontem o ponteiro do submódulo para um commit já estável e público em `origin/main` de `aresta-climb/aresta_api`.

## Migration Plan

1. **`aresta_api`**: Implementar em TDD as evoluções de `gerador_openapi.py` e `validador_pea.py`, adicionar `clima.yaml`, `perfil.yaml`, `caderneta.yaml` e `interacoes_comunidade.yaml`, atualizar skills/`PEA-modelo.md`/`PEA-0001`/`AGENTS.md`, rodar `uv run python build.py` e abrir/integrar PR em `aresta-climb/aresta_api`.
2. **`aresta_backend`**: Atualizar submódulo `aresta_api`, migrar `sincronizar-clima-picos` (consumindo `proto/generated/ts` e `openapi/generated/ts/clima.ts`), adicionar as 2 migrations SQL idempotentes e `powersync_sync_rules.yaml`, atualizar `config.toml`, `deploy-functions.yml`, `validador_cabecalhos_spdx_test.ts` e `AGENTS.md`, validar 100% da suíte `deno test` e abrir/integrar PR em `aresta-climb/aresta_backend` (acionando o deploy automatizado na mesma URL `yzkhiaoqtxvvcyyuwmqg`).
3. **`aresta_db`, `fixalog` e `arestaclimb.com`**: Atualizar submódulo `aresta_api` e `AGENTS.md` nos três repositórios (e no `aresta_db` refatorar `cliente_auth_supabase.py` / `codigo_sessao.py` + adicionar `tests/fronteiras_contratos_aresta_api_test.py`, preservando alterações locais não relacionadas em `database/` e `generated/` via worktree limpa), abrindo e integrando os respectivos PRs.
4. **`aresta_app`**: Atualizar submódulo `frontend/lib/aresta_api`, remover `supabase/`, `docs/arquitetura/sql/` e a URL obsoleta `gawgqiqzptckwghgqypt`, refatorar todos os clientes HTTP sobre os DTOs gerados, adicionar `fronteiras_contratos_aresta_api_test.dart`, atualizar `AGENTS.md` e `docs/recursos/README.md`, validar `flutter analyze` + `flutter test`, arquivar a mudança OpenSpec e abrir/integrar o PR em `aresta-climb/aresta_app`.
