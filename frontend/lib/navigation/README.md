# Navegação (`lib/navigation/`)

Este diretório implementa a navegação do aplicativo com uma **Árvore de Nós** (`ArvoreNavegacao` / `NavegadorArvore`) em substituição ao empilhamento direto de rotas (`Navigator.push`).

## Funcionamento da Árvore

Na exploração de guias (`Pico -> Setor -> Via -> Mapa -> Via`), empilhar rotas cria duplicatas na pilha e exige múltiplos toques para voltar. Na árvore de navegação, o estado guarda o nó atual (`currentNode`) e sua cadeia de pais (`parent`). Se o usuário navegar para um nó que já está entre os ancestrais ativos, a árvore retorna àquele nó em vez de empilhar outra instância.

## Estrutura de Arquivos

```text
lib/navigation/
├── arvore/
│   ├── no_navegacao.dart                - Classe base NavNode, rotuloAmigavel e obterCaminhoCurto()
│   ├── nos_globais.dart                 - Nós globais (HomeNode, BrowseNode, MapaGlobalNode, MeusCroquisNode, ComunidadeNode, SettingsNode, LoginNode, PerfilNode, CadernetaNode, SobreTimeNode, EstatisticasClimaNode)
│   ├── nos_pico.dart                    - Nós de escalada (PicoNode, SetoresNode, IndiceEscaladasNode, GrupoNode, SetorNode, ViaNode, RegrasPicoNode, ExplorarLocalNode, ComunidadePicoNode, ApoiePicoNode, GPSNode)
│   ├── nos_modais.dart                  - Nós de modais e carrosséis (TextNode, MapasCarrosselNode, ControlesNode)
│   ├── modelo_arvore_navegacao.dart     - Regras de transição, prevenção de ciclos, salto de Perfil deslogado e poda de nós
│   └── navegador_arvore.dart            - Controlador ChangeNotifier (TreeNavigationController / NavegadorArvore)
├── arvore_navegacao.dart                - Reexportação dos módulos de arvore/
├── construtor_reativo_pagina.dart       - PageListenableBuilder (resolução de IDs para objetos Protobuf atuais)
├── construtor_view_arvore.dart          - Mapeamento de NavNode para páginas e modais Flutter
├── wrapper_navegacao_arvore.dart        - Widget raiz com IndexedStack das abas e Navigator declarativo
├── funcoes_navegacao.dart               - API estática AppNav
├── hierarquia_mapas.dart                - Resolução de destino superior ("Subir") entre mapas de setor, grupo e pico
├── pagina_modal_bottom_sheet.dart       - Page declarativa para exibição de BottomSheets na árvore
├── analisador_rotas_deep_link.dart      - Parser de URLs aresta.cc, /croquis e placas legadas
├── localizador_destino_uid.dart         - Resolução de NanoID 14c para NavNode via memória, disco e catalogo.db
├── servico_navegacao_deep_link.dart     - Execução de transições de deep link e filtro de callbacks OAuth
└── gerenciador_deep_links.dart          - Escuta de links externos em cold start e warm start
```

## Deep Links (`aresta.cc`, `arestaclimb.com` e `previa.arestaclimb.com`)

- **Rotas suportadas**:
  - `https://aresta.cc/<uid>` e `https://aresta.cc/m/<uid>` (abre no mapa).
  - `https://aresta.cc/s/<uid>` e `https://aresta.cc/sm/<uid>` (`/ms/<uid>`): compartilhamento (`origem_link: 'compartilhamento'`).
  - `https://aresta.cc/q/<uid>` e `https://aresta.cc/qm/<uid>` (`/mq/<uid>`): placas QR Code (`origem_link: 'qrcode'`).
  - `https://arestaclimb.com/croquis/<uid>[/<slug>]` e `aresta://arestaclimb.com/croquis/...` com suporte a `?mapa=1` e parâmetros UTM.
  - `https://previa.arestaclimb.com/<codigo>` e `aresta://previa/<codigo>`: sessões experimentais de prévia, sempre precedidas de confirmação explícita via `ModalConfirmacaoPreviaExperimental` (inclusive quando escaneadas pelo `QRScannerPage` das Configurações, enquanto QR Codes oficiais `aresta.cc` escaneados nas Configurações são roteados diretamente para o `DeepLinkNavigatorService`).
  - Mapeamento estático das 8 placas antigas em `app.arestaclimb.com/br_mg_igarape_pedra_grande/...`.
- **Portão de Termos, *Cold Start* e *Warm Start***:
  - Nenhum I/O remoto ou resolução antecipada de *Cold Start* é disparado enquanto `acceptedLegalVersion < kLegalVersion`.
  - Links de prévia recebidos no *Cold Start* são retidos sem conexão de rede na splash e apresentados no pós-frame do `TreeNavigationWrapper` para confirmação explícita; o `GerenciadorDeepLinks` deduplica o link inicial sem janela de expiração prematura.
  - Transições bem-sucedidas em *Warm Start* limpam rotas imperativas sobrepostas no `appNavigatorKey` (`popUntil((r) => r.isFirst)`) para revelar a tela de destino.
