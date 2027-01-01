# autenticacao-escalador Specification

## Purpose

Provê autenticação opcional e estritamente sem senha para o escalador (protegida atrás da feature flag `ConfiguracaoRecursos.perfilHabilitado`), integrando código OTP numérico de 6 dígitos por e-mail via Supabase/Resend e login social in-app específico por plataforma (Google em Android e iOS; Apple exclusivamente em iOS), preservando integralmente os dados locais offline da caderneta sem recorrer a contas sintéticas de fallback.

## Requirements

### Requirement: Acesso Direto à Aba Perfil sem Bloqueio Obrigatório de Login
A navegação para a aba `Perfil` MUST renderizar diretamente a central de perfil e aplicativo mesmo quando o escalador estiver desautenticado ou sem internet, empilhando a tela de login exclusivamente sob ação explícita de autenticação (como tocar no convite `Entrar na conta` ou tentar registrar uma interação comunitária autenticada em uma via).

#### Scenario: Toque na aba Perfil sem sessão ativa abre a central sem exigir login
- **WHEN** o escalador desautenticado seleciona a aba `Perfil` na barra inferior principal
- **THEN** o sistema exibe imediatamente a central `Perfil` sem redirecionar para a tela de login

#### Scenario: Cancelamento voluntário na tela de login aberta pelo Perfil retorna ao Perfil
- **WHEN** o escalador desautenticado toca em `Entrar na conta` dentro da aba `Perfil` e em seguida aciona o comando Voltar sem concluir o login
- **THEN** o sistema desempilha a tela de login e retorna diretamente à aba `Perfil`

### Requirement: Autenticação Exclusivamente Sem Senha com Código OTP de 6 a 8 Dígitos por E-mail
O sistema MUST NOT exibir, trafegar ou armazenar senhas. Para login por e-mail, MUST operar via código de 6 a 8 dígitos (`/auth/v1/otp` com `create_user: true` e `data.idioma_preferido` em BCP 47 via `DadosOtpEmailAuth`, e `/auth/v1/verify` com `type: "email"`), com autofill (`email`/`oneTimeCode`), bloqueio mínimo de 3s sincronizado com cooldown do servidor e limite de 6 envios por 60s.

#### Scenario: Solicitação de código OTP para e-mail válido
- **WHEN** o escalador informa um endereço de e-mail válido e aciona o botão ou a tecla de envio do teclado
- **THEN** o sistema MUST disparar `POST /auth/v1/otp` (`create_user: true` e `data: {"idioma_preferido": "<codigoBcp47_ativo>"}` refletindo o idioma selecionado no app), iniciar bloqueio mínimo de 3 segundos contra duplo toque e avançar para a etapa de digitação do código numérico de 6 a 8 dígitos

#### Scenario: Confirmação de código OTP válido vincula sessão preservando dados locais
- **WHEN** o escalador informa um código numérico válido contendo entre 6 e 8 dígitos e confirma pelo botão ou teclado
- **THEN** o sistema MUST validar via `POST /auth/v1/verify` (`type: "email"`), reconciliar o perfil em `public.perfis` e persistir a sessão mantendo intactos as cadenas locais e o identificador NanoID 14c

#### Scenario: Limite da janela deslizante de 6 envios por minuto atingido
- **WHEN** o escalador atinge 6 solicitações em 60 segundos ou recebe erro de frequência do servidor informando espera de `X` segundos
- **THEN** o sistema MUST bloquear novos envios durante o período restante e exibir a contagem regressiva em segundos na interface

#### Scenario: Código OTP inválido ou expirado exibe erro amigável sem alertar Sentry
- **WHEN** o escalador submete um código OTP incorreto, fora da faixa de 6 a 8 dígitos ou expirado
- **THEN** o sistema MUST exibir mensagem amigável no idioma ativo permitindo nova tentativa ou alteração de e-mail, sem registrar erro não-fatal no Sentry

