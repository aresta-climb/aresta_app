# Páginas (`lib/pages/`)

Este diretório contém as telas declarativas (Dumb UI / MVVM) do aplicativo, sem qualquer importação direta de `lib/services/` (`isolamento_mvvm_modulos_test.dart`). As páginas montam a estrutura de `Scaffold` e conectam eventos ao ViewModel correspondente. Em todas as páginas secundárias, a barra superior utiliza `BotaoVoltarComRetornoInicio` (toque volta um nível; segurar retorna à Home).

---

## 1. Páginas

| Página | Arquivo | Responsabilidade |
|---|---|---|
| `HomePage` | `home.dart` | Tela inicial com bolha rápida de idioma (`BotaoBolhaIdioma`), busca global, carrossel de croquis baixados, carrossel dos 6 picos mais próximos (`"VER MAIS ->"`) e atualizações recentes. |
| `BrowsePage` | `explorar.dart` | Aba unificada `Explorar`: alterna via flag `globoClimaBetaAtivo` entre a listagem clássica (`ListaCatalogoExplorarClassica` com atalho `"VER NO MAPA"` para o `MapaGlobalPage`) e o novo globo 3D/2D offline em 4 LODs (`SuperficieGloboExplorar`) com botão opcional de bolhas de chuva/incêndio (`BotaoCamadaClimaMapa`), GPS, barra de busca (`BarraBuscaFiltrosExplorar`) e gaveta deslizante (`GavetaDeslizanteExplorar`). |
| `MapaGlobalPage` | `mapa_global.dart` | Mapa Global clássico baseado em Google Maps com marcadores em 3 faixas de zoom (`macro`, `regional`, `local` com rótulo flutuante desacoplado), disponível exclusivamente quando `globoClimaBetaAtivo` está desativado. |
| `PaginaEstatisticasClima` | `estatisticas_clima.dart` | Página de fontes da camada de clima e fogo: lista as 6 fontes observadas (RainViewer, CEMADEN, INPE BDQueimadas e 3 missões NASA, sem modelos de previsão) e informa que a precisão está em validação contra INMET/CEMADEN. Nenhum percentual é exibido até existir um resultado reproduzível (ver `docs/guia_mudanca_poligonos_clima_fogo_fonte_verdade.md`). |
| `MeusCroquisPage` | `meus_croquis.dart` | Página empilhada (`MeusCroquisNode`) de croquis salvos para leitura offline com `BotaoVoltarComRetornoInicio`, sincronização manual, remoção local e atalho de estado vazio para `Explorar`. |
| `PicoDetailsPage` | `pico.dart` | Página raiz de um guia com capa, bolha rápida de idioma (`BotaoBolhaIdioma`), cartão conservador de condição hídrica de 4 dias com gráfico de 14 dias de chuva medida (`CartaoCondicaoHidricaPico` + `GraficoHistoricoChuvaPico`), status online/offline, busca interna, exclusão local e acesso a setores, mapas e subpáginas. |
| `SetoresPage` | `pico_subpages/setores_page.dart` | Catálogo de setores e escaladas do pico com abas por modalidade, filtros e ordenação. |
| `GrupoPage` | `grupo.dart` | Detalhes de um grupo de setores com capa, descrição, mapa, abas de modalidade e filtros. |
| `SetorPage` | `setor.dart` | Detalhes de um setor com capa, descrição, mapa, abas de modalidade e lista de escaladas. |
| `ViaPage` | `via.dart` | Página de detalhes de uma escalada (`ViaViewModel`), contendo cabeçalho, croqui, grau oficial, consenso e votação de grau, alertas de segurança, seção da caderneta, atributos técnicos, enfiadas, vídeos/betas, comentários e chave Pix. |
| `MapasCarrosselPage` | `mapas_carrossel.dart` | Carrossel horizontal entre instâncias de `MapaInterativoPage`. |
| `MapaInterativoPage` | `mapa_interativo.dart` | Visualizador de croqui com pan/zoom, traçados vetoriais, bolhas de alerta sobre as vias, cartão de seleção e botão para subir na hierarquia de mapas (`MapaInterativoViewModel` + `AlertasMapaInterativoViewModel`). |
| `QRScannerPage` | `qr_scanner.dart` | Leitura de QR Codes para deep links e sessões do Editor Desktop. |
| `SettingsPage` | `configuracoes.dart` | Configuração de idioma (`CartaoPreferenciaIdioma`), tema, visibilidade das interações de perfil/caderneta e conexão com o Editor Desktop. |
| `SobreTimePage` | `sobre_time.dart` | Exibição sóbria das pessoas atualmente ativas no projeto (`GradeContribuidores`), créditos reais aos mantenedores e autores de croquis (`SecaoCreditosMantenedoresCroqui`) e seção discreta de outros contribuidores ao final (`SecaoOutrosContribuidores`), com painel vertical de detalhes (`PainelLinhaTempoContribuidor`). |
| `RegrasPicoPage` | `pico_subpages/regras_pico_page.dart` | Submenu de regras e recomendações do pico quando `Croqui.paginas.regras` contém múltiplas páginas. |
| `ExplorarLocalPage` | `pico_subpages/explorar_local_page.dart` | Capa opcional, atalho para o Google Maps e páginas de `Croqui.paginas.explorar` (`SubpaginasPicoViewModel`). |
| `ComunidadePicoPage` | `pico_subpages/comunidade_pico_page.dart` | Contatos locais e canais associados ao pico. |
| `ApoiePicoPage` | `pico_subpages/apoie_pico_page.dart` | Dados Pix e informações de manutenção das vias e trilhas do pico. |
| `TermosDeUsoPage` | `termos_de_uso.dart` | Leitura e aceite dos Termos de Uso e Política de Privacidade. |
| `LoginPage` | `login.dart` | Autenticação sem senha (Google, Apple no iOS e código OTP de 6 dígitos por e-mail) e atalhos offline sem conta (`"Meus croquis offline"` e `"Abrir configurações do app"`). |
| `HubPerfilCadernetaPage` | `hub_perfil_caderneta.dart` | 3ª aba principal (`Perfil`, acessível 100% offline com ou sem login, `PMA-0014`) dividida em duas seções: (1) `Conta e Escaladas` (cabeçalho com foto/edição e 4 métricas quando autenticado, ou convite `"Entrar na conta"` quando deslogado, mais `"Minha caderneta"`, `"Meus croquis offline"`, `"Dados e privacidade"` e `"Sair"` apenas logado) e (2) `Aplicativo e Comunidade` (`"Configurações"`, `"Sobre o Time"`, canais oficiais da comunidade via `ComunidadeViewModel`, `"Termos de Uso e Privacidade"` e rodapé de versão; `perfil.dart` exporta o alias `PerfilPage`). |
| `PaginaExcluirConta` | `excluir_conta.dart` | Tela dedicada de *Zona de Perigo* para agendamento da exclusão da conta (carência de 7 dias) com aviso de irreversibilidade pós-prazo, ocultação imediata de contribuições, impactos reais da caderneta, confirmação dupla (checkbox de ciência + digitação tolerante do nome ou fallback) e execução bloqueante. |
| `PaginaContaExclusaoAgendada` | `conta_exclusao_agendada.dart` | Tela bloqueante de carência de 7 dias (`ContaExclusaoAgendadaViewModel`) exibida pelo `PortaoContaExclusaoAgendada` na rota raiz com data prevista formatada (*"a partir de"*), botão de cancelamento da exclusão (desabilitado se `PT404`) e opção de sair da conta preservando croquis offline. |
| `CadernetaPage` | `caderneta.dart` | Pirâmide de graus (vias e boulders), seção de alertas criados/confirmados pelo usuário e histórico de ascensões. |
| `TelaSplashInicial` | `tela_splash_inicial.dart` | Tela exibida na abertura a frio enquanto o destino inicial é resolvido. |
| `DatabaseMigrationScreen` | `tela_migracao_banco.dart` | Tela exibida durante migrações do armazenamento local. |

