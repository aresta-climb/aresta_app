# perfil-publico-e-midia-r2 Specification (Delta PEA-0036)

## MODIFIED Requirements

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

## ADDED Requirements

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