### Requirement: Login Social In-App Específico por Plataforma
O sistema MUST exibir provedores sociais conforme a plataforma (Google no Android; Google e Apple no iOS) e concluir toda a autenticação dentro do aplicativo emitindo um `id_token` OIDC com `nonce` SHA-256 (`CredentialManager` no Android, `ASWebAuthenticationSession` nos endpoints OAuth 2.0 com PKCE da Google no iOS e `ASAuthorizationAppleIDProvider` no iOS) trocado exclusivamente via `grant_type=id_token`, sem navegador externo nem `/auth/v1/authorize`.

#### Scenario: Tela de login no Android oculta botão da Apple
- **WHEN** a tela de login é renderizada na plataforma Android
- **THEN** o sistema MUST exibir o botão **Continuar com o Google**, o cartão de código por e-mail e o botão **Abrir configurações do app**, ocultando o botão **Continuar com a Apple**

#### Scenario: Tela de login no iOS exibe Google e Apple
- **WHEN** a tela de login é renderizada na plataforma iOS
- **THEN** o sistema MUST exibir os botões **Continuar com o Google** e **Continuar com a Apple**, além do cartão de código por e-mail e do botão **Abrir configurações do app**

#### Scenario: Login com Google em Android e iOS autentica via id_token com nonce SHA-256
- **WHEN** o escalador aciona **Continuar com o Google** no Android ou no iOS e conclui a seleção de conta
- **THEN** o sistema MUST gerar um `rawNonce` criptograficamente seguro, obter o `id_token` assinado pela Google contendo o claim `nonce` correspondente (`sha256(rawNonce)`), validar a correspondência do `nonce` localmente e concluir a sessão via `POST /auth/v1/token?grant_type=id_token` enviando `rawNonce`, sem recorrer a navegador externo

### Requirement: Tratamento Silencioso de Cancelamento Voluntário
Quando o escalador cancelar ou fechar voluntariamente o seletor nativo do Google, a sessão web OAuth PKCE ou o modal do Face ID/Touch ID da Apple (`cancelado == true`), o sistema MUST encerrar imediatamente o estado de carregamento sem exibir banner de erro na interface e sem registrar exceção na observabilidade.

#### Scenario: Escalador cancela o modal de autenticação social
- **WHEN** o escalador fecha ou cancela voluntariamente o modal de login do Google ou da Apple
- **THEN** a tela de login MUST restaurar os botões ao estado interativo imediatamente, sem renderizar `BannerAvisoLogin` de erro e sem enviar evento de erro ao Sentry ou Crashlytics

#### Scenario: Descarte da tela de login durante autenticação assíncrona pendente
- **WHEN** a tela de login e seu `LoginViewModel` são descartados (`dispose`) antes da conclusão de uma chamada assíncrona de autenticação
- **THEN** o `LoginViewModel` MUST ignorar notificações subsequentes sem lançar `FlutterError` de uso após `dispose`

### Requirement: Proibição de Contas Sintéticas de Fallback em Produção
O sistema MUST NOT gerar contas locais fictícias (`usr_*`) nem abrir navegador externo quando a chave do servidor estiver ausente ou o provedor nativo falhar. Na ausência de conta Google no Android, o sistema MUST exibir orientação localizada e registrar apenas aviso sem erro na observabilidade. Na tela de login sem sessão ativa, os atalhos **Meus croquis offline** e **Abrir configurações do app** MUST empilhar diretamente suas páginas e retornar à tela anterior ao acionar Voltar.

#### Scenario: Ausência de configuração do servidor falha explicitamente
- **WHEN** uma tentativa de login social ou por código OTP ocorre sem chave pública do servidor configurada, com retorno nulo do canal nativo ou com código de erro nativo de configuração/plataforma
- **THEN** o sistema MUST falhar explicitamente sem criar sessão local sintética nem abrir navegador externo, registrar a falha operacional com diagnóstico técnico no Sentry/Crashlytics e exibir mensagem amigável na interface

