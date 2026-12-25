## Purpose

Permite que escaladores abram diretamente setores, grupos, vias ou picos específicos no aplicativo Aresta Climb através de QR Codes e URLs padronizadas no domínio app.arestaclimb.com, com suporte offline e online.

## Requirements

### Requirement: Interceptação e Normalização de Deep Links
O sistema DEVE (MUST) interceptar e normalizar URLs recebidas dos domínios `aresta.cc`, `arestaclimb.com/croquis/<uid>[/<slug>]` (incluindo `www.arestaclimb.com`) e as 8 URLs de placas físicas legadas em `app.arestaclimb.com` tanto na inicialização a frio (*Cold Start*) quanto com o aplicativo já em execução em segundo plano (*Warm Start*), configurando a atividade principal com `android:launchMode="singleTask"` para garantir instância única (roteando intents `ACTION_VIEW` via `onNewIntent` sem instanciar uma segunda atividade com tema de splash branco) e blindando o `MaterialApp` raiz (`didPushRouteInformation` e `onGenerateInitialRoutes`) para que notificações de rota do canal nativo do Flutter nunca disparem `FlutterError` em `_onUnknownRoute`.

#### Scenario: Abertura a frio a partir de um deep link externo
- **WHEN** o usuário toca em um link `https://aresta.cc/s/hv7YWgTBQGyWOX` ou `https://arestaclimb.com/croquis/hv7YWgTBQGyWOX/mg-igarape-pedra-grande?utm_source=google` com o aplicativo totalmente fechado
- **THEN** o aplicativo inicializa a rota raiz `'/'` sem erros no `MaterialApp` e despacha a rota por UID via `GerenciadorDeepLinks` preservando a origem e eventuais parâmetros UTM.

#### Scenario: Abertura em segundo plano a partir de link externo
- **WHEN** o usuário clica em um link válido de `aresta.cc` ou `arestaclimb.com/croquis/<uid>/...` enquanto o aplicativo já está rodando em segundo plano (mesmo que outra atividade auxiliar estivesse no topo da pilha)
- **THEN** o sistema operacional reutiliza a instância existente da `MainActivity` via `onNewIntent` sem exibir splash screen branca, o `MyApp` intercepta eventuais notificações de rota do canal nativo sem acionar `_onUnknownRoute`, e o aplicativo transiciona diretamente para o recurso identificado pelo UID.

### Requirement: Suporte aos Prefixos Compactos de `aresta.cc` (QR Code Version 3-H) e Modo Mapa
O analisador de rotas (`DeepLinkRouteParser`) e o serviço de navegação (`DeepLinkNavigatorService`) DEVEM (MUST) suportar as rotas compactas de até 35 caracteres no domínio `aresta.cc`:
- `https://aresta.cc/<uid>`: origem padrão (`null`/indefinida, ou extraída de `utm_*`), `abrirMapa: false`
- `https://aresta.cc/m/<uid>`: origem padrão, `abrirMapa: true`
- `https://aresta.cc/s/<uid>`: `origemLink: 'compartilhamento'`, `abrirMapa: false`
- `https://aresta.cc/sm/<uid>` e `https://aresta.cc/ms/<uid>`: `origemLink: 'compartilhamento'`, `abrirMapa: true`
- `https://aresta.cc/q/<uid>`: `origemLink: 'qrcode'`, `abrirMapa: false`
- `https://aresta.cc/qm/<uid>` e `https://aresta.cc/mq/<uid>`: `origemLink: 'qrcode'`, `abrirMapa: true`

Quando `abrirMapa` for `true`, o sistema DEVE abrir diretamente o Mapa Interativo (`MapasCarrosselNode`) correspondente à entidade (croqui, grupo, setor ou escalada) tendo a página principal da entidade como nó pai na árvore de navegação, ou fazer fallback para a página principal da entidade caso não exista mapa associado.

#### Scenario: Abertura de link curto com prefixo de QR Code e Mapa (`/qm/<uid>`)
- **WHEN** o usuário abre `https://aresta.cc/qm/x8siJek3FiG3aB` correspondente a uma via ou setor que possui mapa
- **THEN** o aplicativo identifica `uid: "x8siJek3FiG3aB"`, `origemLink: "qrcode"` e `abrirMapa: true`, e navega diretamente para o `MapasCarrosselNode` focado na entidade (com a página da via/setor como ancestral imediato no botão Voltar).

