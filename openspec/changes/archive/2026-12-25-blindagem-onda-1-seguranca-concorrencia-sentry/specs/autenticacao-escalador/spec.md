# autenticacao-escalador Specification

## ADDED Requirements

### Requirement: Armazenamento Criptografado de Credenciais de Sessão e Migração Única
Os tokens `access_token` e `refresh_token` MUST residir exclusivamente no cofre criptografado nativo do sistema (*Keystore* / *Keychain*), sendo migrados uma única vez de registros legados e omitidos das preferências comuns, sem sobrescrever silenciosamente perfis com JSON corrompido.

#### Scenario: Novo login grava tokens exclusivamente no cofre criptografado
- **WHEN** o escalador conclui a autenticação por código OTP ou provedor social
- **THEN** `access_token` e `refresh_token` MUST ser gravados no cofre seguro e o JSON do perfil nas preferências comuns MUST NOT conter esses campos

#### Scenario: Migração transparente única de sessão legada na inicialização
- **WHEN** o aplicativo inicia encontrando tokens legados no JSON de perfil das preferências comuns
- **THEN** o sistema MUST transferir ambos os tokens para o cofre seguro, regravar o JSON limpo e manter o escalador autenticado

#### Scenario: JSON local de perfil ilegível não sobrescreve silenciosamente dados persistidos
- **WHEN** a leitura inicial do perfil local encontrar JSON malformado ou erro de leitura
- **THEN** o sistema MUST registrar erro com `StackTrace` na observabilidade sem sobrescrever a chave persistida com perfil anônimo novo

### Requirement: Endurecimento Nativo de Backup, Permissões e Assinatura de Release
O manifesto Android MUST desabilitar o backup automático irrestrito em nuvem das preferências de sessão, compilações `release` Android MUST falhar explicitamente sem configuração de assinatura oficial e o manifesto iOS MUST declarar apenas permissões nativas utilizadas pelo aplicativo.

#### Scenario: Configuração nativa bloqueia backup desprotegido e permissões ociosas
- **WHEN** os manifestos nativos Android e iOS são validados pela suíte de testes arquiteturais
- **THEN** `allowBackup` MUST estar desabilitado no Android, builds `release` sem `key.properties` MUST falhar e o `Info.plist` MUST NOT declarar microfone nem localização contínua

### Requirement: Exclusão Mútua na Renovação de Sessão e Revogação Remota no Logout
A renovação via `refresh_token` MUST deduplicar chamadas concorrentes em uma única requisição compartilhada (sem sincronização recursiva), `encerrarSessao` MUST limpar imediatamente o cofre local e a fila/overlay comunitário disparando `POST /auth/v1/logout?scope=local` de forma não bloqueante e falhas HTTP de perfil MUST manter `perfilRemotoConfirmado == false`.

#### Scenario: Duas requisições simultâneas com JWT expirado compartilham um único refresh
- **WHEN** a sincronização da caderneta e a fila comunitária recebem `HTTP 401` simultaneamente e solicitam renovação de sessão
- **THEN** o serviço de autenticação MUST enviar apenas uma requisição `grant_type=refresh_token` e entregar a nova sessão a ambos os chamadores

#### Scenario: Logout com conectividade revoga token no servidor e limpa cofre local
- **WHEN** o escalador aciona o encerramento de sessão com acesso à internet
- **THEN** o sistema MUST enviar `POST /auth/v1/logout` e remover `access_token` e `refresh_token` do cofre seguro local

#### Scenario: Falha HTTP na sincronização de perfil remoto mantém pendência de confirmação
- **WHEN** a atualização remota dos metadados públicos do perfil falha por erro HTTP ou indisponibilidade do servidor
- **THEN** o perfil local MUST permanecer com `perfilRemotoConfirmado == false` e registrar erros definitivos na observabilidade

### Requirement: Validação Estrita de Domínio para Override Remoto da URL de Autenticação
Qualquer sobrescrita remota do endpoint base de autenticação MUST exigir esquema `https` e domínio sob sufixo oficial autorizado (`*.supabase.co` ou `*.arestaclimb.com`), rejeitando valores externos ou inseguros antes do envio de tokens.

#### Scenario: Configuração remota com URL fora de domínio oficial é rejeitada e reportada
- **WHEN** a configuração remota fornece uma `supabase_url` com esquema `http://` ou host externo não autorizado
- **THEN** o sistema MUST rejeitar a URL inválida, registrar erro na observabilidade e manter o endpoint canônico compilado de `aresta_api`
