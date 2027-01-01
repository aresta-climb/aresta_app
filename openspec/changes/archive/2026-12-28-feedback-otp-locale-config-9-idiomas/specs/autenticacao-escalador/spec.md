# Especificação Delta: Autenticação do Escalador (`autenticacao-escalador`)

## MODIFIED Requirements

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
