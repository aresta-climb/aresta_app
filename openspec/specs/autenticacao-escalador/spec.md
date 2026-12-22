# autenticacao-escalador Specification

## Purpose

Provê autenticação opcional e estritamente sem senha para o escalador (protegida atrás da feature flag `ConfiguracaoRecursos.perfilHabilitado`), integrando código OTP numérico de 6 dígitos por e-mail via Supabase/Resend e login social in-app específico por plataforma (Google em Android e iOS; Apple exclusivamente em iOS), preservando integralmente os dados locais offline da caderneta sem recorrer a contas sintéticas de fallback.

## Requirements

### Requirement: Proteção de Acesso por Feature Flag
O acesso à tela de login e aos pontos de entrada do perfil e da caderneta MUST permanecer integralmente protegido pela flag de recursos `ConfiguracaoRecursos.perfilHabilitado`, mantendo-se oculto por padrão em compilações convencionais de produção sem chave ou flag explícita.

#### Scenario: Aplicativo em compilação padrão com flag desabilitada
- **WHEN** `ConfiguracaoRecursos.perfilHabilitado` avalia como `false`
- **THEN** a barra superior da tela inicial MUST exibir o atalho direto de Configurações em vez do botão de Perfil/Login, mantendo o fluxo de autenticação inacessível ao usuário final

#### Scenario: Aplicativo com flag habilitada e escalador desautenticado
- **WHEN** `ConfiguracaoRecursos.perfilHabilitado` avalia como `true` e o escalador toca no botão de Perfil na tela inicial estando desautenticado
- **THEN** o sistema MUST navegar para a tela de autenticação sem senha

### Requirement: Autenticação Exclusivamente Sem Senha com Código OTP de 6 a 8 Dígitos por E-mail
O sistema MUST NOT exibir, trafegar ou armazenar senhas. Para autenticação por e-mail, o sistema MUST operar via código numérico de 6 a 8 dígitos (`/auth/v1/otp` com `create_user: true` e `/auth/v1/verify` com `type: "email"`), expondo dicas de autopreenchimento (`email` e `oneTimeCode`), submissão direta pelo teclado e bloqueio mínimo de 3 segundos entre envios, sincronizado com respostas `after X seconds` do servidor e limite de 6 solicitações a cada 60 segundos.

#### Scenario: Solicitação de código OTP para e-mail válido
- **WHEN** o escalador informa um endereço de e-mail válido e aciona o botão ou a tecla de envio do teclado
- **THEN** o sistema MUST disparar `POST /auth/v1/otp` (`create_user: true`), iniciar bloqueio mínimo de 3 segundos contra duplo toque e avançar para a etapa de digitação do código numérico de 6 a 8 dígitos

#### Scenario: Confirmação de código OTP válido vincula sessão preservando dados locais
- **WHEN** o escalador informa um código numérico válido contendo entre 6 e 8 dígitos e confirma pelo botão ou teclado
- **THEN** o sistema MUST validar via `POST /auth/v1/verify` (`type: "email"`), reconciliar o perfil em `public.perfis` e persistir a sessão mantendo intactos as cadenas locais e o identificador NanoID 14c

#### Scenario: Limite da janela deslizante de 6 envios por minuto atingido
- **WHEN** o escalador atinge 6 solicitações em 60 segundos ou recebe erro de frequência do servidor informando espera de `X` segundos
- **THEN** o sistema MUST bloquear novos envios durante o período restante e exibir a contagem regressiva em segundos na interface

#### Scenario: Código OTP inválido ou expirado exibe erro amigável sem alertar Sentry
- **WHEN** o escalador submete um código OTP incorreto, fora da faixa de 6 a 8 dígitos ou expirado
- **THEN** o sistema MUST exibir mensagem amigável em português permitindo nova tentativa ou alteração de e-mail, sem registrar erro não-fatal no Sentry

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
O sistema MUST NOT gerar contas locais fictícias (`usr_*`) nem abrir navegador externo quando a chave do servidor estiver ausente ou o provedor nativo falhar. Na ausência de conta Google no Android, o sistema MUST exibir orientação localizada e registrar apenas aviso sem erro na observabilidade. Sem sessão ativa, **Abrir configurações do app** MUST abrir `SettingsPage` saltando `PerfilPage` na ida e na volta.

#### Scenario: Ausência de configuração do servidor falha explicitamente
- **WHEN** uma tentativa de login social ou por código OTP ocorre sem chave pública do servidor configurada, com retorno nulo do canal nativo ou com código de erro nativo de configuração/plataforma
- **THEN** o sistema MUST falhar explicitamente sem criar sessão local sintética nem abrir navegador externo, registrar a falha operacional com diagnóstico técnico no Sentry/Crashlytics e exibir mensagem amigável na interface

