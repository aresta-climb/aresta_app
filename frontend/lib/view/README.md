# Camada de Apresentação (`lib/view/`)

Este diretório contém os construtores de interface (`function_library/`) e os ViewModels (`view_models/`) segundo o padrão **MVVM**. As páginas em `lib/pages/` delegam formatação, estado e comandos para esta camada.

---

## Estrutura

```text
lib/view/
├── function_library/                     - Funções e widgets declarativos por tela
│   ├── biblioteca_funcoes_comuns.dart    - AppBar padrão (com BotaoVoltarComRetornoInicio), barra inferior de 3 abas (Início, Explorar, Perfil), busca e feedback
│   ├── funcoes_home.dart                 - Seções (incluindo SecaoCroquisSalvosHome condicional) e abertura de croquis da Home
│   ├── funcoes_explorar.dart             - Lista, ordenação e progresso de download do Explorar
│   ├── pico_functions.dart               - Cabeçalhos, cartões e PicoSearchDelegate
│   ├── setor_functions.dart              - Itens de vias e rótulos de setor
│   ├── via_functions.dart                - CorpoDetalhesVia e conversão de graus/proteções
│   ├── meus_croquis_functions.dart       - Lista de croquis baixados
│   ├── comunidade_functions.dart         - Cartões institucionais/sociais e abertura resiliente de links externos da seção Comunidade integrada ao Perfil (`LaunchMode.platformDefault` + `SnackBar`)
│   ├── funcoes_hub_perfil_caderneta.dart - Cabeçalho com avatar/câmera, métricas, convite de login e as 2 seções do Perfil (`Conta e Escaladas` e `Aplicativo e Comunidade`)
│   ├── funcoes_caderneta.dart            - Histórico de ascensões e confirmação de exclusão
│   ├── funcoes_configuracoes.dart        - Tema, preferências e conexão com Editor Desktop
│   ├── sobre_time_functions.dart         - Cartões e dados dos integrantes
│   ├── markdown_offline.dart             - Renderizador Markdown com leitura de imagens via `ResolvedorMidiaViewModel`
│   ├── sintaxe_tag_small.dart            - Parser da tag <small> em Markdown
│   ├── construtor_elemento_small.dart    - Renderização da tag <small> (escala 80%)
│   └── mapa/
│       ├── funcoes_mapa_global.dart      - Marcadores, faixas de zoom e bottom sheet do Mapa Global clássico
│       └── marcador_mapa.dart            - Desenho via Canvas dos marcadores e rótulos do Mapa Global clássico
└── view_models/                          - Gerenciamento de estado e comandos de tela
    ├── login_view_model.dart             - Fluxo sem senha (OTP de 6 dígitos por e-mail, Google e Apple) e atalhos offline sem conta
    ├── hub_perfil_caderneta_view_model.dart - Estado do perfil, foto, métricas, contagem de croquis salvos, saída e exclusão de conta
    ├── excluir_conta_view_model.dart     - Estado da tela de confirmação reforçada de exclusão de conta (trava dupla, bloqueio e erro inline)
    ├── edicao_perfil_view_model.dart     - Estado do diálogo de edição de nome e foto
    ├── perfil_view_model.dart            - Estatísticas, histórico de cadenas e alertas do usuário na Caderneta
    ├── via_view_model.dart               - Estado da ViaPage, votação de grau, alertas com desfazer, Pix e compartilhamento
    ├── formulario_alerta_via_view_model.dart - Seleção de categoria (`Fauna` padrão) e formatação dos modais de alerta
    ├── alertas_mapa_interativo_view_model.dart - Projeção e confirmação de bolhas de alerta sobre o croqui interativo
    ├── secao_caderneta_via_view_model.dart - Resumo pessoal de ascensões dentro da ViaPage
    ├── registro_cadena_view_model.dart   - Registro/edição de cadena, voto de grau e nota pública opcional
    ├── home_view_model.dart              - Estado da Home, croquis salvos offline e picos próximos
    ├── explorar_view_model.dart          - Busca memoizada, ordenação, clima/incêndios e downloads da aba Explorar
    ├── filtrador_catalogo_explorar.dart  - Busca difusa com índice Fuzzy memoizado, filtros de modalidade/grau e ordenação do catálogo
    ├── cena_globo_explorar_view_model.dart - Estado interativo do Globo/Mapa (hidratação de assets, sincronização silenciosa de referências de relevo fora do build, rede viária Aresta, luz viária bidirecional, sonar e foco de câmera)
    ├── cache_curvas_nivel_globo.dart     - Coordenador assíncrono em Isolate.run e cache LRU das isolinhas em coordenadas fixas do mundo
    ├── meus_croquis_view_model.dart      - Listagem e exclusão de croquis locais
    ├── pico_view_model.dart              - Estado online/offline, condição hídrica/histórico de chuva, polling ETag, roteamento do Hub e ações do Pico
    ├── historico_chuva_pico_view_model.dart - Formatação e normalização pura do gráfico de 14 dias de chuva observada (PEA-0015)
    ├── subpaginas_pico_view_model.dart   - Projeções de `Croqui.paginas`, links externos e apoio PIX das subpáginas do Pico
    ├── mapas_carrossel_view_model.dart   - Paginação, fling, contexto de Setor/Grupo e pré-carregamento em disco do carrossel de mapas
    ├── mapa_global_view_model.dart       - Marcadores e estado do Mapa Global
    ├── mapa_pico_view_model.dart         - Coordenadas e título de pico para o Google Maps
    ├── card_croqui_view_model.dart       - Dados de apresentação de cartões de croqui
    ├── pico_proximo_view_model.dart      - Distância geográfica até o usuário e status offline
    ├── comunidade_view_model.dart        - Links comunitários reativos (`ChangeNotifier`)
    ├── configuracoes_view_model.dart     - Preferências e modo de desenvolvedor
    ├── orquestrador_sincronizacao_abertura_view_model.dart - Resultados tipados de sincronização manual/serving e abertura de croquis
    ├── resolvedor_midia_view_model.dart  - Resolução e pré-carregamento desacoplado de imagens para Dumb UI
    ├── telemetria_ui_view_model.dart     - Telemetria visual, links externos auditados e métricas pós-frame
    ├── exploracao_croqui_view_model.dart - Estado compartilhado de filtros, tradução e compartilhamento de Setores/Grupo/Setor
    ├── conexao_servidor_view_model.dart  - Conexão híbrida, ativação e limpeza de sessões do Editor Desktop / Prévia
    ├── busca_global_view_model.dart      - Estado, debounce e índice `Fuzzy` memoizado da Busca Global
    ├── coletor_itens_busca_global.dart   - Coletor unificado de entidades de `catalogo.db`, sessão online e resumos para a Busca Global
    ├── mapa_interativo_view_model.dart   - Resolução de referências, feedback ativo, imagem e métricas do `MapaInterativoPage`
    ├── portao_conta_exclusao_agendada_view_model.dart - Reconciliação com rate-limit e bloqueio de carência de exclusão
    ├── migracao_banco_view_model.dart    - Orquestração e auto-retry reativo da tela de migração de banco
    ├── termos_de_uso_view_model.dart     - Carregamento por idioma, carimbo de aceite e links dos Termos de Uso
    ├── verificador_versao_app_view_model.dart - Verificação não bloqueante de versão (`hard`/`soft`/`recommended`)
    ├── compartilhamento_entidade_view_model.dart - Captura PNG de Stories e link rápido do modal de compartilhamento
    ├── controlador_sessao_modais_view_model.dart - Travas de reentrância e janela diária local dos modais globais
    └── banner_modo_experimental_view_model.dart - Notificadores de modo experimental e pulso de Live Reload
```