#### Scenario: Dispositivo Android sem conta Google cadastrada orienta o escalador sem reportar erro
- **WHEN** o escalador ou um robô de testes aciona **Continuar com o Google** em um dispositivo Android sem nenhuma conta Google adicionada ao sistema operacional
- **THEN** o sistema MUST encerrar o estado de carregamento, registrar apenas um aviso contextual na observabilidade (sem gerar issue de erro no Sentry ou Crashlytics) e exibir mensagem amigável instruindo a adição de uma conta Google nas configurações do aparelho

#### Scenario: Atalhos offline na tela de login abrem croquis e configurações sem exigir conta
- **WHEN** o escalador desautenticado está na tela de login e aciona **Meus croquis offline** ou **Abrir configurações do app**
- **THEN** o sistema empilha imediatamente a página solicitada sem exigir autenticação ou internet e retorna à tela de login ao acionar Voltar

### Requirement: Condução Obrigatória ao Onboarding de Perfil no Primeiro Login
Ao concluir a autenticação por código OTP de e-mail, Google ou Apple, caso a conta esteja ativa (sem carência de exclusão) e ainda não possua linha persistida em `public.perfis`, o sistema MUST apresentar imediatamente a etapa de conclusão do perfil público antes de liberar interações comunitárias autenticadas ou finalizar o fluxo de entrada.

#### Scenario: Conta recém-criada abre conclusão de perfil após autenticar
- **WHEN** a sessão autenticada é estabelecida, a conta não está em carência de exclusão e `public.perfis` não contém registro para `user_id`
- **THEN** a interface MUST abrir a etapa de conclusão de perfil (pré-preenchendo nome e foto apenas se fornecidos por OAuth) e gravar a linha em `public.perfis` somente após confirmação do escalador

#### Scenario: Conta em carência de exclusão não é conduzida ao onboarding
- **WHEN** a sessão autenticada possui `exclusaoAgendadaEm` preenchido
- **THEN** `precisaCompletarPerfil` MUST avaliar como `false` e o sistema MUST bloquear diretamente no portão `PaginaContaExclusaoAgendada` sem abrir o onboarding

### Requirement: Confirmação Reforçada e Ponto de Entrada Resguardado para Exclusão de Conta
O acesso ao agendamento de exclusão MUST permanecer no rodapé de **Dados e Privacidade** (oculto sem conta e sem cabeçalho alarmista), abrir a tela dedicada no `Navigator` raiz para fechamento via botão Voltar do SO, exibir introdução e impactos neutros e concisos, concentrar a *Zona de Perigo* apenas na confirmação com trava dupla no rodapé e bloquear saída até agendar na nuvem, executar `logout?scope=global` e limpar dados de conta.

#### Scenario: Ponto de entrada de exclusão resguardado dentro de Dados e Privacidade
- **WHEN** o escalador autenticado visualiza o Hub do Perfil e abre o modal **Dados e Privacidade**
- **THEN** o menu principal MUST NOT exibir um item direto de exclusão de conta ao lado de **Sair**, o modal **Dados e Privacidade** MUST apresentar texto enxuto com tipografia legível e disponibilizar a ação de exclusão exclusivamente em seu rodapé sem cabeçalho alarmista de *Zona de Perigo* (ocultando-a quando não houver conta autenticada)

#### Scenario: Tela dedicada apresenta impactos reais e aviso de irreversibilidade
- **WHEN** o escalador aciona a opção de exclusão de conta dentro de **Dados e Privacidade**
- **THEN** o sistema MUST abrir a tela dedicada de exclusão no `Navigator` raiz apresentando, em ordem progressiva e tipografia legível: (1) introdução neutra explicando o propósito da tela, a carência reversível de 7 dias e o e-mail final de confirmação; (2) resumo neutro e conciso do que será apagado após 7 dias — conta, perfil e foto no ecossistema (Aresta Climb, Fixalog e Aresta Editor) com encerramento imediato de sessões, interações no app (votos, comentários e alertas ocultos em até 30 minutos) e caderneta privada (com totais reais quando > 0); (3) resumo neutro do que permanece — croquis offline no aparelho e contribuições públicas no GitHub (ODbL 1.0 e MPL 2.0); e (4) o destaque visual de *Zona de Perigo* concentrado exclusivamente no bloco final de confirmação (checkbox de ciência, campo de digitação e botão destrutivo)

