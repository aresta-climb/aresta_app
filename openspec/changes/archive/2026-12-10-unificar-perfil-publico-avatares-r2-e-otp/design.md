# Design

## Context

Conforme motivação descrita em `proposal.md`, o ecossistema Aresta Climb conta com três clientes (`aresta_app`, `fixalog` e `aresta_db`), um backend centralizado (`aresta_backend`: Supabase + Cloudflare Workers + R2/D1), um repositório canônico de contratos (`aresta_api`) e o portal institucional/jurídico (`arestaclimb.com`).

Restrições arquiteturais vigentes:
- **Princípio XIII (`AGENTS.md`):** Nenhuma URL ou rota própria do ecossistema pode ser codificada literalmente nos clientes fora de `aresta_api`, e toda infraestrutura SQL/Workers reside em `aresta_backend`.
- **Princípios VIII e XI (`AGENTS.md`):** Proibição absoluta de dados sintéticos/defaults inventados como `'Escalador Aresta'` e filosofia *Fail-Fast* (sem engolir falhas na exclusão de conta ou upload de mídia).
- **Princípio IX (`AGENTS.md`):** Recorte e compressão `512x512` WebP `q=80` jamais podem bloquear a thread de UI além de meio frame (`< 8ms`).
- **Custo Zero de Worker em Leituras Estáticas:** O domínio `serving.arestaclimb.com` já é Custom Domain direto do bucket R2 `aresta-serving` (com rota pontual `serving.arestaclimb.com/robots.txt` atendida pelo Worker `aresta-app-links`), permitindo que `99,99%` das leituras (`GET /perfil/...`) sejam entregues pela CDN/R2 sem invocar Workers.

## Goals / Non-Goals

**Goals:**
- Unificar o schema e o fluxo de `public.perfis` (`user_id`, `autor_id_publico`, `autor_nome_publico`, `avatar_url`, `clube_associacao`) entre `aresta_app`, `fixalog`, `aresta_db` e `aresta_backend`.
- Eliminar o gatilho `trg_auth_users_criar_perfil` e qualquer default `'Escalador Aresta'`, tornando a ausência de linha em `public.perfis` o sinal determinístico de primeiro login pendente de onboarding.
- Padronizar avatares em `512x512` WebP (`q=80`, teto `512 KB`) no bucket R2 `aresta-serving` sob `https://serving.arestaclimb.com/perfil/{autor_id_publico}/avatar.webp?v={sha256}` com biblioteca canônica `endereco_midia_perfil` em Dart, Python e TypeScript.
- Aceitar códigos OTP numéricos de 6 a 8 dígitos com melhorias de UX no `aresta_app` e cabeçalhos GoTrue limpos no `aresta_db`.
- Atualizar e sincronizar as três políticas de privacidade in-app.

**Non-Goals:**
- Adicionar login por código OTP de e-mail ao `fixalog` (o `fixalog` permanece exclusivamente OIDC Google/Apple devido ao atestado criptográfico OpenPubkey com `nonce` da chave ECDSA local).
- Criar coluna separada de nome civil completo privado no Supabase (o nome público livre `autor_nome_publico` atende aos três aplicativos).
- Restringir leitura pública de avatares por token ou `{salt}` secreto na URL (o avatar já aparece publicamente em comentários e croquis; a proteção adequada é o NanoID 14c aleatório somado a `Disallow: /perfil/` e `X-Robots-Tag: noindex, noimageindex`).

## Decisions

