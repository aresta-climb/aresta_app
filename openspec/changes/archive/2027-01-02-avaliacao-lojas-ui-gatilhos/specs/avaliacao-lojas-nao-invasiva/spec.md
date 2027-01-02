## ADDED Requirements

### Requirement: Atalho Passivo de Avaliação na Seção Aplicativo e Comunidade do Perfil
A Seção 2 (`Aplicativo e Comunidade`) da `HubPerfilCadernetaPage` DEVE (MUST) exibir um cartão passivo e neutro convidando o escalador a avaliar o Aresta na loja oficial, acionando a abertura manual com `origem: 'comunidade'`, silenciando pedidos automáticos por `365` dias e exibindo aviso visual caso o sistema operacional recuse todos os destinos.

#### Scenario: Toque no cartão Avaliar o Aresta na Seção 2 do Perfil
- **WHEN** o usuário toca no cartão `item_comunidade_avaliar_loja` na seção `Aplicativo e Comunidade` da aba `Perfil`
- **THEN** o aplicativo delega via `ComunidadeViewModel` para o orquestrador de avaliação, registra clique manual (silenciando pedidos automáticos), abre a loja oficial da plataforma (com fallback HTTPS no Android e `action=write-review` no iOS) e emite `acao_avaliacao_loja` (`abrir_loja_manual`, `origem: 'comunidade'`).

#### Scenario: Recusa do sistema operacional ao abrir a loja pelo cartão passivo
- **WHEN** o usuário toca em `item_comunidade_avaliar_loja` e o sistema operacional recusa tanto o esquema da loja quanto o navegador externo
- **THEN** o aplicativo exibe um `SnackBar` informativo sem lançar exceção nem fechar a tela.

### Requirement: Tradução Neutra nos 9 Idiomas e Responsividade RTL / 320 dp
Os rótulos e subtítulos dos pontos passivos de avaliação (Seção 2 do Perfil e Modal Beta Aberto) DEVEM (MUST) existir com paridade total nos 9 idiomas do `slang` (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), sem mencionar nota específica (como "5 estrelas"), sem `letterSpacing > 0` e sem overflow em telas estreitas (`320 dp`) ou idioma árabe (`RTL`).

#### Scenario: Renderização sem overflow em 320 dp e direção RTL em árabe
- **WHEN** `HubPerfilCadernetaPage` e `ModalBetaAberto` são renderizados em viewport de `320 dp` de largura nos idiomas de estresse (incluindo árabe `ar` em direção RTL)
- **THEN** ambos os atalhos de avaliação renderizam sem `RenderFlex overflow` e respeitam espelhamento direcional.

### Requirement: Ganchos de Runtime de Acúmulo de Sinais e Disparo Calmo (Camada 2)
O aplicativo DEVE (MUST) registrar dias de uso do app em `main.dart` e dias de uso de croqui em toda abertura bem-sucedida de croqui ou via, disparar `cadena` após fechar o modal apenas para novas cadenas concluídas (`isCadena`) e disparar `retorno_croqui` ao sair de qualquer nó associado a croqui (`cragIdAssociado != null`) para nó raiz sem croqui, propagando se o Guardião de Saída foi exibido.

#### Scenario: Salvamento de nova cadena concluída dispara avaliação após fechar o modal
- **WHEN** o usuário cria uma nova ascensão com `tipoAscensao.isCadena == true` no `ModalRegistroCadena` e confirma o salvamento
- **THEN** o contador local de cadenas é incrementado, o modal é fechado (`Navigator.pop`) e o orquestrador avalia o gatilho `cadena` com o contexto especial atual.

#### Scenario: Edição de cadena existente ou salvamento de tentativa não incrementa nem dispara convite
- **WHEN** o usuário edita uma cadena já existente ou salva uma nova ascensão do tipo `tentativa` no `ModalRegistroCadena`
- **THEN** o contador local de cadenas não é incrementado e o gatilho automático `cadena` não é disparado.

#### Scenario: Retorno calmo de croqui dispara `retorno_croqui` e Guardião de Saída suprime
- **WHEN** o usuário navega de qualquer nó com croqui associado (`cragIdAssociado != null`, incluindo `PicoNode` ou `ViaNode` aberto via Caderneta) para `HomeNode`, `BrowseNode`, `PerfilNode` ou `MeusCroquisNode`
- **THEN** o orquestrador avalia o gatilho `retorno_croqui` com `guardiaoSaidaExibido: false` em saídas diretas
- **AND** propaga `guardiaoSaidaExibido: true` quando `ModalConfirmacaoSaida` interceptou a saída, suprimindo o convite com motivo `guardiao_saida`.

#### Scenario: Contextos especiais ativos bloqueiam disparos automáticos
- **WHEN** o modo experimental / Editor Desktop está ativo, um aviso ou bloqueio de versão está ativo em `VerificadorVersaoAppViewModel` ou a conta está em carência de exclusão agendada
- **THEN** o contexto passado aos gatilhos `cadena` e `retorno_croqui` informa `modoEspecialAtivo: true`, suprimindo o disparo com motivo `modo_especial`.

### Requirement: Registro de Atrito em Feedback e Falhas Definitivas Não-Offline
O aplicativo DEVE (MUST) registrar atrito (`registrarAtrito`) na confirmação de envio de feedback e em falhas definitivas não-offline ao baixar ou abrir um croqui (offline ou online sem resgate em cache) ou sincronizar manualmente, sem registrar atrito para indisponibilidade offline ou sincronização automática de boot.

#### Scenario: Envio de feedback ou falha definitiva não-offline de abertura/download pausa convites por 14 dias
- **WHEN** o usuário conclui uma submissão de feedback ou ocorre falha definitiva não-offline de abertura de croqui (local ou online sem resgate em cache), download manual ou sincronização manual
- **THEN** o timestamp UTC de atrito é gravado localmente e suspende disparos automáticos pela janela configurada (`avaliacao_loja_cooldown_atrito_dias`).

#### Scenario: Indisponibilidade offline normal ou sync automático de boot não registra atrito
- **WHEN** uma tentativa de download, abertura ou sincronização falha por ausência de conectividade, índice local ainda nulo offline, timeout de rede ou erro de sincronização automática de boot (`auto: true`)
- **THEN** o sistema não registra atrito, preservando a elegibilidade quando o escalador voltar a ficar online.
