## MODIFIED Requirements

### Requirement: Upload, Leitura Direta e Limpeza de Avatares WebP no Cloudflare R2
O sistema MUST converter fotos de perfil fora da thread de UI para `512x512` WebP (`q=80`, `<= 512 KB`) e enviá-las ao Worker autenticado (`perfil.arestaclimb.com/{autor_id_publico}/avatar.webp?v={sha256}`), validando a origem configurada com `baseUrl` explícito. A remoção imediata no R2 pelo app ocorre ao voltar ao avatar padrão, enquanto a remoção no encerramento de conta ocorre no cron diário após a carência de 7 dias.

#### Scenario: Upload autenticado de avatar 512x512 WebP válido
- **WHEN** o usuário autenticado confirma uma foto de perfil convertida para WebP `512x512` (`<= 512 KB`)
- **THEN** o endpoint de mídia MUST validar a propriedade de `autor_id_publico` via `public.perfis`, persistir o arquivo no R2 dedicado (`aresta-perfil`) e retornar a URL pública em `perfil.arestaclimb.com` com `?v=` contendo os 64 caracteres hexadecimais do SHA-256

#### Scenario: Rejeição de payload inválido ou acima de 512 KB
- **WHEN** uma requisição `PUT` envia arquivo sem assinatura `RIFF....WEBP` ou maior que `524288` bytes
- **THEN** o endpoint de mídia MUST rejeitar a gravação com erro HTTP `400` ou `413` sem modificar o bucket R2

#### Scenario: Limpeza Fail-Fast no R2 ao restaurar avatar padrão ou excluir conta
- **WHEN** o usuário opta por voltar ao avatar padrão (`avatar_url = null`) versus quando agenda a exclusão da conta (`agendar_exclusao_minha_conta`)
- **THEN** ao restaurar o avatar padrão o sistema MUST remover os objetos sob `{autor_id_publico}/` no R2 antes de limpar `avatar_url`, falhando explicitamente em erro; ao agendar exclusão de conta o aplicativo MUST preservar o avatar no R2 durante os 7 dias de carência para que um eventual cancelamento restaure a foto original

## REMOVED Requirements

### Requirement: Proteção No-Robots da Pasta Pública de Mídia de Perfil
**Reason**: A política de `robots.txt` pertence exclusivamente ao Cloudflare Worker em `aresta_backend`, e a diretiva legada `Disallow: /perfil/` em `serving.arestaclimb.com` foi substituída pelo bloqueio total `Disallow: /` na raiz do domínio dedicado `perfil.arestaclimb.com` (especificado em `aresta_backend/openspec/specs/isolamento-midia-perfil-r2/spec.md` sob a `PMA-0057`).
**Migration**: Nenhuma ação necessária no aplicativo móvel; a proteção contra indexação agora é aplicada integralmente pelo `aresta_backend` em `perfil.arestaclimb.com/robots.txt`.
