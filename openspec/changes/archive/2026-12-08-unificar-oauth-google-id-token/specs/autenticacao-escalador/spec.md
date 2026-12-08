## MODIFIED Requirements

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

### Requirement: Proibição de Contas Sintéticas de Fallback em Produção
O sistema MUST NOT gerar contas locais fictícias (`usr_*`) nem abrir navegador externo quando a chave do servidor estiver ausente ou o provedor nativo falhar. Na ausência de conta Google no Android, o sistema MUST exibir orientação localizada e registrar apenas aviso sem erro na observabilidade. Sem sessão ativa, **Abrir configurações do app** MUST abrir `SettingsPage` saltando `PerfilPage` na ida e na volta.

#### Scenario: Ausência de configuração do servidor falha explicitamente
- **WHEN** uma tentativa de login social ou por código OTP ocorre sem chave pública do servidor configurada, com retorno nulo do canal nativo ou com código de erro nativo de configuração/plataforma
- **THEN** o sistema MUST falhar explicitamente sem criar sessão local sintética nem abrir navegador externo, registrar a falha operacional com diagnóstico técnico no Sentry/Crashlytics e exibir mensagem amigável na interface

#### Scenario: Dispositivo Android sem conta Google cadastrada orienta o escalador sem reportar erro
- **WHEN** o escalador ou um robô de testes aciona **Continuar com o Google** em um dispositivo Android sem nenhuma conta Google adicionada ao sistema operacional
- **THEN** o sistema MUST encerrar o estado de carregamento, registrar apenas um aviso contextual na observabilidade (sem gerar issue de erro no Sentry ou Crashlytics) e exibir mensagem amigável instruindo a adição de uma conta Google nas configurações do aparelho