#### Scenario: Dispositivo Android sem conta Google cadastrada orienta o escalador sem reportar erro
- **WHEN** o escalador ou um robô de testes aciona **Continuar com o Google** em um dispositivo Android sem nenhuma conta Google adicionada ao sistema operacional
- **THEN** o sistema MUST encerrar o estado de carregamento, registrar apenas um aviso contextual na observabilidade (sem gerar issue de erro no Sentry ou Crashlytics) e exibir mensagem amigável instruindo a adição de uma conta Google nas configurações do aparelho

### Requirement: Condução Obrigatória ao Onboarding de Perfil no Primeiro Login
Ao concluir a autenticação por código OTP de e-mail, Google ou Apple, caso a conta ainda não possua linha persistida em `public.perfis`, o sistema MUST apresentar imediatamente a etapa de conclusão do perfil público antes de liberar interações comunitárias autenticadas ou finalizar o fluxo de entrada.

#### Scenario: Conta recém-criada abre conclusão de perfil após autenticar
- **WHEN** a sessão autenticada é estabelecida e `public.perfis` não contém registro para `user_id`
- **THEN** a interface MUST abrir a etapa de conclusão de perfil (pré-preenchendo nome e foto apenas se fornecidos por OAuth) e gravar a linha em `public.perfis` somente após confirmação do escalador

### Requirement: Confirmação Reforçada e Ponto de Entrada Resguardado para Exclusão de Conta
O acesso à exclusão definitiva de conta MUST permanecer resguardado dentro de **Dados e Privacidade** no Hub do Perfil (oculto para usuários desautenticados e ausente do menu principal) e abrir uma tela dedicada de *Zona de Perigo* que explicita os impactos reais da ação irreversível, exige confirmação dupla (ciência explícita + digitação tolerante do nome público ou palavra-chave de fallback) e bloqueia o retorno da tela até concluir a exclusão remota.

#### Scenario: Ponto de entrada de exclusão resguardado dentro de Dados e Privacidade
- **WHEN** o escalador autenticado visualiza o Hub do Perfil
- **THEN** o menu principal MUST NOT exibir um item direto de exclusão de conta ao lado de **Sair**, disponibilizando a ação de exclusão exclusivamente no rodapé do modal **Dados e Privacidade** (e ocultando-a quando não houver conta autenticada)

#### Scenario: Tela dedicada apresenta impactos reais e aviso de irreversibilidade
- **WHEN** o escalador aciona a opção de exclusão de conta dentro de **Dados e Privacidade**
- **THEN** o sistema MUST abrir uma tela dedicada de *Zona de Perigo* destacando que a ação NÃO pode ser desfeita, listando a perda permanente da conta unificada no ecossistema (Aresta Climb, Fixalog e Aresta Editor), da foto de perfil no R2 e de toda a caderneta privada na nuvem e no dispositivo (com os totais reais de cadenas, tentativas e vias quando maiores que zero), e esclarecendo que contribuições comunitárias anteriores permanecem desidentificadas (ODbL 1.0) e croquis offline continuam no aparelho

#### Scenario: Trava dupla valida ciência e nome com tolerância a caixa, acentos e emojis originais
- **WHEN** o escalador interage com a tela dedicada de exclusão de conta
- **THEN** o botão destrutivo MUST permanecer desabilitado até que o checkbox de ciência da irreversibilidade esteja marcado **e** o texto digitado corresponda ao nome público do perfil ignorando caixa alta/baixa, espaços extras, acentos/diacríticos e omissão opcional dos emojis presentes no nome original — rejeitando qualquer emoji novo ou repetido além do original

#### Scenario: Nome composto apenas por emojis ou vazio utiliza palavra-chave localizada de confirmação
- **WHEN** o perfil autenticado possuir nome público composto exclusivamente por emojis ou sem caracteres textuais digitáveis
- **THEN** a tela dedicada MUST instruir e exigir a digitação da palavra-chave localizada de exclusão (ex.: `EXCLUIR` em português), impedindo que um campo em branco habilite o botão destrutivo

#### Scenario: Execução bloqueante da exclusão preserva contexto em caso de falha
- **WHEN** o escalador confirma a exclusão definitiva com ambas as travas satisfeitas
- **THEN** a tela MUST exibir indicador de carregamento bloqueando navegação de retorno até a conclusão da limpeza no R2 e da RPC `excluir_minha_conta`, mantendo o usuário na tela com banner de erro inline em caso de falha ou ausência de conexão e encerrando o fluxo com limpeza local apenas após sucesso
