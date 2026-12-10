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
O sistema MUST recortar e converter fotos de perfil (incluindo fotos OAuth confirmadas pelo usuário) fora da thread de interface para `512x512` pixels em formato WebP (`q=80`, `<= 512 KB`), enviando-as ao endpoint autenticado que valida o JWT do titular contra `public.perfis`, verifica os magic bytes `RIFF....WEBP`, grava `perfil/{autor_id_publico}/avatar.webp` no bucket R2 `aresta-serving` e retorna `https://serving.arestaclimb.com/perfil/{autor_id_publico}/avatar.webp?v={sha256}`.

#### Scenario: Upload autenticado de avatar 512x512 WebP válido
- **WHEN** o usuário autenticado confirma uma foto de perfil convertida para WebP `512x512` (`<= 512 KB`)
- **THEN** o endpoint de mídia MUST validar a propriedade de `autor_id_publico` via `public.perfis`, persistir o arquivo no R2 e retornar a URL pública com `?v=` contendo os 64 caracteres hexadecimais do SHA-256

#### Scenario: Rejeição de payload inválido ou acima de 512 KB
- **WHEN** uma requisição `PUT` envia arquivo sem assinatura `RIFF....WEBP` ou maior que `524288` bytes
- **THEN** o endpoint de mídia MUST rejeitar a gravação com erro HTTP `400` ou `413` sem modificar o bucket R2

#### Scenario: Limpeza Fail-Fast no R2 ao restaurar avatar padrão ou excluir conta
- **WHEN** o usuário opta por voltar ao avatar padrão (`avatar_url = null`) ou solicita `excluir_minha_conta`
- **THEN** o sistema MUST remover os objetos sob `perfil/{autor_id_publico}/` no R2 antes de concluir a limpeza de `avatar_url` ou a exclusão definitiva da conta no Supabase, falhando explicitamente caso a remoção de mídia falhe

### Requirement: Proteção No-Robots da Pasta Pública de Mídia de Perfil
O serviço de borda de `serving.arestaclimb.com` MUST incluir `Disallow: /perfil/` em `/robots.txt` para impedir rastreamento e indexação automatizada de diretórios de avatares por motores de busca, mantendo leitura HTTP `GET` direta pelo Custom Domain do R2 sem invocação de Worker.

#### Scenario: Consulta ao robots.txt do domínio de serving
- **WHEN** um rastreador requisita `GET https://serving.arestaclimb.com/robots.txt`
- **THEN** a resposta MUST conter a diretiva `Disallow: /perfil/` com `200 OK`
