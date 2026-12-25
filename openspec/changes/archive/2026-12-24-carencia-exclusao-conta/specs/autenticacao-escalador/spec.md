# autenticacao-escalador Specification (Delta PEA-0036)

## MODIFIED Requirements

### Requirement: Condução Obrigatória ao Onboarding de Perfil no Primeiro Login
Ao concluir a autenticação por código OTP de e-mail, Google ou Apple, caso a conta esteja ativa (sem carência de exclusão) e ainda não possua linha persistida em `public.perfis`, o sistema MUST apresentar imediatamente a etapa de conclusão do perfil público antes de liberar interações comunitárias autenticadas ou finalizar o fluxo de entrada.

#### Scenario: Conta recém-criada abre conclusão de perfil após autenticar
- **WHEN** a sessão autenticada é estabelecida, a conta não está em carência de exclusão e `public.perfis` não contém registro para `user_id`
- **THEN** a interface MUST abrir a etapa de conclusão de perfil (pré-preenchendo nome e foto apenas se fornecidos por OAuth) e gravar a linha em `public.perfis` somente após confirmação do escalador

#### Scenario: Conta em carência de exclusão não é conduzida ao onboarding
- **WHEN** a sessão autenticada possui `exclusaoAgendadaEm` preenchido
- **THEN** `precisaCompletarPerfil` MUST avaliar como `false` e o sistema MUST bloquear diretamente no portão `PaginaContaExclusaoAgendada` sem abrir o onboarding

### Requirement: Confirmação Reforçada e Ponto de Entrada Resguardado para Exclusão de Conta
O acesso ao agendamento de exclusão definitiva MUST permanecer dentro de **Dados e Privacidade** (oculto sem conta e fora do menu principal), abrir tela dedicada de *Zona de Perigo* detalhando carência de 7 dias, ocultação no app em poucos minutos, purga total e e-mail final, exigir trava dupla e bloquear saída até agendar na nuvem, executar `logout?scope=global` e limpar apenas dados de conta.

#### Scenario: Ponto de entrada de exclusão resguardado dentro de Dados e Privacidade
- **WHEN** o escalador autenticado visualiza o Hub do Perfil
- **THEN** o menu principal MUST NOT exibir um item direto de exclusão de conta ao lado de **Sair**, disponibilizando a ação de exclusão exclusivamente no rodapé do modal **Dados e Privacidade** (e ocultando-a quando não houver conta autenticada)

#### Scenario: Tela dedicada apresenta impactos reais e aviso de irreversibilidade
- **WHEN** o escalador aciona a opção de exclusão de conta dentro de **Dados e Privacidade**
- **THEN** o sistema MUST abrir uma tela dedicada de *Zona de Perigo* informando a carência reversível de 7 dias, a ocultação das contribuições no app em poucos minutos (até 10 minutos), a irreversibilidade após os 7 dias e o envio de e-mail final de confirmação; listando a perda definitiva da conta unificada (Aresta Climb, Fixalog e Aresta Editor), foto no R2, todas as interações comunitárias no app (votos, comentários e alertas) e caderneta privada (com totais reais quando > 0); e esclarecendo que contribuições públicas enviadas ao GitHub permanecem no histórico aberto (ODbL 1.0) e croquis offline continuam no aparelho

#### Scenario: Trava dupla valida ciência e nome com tolerância a caixa, acentos e emojis originais
- **WHEN** o escalador interage com a tela dedicada de exclusão de conta
- **THEN** o botão destrutivo MUST permanecer desabilitado até que o checkbox de ciência esteja marcado **e** o texto digitado corresponda ao nome público do perfil ignorando caixa alta/baixa, espaços extras, acentos/diacríticos e omissão opcional dos emojis presentes no nome original — rejeitando qualquer emoji novo ou repetido além do original

#### Scenario: Nome composto apenas por emojis ou vazio utiliza palavra-chave localizada de confirmação
- **WHEN** o perfil autenticado possuir nome público composto exclusivamente por emojis ou sem caracteres textuais digitáveis
- **THEN** a tela dedicada MUST instruir e exigir a digitação da palavra-chave localizada de exclusão (ex.: `EXCLUIR` em português), impedindo que um campo em branco habilite o botão destrutivo

#### Scenario: Execução bloqueante da exclusão preserva contexto em caso de falha
- **WHEN** o escalador confirma o agendamento da exclusão com ambas as travas satisfeitas
- **THEN** a tela MUST bloquear retorno enquanto executa `POST /rest/v1/rpc/agendar_exclusao_minha_conta` e aguarda `POST /auth/v1/logout?scope=global`; em falha pré-agendamento (offline sem confirmação após reconciliação, `PT404` ou erro HTTP) MUST manter o usuário na tela com banner inline; após agendamento confirmado no servidor MUST prosseguir com a limpeza exclusiva de dados de conta (tokens, perfil, caderneta e fila/cache de interações, preservando `<docs>/downloads/` e `<docs>/dinamico/`) mesmo se `logout?scope=global` falhar (registrando `logAviso` em offline/401/403 e `logError` em 5xx) e exibir confirmação com a data prevista **"a partir de"**

## ADDED Requirements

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
