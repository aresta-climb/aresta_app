# busca-global-catalogo Specification

## MODIFIED Requirements

### Requirement: Navegação Direta por UID a partir da Busca Global
Ao tocar em um resultado da Busca Global, o sistema MUST bloquear toques concorrentes (`0 ms`), desacoplar o carregamento do ciclo de vida da rota da busca, cancelar temporizadores no descarte e exibir carregamento bloqueante apenas após `150 ms`. Ao concluir ou falhar (mesmo com a busca desmontada), MUST remover a rota de carregamento antes de abrir o destino ou exibir `ModalCroquiSemConexao`.

#### Scenario: Toque em pico ou via não baixados na Busca Global conclui navegação mesmo após fechamento da busca
- **WHEN** o usuário toca em um pico (`ResumoPico`) ou entidade (`uid`) não baixados nos resultados da Busca Global e a rota da Busca Global se fecha enquanto o download sob demanda está em andamento
- **THEN** o carregamento prossegue no contexto do navegador raiz, remove o diálogo de carregamento exatamente ao concluir e abre a página do croqui ou entidade sem travar o spinner na tela

#### Scenario: Desmontagem da Busca Global antes de 150 ms ou durante requisição em voo
- **WHEN** o componente de Busca Global é desmontado antes de o temporizador de `150 ms` disparar ou enquanto uma resolução remota por `uid` está em andamento
- **THEN** o temporizador pendente é cancelado sem acessar nós de foco descartados e qualquer diálogo de carregamento já aberto no navegador raiz é removido no bloco de finalização independentemente de `mounted`

#### Scenario: Toque em via de um croqui não baixado na Busca Global
- **WHEN** o usuário toca em uma escalada nos resultados da Busca Global cujo croqui ainda não está salvo localmente, há conexão com a internet e o download sob demanda leva mais de `150 ms`
- **THEN** o aplicativo exibe o modal bloqueante de carregamento (`"Abrindo <título>..."`), carrega o croqui sob demanda na sessão online, fecha o modal de carregamento e abre diretamente a tela de detalhes daquela escalada com toda a sua hierarquia (`PicoNode -> SetorNode -> ViaNode`).

#### Scenario: Bloqueio de múltiplos toques concorrentes durante o carregamento na Busca Global
- **WHEN** o usuário toca repetidamente em um resultado da Busca Global enquanto a resolução ou requisição de rede ainda está em andamento (mesmo antes dos `150 ms` iniciais)
- **THEN** a trava de concorrência e o modal bloqueante impedem a abertura de resoluções duplicadas, garantindo que no máximo uma navegação ou um único modal de falta de conexão seja exibido.

#### Scenario: Resolução ou falha instantânea (< 150 ms) sem piscar modal de carregamento
- **WHEN** o usuário toca em um resultado da Busca Global e a resolução conclui ou falha em menos de `150 ms` (ex: croqui salvo localmente ou falha imediata de socket em Modo Avião)
- **THEN** o aplicativo cancela a abertura do modal `"Abrindo..."` e abre diretamente a página de destino ou o `ModalCroquiSemConexao` sem piscar um diálogo intermediário na tela.

#### Scenario: Toque em entidade de croqui presente no cache volátil sem internet
- **WHEN** o usuário está sem internet e toca em uma via, setor, grupo ou pico na Busca Global cujo croqui não está em `/downloads`, mas possui o `compilado.binarypb.<sha256>` salvo em `/temp_cache`
- **THEN** o aplicativo carrega o croqui a partir do `/temp_cache` e abre diretamente a página da entidade sem exibir modal de falta de conexão.

#### Scenario: Toque em via, setor, grupo ou pico não baixado na Busca Global sem internet
- **WHEN** o usuário está sem internet e toca em um resultado da Busca Global cujo croqui não está salvo em `/downloads` nem em `/temp_cache`
- **THEN** o aplicativo fecha o modal de carregamento (caso tenha sido exibido) e apresenta uma única instância do modal *bottom sheet* informando o nome da entidade, o croqui ao qual pertence e que o dispositivo está sem conexão, permitindo tocar em **"Tentar novamente"** para abrir o destino quando a conexão voltar.
