# Tasks

## 1. Contratos Canônicos e Utilitários Compartilhados (`aresta_api`)

- [x] 1.1 Atualizar `openapi/perfil.yaml` (OTP de 6 a 8 dígitos, `clube_associacao` anulável em `LinhaPerfilPublico` e `MetadadosUsuarioAuth` com serialização explícita de `null` em campos anuláveis `required` no `gerador_openapi.py`, remoção de `nome_completo` e das rotas legadas `/storage/v1/object/avatars/*`), criar `openapi/midia_perfil.yaml` (`PUT /api/v1/perfil/midia/avatar.webp`, `DELETE /api/v1/perfil/midia`, `GET /perfil/{autor_id_publico}/{arquivo}`) e verificar que `pytest` passa com 100% de cobertura no `gerador_openapi`.
- [x] 1.2 Implementar e testar com TDD os módulos compartilhados `endereco_midia_perfil` e `catalogo_clubes_associacoes` em Python, Dart e TypeScript no `aresta_api`, executar `uv run python build.py -f` e validar `pytest`, `ruff` e `mypy`.

## 2. Backend, Migration SQL e Endpoints R2 (`aresta_backend`)

- [x] 2.1 Atualizar submódulo `aresta_api` no `aresta_backend`, criar a migration SQL idempotente unificando `public.perfis` (`clube_associacao VARCHAR(160)`, remoção de `trg_auth_users_criar_perfil`, `criar_perfil_automatico_novo_usuario()` e `DEFAULT 'Escalador Aresta'`) e ajustar `cliente_supabase_controle.ts` (`create-pr`) para priorizar `public.perfis.autor_nome_publico`, validando com os testes Deno das Edge Functions.
- [x] 2.2 Adicionar `Disallow: /perfil/` ao `robots.txt` de `serving.arestaclimb.com` e implementar com TDD + Fakes determinísticos os endpoints autenticados `PUT /api/v1/perfil/midia/avatar.webp` (`RIFF....WEBP`, `<= 512 KB`, SHA-256 64c, autorização RLS em `public.perfis`) e `DELETE /api/v1/perfil/midia` no Worker `cloudflare/app-links` com binding R2 `SERVING_BUCKET` (`aresta-serving`), validando 100% da suíte `deno test` / `npm test`.

## 3. Políticas de Privacidade (`arestaclimb.com`)

- [x] 3.1 Atualizar `public/docs/politica-de-privacidade.md`, `politica-de-privacidade-fixalog.md` e `politica-de-privacidade-editor.md` documentando `public.perfis` (`autor_id_publico` NanoID 14c, `autor_nome_publico`, `clube_associacao`, `avatar_url`), armazenamento de avatares `512x512` WebP no Cloudflare R2 (`serving.arestaclimb.com/perfil/...` com `no-robots`/`noindex`) e exclusão integral, verificando o build e testes do `arestaclimb.com`.

## 4. Aplicativo Móvel Aresta (`aresta_app`)

- [x] 4.1 Atualizar submódulos `frontend/lib/aresta_api` e `frontend/legal/repo`, executar `update_legal_version.dart` para sincronizar `versao_termos.dart` e ampliar `fronteiras_contratos_aresta_api_test.dart` para fiscalizar `/api/v1/perfil/`, verificando aprovação do teste arquitetural.
- [x] 4.2 Implementar com TDD o alinhamento do Magic Code OTP para 6 a 8 dígitos, `AutofillHints.email`/`AutofillHints.oneTimeCode`, submissão via teclado (`onSubmitted`) e cooldown mínimo de `3s` sincronizado com mensagens `after X seconds` do servidor em `ServicoAutenticacaoLocal`, `TradutorErrosAutenticacao`, `LoginViewModel` e `CartaoCodigoEmailLogin`, validando com os testes espelhados.
- [x] 4.3 Remover `PerfilEscalador.apelidoPadrao` (`'Escalador Aresta'`), adicionar `clubeAssociacao` e `precisaCompletarPerfil` ao modelo/serviços (`PerfilEscalador`, `SincronizadorPerfilSupabase`, `ClienteSupabaseAutenticacao`, `ServicoAutenticacao`), migrar upload/remoção de avatar para o R2 (`midia_perfil` + limpeza *Fail-Fast* antes de `excluir_minha_conta`) e atualizar `SeletorFotoPerfil` / `MainActivity.kt` / `AppDelegate.swift` para `512x512` WebP `q=80` fora da thread de UI, validando 100% dos testes unitários espelhados.
- [x] 4.4 Implementar com TDD o fluxo/diálogo unificado de **Completar Perfil (1º login)** e **Editar Perfil** (`DialogoEditarPerfil` / `EdicaoPerfilViewModel` / `LoginPage` / `HubPerfilCadernetaPage`) com aviso de visibilidade pública, pré-preenchimento OAuth (incluindo conversão WebP de foto OAuth confirmada), opção de avatar padrão Aresta, dropdown pesquisável de clubes/associações do Brasil (`"Não sou associado"` e `"Outro"`), atualizar `ServidorSmokeCi` / `ExecutorJornadaSmoke` e validar `flutter analyze` + `flutter test` com 100% de cobertura nos arquivos tocados.

## 5. Aplicativos Irmãos (`fixalog` e `aresta_db`)

- [x] 5.1 No `fixalog`: atualizar submódulos `aresta_api` e `app/legal/repo`, rodar `atualizar_versao_legal.dart`, migrar `AutenticacaoNuvemService` e `IdentityFormViewModel` / UI de identidade para `public.perfis` (`autor_id_publico`, `autor_nome_publico`, `clube_associacao`, `avatar_url` `512x512` WebP `q=80` no R2 e dropdown de clubes), removendo o toggle `"Atualizar nome no Aresta"` e campos duplicados `*_fixalog`, e validar `flutter analyze` + `flutter test`.
- [x] 5.2 No `aresta_db`: atualizar submódulo `aresta_api`, corrigir cabeçalho `Authorization` sem `Bearer sb_publishable_` em chamadas públicas do `ClienteAuthSupabase`, remover restrição de 2 palavras em `DialogoPerfilAutor` unificando onboarding/edição com `public.perfis` (nome livre, avatar `512x512` WebP `q=80` em `QThread` para o R2, dropdown de clubes e link da política de privacidade) e validar `pytest`, `ruff` e `mypy`.

## Workflow follow-up

- Sincronizar delta specs e arquivar a mudança OpenSpec `unificar-perfil-publico-avatares-r2-e-otp` no `aresta_app`.
- Realizar commits assinados (`-s`), push, merge na `main` e deploy da infraestrutura atualizada.