#### Scenario: Botão Voltar do sistema fecha apenas a tela de exclusão sem sair do aplicativo
- **WHEN** a tela dedicada de exclusão de conta está aberta sobre a árvore de navegação sem envio em andamento e o escalador aciona o botão ou gesto Voltar do sistema operacional
- **THEN** o sistema MUST fechar apenas o modal de exclusão retornando à tela anterior da árvore, sem retroceder o nó ativo do `TreeNavigationController` e sem minimizar ou fechar o aplicativo

#### Scenario: Trava dupla valida ciência e nome com tolerância a caixa, acentos e emojis originais
- **WHEN** o escalador interage com a tela dedicada de exclusão de conta
- **THEN** o botão destrutivo MUST permanecer desabilitado até que o checkbox de ciência esteja marcado **e** o texto digitado corresponda ao nome público do perfil ignorando caixa alta/baixa, espaços extras, acentos/diacríticos e omissão opcional dos emojis presentes no nome original — rejeitando qualquer emoji novo ou repetido além do original

#### Scenario: Nome composto apenas por emojis ou vazio utiliza palavra-chave localizada de confirmação
- **WHEN** o perfil autenticado possuir nome público composto exclusivamente por emojis ou sem caracteres textuais digitáveis
- **THEN** a tela dedicada MUST instruir e exigir a digitação da palavra-chave localizada de exclusão (ex.: `EXCLUIR` em português), impedindo que um campo em branco habilite o botão destrutivo

#### Scenario: Execução bloqueante da exclusão preserva contexto em caso de falha
- **WHEN** o escalador confirma o agendamento da exclusão com ambas as travas satisfeitas
- **THEN** a tela MUST bloquear retorno enquanto executa `POST /rest/v1/rpc/agendar_exclusao_minha_conta` e aguarda `POST /auth/v1/logout?scope=global`; em falha pré-agendamento (offline sem confirmação após reconciliação, `PT404` ou erro HTTP) MUST manter o usuário na tela com banner inline; após agendamento confirmado no servidor MUST prosseguir com a limpeza exclusiva de dados de conta (tokens, perfil, caderneta e fila/cache de interações, preservando `<docs>/downloads/` e `<docs>/dinamico/`) mesmo se `logout?scope=global` falhar (registrando `logAviso` em offline/401/403 e `logError` em 5xx) e exibir confirmação com a data prevista **"a partir de"**

### Requirement: Portão Bloqueante na Raiz Durante Carência de Exclusão de 7 Dias
Sempre que o perfil autenticado possuir `exclusaoAgendadaEm` preenchido (do servidor ou persistido offline), o `PortaoContaExclusaoAgendada` na rota raiz `'/'` MUST cobrir a interface com `PaginaContaExclusaoAgendada` (com `Overlay`, `ModalRoute` e `PopScope(canPop: false)`), fechando modais raiz sem descartar `TreeNavigationWrapper` nem bloquear `AppVersionChecker`.

#### Scenario: Re-login ou reinício offline com conta em carência exibe portão bloqueante com data local
- **WHEN** o escalador entra em uma conta agendada para exclusão ou reinicia o aplicativo offline com `exclusaoAgendadaEm` persistido (inclusive com modais raiz abertos ou ao acionar o botão Voltar do sistema)
- **THEN** o `PortaoContaExclusaoAgendada` na rota raiz `'/'` MUST exibir imediatamente `PaginaContaExclusaoAgendada` com `ModalRoute` e `Overlay` funcionais, bloquear o retorno do sistema (`PopScope(canPop: false)`) sem alterar o nó da árvore oculta nem fechar o app, fechar modais raiz via `popUntil(isFirst)`, manter `TreeNavigationWrapper` preservado sob `Offstage`, preservar o diálogo do `AppVersionChecker` acima do portão e exibir a data local prevista com fraseamento **"a partir de"**

