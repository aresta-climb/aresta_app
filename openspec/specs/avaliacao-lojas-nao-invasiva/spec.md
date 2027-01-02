# avaliacao-lojas-nao-invasiva Specification

## Purpose

Definir a fundação de domínio, persistência local por data calendário, controle remoto offline-first, resolução unificada de URLs oficiais das lojas, canal nativo próprio (Android Google Play Review KTX e iOS StoreKit), orquestração determinística das guardas de proteção e telemetria GA4 com trilha compacta de breadcrumbs para a **PMA-0056** (*Avaliação Não Invasiva do Aplicativo nas Lojas*).

## Requirements

### Requirement: Persistência Local por Data Calendário Resistente a Retenção em Memória
O sistema DEVE (MUST) persistir localmente nas preferências do dispositivo as datas locais (`AAAA-MM-DD`, deduplicadas e limitadas aos últimos 30 dias distintos) de uso do aplicativo e abertura de croquis, a contagem acumulada de novas cadenas concluídas e os timestamps UTC do último pedido nativo, da última versão solicitada, do último atrito e do último clique manual, sem depender de sinalizadores apenas em memória.

#### Scenario: Registro de múltiplos acessos no mesmo dia e em dias distintos
- **WHEN** o aplicativo registra uso ou abertura de croqui duas vezes no mesmo dia local e uma terceira vez no dia seguinte com a mesma engine em memória
- **THEN** o armazenamento persiste exatamente duas datas distintas em formato `AAAA-MM-DD`
- **AND** descarta datas excedentes mantendo sempre as 30 mais recentes em ordem cronológica quando ultrapassar o limite.

#### Scenario: Contagem estrita de novas cadenas concluídas
- **WHEN** o sistema registra o salvamento de uma nova cadena concluída (`isCadena`)
- **THEN** o contador local acumulado de cadenas é incrementado em 1.

### Requirement: Controle Remoto com Padrões Offline Seguros e URL Canônica da App Store
O serviço de configuração remota DEVE (MUST) fornecer padrões locais seguros para operação offline dos 8 parâmetros de avaliação de loja (`avaliacao_loja_ativa = true`, limiares de dias/cadenas, cooldowns de pedido/atrito/manual e trava de mesma versão) e do endereço oficial `store_url_ios` (`https://apps.apple.com/app/id6776467893`), distinguindo chave ausente de `false` remoto e reportando falhas de leitura ao Sentry.

#### Scenario: Leitura offline ou antes da inicialização do Firebase
- **WHEN** os parâmetros de avaliação de loja ou `store_url_ios` são consultados sem Firebase inicializado ou com chave ainda em fonte estática (`ValueSource.valueStatic`)
- **THEN** os getters retornam os padrões locais seguros (`avaliacaoLojaAtiva == true`, limiares/cooldowns canônicos e `storeUrlIos == 'https://apps.apple.com/app/id6776467893'`) sem lançar exceções nem emitir `logError`.

#### Scenario: Kill-switch remoto desativado explicitamente
- **WHEN** o Remote Config fornecer `avaliacao_loja_ativa = false` via origem remota ou padrão configurada
- **THEN** `avaliacaoLojaAtiva` retorna `false` distinguindo desativação explícita de ausência de valor.

#### Scenario: Limiares numéricos inválidos ou acima do teto de retenção
- **WHEN** um parâmetro inteiro de avaliação de loja vier com valor `<= 0` do Remote Config, ou `minDiasApp`/`minDiasCroqui` exceder o teto de 30 dias mantidos no histórico
- **THEN** valores `<= 0` recaem no padrão canônico emitindo `logAviso` estruturado (`origem: 'remote_config'`, `acao: 'parametro_avaliacao_invalido'`)
- **AND** `minDiasApp` e `minDiasCroqui` são limitados ao máximo de 30 dias.