---

## 1. `function_library/`

Funções e widgets sem acesso direto a `services/` nos módulos migrados:
- **`biblioteca_funcoes_comuns.dart`**: Constrói a `AppBar` padrão (`buildCommonAppBar`) com `BotaoVoltarComRetornoInicio` e botão de feedback, além da barra de navegação principal (`buildPrimaryBottomNav`) e utilitários de normalização de texto.
- **`via_functions.dart`**: Expõe `CorpoDetalhesVia` e funções puras de formatação de graus e proteções.
- **`funcoes_hub_perfil_caderneta.dart`**: Resolve avatares em base64 (`MemoryImage`) ou URL (`NetworkImage`) e monta o cabeçalho, métricas e opções do Hub de Perfil.
- **`funcoes_configuracoes.dart`**: Gerencia preferências, diálogo isolado de conexão com descarte seguro de `TextEditingController`, confirmação de prévia experimental (`ModalConfirmacaoPreviaExperimental`) e roteamento de QR Codes oficiais (`aresta.cc` / `arestaclimb.com`) ao `DeepLinkNavigatorService`.
- **`markdown_offline.dart`**: Carrega imagens referenciadas em Markdown a partir do armazenamento local com cache de `Future<ImageProvider?>` por caminho, expurgo determinístico em `didUpdateWidget`/`dispose` e suporte à tag `<small>`.

---

## 2. `view_models/`

Classes que preparam os dados de domínio para exibição e tratam ações da interface:
- **`LoginViewModel`**: Controla o envio e validação do código OTP de 6 dígitos (limite de 6 envios por 60s), login com Google e Apple, cancelamento pelo usuário e mensagens de erro.
- **`HubPerfilCadernetaViewModel`, `EdicaoPerfilViewModel` e `PerfilViewModel`**: Sincronizam nome e foto de perfil (com guardas `_descartado` contra notificações tardias pós-`dispose`), expõem contadores e pirâmides de grau e coordenam a resolução supervisionada com desfazer dos alertas listados na `CadernetaPage`.
- **`CenaGloboExplorarViewModel`, `ExplorarViewModel` e `PicoViewModel`**: Supervisionam tarefas assíncronas em segundo plano via `AppLogger.supervisionar`, destravam a reconstrução da rede viária em caso de falha de `Isolate` e calculam distâncias GPS, clima e progresso de download.
- **`ViaViewModel` e `AlertasMapaInterativoViewModel`**: Gerenciam consenso de grau, criação e confirmação (`+1` único por perfil ou resolução com janela de desfazer) dos 4 tipos de alerta de segurança na `ViaPage` e no `MapaInterativoPage`.
- **ViewModels de Catálogo e Mapas**: Calculam distâncias GPS, filtram listas e acompanham progresso de download.

---

## Convenções

1. **Idioma**: Identificadores, comentários e textos em português brasileiro.
2. **Testes 1:1**: Cada arquivo em `lib/view/` possui teste correspondente em `test/view/`.
3. **Separação MVVM**: Arquivos de UI declarativa não importam `lib/services/`.