#### Scenario: Fallback gracioso de `/m/<uid>` quando a entidade não possui mapa
- **WHEN** o usuário abre `https://aresta.cc/sm/<uid>` para uma entidade que não possui mapa próprio nem referências visuais em mapas
- **THEN** o aplicativo abre a página principal de detalhes da entidade sem falhar.

### Requirement: Mapeamento Estático das 8 Placas Físicas Legadas
O sistema DEVE (MUST) mapear estaticamente as 8 URLs legadas de placas físicas instaladas em campo (`app.arestaclimb.com/br_mg_igarape_pedra_grande/...`, ignorando query parameters durante a chave de busca) para seus respectivos UIDs canônicos:
- `br_mg_igarape_pedra_grande/bloco_democracia` $\rightarrow$ `sQ7YgEG6ONsPXt`
- `br_mg_igarape_pedra_grande/bloco_viva_o_climb` $\rightarrow$ `xNOT4evG3tUx7A`
- `br_mg_igarape_pedra_grande/grupo_sherpa` $\rightarrow$ `cqT5nqQ4pvPub7`
- `br_mg_igarape_pedra_grande/setor_estacionamento` $\rightarrow$ `hv7YWgTBQGyWOX`
- `br_mg_igarape_pedra_grande/setor_familia_i` $\rightarrow$ `ZTPu3KeCXIJisV`
- `br_mg_igarape_pedra_grande/setor_familia_ii` $\rightarrow$ `4GJDAcwWEJb4Ca`
- `br_mg_igarape_pedra_grande/bloco_fugitivos_i` $\rightarrow$ `7TPrkAyBIkfebu`
- `br_mg_igarape_pedra_grande/bloco_fugitivos_ii` $\rightarrow$ `jPzv6byW0dO0Gj`

Qualquer outra rota hierárquica arbitrária por slug deixa de ser suportada e retorna `null` no parser.

#### Scenario: Escaneamento de uma das 8 placas físicas legadas com parâmetros UTM
- **WHEN** o sistema recebe `https://app.arestaclimb.com/br_mg_igarape_pedra_grande/bloco_democracia?utm_source=setor_igarameca&utm_medium=qrcode`
- **THEN** o parser converte a rota diretamente para `uid: "sQ7YgEG6ONsPXt"` preservando `utm_source` e `utm_medium` nos parâmetros da rota.

### Requirement: Carregamento Resiliente Online e Offline
O sistema DEVE (MUST) resolver qualquer `uid` (de croqui, grupo, setor ou escalada) consultando primeiramente os croquis em memória/baixados (`/downloads`), o cache volátil (`/temp_cache`) e o banco SQLite local `catalogo.db` (`RepositorioCatalogo`) para identificar o `id_slug` e os metadados da entidade e do croqui hospedeiro. Se o croqui já estiver baixado em `/downloads` ou presente no cache volátil `/temp_cache` do dispositivo, o elemento DEVE ser aberto imediatamente sem aguardar requisições de rede, disparando a sincronização do índice em segundo plano. Caso o `uid` não seja encontrado no `catalogo.db` local ou o croqui não esteja em `/downloads` nem em `/temp_cache`, o sistema DEVE sincronizar rapidamente o índice e o catálogo (`syncIndex`) antes de carregar o croqui na sessão online e exibir o elemento. Se não houver internet nem croqui disponível em `/downloads` ou `/temp_cache`, mas o `uid` for conhecido no catálogo ou índice local, o sistema DEVE registrar um aviso operacional (`logAviso`) e apresentar um modal *bottom sheet* contextual informando o nome da entidade (via/setor/grupo/pico), a qual croqui pertence e que o usuário está sem conexão, oferecendo um botão **"Tentar novamente"** para reexecutar a abertura assim que a conexão for restabelecida. Caso o `uid` realmente não exista no acervo local mesmo após tentativa de sincronização, o sistema DEVE registrar um aviso (`logAviso`) e exibir o aviso de código não encontrado.