#### Scenario: Validação de domínio autorizado na sobrescrita remota de `store_url_ios`
- **WHEN** o Remote Config fornecer uma URL remota não vazia para `store_url_ios` fora dos domínios Apple HTTPS autorizados (`apps.apple.com`, `itunes.apple.com`, `testflight.apple.com`) ou malformada
- **THEN** o serviço reporta o erro ao Sentry via `AppLogger.logError` com `StackTrace`
- **AND** retorna o endereço canônico oficial da App Store (`https://apps.apple.com/app/id6776467893`).

#### Scenario: Erro inesperado de leitura no SDK Remote Config
- **WHEN** uma leitura (`getBool`, `getInt`, `getString` ou getter de avaliação) lançar exceção inesperada no SDK
- **THEN** o serviço reporta o erro ao Sentry via `AppLogger.logError` com `StackTrace` e retorna o valor padrão seguro correspondente.

### Requirement: Resolução Unificada de URLs das Lojas e Fallback no Navegador
O sistema DEVE (MUST) centralizar em módulo único a resolução e abertura externa das URLs oficiais da Google Play e da App Store — compartilhado entre o verificador de versão e o fluxo de avaliação manual —, adicionando `action=write-review` no iOS quando solicitado para avaliação, tentando fallback HTTPS no Android quando `market://` falhar e reportando exceções inesperadas ao Sentry.

#### Scenario: Abertura manual da loja no Android sem Google Play instalada
- **WHEN** o fluxo abre a loja no Android e o sistema operacional recusa `market://details?id=app.escalada.croquis`
- **THEN** o sistema tenta abrir `https://play.google.com/store/apps/details?id=app.escalada.croquis` em navegador externo
- **AND** retorna sucesso caso o fallback abra corretamente.

#### Scenario: Resolução da URL de avaliação no iOS com `action=write-review`
- **WHEN** o fluxo solicita a URL de avaliação no iOS a partir da URL configurada da App Store
- **THEN** o sistema garante o parâmetro de query `action=write-review` sem duplicar parâmetros existentes.

### Requirement: Orquestração Determinística de Elegibilidade e Guardas de Proteção
O orquestrador de avaliação nas lojas DEVE (MUST) exigir `diasAppDistintos >= minDiasApp` E (`totalCadenas >= minCadenas` OU `diasCroquiDistintos >= minDiasCroqui`), avaliando em ordem determinística as guardas de ambiente de teste, controle remoto, contexto especial, silêncio manual, mesma versão, cooldown de pedidos, atrito recente e conectividade online, persistindo timestamp e versão antes do disparo nativo.

#### Scenario: Usuário ainda não elegível permanece silencioso sem emitir supressão
- **WHEN** ocorre um gatilho (`cadena` ou `retorno_croqui`) para um usuário com menos de 2 dias distintos de app ou que ainda não atingiu 2 cadenas nem 3 dias distintos de croqui
- **THEN** o orquestrador não invoca o canal nativo
- **AND** não emite evento `suprimido_elegivel` na telemetria.

#### Scenario: Usuário elegível liberado por todas as guardas aciona o canal nativo
- **WHEN** o usuário cumpre a pré-condição de elegibilidade, não está em ambiente de teste, está online, com flag ativa e sem guardas bloqueadoras ativas
- **THEN** o orquestrador registra `logInfo` com o contexto, emite `acao_avaliacao_loja` (`solicitar_nativo`), persiste `ultimoPedidoMs` e `ultimaVersaoPedida` antes da chamada nativa e invoca `solicitarAvaliacaoNativa`.

#### Scenario: Usuário elegível bloqueado por guarda emite motivo sem invocar canal nativo
- **WHEN** o usuário cumpre a pré-condição de elegibilidade mas alguma guarda bloqueia o disparo (`flag_desligada`, `modo_especial`, `guardiao_saida`, `pos_clique_manual`, `mesma_versao`, `cooldown`, `atrito_recente` ou `offline`)
- **THEN** o orquestrador não invoca o canal nativo
- **AND** emite `acao_avaliacao_loja` com `acao: 'suprimido_elegivel'` e o respectivo `motivo`.