### 1. Roteamento Híbrido em `serving.arestaclimb.com` (Leitura R2 Direta vs. Escrita Autenticada via Worker)
- **Escolha:** Manter `GET https://serving.arestaclimb.com/perfil/{autor_id_publico}/avatar.webp?v={sha256}` servido diretamente pelo R2 Custom Domain (`aresta-serving`, zero cota de Worker) e adicionar ao Worker `aresta-app-links` (que já atende `serving.arestaclimb.com/robots.txt`) a rota `serving.arestaclimb.com/api/v1/perfil/midia*` com binding R2 `SERVING_BUCKET` (`aresta-serving`) para `PUT /api/v1/perfil/midia/avatar.webp` e `DELETE /api/v1/perfil/midia`.
- **Alternativas descartadas:**
  - *Supabase Storage (`avatars/{user_id}/avatar.webp`)*: acoplava a URL pública ao `auth.uid()` privado e consumia cota de egress do Supabase Storage.
  - *Proxy de `GET` via Worker (`aresta.cc/perfil/...`)*: consumiria invocações de Worker em cada exibição de avatar em listas de comentários.
  - *`{salt}` adicional no caminho*: complexidade de schema sem ganho real de privacidade, já que a URL completa do avatar é pública onde o autor interage.

```mermaid
sequenceDiagram
    participant App as App / Editor
    participant Supa as Supabase (Auth + PostgREST RLS)
    participant Worker as Worker (serving.../api/v1/perfil/midia*)
    participant R2 as R2 Custom Domain (serving.../perfil/*)

    App->>Supa: 1. Login OIDC ou OTP (6..8 dígitos)
    App->>Supa: 2. GET /rest/v1/perfis?user_id=eq.{uid}
    alt Lista vazia (1º login)
        App->>App: 3. Abre "Completar Perfil" (nome, foto 512x512 WebP, clube)
    end
    App->>Supa: 4. POST /rest/v1/perfis (upsert nome, NanoID 14c, clube)
    opt Upload de nova foto (ou foto OAuth convertida p/ WebP)
        App->>Worker: 5. PUT /api/v1/perfil/midia/avatar.webp (Bearer JWT + bytes WebP <= 512KB)
        Worker->>Supa: 6. GET /rest/v1/perfis?select=autor_id_publico (sob RLS do JWT)
        Worker->>R2: 7. R2.put("perfil/{autor_id_publico}/avatar.webp")
        Worker-->>App: 8. 200 OK { avatar_url: ".../avatar.webp?v={sha256}", sha256 }
        App->>Supa: 9. POST /rest/v1/perfis (atualiza avatar_url)
    end
    App->>R2: 10. GET /perfil/{autor_id_publico}/avatar.webp?v={sha256} (CDN direta, 0 Worker)
```

### 2. Ordem de Gravação e Autorização de Escrita no R2 via RLS de `public.perfis`
- **Escolha:** O cliente realiza primeiro o upsert da linha em `public.perfis` (`autor_id_publico`, `autor_nome_publico`, `clube_associacao`), garantindo que o PostgreSQL valide unicidade (`UNIQUE`) e posse (`auth.uid() = user_id`) do `autor_id_publico`. Em seguida, no upload (`PUT`) ou remoção (`DELETE`) de mídia, o Worker repassa o `Authorization: Bearer <jwt>` recebido a `GET /rest/v1/perfis?select=autor_id_publico` usando a publishable key do Supabase: como `public.perfis` possui RLS estrita (`USING (auth.uid() = user_id)`), o PostgREST devolve exclusivamente o `autor_id_publico` pertencente ao titular do JWT, impedindo qualquer escrita cruzada em pasta alheia sem precisar de `service_role` no Worker de borda.

### 3. Pipeline `512x512` WebP (`q=80`) Fora da Thread de UI nos 3 Aplicativos
- **Escolha:** Reutilizar as bibliotecas nativas já instaladas nos três projetos sem introduzir novos pacotes externos:

| Cliente | Pipeline de Recorte `1:1` e Codificação WebP `512x512` (`q=80`) |
| :--- | :--- |
| `aresta_app` | Android (`MainActivity.kt`): EXIF + *center-crop* `512x512` + `WEBP_LOSSY` (`80`) em `Dispatchers.Default`. iOS (`AppDelegate.swift` + `SeletorFotoPerfilNativo`): recorte quadrado `512x512` off-main-thread + `FlutterImageCompress.compressWithList(..., format: CompressFormat.webp, quality: 80)`. Retorno em `Uint8List` puro. |
| `fixalog` | Canal nativo enxuto equivalente / `image_picker` + recorte quadrado `512x512` + `FlutterImageCompress` (`CompressFormat.webp`, `quality: 80`), além de transcodificação única de eventual foto OAuth confirmada. |
| `aresta_db` | `QThread` de background usando `Pillow` + `pillow-heif`: `ImageOps.exif_transpose` + `ImageOps.fit((512, 512), LANCZOS)` + `.save(format="WEBP", quality=80)`. |

