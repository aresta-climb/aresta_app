## ADDED Requirements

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