#### Scenario: Acesso com croqui já baixado em ambiente offline
- **WHEN** o usuário escaneia um QR Code `https://aresta.cc/q/<uid>` na rocha sem sinal de operadora, mas o pico já está salvo em `/downloads` ou no cache volátil `/temp_cache` do dispositivo
- **THEN** o aplicativo abre o setor ou via instantaneamente sem exibir erros de rede e dispara a sincronização em segundo plano

#### Scenario: Acesso a via ou croqui recém-publicado ausente no catálogo local
- **WHEN** o usuário clica em `https://aresta.cc/s/<uid>` de uma entidade publicada recentemente que ainda não consta no `catalogo.db` local e há conexão ativa com a internet
- **THEN** o sistema executa a sincronização do índice e do delta do `catalogo.db`, localiza o `uid` na segunda tentativa, baixa o `.binarypb` do croqui e abre a tela correspondente

#### Scenario: Acesso com croqui não baixado em ambiente online
- **WHEN** o usuário clica em `https://aresta.cc/s/<uid>` de uma via ou setor pertencente a um croqui que ainda não está em `/downloads` nem em `/temp_cache`, mas possui conexão ativa com a internet
- **THEN** o sistema sincroniza o `indice.binarypb` e o `catalogo.db`, carrega o `.binarypb` atualizado do croqui na sessão online e renderiza a tela correspondente

#### Scenario: Acesso com croqui não baixado em ambiente offline
- **WHEN** o usuário abre um link `https://aresta.cc/<uid>` (em *Cold Start* ou *Warm Start*) correspondente a uma via, setor, grupo ou pico catalogado localmente em `catalogo.db` (ou no índice), mas o `.binarypb` do croqui não está em `/downloads` nem em `/temp_cache` e o dispositivo está sem conexão à internet
- **THEN** o sistema registra `logAviso` no logger e apresenta um modal *bottom sheet* informando o nome da entidade, o nome e localização do croqui hospedeiro e a ausência de conexão, com ação **"Tentar novamente"** que recarrega e navega diretamente para o destino assim que houver internet

#### Scenario: Acesso a UID inexistente no acervo
- **WHEN** o usuário abre um link `https://aresta.cc/<uid>` cujo código não existe nem no `catalogo.db` local nem após tentativa de sincronização
- **THEN** o sistema registra `logAviso` informando o código não localizado e exibe o aviso de código não encontrado sem crashar a interface

### Requirement: Transição Direta no Cold Start Sem Pulo Pela Tela Inicial
Quando o aplicativo for iniciado a frio (*Cold Start*) a partir de um deep link válido, o sistema DEVE (MUST) resolver o nó de destino antes de exibir a árvore de navegação principal, abrindo diretamente na tela da entidade (via, setor, grupo, pico ou mapa) com a tela inicial na base da pilha de retorno, sem exibir ou piscar a Home intermediariamente.

#### Scenario: Abertura direta em via a partir de Cold Start
- **WHEN** o aplicativo é iniciado a frio por um link válido de via (`https://aresta.cc/s/<uid>`)
- **THEN** a transição sai da splash screen diretamente para a tela de detalhes da via, mantendo a hieriaquia pai (`Setor` -> `Pico` -> `Home`) na pilha para navegação de retorno

### Requirement: Abertura via Câmera Nativa do Celular (App Links / Deep Links)
O sistema DEVE (MUST) permitir que placas com QR Codes sejam lidas diretamente pelo aplicativo nativo de câmera do dispositivo (iOS e Android), abrindo diretamente o aplicativo Aresta Climb no setor ou via desejado sem necessidade de botão de leitor interno.

#### Scenario: Escaneamento de placa física via câmera do celular
- **WHEN** o usuário aponta a câmera nativa do celular para a placa física com o QR Code
- **THEN** o sistema operacional oferece a abertura no aplicativo Aresta Climb, que navega diretamente para o setor ou via identificado.

### Requirement: Captura de Parâmetros UTM e Metadados de Deep Links
O sistema DEVE (MUST) extrair e preservar tanto a origem codificada nos prefixos de caminho (`/s/`, `/sm/`, `/ms/`, `/q/`, `/qm/`, `/mq/`) quanto os parâmetros de consulta (`utm_source`, `utm_medium`, `utm_campaign`, `utm_term`, `utm_content`) das URLs de deep links recebidas.

