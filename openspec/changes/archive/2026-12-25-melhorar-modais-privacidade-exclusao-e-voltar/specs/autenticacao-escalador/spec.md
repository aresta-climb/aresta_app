# Spec Delta

## MODIFIED Requirements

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