### 4. Contratos Canônicos em `aresta_api` (`perfil.yaml`, `midia_perfil.yaml`, `endereco_midia_perfil` e `catalogo_clubes_associacoes`)
- **Escolha:**
  - Em `openapi/perfil.yaml`: adicionar `clube_associacao` (`type: [string, "null"]`) em `LinhaPerfilPublico` e `MetadadosUsuarioAuth`, remover `nome_completo` legado e remover as rotas obsoletas `/storage/v1/object/avatars/*` (corte limpo — Princípio VIII). Tornar `avatar_url` e `clube_associacao` explícitos na serialização JSON de `LinhaPerfilPublico` para que `POST /rest/v1/perfis?on_conflict=user_id` limpe valores antigos para `null` quando o usuário remover foto ou associação.
  - Novo `openapi/midia_perfil.yaml`: servidor canônico `https://serving.arestaclimb.com`, rotas `PUT /api/v1/perfil/midia/avatar.webp`, `DELETE /api/v1/perfil/midia` e `GET /perfil/{autor_id_publico}/{arquivo}`, e DTOs `RespostaUploadMidiaPerfil` / `RespostaRemocaoMidiaPerfil` / `ErroMidiaPerfil`.
  - Módulos utilitários compartilhados gerados/mantidos em `aresta_api` para Python, Dart e TypeScript: `endereco_midia_perfil` (validação regex `^[0-9A-Za-z]{14}$`, bloqueio de `..`/`/`, montagem e parsing de URL com `?v={sha256}` de 64 hex) e `catalogo_clubes_associacoes` (lista canônica nacional com `CBME`, `ABEE`, federações estaduais e clubes tradicionais).

## Risks / Trade-offs

- **[Falha parcial ao excluir conta se o R2 estiver indisponível]** → Executar `DELETE /api/v1/perfil/midia` **antes** da RPC `excluir_minha_conta`. Se o R2 falhar, abortar *Fail-Fast* mantendo a sessão viva para nova tentativa, evitando arquivos órfãos sem dono no R2 após a remoção de `public.perfis`.
- **[Foto externa do provedor OAuth (Google/GitHub) inacessível ou lenta no momento do onboarding]** → Ao confirmar o formulário de conclusão de perfil com foto OAuth pré-preenchida, baixar e converter em background com timeout curto; caso o usuário troque por arquivo local ou escolha "Usar avatar padrão do Aresta", nenhum download externo é realizado.
- **[PostgREST ignorar limpeza para `null` em campos opcionais omitidos no JSON]** → Garantir que `upsert` de `public.perfis` envie explicitamente `"avatar_url": null` e `"clube_associacao": null` quando limpos pelo usuário.

## Migration Plan

1. Publicar contratos e utilitários em `aresta_api` (`build.py -f`).
2. Aplicar migration SQL idempotente em `aresta_backend` (adicionando `clube_associacao VARCHAR(160)`, removendo `trg_auth_users_criar_perfil`, `criar_perfil_automatico_novo_usuario()`, `DEFAULT 'Escalador Aresta'` e políticas do bucket legado `avatars`, além de higienizar eventuais registros residuais `'Escalador Aresta'` se necessário) e fazer deploy do Worker `aresta-app-links` com binding `SERVING_BUCKET` (`aresta-serving`) e rota `serving.arestaclimb.com/api/v1/perfil/midia*`.
3. Publicar as três políticas de privacidade atualizadas em `arestaclimb.com`.
4. Atualizar `aresta_app`, `fixalog` e `aresta_db` com o submódulo `aresta_api`, sincronizar os textos legais (`update_legal_version.dart` / `atualizar_versao_legal.dart`), validar 100% da suíte de testes e integrar na `main`.