#### Scenario: Deep link contendo parâmetros UTM de campanha
- **WHEN** o sistema intercepta uma URL como `https://aresta.cc/q/hv7YWgTBQGyWOX?utm_source=placa_pedra&utm_medium=qrcode`
- **THEN** o sistema analisa a rota preservando `origemLink: 'qrcode'`, `utm_source` e `utm_medium` associados à resolução da rota.

#### Scenario: Deep link sem parâmetros de consulta
- **WHEN** o sistema intercepta uma URL simples como `https://aresta.cc/hv7YWgTBQGyWOX`
- **THEN** o sistema normaliza a rota com mapa de parâmetros vazio sem falhar ou abortar a navegação.

### Requirement: Telemetria de Abertura via Deep Link e QR Code
O sistema DEVE (MUST) registrar um evento estruturado de telemetria (`deep_link_aberto`) e uma trace de performance (`cold_start_deep_link` ou `warm_start_deep_link`) sempre que um deep link for interceptado e processado pelo aplicativo, identificando o tipo de inicialização (Cold Start vs Warm Start), o destino alcançado (`pico`, `grupo`, `setor`, `via`), se abriu direto no mapa (`abrir_mapa`), a camada de resolução de dados (`modo_acesso`: `memoria`, `offline`, `temp_cache` ou `cdn_online`), o tempo total até a página estar renderizada e interativa (`duracao_ms`), a origem do link (`qrcode`, `compartilhamento` ou parâmetros UTM) e o resultado do carregamento (`sucesso: true/false`).

#### Scenario: Registro bem-sucedido de abertura de via via QR code físico
- **WHEN** o usuário escaneia um QR code físico (`https://aresta.cc/qm/<uid>` ou `https://aresta.cc/q/<uid>`) na rocha que abre uma via com o aplicativo previamente fechado (Cold Start)
- **THEN** após o primeiro frame da tela de destino ser renderizado, o sistema despacha a trace `cold_start_deep_link` e o evento `deep_link_aberto` contendo `tipo_start: cold_start`, `destino: via`, `sucesso: true`, `modo_acesso`, `duracao_ms`, `origem_link: qrcode` e eventuais parâmetros `utm_source` e `utm_medium`.

#### Scenario: Registro de falha no carregamento de deep link sem internet
- **WHEN** um link externo é acionado para uma entidade conhecida no catálogo cujo croqui não está baixado nem em `/temp_cache` e o dispositivo está sem conexão com a internet
- **THEN** o sistema despacha evento de telemetria registrando `idCroqui` do croqui identificado, o tipo de destino correspondente, `sucesso: false`, `duracao_ms` e `motivoErro: 'croqui_offline_sem_conexao'` antes de exibir o *bottom sheet* ao usuário.

### Requirement: Suporte às Rotas Canônicas da Vitrine Web (`arestaclimb.com/croquis/<uid>[/<slug>]`) e CGI Args
O `DeepLinkRouteParser` e os manifestos de plataforma (`AndroidManifest.xml` com `android:pathPrefix="/croquis/"` e `Runner.entitlements` com `applinks:arestaclimb.com`) DEVEM (MUST) reconhecer URLs `https://arestaclimb.com/croquis/<uid>` e `https://arestaclimb.com/croquis/<uid>/<slug>` (bem como o esquema customizado `aresta://arestaclimb.com/croquis/<uid>[/<slug>]`), extraindo o `<uid>` de 14 caracteres logo após `/croquis/`, ativando `abrirMapa: true` quando `mapa=1` ou `mapa=true` estiver nos parâmetros de consulta, inferindo `origemLink` a partir de `utm_source`/`utm_medium` quando aplicável e preservando integralmente todos os query parameters (CGI args). Rotas institucionais fora de `/croquis/<uid>` (como `/`, `/croquis`, `/editor` ou `/termos-de-uso`) DEVEM retornar `null` no parser.

#### Scenario: Abertura de resultado do Google ou link da vitrine com slug e CGI args
- **WHEN** o aplicativo recebe `https://arestaclimb.com/croquis/x8siJek3FiG3aB/mg-pedra-rachada-feijao-com-linguica?mapa=1&utm_source=compartilhamento&utm_medium=social&campanha=inverno`
- **THEN** o `DeepLinkRouteParser` retorna `RotaDeepLink` com `uid: "x8siJek3FiG3aB"`, `abrirMapa: true`, `origemLink: "compartilhamento"` e todos os quatro parâmetros preservados em `parametros`.