#### Scenario: Cancelar exclusão reativa a conta online e restaura o app e a caderneta
- **WHEN** o escalador no portão bloqueante aciona **Cancelar exclusão** com conexão ativa
- **THEN** o sistema MUST invocar `POST /rest/v1/rpc/cancelar_exclusao_minha_conta`, limpar `exclusaoAgendadaEm` no perfil local persistido, sincronizar o idioma preferido e a caderneta com a nuvem e liberar imediatamente a árvore de navegação preservada

#### Scenario: Tratamento explícito de PT404, conta purgada, 401, offline e erros técnicos no cancelamento
- **WHEN** `cancelar_exclusao_minha_conta` retorna (a) HTTP `404` com `PT404` (ou reconciliação em carência recebe `[]` de `public.perfis`), (b) HTTP `401`/sessão revogada, (c) ausência de conectividade ou (d) HTTP `404` com outro código (`PGRST202`) ou `5xx`
- **THEN** (a) MUST informar que a conta já foi excluída definitivamente deixando ativa apenas **Sair da conta**; (b) MUST encerrar a sessão local se revogada (`logAviso`) e orientar sair/entrar novamente; (c) MUST exibir orientação de conexão mantendo o portão; e (d) MUST reportar ao Sentry via `AppLogger.logError` exibindo erro técnico amigável sem afirmar exclusão

#### Scenario: Sessão revogada em outro dispositivo encerra sessão local sem poluir Sentry
- **WHEN** a renovação de token (`grant_type=refresh_token`) falha definitivamente por sessão ou refresh token revogado (`refresh_token_not_found`, `session_not_found`, `invalid_grant`, `user_not_found`)
- **THEN** o `ServicoAutenticacao` MUST encerrar imediatamente apenas a sessão local (`limparUserId: true`), preservar croquis offline, registrar `logAviso` sem abrir erro no Sentry e evitar sobrescrita por reconciliações concorrentes via contador de geração

#### Scenario: Sair da conta no portão ou no Hub funciona offline e preserva croquis baixados
- **WHEN** o escalador aciona **Sair da conta** no portão bloqueante (online ou offline) ou confirma saída no Hub do Perfil
- **THEN** o sistema MUST incrementar a geração da sessão, limpar imediatamente apenas as credenciais autenticadas (incluindo `exclusaoAgendadaEm`), disparar `POST /auth/v1/logout?scope=local` de forma não bloqueante (`logAviso` em offline/401/403; `logError` em `5xx`), preservar croquis baixados offline e liberar o aplicativo em modo desautenticado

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

### Requirement: Retorno Contextual Pós-Autenticação para a Tela de Conteúdo de Origem
Quando o escalador iniciar o fluxo de autenticação a partir de uma tela interna de conteúdo (como página de via, setor, grupo, pico ou caderneta) e concluir o login (incluindo eventual etapa obrigatória de conclusão de perfil no primeiro acesso), o sistema MUST retornar diretamente para o nó de conteúdo que originou o login, direcionando para a aba de Perfil apenas quando o login tiver partido de uma aba raiz ou atalho direto de conta.

#### Scenario: Login iniciado ao interagir em uma via devolve o escalador para a mesma via
- **WHEN** o escalador desautenticado está na página de detalhes de uma via, aciona uma interação autenticada (como registrar alerta, comentário ou ascensão) e conclui o login
- **THEN** o sistema desempilha a tela de autenticação e restaura imediatamente a página da mesma via na árvore de navegação

#### Scenario: Login iniciado a partir da aba Perfil ou tela inicial abre o Hub do Perfil
- **WHEN** o escalador inicia o login diretamente a partir da aba Perfil ou do cabeçalho de conta da tela inicial e conclui a autenticação
- **THEN** o sistema navega para o Hub do Perfil autenticado com acesso completo ao repositório de croquis para hidratação de nomes de vias e alertas