#### Scenario: Ambiente de testes automatizados interrompe silenciosamente sem telemetria nem persistência
- **WHEN** o canal nativo (`estaEmAmbienteTeste`) ou a configuração do orquestrador indicar Firebase Test Lab, sandbox de pré-lançamento ou Smoke CI (Android ou iOS)
- **THEN** o orquestrador aborta silenciosamente antes de emitir `solicitar_nativo`, sem gravar `ultimoPedidoMs` e sem acionar o diálogo nativo.

#### Scenario: Clique manual silencia convites automáticos por 365 dias
- **WHEN** o escalador aciona a abertura manual da loja pela Camada 1 (`comunidade` ou `modal_beta`)
- **THEN** o sistema persiste o timestamp de clique manual (silenciando pedidos automáticos pelos `silencioManualDias` configurados)
- **AND** abre a loja emitindo `acao_avaliacao_loja` com `acao: 'abrir_loja_manual'`, `origem`, `plataforma` e `sucesso`.

### Requirement: Canal Nativo Próprio de Avaliação nas Lojas (Android e iOS)
O aplicativo DEVE (MUST) expor o `MethodChannel` `app.escalada.croquis/avaliacao_loja` com os métodos `estaEmAmbienteTeste` e `solicitarAvaliacaoNativa` (retornando `solicitado`, `indisponivel` ou `erro`), usando Google Play Review KTX no Android e `StoreKit` nativo no iOS (iOS 16+ com fallback iOS 15), com guarda estrutural em testes arquiteturais.

#### Scenario: Resposta estruturada de loja indisponível em aparelho sem Play Store ou plataforma sem plugin
- **WHEN** o canal nativo retorna `status: 'indisponivel'` (exceto `codigoErro == 'ambiente_teste'`) ou lança `MissingPluginException`
- **THEN** o orquestrador registra `logAviso` estruturado (`origem: 'avaliacao_loja'`, `acao: 'loja_indisponivel'`) e emite `acao_avaliacao_loja` (`indisponivel_loja`) sem lançar exceção na UI nem abrir issue no Sentry.

#### Scenario: Falha inesperada no canal nativo ou abertura de URL reportada Fail-Fast ao Sentry
- **WHEN** o canal nativo retorna `status: 'erro'` ou lança `PlatformException`, ou ocorre exceção inesperada no lançamento da URL manual
- **THEN** o sistema reporta imediatamente o erro ao Sentry via `AppLogger.logError` com `StackTrace` completo
- **AND** mantém `ultimoPedidoMs` e `ultimaVersaoPedida` já persistidos para impedir loops repetidos no Sentry em erros persistentes.

### Requirement: Telemetria `acao_avaliacao_loja` com Trilha Compacta de Breadcrumbs
O sistema DEVE (MUST) emitir o evento analítico `acao_avaliacao_loja` cobrindo `solicitar_nativo`, `abrir_loja_manual`, `indisponivel_loja` e `suprimido_elegivel`, incluindo no disparo nativo a `trilha_acoes` formatada de forma determinística a partir das entradas mais recentes do `GravadorBreadcrumbs` em até `100` caracteres (excluindo o próprio evento `acao_avaliacao_loja`).

#### Scenario: Formatação determinística da trilha de breadcrumbs respeitando o limite do GA4
- **WHEN** o `GravadorBreadcrumbs` contém eventos recentes (incluindo um evento anterior `acao_avaliacao_loja` e ações com nomes longos)
- **THEN** o formatador exclui `acao_avaliacao_loja`, gera tokens curtos (`evento` ou `evento:acao` quando `acao` tiver até 32 caracteres) sem espaços e concatena dos mais recentes para trás com `>` mantendo o comprimento final estritamente `<= 100` caracteres (ou `'nenhuma'` quando vazio).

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