#### Scenario: Rejeição da página índice `/croquis` ou rotas institucionais de `arestaclimb.com`
- **WHEN** o `DeepLinkRouteParser` avalia `https://arestaclimb.com/croquis`, `https://arestaclimb.com/croquis/busca.json` ou `https://arestaclimb.com/editor`
- **THEN** o parser retorna `null` por não conter um UID válido de 14 caracteres Base62 no segundo segmento do caminho.

### Requirement: Portão de Aceite dos Termos de Uso Antes de Resolução de Deep Links no Cold Start
Quando o aplicativo for iniciado a frio com uma versão pendente dos Termos de Uso (`acceptedLegalVersion < kLegalVersion`), o sistema MUST reter qualquer link inicial recebido sem executar sincronização remota nem requisições HTTP de resolução até que o escalador aceite explicitamente os Termos de Uso, processando o link retido imediatamente após o aceite.

#### Scenario: Abertura de link externo na primeira execução antes do aceite dos Termos
- **WHEN** o usuário instala o aplicativo e o abre pela primeira vez através de um link externo (oficial ou de prévia)
- **THEN** o sistema exibe a tela bloqueante de Termos de Uso sem realizar downloads remotos da sessão ou do link
- **AND** assim que o usuário aceita os Termos de Uso, o aplicativo inicializa a sincronização e processa o link retido navegando para o destino correspondente

### Requirement: Confirmação Explícita Antes de Conexão via Deep Link de Prévia Experimental
Qualquer deep link apontando para uma sessão de prévia experimental (`previa.arestaclimb.com/<codigo>` ou `aresta://previa/<codigo>`, exceto links `/resumo/...` abertos no navegador externo) MUST exibir um diálogo explícito de confirmação com o código formatado da sessão antes de conectar-se ao servidor ou ativar o Modo Experimental, adiando essa confirmação no *Cold Start* até que a interface principal esteja montada.

#### Scenario: Toque em link de prévia com confirmação aceita pelo escalador
- **WHEN** o escalador abre um link de prévia experimental (em *Cold Start* ou *Warm Start*) e confirma a entrada no Modo Experimental no diálogo exibido
- **THEN** o aplicativo resolve a sessão híbrida, ativa o Modo Experimental e abre o croqui da prévia

#### Scenario: Toque em link de prévia recusado pelo escalador
- **WHEN** o escalador abre um link de prévia experimental e toca para cancelar no diálogo de confirmação
- **THEN** nenhuma conexão ao servidor de prévia é estabelecida e o aplicativo permanece íntegro na base oficial

### Requirement: Limpeza de Rotas Imperativas Sobrepostas em Deep Links de Warm Start
Ao processar um deep link válido com o aplicativo já aberto (*Warm Start*), o sistema MUST fechar quaisquer rotas imperativas sobrepostas no navegador raiz (como diálogos, folhas modais, leitor de QR Code ou busca global) antes de posicionar a árvore declarativa no nó de destino, garantindo que a tela navegada fique imediatamente visível.

#### Scenario: Recebimento de deep link enquanto um modal ou busca global está aberto
- **WHEN** o usuário está com a Busca Global, um modal informativo ou um diálogo aberto e aciona um link externo válido para o aplicativo
- **THEN** o sistema fecha as rotas imperativas sobrepostas até a rota raiz e exibe imediatamente a página da entidade de destino

### Requirement: Diagnóstico Explícito de Falta de Conexão para UIDs Inéditos Offline
Quando um deep link referenciar um identificador `uid` que ainda não consta no catálogo local do dispositivo e a tentativa de sincronização falhar por ausência de conexão com a internet, o sistema MUST informar explicitamente ao escalador que o aparelho está sem conexão para consultar o link, em vez de reportar que o código não existe no acervo.

#### Scenario: Abertura offline de link recém-publicado ausente do catálogo local
- **WHEN** o dispositivo está sem internet e o usuário toca em um link válido recém-criado cujo `uid` ainda não existe no `catalogo.db` local
- **THEN** o aplicativo exibe aviso claro de ausência de conexão com a internet e registra motivo de falha por falta de conexão, sem afirmar erroneamente que o link não foi encontrado