---

## 2. Modo Ponta a Ponta (*Edge-to-Edge*) e Recuos do Sistema

Com `SystemUiMode.edgeToEdge` ativo (`configurarExibicaoPontaAPonta`), páginas que desenham até a borda inferior aplicam `SafeArea` ou somam `MediaQuery.paddingOf(context).bottom` para não sobrepor botões flutuantes, `SnackBar`s (`DespachanteSnackBarSeguro`), rodapés ou avisos do Google Maps à barra de navegação do sistema.

---

## 3. Ciclo de Vida de `PicoDetailsPage`

`PicoDetailsPage` cria seu `PicoViewModel` uma única vez via `construtorViewModel` (ou recebe instância injetada em testes) com a instância compartilhada `DatasetRepository.servicoCroquiOnline`:
- **`initState` / `didChangeDependencies`**: Instancia o ViewModel, registra o listener, inicia o polling de ETag quando o croqui está apenas em sessão online e registra `onBackInterceptor` no `TreeNavigationController` preservando-o em retornos internos dentro do mesmo croqui (`cragIdAssociado`).
- **`build` (`PopScope` reativo)**: Envolve o `Scaffold` em `PopScope(canPop: _viewModel.isDownloaded)` delegando pops bloqueados no `Navigator` interno para `AppNav.back(context)` para que o Guardião de Saída avalie o retorno antes da remoção visual da página.
- **`didUpdateWidget`**: Quando `PageListenableBuilder` emite versões atualizadas de `picoAtivo`/`croquiAtivo`, sincroniza os dados in-place via `sincronizarDadosCroqui` sem descartar o ViewModel nem reiniciar o polling.
- **`dispose`**: Remove listeners, limpa `onBackInterceptor` se pertencer à instância atual e descarta o ViewModel.
