## RENAMED Requirements

- FROM: `### Requirement: Autenticação Exclusivamente Sem Senha com Código OTP de 6 Dígitos por E-mail`
- TO: `### Requirement: Autenticação Exclusivamente Sem Senha com Código OTP de 6 a 8 Dígitos por E-mail`

## MODIFIED Requirements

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

## ADDED Requirements

### Requirement: Condução Obrigatória ao Onboarding de Perfil no Primeiro Login
Ao concluir a autenticação por código OTP de e-mail, Google ou Apple, caso a conta ainda não possua linha persistida em `public.perfis`, o sistema MUST apresentar imediatamente a etapa de conclusão do perfil público antes de liberar interações comunitárias autenticadas ou finalizar o fluxo de entrada.

#### Scenario: Conta recém-criada abre conclusão de perfil após autenticar
- **WHEN** a sessão autenticada é estabelecida e `public.perfis` não contém registro para `user_id`
- **THEN** a interface MUST abrir a etapa de conclusão de perfil (pré-preenchendo nome e foto apenas se fornecidos por OAuth) e gravar a linha em `public.perfis` somente após confirmação do escalador
