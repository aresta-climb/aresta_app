# Proposal

## Why

Atualmente, a identidade pública do usuário e o fluxo de login por código OTP de e-mail divergem entre os três aplicativos do ecossistema (`aresta_app`, `fixalog` e `aresta_db`): o `aresta_app` aceita apenas 6 dígitos no OTP enquanto o `aresta_db` aceita 6 a 8 dígitos e envia indevidamente `Authorization: Bearer sb_publishable_...` em rotas públicas do GoTrue; novos usuários recebem silenciosamente o nome sintético `'Escalador Aresta'` por gatilho SQL em vez de completarem explicitamente seu perfil público; o `fixalog` mantém campos duplicados em `user_metadata` com toggle separado e o `aresta_db` exige artificialmente nome composto; e os avatares de perfil são enviados ao Supabase Storage sob `{user_id}/avatar.webp` (`256x256`) em vez do Cloudflare R2 (`serving.arestaclimb.com`) indexado pelo `autor_id_publico` (NanoID 14c). Unificar esses contratos agora garante soberania de dados (LGPD), zero custo de egress de Storage/Workers na leitura pública de avatares, zero valores fictícios padrão em produção e paridade completa de perfil e políticas de privacidade nos três aplicativos.

> **Governança PEA:** Dispensa explícita de PEA autorizada pelo mantenedor nesta frente transversal, visto que o processo formal de PEAs ainda não entrou em operação obrigatória no ciclo atual.

## What Changes

- **Alinhamento de Magic Code OTP (6 a 8 dígitos) e UX de Login (`aresta_app` e `aresta_db`):**
  - **BREAKING**: Ampliar a validação e formatação do código OTP numérico no `aresta_app` de exatamente 6 dígitos para **6 a 8 dígitos**, igualando ao `aresta_db` para suportar qualquer `Email OTP Length` configurado no Supabase Auth.
  - Adicionar `AutofillHints.email`, `AutofillHints.oneTimeCode`, submissão direta pelo teclado (`TextInputAction.send` / `TextInputAction.done` + `onSubmitted`) e cooldown mínimo anti-duplo-toque de `3s` sincronizado com respostas `after X seconds` do servidor no `aresta_app`.
  - Corrigir o `ClienteAuthSupabase` do `aresta_db` para omitir `Authorization: Bearer` quando não houver JWT de sessão autenticado e a chave configurada for opaca (`sb_publishable_...`).
- **Perfil Público Unificado (`public.perfis`) e Onboarding Explícito sem `'Escalador Aresta'` (`aresta_api`, `aresta_backend`, `aresta_app`, `fixalog`, `aresta_db`):**
  - **BREAKING**: Remover o gatilho automático `trg_auth_users_criar_perfil` (`criar_perfil_automatico_novo_usuario()`) e o `DEFAULT 'Escalador Aresta'` de `public.perfis.autor_nome_publico` no PostgreSQL, além de eliminar `PerfilEscalador.apelidoPadrao` no código de produção (Princípios VIII e XI). A ausência de linha em `public.perfis` passa a indicar deterministicamente primeiro login pendente de onboarding.
  - Adicionar a coluna opcional `clube_associacao VARCHAR(160)` em `public.perfis` e no contrato canônico `aresta_api/openapi/perfil.yaml` (`LinhaPerfilPublico` e `MetadadosUsuarioAuth`), removendo campos legados fragmentados (`nome_completo`, `nome_completo_fixalog`, `clube_associacao_fixalog`) e o toggle `"Atualizar nome no Aresta"` do `fixalog`, bem como a restrição de duas palavras no `aresta_db`.
  - Disponibilizar em `aresta_api` o catálogo compartilhado de federações, associações e clubes de escalada do Brasil (com `"Não sou associado"` -> `null` na primeira posição e `"Outro"` com texto livre até 160 caracteres ao final).
  - Unificar a experiência de **"Completar Perfil" (1º login)** e **"Editar Perfil"** nos 3 aplicativos: pré-preenchimento editável de nome e foto quando vindos de provedor OAuth (Google, Apple, GitHub), campo em branco no login por OTP de e-mail, aviso explícito de visibilidade pública do nome de exibição, upload de foto `512x512` WebP `q=80` (ou escolha explícita do avatar padrão do Aresta com `avatar_url = null`) e seleção opcional de clube/associação.
  - Atualizar `supabase/functions/compartilhado/cliente_supabase_controle.ts` (`create-pr`) para priorizar `public.perfis.autor_nome_publico` na autoria de Pull Requests do Editor.