- **Resolução (`LocalizadorDestinoUid`)**: Busca o NanoID 14c no índice em memória, em `/downloads`, em `/temp_cache`, na sessão online e no `catalogo.db`. Quando o croqui está catalogado mas indisponível localmente offline, retorna os dados do catálogo para exibição do `ModalCroquiSemConexao`; quando um `uid` inédito falha em `syncIndex()` por ausência de rede (`semConexaoSemItemLocal`), exibe aviso explícito de falta de conexão em vez de *"Link não encontrado"*.

## Componentes Principais

- **`NavNode`**: Armazena somente identificadores em texto (`cragId`, `setorNome`, `escaladaNome`, `mapaCaminhoImagem`), sem reter instâncias Protobuf; `MapasCarrosselNode` inclui o caminho relativo completo da imagem em `toString()` e diferencia o contexto de via em `isSameNode` para preservar `ViaNode` intermediários na pilha.
- **`ArvoreNavegacao` e `NavegadorArvore`**: Imutável no domínio e reativo na camada de apresentação. Calcula transições (`navegarPara`), retorno (`voltar`, saltando `PerfilNode` quando o usuário não está autenticado), retorno à raiz (`irParaRaiz`), poda de nós do Mapa Global clássico (`podarNosMapaGlobal`) e poda cirúrgica de entidades removidas (`podarNoInvalido`), além de avaliar interceptadores de saída vinculados ao nó proprietário (`registrarInterceptadorSaida`) em `goBack()`, `goHome()` e transições externas.
- **`PageListenableBuilder`**: Lê os IDs do `NavNode`, deduplica requisições concorrentes pós-frame de `getCroqui` por `cragId`, resolve `ViaNode` mesmo quando `setorNome` não é informado e injeta os objetos atuais de `DatasetRepository` na página, podando cirurgicamente apenas o nó inválido quando uma entidade deixa de existir.
- **`TreeNavigationWrapper`**: Mantém as 4 abas base (`Início`, `Explorar`, `Comunidade` e `Perfil`) em um `IndexedStack` (pausando `TickerMode` e isolando foco via `ExcludeFocus` nas abas inativas ou cobertas para evitar restauração involuntária de campos de texto ao retornar), empilha `MeusCroquisNode` e subpáginas declarativamente em `Navigator(pages: ...)` preservando chaves únicas por `cragId` e trata o botão voltar do sistema via `PopScope`.

## Uso da API `AppNav`

```dart
// Navegação para páginas e modais da árvore
AppNav.toPico(context, cragId: id);
AppNav.toSetores(context, cragId: id);
AppNav.toRegrasPico(context, cragId: id);
AppNav.toExplorarLocal(context, cragId: id);
AppNav.toComunidadePico(context, cragId: id);
AppNav.toApoiePico(context, cragId: id);
AppNav.toTextoModal(context, titulo: titulo, conteudo: markdown, cragId: id);
AppNav.toSetor(context, setor: setor);
AppNav.toVia(context, escalada: escalada, setor: setor);
AppNav.toMapas(context, cragId: id, mapas: itens);
AppNav.toMapaGlobal(context, picoIds: ids); // Ativo somente quando globoClimaBetaAtivo == false
AppNav.toMeusCroquis(context);
AppNav.abrirPerfilOuLogin(context);
AppNav.toSettings(context);

// Voltar um nível (acionado por toque no BotaoVoltarComRetornoInicio)
AppNav.back(context);

// Desempilhar rotas imperativas sobrepostas e voltar para HomeNode
// (acionado ao manter pressionado o BotaoVoltarComRetornoInicio)
AppNav.home(context);
```

> **Overlays Imperativos no Root Navigator**: `Navigator.of(context, rootNavigator: true).push(...)`, `showSearch(..., useRootNavigator: true)` e `showModalBottomSheet(..., useRootNavigator: true)` são reservados exclusivamente para ferramentas e modais efêmeros (`GlobalSearch`, `PicoSearchDelegate`, `QRScannerPage`, prévia de `AppVersionHardBlockScreen` e diálogos), abrindo acima do `PopScope` de `TreeNavigationWrapper` para que o gesto/botão Voltar do Android feche o overlay antes de acionar a árvore.

## Hierarquia de Telas vs. Herança de Classes

Na navegação, `ViaNode` tem `SetorNode` ou `PicoNode` como `parent`. No código Dart, `PicoNode`, `GrupoNode`, `SetorNode` e `ViaNode` são subclasses diretas de `PicoContextNode` (que define `cragId`):

```mermaid
flowchart TD
    Base["PicoContextNode"]
    Base --> Pico["PicoNode"]
    Base --> Grupo["GrupoNode"]
    Base --> Setor["SetorNode"]
    Base --> Via["ViaNode"]
```
