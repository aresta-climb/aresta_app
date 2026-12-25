# perfil-publico-e-midia-r2 Specification

## Purpose

Padroniza a identidade pública unificada do usuário em `public.perfis` (`autor_id_publico` NanoID 14c, `autor_nome_publico` livre sem valores fictícios, `clube_associacao` opcional e `avatar_url`), o onboarding obrigatório no primeiro login, a edição unificada de perfil e o armazenamento de avatares `512x512` WebP (`q=80`, `<= 512 KB`) no Cloudflare R2 (`serving.arestaclimb.com/perfil/{autor_id_publico}/avatar.webp?v={sha256}`).

## Requirements

### Requirement: Ausência Absoluta de Apelido Fictício Padrão em Produção
O sistema MUST NOT atribuir automaticamente o nome `'Escalador Aresta'` ou qualquer outro apelido sintético padrão a contas recém-autenticadas ou perfis locais não personalizados, nem manter gatilhos automáticos de banco de dados que criem linhas em `public.perfis` sem confirmação explícita do titular.

#### Scenario: Primeiro login sem registro prévio em public.perfis
- **WHEN** um usuário conclui a autenticação e `GET /rest/v1/perfis` retorna lista vazia para o seu `user_id`
- **THEN** o sistema MUST marcar o cadastro de perfil como pendente de conclusão sem gravar `'Escalador Aresta'` nem prefixos de e-mail em `public.perfis`

#### Scenario: Uso offline da caderneta sem conta autenticada
- **WHEN** o usuário utiliza a caderneta local sem vincular conta nem definir nome público
- **THEN** o modelo de perfil local MUST manter o nome público vazio sem fabricar `'Escalador Aresta'` como dado persistido

### Requirement: Fluxo Unificado de Conclusão no Primeiro Login e Edição de Perfil
O sistema MUST apresentar no primeiro login (e reutilizar na edição posterior de perfil) um formulário contendo: nome público de exibição livre (`1` a `50` caracteres, não-único, sem exigir sobrenome) com aviso explícito de visibilidade pública, foto de perfil opcional (ou avatar padrão do Aresta com `avatar_url = null`) e seleção opcional de clube ou associação de escalada (`<= 160` caracteres).

#### Scenario: Pré-preenchimento inteligente em login social OAuth
- **WHEN** um novo usuário entra via provedor OAuth (Google, Apple ou GitHub) que fornece nome ou foto
- **THEN** o formulário de conclusão de perfil MUST pré-preencher o nome e a foto sugeridos permitindo edição livre ou troca pelo avatar padrão antes de gravar `public.perfis`

#### Scenario: Campo de nome em branco no primeiro login via código OTP de e-mail
- **WHEN** um novo usuário entra via código OTP numérico de e-mail sem registro prévio em `public.perfis`
- **THEN** o formulário de conclusão de perfil MUST iniciar com o campo de nome em branco e exigir preenchimento explícito (`1` a `50` caracteres) para concluir o cadastro

#### Scenario: Seleção opcional de clube ou associação de escalada
- **WHEN** o usuário interage com o seletor de clube/associação na conclusão ou edição do perfil
- **THEN** o sistema MUST oferecer `"Não sou associado"` (`clube_associacao = null`) na primeira posição, a lista pesquisável de federações, associações e clubes brasileiros e `"Outro"` ao final com campo livre de até 160 caracteres

### Requirement: Upload, Leitura Direta e Limpeza de Avatares WebP no Cloudflare R2
O sistema MUST converter fotos de perfil fora da thread de UI para `512x512` WebP (`q=80`, `<= 512 KB`) e enviá-las ao Worker autenticado (`serving.arestaclimb.com/perfil/{autor_id_publico}/avatar.webp?v={sha256}`). A remoção imediata no R2 pelo app ocorre ao voltar ao avatar padrão, enquanto a remoção no encerramento de conta ocorre no cron diário após a carência de 7 dias.

#### Scenario: Upload autenticado de avatar 512x512 WebP válido
- **WHEN** o usuário autenticado confirma uma foto de perfil convertida para WebP `512x512` (`<= 512 KB`)
- **THEN** o endpoint de mídia MUST validar a propriedade de `autor_id_publico` via `public.perfis`, persistir o arquivo no R2 e retornar a URL pública com `?v=` contendo os 64 caracteres hexadecimais do SHA-256