- **Pasta de Mídia do Usuário e Avatares no Cloudflare R2 (`serving.arestaclimb.com`) + Biblioteca `endereco_midia_perfil`:**
  - **BREAKING**: Substituir o bucket `avatars` do Supabase Storage pelo bucket Cloudflare R2 `aresta-serving` sob `https://serving.arestaclimb.com/perfil/{autor_id_publico}/avatar.webp?v={sha256}` (SHA-256 hexadecimal completo de 64 caracteres).
  - Formalizar o contrato OpenAPI 3.1 `aresta_api/openapi/midia_perfil.yaml` e a biblioteca canônica `endereco_midia_perfil` (Dart, Python e TypeScript) para construção/validação estrita de chaves R2 e URLs públicas versionadas.
  - Implementar endpoints autenticados `PUT /api/v1/perfil/midia/avatar.webp` e `DELETE /api/v1/perfil/midia` no Worker de borda em `aresta_backend` (validando o JWT do usuário contra `public.perfis` sob RLS, magic bytes `RIFF....WEBP` e limite `<= 512 KB`), mantendo `GET /perfil/*` servido 100% direto pelo Custom Domain do R2 sem consumo de Worker, com `Disallow: /perfil/` em `serving.arestaclimb.com/robots.txt`.
  - Garantir limpeza *Fail-Fast* de `perfil/{autor_id_publico}/*` no R2 ao remover foto personalizada ou antes de executar `excluir_minha_conta`.
- **Políticas de Privacidade e Sincronização Legal In-App (`arestaclimb.com`, `aresta_app`, `fixalog`, `aresta_db`):**
  - Atualizar `politica-de-privacidade.md`, `politica-de-privacidade-fixalog.md` e `politica-de-privacidade-editor.md` detalhando `public.perfis` (`autor_id_publico` NanoID 14c, `autor_nome_publico`, `clube_associacao`, `avatar_url`), armazenamento de avatares no Cloudflare R2 (`serving.arestaclimb.com/perfil/...` com `no-robots`/`noindex`) e exclusão integral.
  - Atualizar os submódulos `legal/repo`, executar `update_legal_version.dart` (`aresta_app`) e `atualizar_versao_legal.dart` (`fixalog`), e expor link direto da política de privacidade na interface de autenticação/perfil do `aresta_db`.

## Capabilities

### New Capabilities
- `perfil-publico-e-midia-r2`: Identidade pública unificada em `public.perfis` (`autor_id_publico` NanoID 14c, `autor_nome_publico` livre sem defaults fictícios, `clube_associacao` opcional com catálogo nacional e `avatar_url`), onboarding obrigatório no primeiro login, edição unificada de perfil e ciclo de vida de avatares `512x512` WebP (`q=80`, `<= 512 KB`) no Cloudflare R2 (`serving.arestaclimb.com/perfil/{autor_id_publico}/avatar.webp?v={sha256}`) com remoção antes da exclusão de conta.

### Modified Capabilities
- `autenticacao-escalador`: Amplia o código OTP por e-mail para aceitar de 6 a 8 dígitos numéricos, adiciona dicas de autopreenchimento (`AutofillHints`), submissão via teclado (`onSubmitted`) e cooldown mínimo de 3 segundos sincronizado com rate-limit do servidor, além de conduzir contas recém-autenticadas sem registro em `public.perfis` à etapa explícita de conclusão de perfil.
- `fronteiras-contratos-aresta-api`: Registra o contrato canônico `midia_perfil` e utilitários compartilhados de mídia/associações em `aresta_api`, vedando literais hardcoded de `serving.arestaclimb.com` e `/api/v1/perfil/` fora dos módulos compilados.

## Impact

- **`aresta_api`**: `openapi/perfil.yaml`, novo `openapi/midia_perfil.yaml`, módulos compartilhados `endereco_midia_perfil` e `catalogo_clubes_associacoes` (Python, Dart e TypeScript) e artefatos gerados via `build.py -f`.
- **`aresta_backend`**: Nova migration SQL em `supabase/migrations/`, atualização de `cliente_supabase_controle.ts`, endpoints `PUT`/`DELETE` de mídia de perfil com binding R2 `SERVING_BUCKET` (`aresta-serving`) e `Disallow: /perfil/` em `cloudflare/app-links/src/index.ts`.
- **`arestaclimb.com`**: `public/docs/politica-de-privacidade.md`, `politica-de-privacidade-fixalog.md` e `politica-de-privacidade-editor.md`.
- **`aresta_app`**: `PerfilEscalador`, `ServicoAutenticacao`, `ClienteSupabaseAutenticacao`, `SincronizadorPerfilSupabase`, `LoginViewModel`, `CartaoCodigoEmailLogin`, `LoginPage`, `SeletorFotoPerfil` (`512x512` WebP `q=80` off-UI-thread em `MainActivity.kt` / `AppDelegate.swift`), fluxo/diálogo unificado de Completar/Editar Perfil com dropdown de clubes, `ServidorSmokeCi` / `ExecutorJornadaSmoke`, `fronteiras_contratos_aresta_api_test.dart` e `versao_termos.dart`.
- **`fixalog` e `aresta_db`**: Consumo dos contratos `perfil` e `midia_perfil` do `aresta_api`, onboarding/edição unificados com avatar `512x512` WebP `q=80` no R2 e dropdown de clubes, remoção de `atualizarNomeNoAresta` (`fixalog`) e `Bearer sb_publishable_` / trava de 2 palavras (`aresta_db`), e atualização legal in-app.
