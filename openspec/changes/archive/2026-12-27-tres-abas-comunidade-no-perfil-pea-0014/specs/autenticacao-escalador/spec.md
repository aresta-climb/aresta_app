## ADDED Requirements

### Requirement: Acesso Direto à Aba Perfil sem Bloqueio Obrigatório de Login
A navegação para a aba `Perfil` MUST renderizar diretamente a central de perfil e aplicativo mesmo quando o escalador estiver desautenticado ou sem internet, empilhando a tela de login exclusivamente sob ação explícita de autenticação (como tocar no convite `Entrar na conta` ou tentar registrar uma interação comunitária autenticada em uma via).

#### Scenario: Toque na aba Perfil sem sessão ativa abre a central sem exigir login
- **WHEN** o escalador desautenticado seleciona a aba `Perfil` na barra inferior principal
- **THEN** o sistema exibe imediatamente a central `Perfil` sem redirecionar para a tela de login

#### Scenario: Cancelamento voluntário na tela de login aberta pelo Perfil retorna ao Perfil
- **WHEN** o escalador desautenticado toca em `Entrar na conta` dentro da aba `Perfil` e em seguida aciona o comando Voltar sem concluir o login
- **THEN** o sistema desempilha a tela de login e retorna diretamente à aba `Perfil`

## MODIFIED Requirements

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

## REMOVED Requirements

### Requirement: Proteção de Acesso por Feature Flag
**Reason**: O perfil, a caderneta e o fluxo de autenticação sem senha já estão ativos em produção para todos os usuários e, conforme a `PEA-0014`, a aba `Perfil` passa a abrir diretamente na barra inferior principal sem exigir flag de recurso nem redirecionamento automático para login quando desautenticado.
**Migration**: A aba `Perfil` (índice `2` da barra inferior) renderiza diretamente a central `Perfil` para usuários autenticados e desautenticados, enquanto a tela de login é aberta sob demanda apenas pelo convite `Entrar na conta` ou por interações comunitárias autenticadas.