#### Scenario: Rejeição de payload inválido ou acima de 512 KB
- **WHEN** uma requisição `PUT` envia arquivo sem assinatura `RIFF....WEBP` ou maior que `524288` bytes
- **THEN** o endpoint de mídia MUST rejeitar a gravação com erro HTTP `400` ou `413` sem modificar o bucket R2

#### Scenario: Limpeza Fail-Fast no R2 ao restaurar avatar padrão ou excluir conta
- **WHEN** o usuário opta por voltar ao avatar padrão (`avatar_url = null`) versus quando agenda a exclusão da conta (`agendar_exclusao_minha_conta`)
- **THEN** ao restaurar o avatar padrão o sistema MUST remover os objetos sob `perfil/{autor_id_publico}/` no R2 antes de limpar `avatar_url`, falhando explicitamente em erro; ao agendar exclusão de conta o aplicativo MUST preservar o avatar no R2 durante os 7 dias de carência para que um eventual cancelamento restaure a foto original

### Requirement: Proteção No-Robots da Pasta Pública de Mídia de Perfil
O serviço de borda de `serving.arestaclimb.com` MUST incluir `Disallow: /perfil/` em `/robots.txt` para impedir rastreamento e indexação automatizada de diretórios de avatares por motores de busca, mantendo leitura HTTP `GET` direta pelo Custom Domain do R2 sem invocação de Worker.

#### Scenario: Consulta ao robots.txt do domínio de serving
- **WHEN** um rastreador requisita `GET https://serving.arestaclimb.com/robots.txt`
- **THEN** a resposta MUST conter a diretiva `Disallow: /perfil/` com `200 OK`

### Requirement: Leitura Fail-Closed de `exclusao_agendada_em` e Sincronização Segura de `idioma_preferido`
O `SincronizadorPerfilSupabase` MUST ler `exclusao_agendada_em` e `idioma_preferido` em modo fail-closed (abortando login em qualquer falha, inclusive timeout; preservando cache apenas offline na reconciliação do mesmo `userId`), falhar explicitamente em `upsertLinhaPerfis` não-2xx e sincronizar `idioma_preferido` via `SincronizadorIdiomaPerfil` sempre preservando a linha fresca do servidor.

#### Scenario: Falha no login (incluindo timeout) ou erro HTTP/payload inválido falha fechado
- **WHEN** `GET /rest/v1/perfis` falha durante o login (inclusive por timeout/offline) ou retorna HTTP `403`, `5xx` ou JSON/timestamp malformado em qualquer contexto
- **THEN** o sistema MUST lançar `ExcecaoAutenticacao` (registrando `logError` no Sentry para falhas técnicas) sem liberar acesso autenticado, sem sobrescrever `exclusaoAgendadaEm` para `null` e sem permitir que `upsertLinhaPerfis` engula respostas `403`/`5xx`

#### Scenario: Consulta offline na reconciliação preserva estado de carência em cache
- **WHEN** `GET /rest/v1/perfis` falha exclusivamente por indisponibilidade de rede/timeout durante reconciliação ou renovação do mesmo `userId` autenticado
- **THEN** o sistema MUST registrar `logAviso` e preservar o valor previamente persistido de `exclusaoAgendadaEm` sem tentar gravar `idioma_preferido`

#### Scenario: Idioma ativo sincronizado sem sobrescrever nome, avatar ou clube remotos
- **WHEN** o escalador autenticado com conta ativa (`exclusaoAgendadaEm == null`) conclui login, reconcilia o perfil ou altera o idioma nas Configurações
- **THEN** o `SincronizadorIdiomaPerfil` (com debounce e última escrita vence, fora da camada de widget) MUST consultar a linha fresca do servidor antes do upsert preservando `autor_nome_publico`, `avatar_url` e `clube_associacao` remotos, enviar o idioma normalizado via `normalizarIdiomaPreferido`, omitir `idioma_preferido` quando nulo em edições posteriores do perfil e jamais escrever durante carência
