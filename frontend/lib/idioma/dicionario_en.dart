// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'modelo_idioma_app.dart';

/// Dicionário completo em Inglês (`en-US`) com terminologia autêntica de escalada em rocha.
const Map<ChaveTexto, String> dicionarioIngles = {
  // Seletor de idioma
  ChaveTexto.seletorIdiomaTitulo: 'APP LANGUAGE',
  ChaveTexto.seletorIdiomaSubtitulo:
      'Choose the language displayed across all Aresta Climb screens.',
  ChaveTexto.seletorIdiomaTooltip: 'Switch app language',

  // Navegação e ações globais
  ChaveTexto.navInicio: 'HOME',
  ChaveTexto.navExplorar: 'EXPLORE',
  ChaveTexto.navMeusCroquis: 'TOPOS',
  ChaveTexto.navComunidade: 'COMMUNITY',
  ChaveTexto.navPerfil: 'PROFILE',
  ChaveTexto.navInicioCurto: 'Home',
  ChaveTexto.navGps: 'GPS',
  ChaveTexto.comumVoltar: 'Back',
  ChaveTexto.comumSegureParaInicio: 'Hold to jump to Home',
  ChaveTexto.comumFechar: 'Close',
  ChaveTexto.comumCancelar: 'Cancel',
  ChaveTexto.comumCancelarCaixaAlta: 'CANCEL',
  ChaveTexto.comumSalvar: 'Save',
  ChaveTexto.comumSalvarAlteracoes: 'Save Changes',
  ChaveTexto.comumExcluir: 'Delete',
  ChaveTexto.comumExcluirCaixaAlta: 'DELETE',
  ChaveTexto.comumEntendi: 'GOT IT',
  ChaveTexto.comumTentarNovamente: 'Try again',
  ChaveTexto.comumDesfazer: 'Undo',
  ChaveTexto.comumLimpar: 'Clear',
  ChaveTexto.comumAplicar: 'Apply',
  ChaveTexto.comumAplicarUmResultado: 'Apply (1 result)',
  ChaveTexto.comumAplicarVariosResultados: 'Apply ({total} results)',
  ChaveTexto.comumSemNome: 'Unnamed',
  ChaveTexto.comumSemNomeCaixaAlta: 'UNNAMED',
  ChaveTexto.comumLocalDesconhecido: 'UNKNOWN LOCATION',
  ChaveTexto.comumPico: 'Crag',
  ChaveTexto.comumSetor: 'Sector',
  ChaveTexto.comumGrupo: 'Area',
  ChaveTexto.comumOffline: 'Offline',
  ChaveTexto.comumSalvoOffline: 'Saved offline',
  ChaveTexto.comumSalvoOfflineCaixaAlta: 'SAVED OFFLINE',
  ChaveTexto.comumCatalogo: 'Catalog',
  ChaveTexto.comumAbrindo: 'Opening {titulo}...',
  ChaveTexto.comumBaixando: 'Downloading {nome}...',
  ChaveTexto.comumBaixadoSucesso: '{nome} downloaded',
  ChaveTexto.comumSalvoOfflineToast: '{nome} saved offline!',
  ChaveTexto.comumFalhaBaixar: 'Failed to download {nome}',
  ChaveTexto.comumSemConexao: 'No internet connection.',
  ChaveTexto.comumErroAbrirLink: 'Could not open link.',
  ChaveTexto.comumLinkCopiado: 'Link copied!',
  ChaveTexto.comumAbrirLink: 'OPEN LINK',
  ChaveTexto.comumAcessar: 'OPEN ',
  ChaveTexto.comumVerificandoAtualizacoes: 'Checking for updates...',
  ChaveTexto.comumErroVerificarAtualizacoes:
      'Error checking for updates. Please try again later.',
  ChaveTexto.comumConcluidoComFalhas: 'Completed with errors: {falhas}',
  ChaveTexto.comumCatalogoAtualizadoSucesso: 'Catalog updated successfully!',
  ChaveTexto.comumCatalogoJaAtualizado: 'Catalog is already up to date.',
  ChaveTexto.comumNenhumCroquiPrecisavaAtualizar: 'No topos needed updating.',
  ChaveTexto.comumCroquisAtualizados: 'Topos have been updated!',
  ChaveTexto.comumSincronizandoServing: 'Syncing with serving...',
  ChaveTexto.comumSemConexaoServing: 'No connection to serving.',
  ChaveTexto.comumErroSincronizarServing:
      'Error syncing with serving. Please try again later.',
  ChaveTexto.comumSincronizadoComFalhas: 'Synced with errors on: {falhas}',
  ChaveTexto.comumCatalogoAtualizadoServing: 'Catalog updated from serving!',
  ChaveTexto.comumCatalogoJaRecenteServing:
      'Catalog is already on the latest serving version.',
  ChaveTexto.comumVersaoDesatualizadaToast:
      'Your Aresta version is outdated. Update to keep downloading topos.',
  ChaveTexto.comumGuiaAtualizadoToast: 'The guide for {nome} was updated!',
  ChaveTexto.comumErroSincronizarDadosToast:
      'Error syncing data. Please try again later.',
  ChaveTexto.comumCroquisBaixadosAtualizadosToast:
      'Your downloaded topos have been updated!',
  ChaveTexto.comumAtualizadoAgora: 'updated just now',
  ChaveTexto.comumAtualizadoHaAno: 'updated 1 year ago',
  ChaveTexto.comumAtualizadoHaAnos: 'updated {n} years ago',
  ChaveTexto.comumAtualizadoHaMes: 'updated 1 month ago',
  ChaveTexto.comumAtualizadoHaMeses: 'updated {n} months ago',
  ChaveTexto.comumAtualizadoHaDia: 'updated 1 day ago',
  ChaveTexto.comumAtualizadoHaDias: 'updated {n} days ago',
  ChaveTexto.comumAtualizadoHaHora: 'updated 1 hour ago',
  ChaveTexto.comumAtualizadoHaHoras: 'updated {n} hours ago',
  ChaveTexto.comumAtualizadoHaMinuto: 'updated 1 minute ago',
  ChaveTexto.comumAtualizadoHaMinutos: 'updated {n} minutes ago',
  ChaveTexto.comumEnviarFeedbackTooltip: 'Send Feedback / Report Bug',
  ChaveTexto.comumFeedbackIndisponivelDev:
      'Feedback submission is unavailable in this development environment.',
  ChaveTexto.comumSincronizarServingTooltip: 'Sync with serving',
  ChaveTexto.comumBuscarPicosHint: 'Search crags to climb...',
  ChaveTexto.comumMapaGeral: 'Overview Map',

  // Sistema, prévia experimental, versão e migração
  ChaveTexto.sistemaModoExperimentalAtivo: 'EXPERIMENTAL MODE ACTIVE',
  ChaveTexto.sistemaSair: 'EXIT',
  ChaveTexto.sistemaSessaoPreviaEncerradaTitulo: 'Preview Session Ended',
  ChaveTexto.sistemaSessaoPreviaEncerradaCorpo:
      'The connection with Desktop Editor has ended. Since preview mode is temporary, we automatically restored the official Aresta Climb catalog for you.',
  ChaveTexto.sistemaConfirmarPreviaTitulo: 'Enter Experimental Mode?',
  ChaveTexto.sistemaConfirmarPreviaCorpo:
      'You are about to connect the app to the experimental session or server "{alvo}". Do you want to continue?',
  ChaveTexto.sistemaFaseBetaTitulo: 'Open Beta Phase',
  ChaveTexto.sistemaFaseBetaIntro:
      'Aresta Climb is an independent initiative in active development alongside the climbing community.',
  ChaveTexto.sistemaFaseBetaItem1Titulo: 'Continuous new sectors & topos',
  ChaveTexto.sistemaFaseBetaItem1Corpo:
      'Our database of routes, boulders, topos, and maps grows and updates frequently.',
  ChaveTexto.sistemaFaseBetaItem2Titulo: 'Constantly evolving features',
  ChaveTexto.sistemaFaseBetaItem2Corpo:
      'Advanced filters, 3D navigation tools, and performance upgrades are on the way.',
  ChaveTexto.sistemaFaseBetaItem3Titulo: 'Community-driven build',
  ChaveTexto.sistemaFaseBetaItem3Corpo:
      'Your real-world feedback at the crag helps us refine details and prioritize what matters.',
  ChaveTexto.sistemaInstagramOficial: 'Official Instagram',
  ChaveTexto.sistemaComunidadeWhatsapp: 'WhatsApp Community',
  ChaveTexto.sistemaEnviarSugestao: 'Send Suggestion',
  ChaveTexto.sistemaRodapeVersaoBeta: 'Aresta Climb v{versao} (Open Beta)',
  ChaveTexto.sistemaAtualizeParaBaixar:
      'Update Aresta to resume downloading and syncing topos.',
  ChaveTexto.sistemaAtualizacaoRecomendada:
      'Recommended Update: a new version is available.',
  ChaveTexto.sistemaAtualizar: 'UPDATE',
  ChaveTexto.sistemaAtualizacaoNecessaria: 'UPDATE\nREQUIRED',
  ChaveTexto.sistemaVersaoAntigaCorpo:
      'Your version of Aresta is outdated and no longer supported. To keep using the app and exploring topos, please update from the store.',
  ChaveTexto.sistemaAtualizarAgora: 'UPDATE NOW',
  ChaveTexto.sistemaPreviaFalhaConectar:
      'Could not connect to preview session "{codigo}".',
  ChaveTexto.sistemaDeepLinkNaoEncontrado:
      'Could not find the route or sector for code "{uid}". Check your internet connection or download the crag first.',
  ChaveTexto.sistemaMigracaoVerificando: 'Checking internet connection...',
  ChaveTexto.sistemaMigracaoBaixando: 'Downloading updated topo catalog...',
  ChaveTexto.sistemaMigracaoErro:
      'Could not update the database. Please check your internet connection.',
  ChaveTexto.sistemaMigracaoTitulo: 'DATABASE UPDATE',
  ChaveTexto.sistemaMigracaoCorpo:
      'This new app version includes structural updates to the topo catalog and needs to sync online once.',

  // Página Inicial (Home) e Busca Global
  ChaveTexto.homeConfiguracoesTooltip: 'Settings',
  ChaveTexto.homeSincronizarTooltip: 'Sync catalog and topos',
  ChaveTexto.homeBoasVindas: 'WELCOME!',
  ChaveTexto.homeBoraPraPedra: 'READY TO CLIMB?',
  ChaveTexto.homeDescricaoHeroi:
      'The definitive outdoor climbing guide. Explore local crags, routes, and boulders, and save full topos for 100% offline access.',
  ChaveTexto.homeBuscaHint: 'Search crags, sectors, or routes...',
  ChaveTexto.homeErroAbrirSalvo:
      'Error opening saved topo. Please try syncing again.',
  ChaveTexto.homeCroquiNaoSalvoOffline:
      'This topo is not saved offline yet. Connect to the internet to open it.',
  ChaveTexto.homeMaisProximosTitulo: 'CLOSEST TO YOU',
  ChaveTexto.homePermitaLocalizacao:
      'Allow location access to see the crags closest to you.',
  ChaveTexto.homePermitirLocalizacaoBtn: 'Allow Location',
  ChaveTexto.homeAguardandoGps: 'Waiting for GPS signal...',
  ChaveTexto.homeNenhumPicoLocalizado: 'No crags with coordinates found.',
  ChaveTexto.homeVerMais: 'SEE MORE ->',
  ChaveTexto.homeComoFunciona: 'HOW IT WORKS',
  ChaveTexto.homeGuiaRapidoTitulo: 'ARESTA QUICK GUIDE',
  ChaveTexto.homeGuiaRapidoSubtitulo:
      'Everything you need to go straight from the app to the rock.',
  ChaveTexto.homePasso1Titulo: 'FIND THE CRAG',
  ChaveTexto.homePasso1Desc:
      'Check drive time in the carousel or explore the 3D/2D Geoid with terrain, live GPS, storm radar, wildfire tracking, and rock wetness.',
  ChaveTexto.homePasso2Titulo: 'SAVE OFFLINE',
  ChaveTexto.homePasso2Desc:
      'Open any crag instantly while online or download the full guide to navigate 100% offline at the cliff base.',
  ChaveTexto.homePasso3Titulo: 'INTERACTIVE TOPO',
  ChaveTexto.homePasso3Desc:
      'Tap route lines on the wall photo to check grades and bolts, and view or report live rock hazards (🐝, 🪨, 🔩, ⚠️).',
  ChaveTexto.homePasso4Titulo: 'LOGBOOK & COMMUNITY',
  ChaveTexto.homePasso4Desc:
      'Log sends, vote on grade consensus, and expand community beta videos & notes only when you want (collapsed by default against spoilers).',
  ChaveTexto.homePasso5Titulo: 'FAST JUMP TO HOME',
  ChaveTexto.homePasso5Desc:
      'Tap back (←) to go up one level, or press and hold the back button to jump straight back to Home.',
  ChaveTexto.homePasso6Titulo: 'SHARE',
  ChaveTexto.homePasso6Desc:
      'Send direct links for routes, sectors, and crags so your climbing partners open them right in the app or browser.',
  ChaveTexto.homeConservacaoTitulo: 'CONSERVATION & ACCESS',
  ChaveTexto.homeConservacaoCorpo:
      'Crag access depends on care, ethics, and respect for local communities. Every area has its rules, stewards, and history. Climbing responsibly keeps our crags open.',
  ChaveTexto.buscaTodos: 'All',
  ChaveTexto.buscaPicos: 'Crags',
  ChaveTexto.buscaSetores: 'Sectors',
  ChaveTexto.buscaDica:
      'Tip: search by crags, sectors, routes, or grades (e.g. 7a, V4)',
  ChaveTexto.buscaNenhumResultado: 'No results found.',
  ChaveTexto.buscaFiltroPrefixo: 'Filter: {filtro}',

  // Modalidades, contagens e estilos de escalada/ascensão
  ChaveTexto.modEsportiva: 'Sport',
  ChaveTexto.modEsportivas: 'Sport',
  ChaveTexto.modEsportivasMinusculo: 'sport',
  ChaveTexto.modMovel: 'Trad',
  ChaveTexto.modMoveis: 'Trad',
  ChaveTexto.modMoveisMinusculo: 'trad',
  ChaveTexto.modMovelTrad: 'Trad',
  ChaveTexto.modBoulder: 'Boulder',
  ChaveTexto.modBoulders: 'Boulders',
  ChaveTexto.modBouldersMinusculo: 'boulders',
  ChaveTexto.modMultienfiada: 'Multi-pitch',
  ChaveTexto.modMultienfiadas: 'Multi-pitch',
  ChaveTexto.modMultiplasEnfiadasMinusculo: 'multi-pitch',
  ChaveTexto.modParedao: 'Big Wall / Multi-pitch',
  ChaveTexto.modHighline: 'Highline',
  ChaveTexto.modHighlines: 'Highlines',
  ChaveTexto.modHighlinesMinusculo: 'highlines',
  ChaveTexto.modMista: 'Mixed',
  ChaveTexto.modOutro: 'Other',
  ChaveTexto.modOutras: 'Other',
  ChaveTexto.modVia: 'Route',
  ChaveTexto.modVias: 'Routes',
  ChaveTexto.modViasMinusculo: 'routes',
  ChaveTexto.modEscaladaMinusculo: 'climb',
  ChaveTexto.modEscaladasMinusculo: 'climbs',
  ChaveTexto.modSetorMinusculo: 'sector',
  ChaveTexto.modSetoresMinusculo: 'sectors',
  ChaveTexto.modSetoresCaixaAlta: 'SECTORS',
  ChaveTexto.modDeTotal: '{qtd} of {total} {plural}',
  ChaveTexto.viagemSheetTitulo: 'Travel estimate',
  ChaveTexto.viagemSheetTempoMedioRotulo: 'Average time (normal flow)',
  ChaveTexto.viagemSheetDistanciaEstradaRotulo: 'Road distance',
  ChaveTexto.viagemSheetNotaExplicativa:
      'Calculated offline using OpenStreetMap roads and speed limits from your current location. Live traffic is not included — peak hours may take longer.',
  ChaveTexto.viagemSheetVerTransitoMapsBtn: 'View traffic on Google Maps',
  ChaveTexto.viagemSheetFecharBtn: 'Got it',
  ChaveTexto.estiloAVista: 'Onsight',
  ChaveTexto.estiloFlash: 'Flash',
  ChaveTexto.estiloTrabalhado: 'Redpoint',
  ChaveTexto.estiloTentativa: 'Attempt',
  ChaveTexto.estiloGuiado: 'Lead',
  ChaveTexto.estiloTopRope: 'Top Rope',
  ChaveTexto.estiloSolo: 'Solo',
  ChaveTexto.estiloTentativaSingular: 'attempt',
  ChaveTexto.estiloTentativaPlural: 'attempts',

  // Aba Explorar, Globo 3D/2D e Clima
  ChaveTexto.explorarBuscaHint: 'Search crag, town, or route...',
  ChaveTexto.explorarTrocarServing: 'Switch serving',
  ChaveTexto.explorarAteKm: 'Within {km} km',
  ChaveTexto.explorarViasBrasileiro: 'Routes (BR Scale)',
  ChaveTexto.explorarBoulderEscalaV: 'Boulder (V Scale)',
  ChaveTexto.explorarFiltrosOrdenacao: 'Filters & Sorting',
  ChaveTexto.explorarOrdenacaoSecao: 'SORT BY',
  ChaveTexto.explorarMaisProximos: 'Closest first',
  ChaveTexto.explorarAlfabeticoAZ: 'Alphabetical (A-Z)',
  ChaveTexto.explorarMaisEscaladas: 'Most climbs',
  ChaveTexto.explorarModalidadesSecao: 'DISCIPLINES',
  ChaveTexto.explorarDificuldadeSecao: 'GRADE RANGE',
  ChaveTexto.explorarAlcanceSecao: 'RANGE & AVAILABILITY',
  ChaveTexto.explorarSalvosOffline: 'Saved Offline',
  ChaveTexto.explorarVerNPicos: 'Show {total} crags',
  ChaveTexto.explorarModoMapa: 'Map',
  ChaveTexto.explorarModoDividir: 'Split',
  ChaveTexto.explorarModoLista: 'List',
  ChaveTexto.explorarContagemPicos: '{n} CRAGS',
  ChaveTexto.explorarVerNoMapa: 'VIEW ON MAP',
  ChaveTexto.mapaGlobalTitulo: 'Global Map',
  ChaveTexto.explorarNenhumPicoEncontrado: 'No crags found.',
  ChaveTexto.explorarSetorPrincipal: 'Main Sector',
  ChaveTexto.explorarAcimaDoMar: '{metros} m above sea level',
  ChaveTexto.climaSeco: 'Dry',
  ChaveTexto.climaPossivelmenteUmido: 'Possibly wet',
  ChaveTexto.climaRochaSecaSemChuva: 'Likely dry · No nearby rain (4 days)',
  ChaveTexto.climaContagemUmDia: '1 day',
  ChaveTexto.climaContagemDias: '{dias} days',
  ChaveTexto.climaChuvaProximaHoje: 'rain nearby today ({data})',
  ChaveTexto.climaChuvaProximaUmDia: 'rain nearby 1 day ago ({data})',
  ChaveTexto.climaChuvaProximaDias: 'rain nearby {dias} days ago ({data})',
  ChaveTexto.climaNotaJanelaQuatroDias:
      'Conservative 4-day window reset whenever rain falls over the region. Always check rock conditions on site.',
  ChaveTexto.climaNotaEstimativaSatelite:
      'Based on rain gauge and radar — local seepage may vary.',
  ChaveTexto.climaSemMedicao:
      'No measurement',
  ChaveTexto.climaNotaSemMedicao:
      'No rain gauge or radar measured rain at this crag. Check the rock on site.',
  ChaveTexto.climaHistoricoTitulo:
      'Rain measured in the last 14 days',
  ChaveTexto.climaHistoricoTotal:
      '{mm} mm over {medidos} of {dias} measured days',
  ChaveTexto.climaHistoricoMaiorDia:
      'Wettest day: {mm} mm ({data})',
  ChaveTexto.climaHistoricoFonte:
      'CEMADEN rain gauge • {estacao} • {km} km',
  ChaveTexto.climaHistoricoSemPluviometro:
      'No nearby rain gauge — history unavailable for this crag',
  ChaveTexto.climaHistoricoEmFormacao:
      'History being built since {data}',
  ChaveTexto.climaHistoricoAindaIndisponivel:
      'Measured rain history is not available for this crag yet.',
  ChaveTexto.climaHistoricoAtualizadoEm:
      'Updated on {data}',
  ChaveTexto.climaHistoricoDiaSemMedicao:
      'Hatched days: no measurement',
  ChaveTexto.climaChuva24h:
      'Last 24 h: {mm} mm',
  ChaveTexto.climaHistoricoResumoCompacto:
      '{mm} mm measured over 14 days',
  ChaveTexto.explorarBotaoClimaMapa: 'Rain & Fire',
  ChaveTexto.explorarAvisoClimaTitulo: 'Usage notice',
  ChaveTexto.explorarAvisoClimaCorpo:
      'Aresta combines 3 observed radar, rain-gauge & fire sources (RainViewer, CEMADEN, INPE BDQueimadas) and 3 public NASA mission resources (FIRMS VIIRS/MODIS, SRTM 30m, Blue Marble), refreshed every 10 minutes. We are still validating the accuracy of this information against independent stations. Take this as a reference tool instead of absolute truth.',
  ChaveTexto.explorarAvisoClimaConfirmar: 'OK, show on map',
  ChaveTexto.explorarBotaoVerEstatisticasClima:
      'View sources',
  ChaveTexto.estatClimaTituloPagina:
      'CLIMATE SOURCES & VALIDATION',
  ChaveTexto.estatClimaSubtituloHeroi:
      'The accuracy of the rain & fire layer is being validated against weather stations (INMET) and rain gauges (CEMADEN). We will only publish a hit rate once it can be reproduced from the data.',
  ChaveTexto.estatClimaSecaoFontesTitulo:
      'SPECIFIC DATA SOURCES USED',
  ChaveTexto.estatClimaGrupoFontesMeteo:
      '4 WEATHER, RAIN-GAUGE, RADAR & MONITORING SOURCES',
  ChaveTexto.estatClimaGrupoFontesNasa:
      '3 PUBLIC NASA MISSION RESOURCES',
  ChaveTexto.estatClimaFonteRainViewerDesc:
      'Radar-first ground Doppler weather mosaic (z=7, ~1.1 km/px) and station coverage mask pinpointing real convective rain cells.',
  ChaveTexto.estatClimaFonteCemadenDesc:
      'Brazilian national network of ground tipping-bucket rain gauges reporting physical 10-minute rainfall, capturing shallow rain beneath high radar beams.',
  ChaveTexto.estatClimaFonteInpeDesc:
      'INPE BDQueimadas satellite monitoring program tracking daily wildfire hotspots across Brazilian biomes.',
  ChaveTexto.estatClimaFonteFirmsDesc:
      'VIIRS (375 m) and MODIS (1 km) orbital thermal sensors aboard Suomi NPP, NOAA-20, and Aqua/Terra missions.',
  ChaveTexto.estatClimaFonteSrtmDesc:
      'Shuttle Radar Topography Mission (30 m preprocessed offline + Supabase) powering real crag elevation, hillshading, and contours.',
  ChaveTexto.estatClimaFonteBlueMarbleDesc:
      'NASA Blue Marble Next Generation Earth observation imagery powering the orbital satellite globe.',
  ChaveTexto.estatClimaAvisoFinal:
      'Cliff-face microclimates, crack seepage, sun aspect, and local wind affect actual rock drying. Always inspect conditions in person.',
  ChaveTexto.climaChuvaFraca: 'Light rain',
  ChaveTexto.climaChuvaModerada: 'Moderate rain',
  ChaveTexto.climaChuvaForte: 'Heavy rain',
  ChaveTexto.climaTempestadeSevera: 'Severe storm',
  ChaveTexto.climaFocoIsolado: 'Isolated thermal hotspot',
  ChaveTexto.climaFocoQueimada: 'Brushfire hotspot',
  ChaveTexto.climaIncendioAtivo: 'Active wildfire',
  ChaveTexto.climaIncendioSevero: 'Severe wildfire',

  // Meus Croquis e Modais Offline
  ChaveTexto.meusCroquisTitulo: 'MY TOPOS',
  ChaveTexto.meusCroquisSubtitulo: 'OFFLINE STORAGE',
  ChaveTexto.meusCroquisVazio: 'No topos saved offline yet.',
  ChaveTexto.meusCroquisAbrirOffline: 'OPEN OFFLINE',
  ChaveTexto.meusCroquisErroAbrir: 'Error opening offline guide.',
  ChaveTexto.meusCroquisExcluirTitulo: 'Delete?',
  ChaveTexto.meusCroquisExcluirPergunta: 'Delete the offline guide for {nome}?',
  ChaveTexto.meusCroquisExcluidoToast: 'Guide deleted.',
  ChaveTexto.meusCroquisErroExcluirToast: 'Error deleting guide.',
  ChaveTexto.meusCroquisGuiaRemovidoToast:
      'Guide removed from offline storage.',
  ChaveTexto.offlineSalvarComTamanho: 'Save Offline ({tamanho})',
  ChaveTexto.offlineSalvarSemTamanho: 'Save Offline',
  ChaveTexto.offlineModoOnlineTitulo: 'ONLINE MODE',
  ChaveTexto.offlineModoOnlineDesc:
      'You are browsing online. Save the complete guide to use without cell signal at the crag.',
  ChaveTexto.offlineBaixandoPct: 'DOWNLOADING ({pct}%)...',
  ChaveTexto.offlineSalvarParaPedraTitulo: 'SAVE FOR THE CRAG?',
  ChaveTexto.offlineSalvarParaPedraCorpo:
      'Remember: there is often no cell service at the cliff. To view {nome} topos and grades offline, save the guide first.',
  ChaveTexto.offlineSairSemSalvar: 'Leave Without Saving',
  ChaveTexto.offlineSemConexaoTitulo: 'YOU ARE OFFLINE',
  ChaveTexto.offlineSemConexaoCorpo:
      'This content belongs to {nome}, which is not saved offline on your device yet. Reconnect to the internet and try again.',
  ChaveTexto.offlineAindaSemConexao:
      'Still offline. Check your connection and try again.',
  ChaveTexto.offlineTentandoConectar: 'Reconnecting...',

  // Página do Pico, Subpáginas, Setor, Grupo, Filtros de Índice e Croqui Interativo
  ChaveTexto.picoCompartilharTooltip: 'Share crag',
  ChaveTexto.picoExcluirGuiaTooltip: 'Delete offline guide',
  ChaveTexto.picoBuscarBoulderTooltip: 'Search boulder',
  ChaveTexto.picoBuscarViaTooltip: 'Search route',
  ChaveTexto.picoCardSetoresTitulo: 'Sectors & Climbs',
  ChaveTexto.picoCardSetoresSubtitulo:
      'Browse sectors, routes, and boulders with filters and interactive maps',
  ChaveTexto.picoCardExplorarTitulo: 'Explore Area',
  ChaveTexto.picoCardExplorarSubtitulo:
      'Approach directions, overview maps, weather, and local details.',
  ChaveTexto.picoCardRegrasTitulo: 'Rules & Ethics',
  ChaveTexto.picoCardRegrasSubtitulo:
      'Environmental guidelines, safety essentials, and local access ethics.',
  ChaveTexto.picoCardComunidadeTitulo: 'Community',
  ChaveTexto.picoCardComunidadeSubtitulo:
      'Social channels, WhatsApp group, sponsors, and local businesses.',
  ChaveTexto.picoCardCreditosSubtitulo:
      'Meet the authors, contributors, and acknowledgments.',
  ChaveTexto.picoVoltarMapaSetor: 'Back to Sector Map',
  ChaveTexto.picoCroquiPor: 'Topo by {autores}',
  ChaveTexto.picoInfoLocal: 'Area Information',
  ChaveTexto.picoCampoNome: 'Name',
  ChaveTexto.picoCampoEstado: 'State',
  ChaveTexto.picoMaisInfoSecao: 'More Information',
  ChaveTexto.picoMapasGerais: 'Overview Maps',
  ChaveTexto.picoNenhumElemento: 'No items available.',
  ChaveTexto.picoBuscarBoulderHint: 'Search boulder (e.g. V4) or sector...',
  ChaveTexto.picoBuscarEscaladaHint: 'Search climb (e.g. 7a) or sector...',
  ChaveTexto.picoDificuldadePrefixo: 'Grade: {grau}',
  ChaveTexto.picoUltimaAtualizacaoNaoInformada: 'Last updated: Unknown',
  ChaveTexto.picoUltimaAtualizacaoHoje: 'Last updated: Today at {hora}',
  ChaveTexto.picoUltimaAtualizacaoOntem: 'Last updated: Yesterday at {hora}',
  ChaveTexto.picoUltimaAtualizacaoData: 'Last updated: {data} at {hora}',
  ChaveTexto.picoSubExplorarTitulo: 'EXPLORE THE AREA',
  ChaveTexto.picoSubIntroSubtitulo: 'General overview and introduction.',
  ChaveTexto.picoSubSobreLocal: 'About the crag',
  ChaveTexto.picoSubSobreLocalSubtitulo:
      'Crag history, pioneering first ascents, and local geology.',
  ChaveTexto.picoSubComoChegar: 'How to get there',
  ChaveTexto.picoSubComoChegarSubtitulo:
      'Approach directions and navigation to the cliff base.',
  ChaveTexto.picoSubAbrirMaps: 'Open in Google Maps',
  ChaveTexto.picoSubAbrirMapsSubtitulo:
      'View location and get driving directions to the crag.',
  ChaveTexto.picoSubExtrasSubtitulo: 'Additional area information.',
  ChaveTexto.picoSubComunidadeTitulo: 'COMMUNITY',
  ChaveTexto.picoSubInformacoes: 'Information',
  ChaveTexto.picoSubAssociacaoLocal: 'Local Climbing Association',
  ChaveTexto.picoSubParceiros: 'Partners',
  ChaveTexto.picoSubComercioLocal: 'Local Businesses',
  ChaveTexto.picoSubApoieTitulo: 'SUPPORT THE CRAG',
  ChaveTexto.picoSubDoacaoPix: 'Donate via Pix',
  ChaveTexto.picoSubDoacaoPixSubtitulo:
      'Help fund stainless-steel bolts and anchors.\nPix key: {chave}',
  ChaveTexto.picoSubPixCopiadoToast: 'Pix key copied to clipboard!',
  ChaveTexto.picoSubProdutos: 'Crag Gear & Merch',
  ChaveTexto.picoSubPatrocinador: 'Become a Sponsor',
  ChaveTexto.picoSubPatrocinadorSubtitulo:
      'Partner your brand ethically and sustainably with outdoor climbing.',
  ChaveTexto.picoSubEnviarInfo: 'Submit Information',
  ChaveTexto.picoSubEnviarInfoSubtitulo:
      'Contribute new route info or topo corrections.',
  ChaveTexto.picoRegrasTitulo: 'RULES & ETHICS',
  ChaveTexto.picoRegrasVazio:
      'No specific rules listed for this crag yet. Please follow Leave No Trace and standard climbing ethics.',
  ChaveTexto.picoGpsEmBreve: 'GPS features coming soon',
  ChaveTexto.setorTituloPagina: 'SECTORS & CLIMBS',
  ChaveTexto.setorCompartilharTooltip: 'Share sector',
  ChaveTexto.setorCompartilharGrupoTooltip: 'Share area',
  ChaveTexto.setorNenhumSetorDisponivel: 'No sectors available.',
  ChaveTexto.setorNenhumaViaDisponivel: 'No routes available.',
  ChaveTexto.setorNenhumBoulderDisponivel: 'No boulders available.',
  ChaveTexto.setorNenhumSetorCadastrado:
      'No sectors or climbs registered for this crag yet.',
  ChaveTexto.setorNenhumSetorFiltrado:
      'No sectors match the selected filters.',
  ChaveTexto.setorNenhumaEscaladaFiltrada:
      'No climbs match the selected filters.',
  ChaveTexto.setorVerNoCroqui: 'View on topo',
  ChaveTexto.setorAbrirCroquiSemantics: 'Open topo for sector {nome}',
  ChaveTexto.filtroPadrao: 'DEFAULT',
  ChaveTexto.filtroPadraoMisto: 'Default',
  ChaveTexto.filtroGrau: 'GRADE',
  ChaveTexto.filtroGrauMisto: 'Grade',
  ChaveTexto.filtroAlfabetico: 'ALPHABETICAL',
  ChaveTexto.filtroAtivoSingular: '1 active',
  ChaveTexto.filtroAtivoPlural: '{n} active',
  ChaveTexto.filtroLocalizacao: 'Location',
  ChaveTexto.filtroConquistaAutores: 'First Ascent (Bolters)',
  ChaveTexto.filtroApenasClassicas: 'Classics Only (★)',
  ChaveTexto.filtroClassicas: 'Classics (★)',
  ChaveTexto.filtroModalidadeInativa: 'Discipline inactive',
  ChaveTexto.filtroTodosGrausFaixa: 'All grades ({min} to {max})',
  ChaveTexto.filtroTodosGraus: 'All grades',
  ChaveTexto.filtroGrauUnico: 'Grade: {grau}',
  ChaveTexto.filtroGrauFaixa: 'Grade: {min} to {max}',
  ChaveTexto.filtroConectorA: 'to',
  ChaveTexto.filtroFaixaGrauVias: 'Grade Range (Routes)',
  ChaveTexto.filtroFaixaGrauBoulders: 'Grade Range (Boulders)',
  ChaveTexto.filtroFaixaGrau: 'Grade Range',
  ChaveTexto.filtroAddSetorOuGrupo: 'Add sector or area...',
  ChaveTexto.filtroAddSetor: 'Add sector...',
  ChaveTexto.filtroTodosSetoresGruposAdd: 'All sectors and areas added',
  ChaveTexto.filtroTodosSetoresAdd: 'All sectors added',
  ChaveTexto.filtroNenhumLocalAtual: 'No locations in current filters',
  ChaveTexto.filtroNenhumSetorAtual: 'No sectors in current filters',
  ChaveTexto.filtroAddConquistador: 'Add route setter / bolter...',
  ChaveTexto.filtroTodosConquistadoresAdd: 'All bolters added',
  ChaveTexto.filtroNenhumConquistadorAtual: 'No bolters in current filters',
  ChaveTexto.croquiMapasInterativosContagem: 'Interactive Topos ({n})',
  ChaveTexto.croquiAbrirMapaInterativo: 'Open Interactive Topo',
  ChaveTexto.croquiTituloPagina: 'Interactive Topo',
  ChaveTexto.croquiMaisInfo: 'More Info',
  ChaveTexto.croquiVerMapas: 'View maps',
  ChaveTexto.croquiIrParaSetor: 'Go to Sector',
  ChaveTexto.croquiIrParaGrupo: 'Go to Area',
  ChaveTexto.croquiCentralizarTooltip: 'Center image',
  ChaveTexto.croquiPaginacaoDe: '{atual} of {total}',

  // Detalhes da Via, Consenso de Grau, Especificações Técnicas e Alertas de Segurança
  ChaveTexto.viaClassica: 'CLASSIC',
  ChaveTexto.viaGrauMaximo: 'MAX GRADE',
  ChaveTexto.viaGrauOficial: 'OFFICIAL GRADE',
  ChaveTexto.viaConsensoComunidade: 'COMMUNITY CONSENSUS',
  ChaveTexto.viaSemVotos: 'No votes yet',
  ChaveTexto.viaNAvaliacoes: '{n} ratings',
  ChaveTexto.viaDistribuicaoVotos: 'VOTE DISTRIBUTION ({n})',
  ChaveTexto.viaGrauJustoCurto: 'Fair',
  ChaveTexto.viaGrauJustoZero: 'Fair Grade (0)',
  ChaveTexto.viaGrauJustoComNota: 'Fair ({grau})',
  ChaveTexto.viaRegistreParaAvaliar: 'Log your ascent to rate this climb',
  ChaveTexto.viaConfirmamGrauPct: '{pct}% confirm the grade',
  ChaveTexto.viaSugeremGrauPct: '{pct}% suggest {sinal}',
  ChaveTexto.viaLinhaNumero: 'Line #{n}',
  ChaveTexto.viaVerNoCroquiInterativo: 'VIEW ON INTERACTIVE TOPO',
  ChaveTexto.viaCompartilharTooltip: 'Share climb',
  ChaveTexto.viaReportarAlertaTooltip: 'Report safety hazard',
  ChaveTexto.viaEntreParaReportarToast:
      'Sign in on the Profile tab to report safety hazards.',
  ChaveTexto.viaAlertaRegistradoToast: 'Safety hazard reported!',
  ChaveTexto.viaComentarioAtualizadoToast: 'Comment updated!',
  ChaveTexto.viaComentarioExcluidoToast: 'Comment deleted.',
  ChaveTexto.viaAncoragemPrefixo: 'Anchor: {tipo}',
  ChaveTexto.viaEnfiadasContagem: 'PITCHES ({n})',
  ChaveTexto.viaProtecoesAbrev: '{n} bolts',
  ChaveTexto.viaMovelPrefixo: 'Trad gear: {equip}',
  ChaveTexto.viaHistoricoConquista: 'HISTORY & FIRST ASCENT',
  ChaveTexto.viaConquistadores: 'FIRST ASCENT / BOLTERS',
  ChaveTexto.viaAbertura: 'ESTABLISHED',
  ChaveTexto.viaManutencao: 'REBOLTING / MAINTENANCE',
  ChaveTexto.viaApoieManutencaoPix: 'Support Rebolting (Copy Pix: {chave})',
  ChaveTexto.viaPixManutencaoCopiadoToast: 'Pix key copied to clipboard!',
  ChaveTexto.viaVideosBetasContagem: 'VIDEOS & BETA ({n})',
  ChaveTexto.viaBetasComunidadeContagem: 'COMMUNITY BETA ({n})',
  ChaveTexto.viaEditarComentarioTooltip: 'Edit comment',
  ChaveTexto.viaExcluirComentarioTooltip: 'Delete comment',
  ChaveTexto.viaEditarComentarioTitulo: 'Edit Comment',
  ChaveTexto.viaEditarComentarioSubtitulo:
      'Update your public note or beta on this climb.',
  ChaveTexto.viaExcluirComentarioTitulo: 'Delete Comment?',
  ChaveTexto.viaExcluirComentarioCorpo:
      'Your public comment will be permanently removed from this climb.',
  ChaveTexto.viaProjeto: 'Project',
  ChaveTexto.viaMediaPrefixo: 'Avg. {media}',
  ChaveTexto.viaArtificialLivre: 'Aid {art} ({livre} free)',
  ChaveTexto.viaArtificialPuro: 'Aid {art}',
  ChaveTexto.viaGuiaOficialConquistador: 'Official Guide / First Ascent',
  ChaveTexto.viaSpecExtensao: 'LENGTH',
  ChaveTexto.viaSpecParede: 'WALL ANGLE',
  ChaveTexto.viaSpecExposicao: 'EXPOSURE',
  ChaveTexto.viaSpecEnfiadas: 'PITCHES',
  ChaveTexto.viaSpecComprimento: 'TOTAL LENGTH',
  ChaveTexto.viaSpecMaiorEnfiada: 'LONGEST PITCH',
  ChaveTexto.viaSpecDuracao: 'DURATION',
  ChaveTexto.viaSpecTipo: 'STYLE',
  ChaveTexto.viaSpecDistancia: 'SPAN',
  ChaveTexto.viaSpecAltura: 'HEIGHT',
  ChaveTexto.viaSpecProtecoes: 'BOLTS',
  ChaveTexto.viaSecaoDescricao: 'Description',
  ChaveTexto.viaSecaoPecasMoveis: 'Trad Gear',
  ChaveTexto.viaSecaoRackEquipamento: 'Rack & Gear',
  ChaveTexto.viaSecaoDescricaoAcesso: 'Approach Description',
  ChaveTexto.viaSecaoDescricaoAncoragem: 'Anchor Description',
  ChaveTexto.viaEnfiadaNumero: 'Pitch {n}',
  ChaveTexto.viaBetaEmOrigem: 'Beta on {origem}',
  ChaveTexto.viaAssistirVideoBeta: 'Watch Beta Video',
  ChaveTexto.viaVideo: 'Video',
  ChaveTexto.alertaPrefixoSemantics: 'Hazard: {rotulo}',
  ChaveTexto.alertaFaunaTitulo: 'Wildlife',
  ChaveTexto.alertaFaunaDesc:
      'Bees, wasps, snakes, nesting birds, or other wildlife on the route.',
  ChaveTexto.alertaRochaInstavelTitulo: 'Loose Rock or Hold',
  ChaveTexto.alertaRochaInstavelDesc:
      'Loose block, hollow flake, or hold about to break.',
  ChaveTexto.alertaProtecaoPrecariaTitulo: 'Bad Bolt / Gear',
  ChaveTexto.alertaProtecaoPrecariaDesc:
      'Spinning hanger, severe corrosion, or damaged anchor.',
  ChaveTexto.alertaExposicaoTitulo: 'High Exposure (E4+)',
  ChaveTexto.alertaExposicaoDesc:
      'Serious runout (E4+), ground-fall potential, or spaced bolts.',
  ChaveTexto.alertaCriadoPorVoce: 'REPORTED BY YOU',
  ChaveTexto.alertaConfirmadoMaisUm: 'CONFIRMED (+1)',
  ChaveTexto.alertaReportadoPorEm:
      'Reported by {autor} on {data} • {n}x confirmed',
  ChaveTexto.alertaEntreParaConfirmar:
      'Sign in on the Profile tab to confirm or update this hazard.',
  ChaveTexto.alertaAindaEstaLa: 'Still there?',
  ChaveTexto.alertaNaoJaResolveu: 'No, resolved',
  ChaveTexto.alertaReportadoPorVoceCheck: '✓ Reported by you',
  ChaveTexto.alertaConfirmadoPorVoceCheck: '✓ Confirmed by you',
  ChaveTexto.alertaSimAindaEstaLa: 'Yes, still there',
  ChaveTexto.alertaEditarBtn: 'Edit hazard',
  ChaveTexto.alertaExcluirBtn: 'Delete hazard',
  ChaveTexto.alertaResolvidoToast: 'Hazard marked as resolved.',
  ChaveTexto.alertaResolvidoNaViaToast:
      'Hazard on {nome} marked as resolved.',
  ChaveTexto.alertaAtualizadoToast: 'Hazard updated!',
  ChaveTexto.alertaFalhaAtualizarToast: 'Could not update this hazard.',
  ChaveTexto.alertaExcluidoToast: 'Hazard deleted.',
  ChaveTexto.alertaEditarModalTitulo: 'Edit Route Hazard',
  ChaveTexto.alertaReportarModalTitulo: 'Report Route Hazard',
  ChaveTexto.alertaEditarModalSub:
      'Update the category or note for this safety warning.',
  ChaveTexto.alertaReportarModalSub:
      'Warn fellow climbers about immediate safety hazards on this line.',
  ChaveTexto.alertaDetalheLabel: 'Quick note (optional)',
  ChaveTexto.alertaDetalheHint: 'e.g. Beehive right by the 3rd bolt',
  ChaveTexto.alertaEnviarBtn: 'Submit Hazard',
  ChaveTexto.alertaExcluirModalTitulo: 'Delete Hazard?',
  ChaveTexto.alertaExcluirModalCorpo:
      'This safety warning will be permanently removed from the climb.',
  ChaveTexto.alertaAtivoUmConfirmacao: 'Active • 1 confirmation',
  ChaveTexto.alertaAtivoVariasConfirmacoes: 'Active • {n} confirmations',
  ChaveTexto.alertaResolvidoStatus: 'Resolved',
  ChaveTexto.alertaMarcarResolvido: 'Mark resolved',

  // Autenticação, Perfil, Caderneta, Comunidade, Configurações, Feedback e Compartilhamento
  ChaveTexto.authEntrarTitulo: 'Sign in to your account',
  ChaveTexto.authEntrarSubtitulo:
      'Sign in password-free using your social account or a 6-digit email code to sync your climbing logbook.',
  ChaveTexto.authContinuarGoogle: 'Continue with Google',
  ChaveTexto.authContinuarApple: 'Continue with Apple',
  ChaveTexto.authOuCodigoEmail: 'or get a code by email',
  ChaveTexto.authEmailLabel: 'Email',
  ChaveTexto.authAguardeSegundos: 'Wait {s}s',
  ChaveTexto.authReceberCodigoEmail: 'Send email code',
  ChaveTexto.authCodigo6DigitosLabel: 'Access code',
  ChaveTexto.authConfirmarCodigo: 'Verify code',
  ChaveTexto.authReenviarComSegundos: 'Resend code ({s}s)',
  ChaveTexto.authReenviarCodigo: 'Resend code',
  ChaveTexto.authUsarOutroEmail: 'Use a different email',
  ChaveTexto.authAbrirConfigApp: 'Open app settings',
  ChaveTexto.authAbrirCroquisOffline: 'My offline topos',
  ChaveTexto.authLimiteTemporario:
      'Temporary rate limit reached. Wait {s}s before requesting another code.',
  ChaveTexto.authCodigoEnviadoPara:
      'We sent an access code to {email}. Check your inbox and spam folder.',
  ChaveTexto.authErroEnviarCodigo:
      'Could not send the login code. Please try again.',
  ChaveTexto.authErroValidarCodigo:
      'Could not verify the login code. Please try again.',
  ChaveTexto.authErroGoogle: 'Could not sign in with Google. Please try again.',
  ChaveTexto.authSemContaGoogleDispositivo:
      'No Google account found on this device. Add a Google account in your device settings or sign in with an email code.',
  ChaveTexto.authErroApple: 'Could not sign in with Apple. Please try again.',
  ChaveTexto.authSemConexao:
      'No internet connection. Check your signal and try again.',
  ChaveTexto.authSrvChaveInvalida: 'Invalid server API key. Please try again.',
  ChaveTexto.authSrvCodigoExpirado: 'The access code has expired or is invalid.',
  ChaveTexto.authSrvEmailInvalido: 'Please enter a valid email address.',
  ChaveTexto.authSrvProvedorDesabilitado:
      'Authentication provider is not enabled on the server.',
  ChaveTexto.authSrvCredencialInvalida:
      'Could not validate native credentials on the server.',
  ChaveTexto.authSrvLimiteEnvio:
      'Code send limit reached. Please wait a moment and try again.',
  ChaveTexto.authSrvSessaoExpirada:
      'Your session has expired. Please sign in again.',
  ChaveTexto.authSrvCancelado: 'Sign-in cancelled by climber.',
  ChaveTexto.authSrvCooldownAposUm:
      'For security purposes, you can request a new code after 1 second.',
  ChaveTexto.authSrvCooldownAposVarios:
      'For security purposes, you can request a new code after {s} seconds.',
  ChaveTexto.authSrvCooldownCadaUm:
      'For security purposes, you can request a new code once every 1 second.',
  ChaveTexto.authSrvCooldownCadaVarios:
      'For security purposes, you can request a new code once every {s} seconds.',
  ChaveTexto.perfilEscaladorPadrao: 'Climber',
  ChaveTexto.perfilEditarBtn: 'Edit profile',
  ChaveTexto.perfilMetricaCadenas: 'SENDS',
  ChaveTexto.perfilMetricaTentativas: 'ATTEMPTS',
  ChaveTexto.perfilMetricaPicos: 'CRAGS',
  ChaveTexto.perfilMetricaVias: 'ROUTES',
  ChaveTexto.perfilEntrarConta: 'Sign in',
  ChaveTexto.perfilMinhaCaderneta: 'My logbook',
  ChaveTexto.perfilMeusCroquisOffline: 'My offline topos',
  ChaveTexto.perfilDadosPrivacidade: 'Data & privacy',
  ChaveTexto.perfilSair: 'Sign out',
  ChaveTexto.perfilExcluirConta: 'Delete account',
  ChaveTexto.perfilIdCopiadoToast: 'Public ID copied!',
  ChaveTexto.perfilSemConexaoExcluir:
      'No internet connection. Connect online to delete your account.',
  ChaveTexto.perfilErroExcluirConta: 'Could not delete account right now.',
  ChaveTexto.perfilDialogEditarTitulo: 'Edit Profile',
  ChaveTexto.perfilAlterarFoto: 'Change profile photo',
  ChaveTexto.perfilNomeAtletaLabel: 'Climber name',
  ChaveTexto.perfilPrivacidadeTitulo: 'Data & Privacy',
  ChaveTexto.perfilPrivacidadeCorpo:
      'Aresta Climb respects your data sovereignty and privacy. Your logbook is strictly private. Public grade votes and safety hazards use only your public Author ID without exposing personal data.',
  ChaveTexto.perfilIdPublicoLabel: 'PUBLIC AUTHOR ID (NANOID)',
  ChaveTexto.perfilCopiarIdTooltip: 'Copy public ID',
  ChaveTexto.perfilSairPergunta: 'Sign out of your account?',
  ChaveTexto.perfilSairCorpo:
      'Your personal logbook and ascent history remain safely stored on this device.',
  ChaveTexto.perfilPrivacidadeZonaPerigo: 'DANGER ZONE',
  ChaveTexto.perfilExcluirAlertaIrreversivelTitulo:
      'This action CANNOT be undone',
  ChaveTexto.perfilExcluirAlertaIrreversivelCorpo:
      'Once confirmed, your account and personal data will be permanently and immediately erased. There is no recovery or backup.',
  ChaveTexto.perfilExcluirOQueSeraApagadoTitulo:
      'WHAT WILL BE PERMANENTLY DELETED',
  ChaveTexto.perfilExcluirPerdaEcossistema:
      'Your sign-in account and public profile across the entire ecosystem (Aresta Climb, Fixalog, and Aresta Editor), including name, club/association, public ID, and Google, Apple, or email link.',
  ChaveTexto.perfilExcluirPerdaFoto:
      'Your profile photo will be permanently removed from our servers.',
  ChaveTexto.perfilExcluirPerdaCadernetaVazia:
      'Your entire private ascent logbook in the cloud and on this device.',
  ChaveTexto.perfilExcluirPerdaCadernetaComDados:
      'Your entire private logbook in the cloud and on this device (sends: {cadenas} · attempts: {tentativas} · routes: {vias}).',
  ChaveTexto.perfilExcluirOQuePermaneceTitulo: 'WHAT REMAINS',
  ChaveTexto.perfilExcluirPermaneceContribuicoes:
      'Past community contributions (grade votes, beta comments, safety hazards, and topo edits) remain in the open dataset without personal attribution (ODbL 1.0 license).',
  ChaveTexto.perfilExcluirPermaneceCroquisOffline:
      'Offline topos downloaded on this device remain saved locally.',
  ChaveTexto.perfilExcluirCheckboxCiencia:
      'I understand that I will permanently lose my account and entire logbook, and that this action CANNOT be undone.',
  ChaveTexto.perfilExcluirInstrucaoNome:
      'To confirm, type your profile name below:',
  ChaveTexto.perfilExcluirInstrucaoPalavraChave:
      'To confirm, type the word below:',
  ChaveTexto.perfilExcluirCampoHint: 'Type "{alvo}"',
  ChaveTexto.perfilExcluirBtnDefinitivo: 'Permanently delete account',
  ChaveTexto.perfilExcluirEmAndamento: 'Permanently deleting account...',
  ChaveTexto.homeSalvosOfflineTitulo: 'SAVED OFFLINE ({n})',
  ChaveTexto.homeVerTodosCroquis: 'SEE ALL ->',
  ChaveTexto.meusCroquisExplorarBtn: 'Explore topos',
  ChaveTexto.cadTituloPagina: 'MY LOGBOOK',
  ChaveTexto.cadAscensaoAtualizadaToast: 'Ascent updated in your logbook!',
  ChaveTexto.cadViaIndisponivelOffline:
      'Climb is not available offline right now.',
  ChaveTexto.cadTotalCadenas: 'Total Sends',
  ChaveTexto.cadTaxaAVistaFlash: 'Onsight/Flash Rate',
  ChaveTexto.cadMaiorGrauVias: 'Hardest Route',
  ChaveTexto.cadMaiorGrauBoulders: 'Hardest Boulder',
  ChaveTexto.cadPiramideTitulo: 'Grade Pyramid',
  ChaveTexto.cadNenhumaAscensaoModalidade:
      'No ascents logged in this discipline yet.',
  ChaveTexto.cadHistoricoContagem: 'Ascent History ({n})',
  ChaveTexto.cadMeusAlertasContagem: 'My Rock Hazards ({n})',
  ChaveTexto.cadNenhumaAscensaoAinda: 'No ascents logged yet',
  ChaveTexto.cadNenhumaAscensaoSub:
      'Your sends logged on route pages will show up here.',
  ChaveTexto.cadEditarAscensaoTooltip: 'Edit ascent',
  ChaveTexto.cadExcluirAscensaoTooltip: 'Delete ascent',
  ChaveTexto.cadExcluirAscensaoTitulo: 'Delete Ascent?',
  ChaveTexto.cadExcluirAscensaoCorpo:
      'This will permanently remove this ascent from your logbook.',
  ChaveTexto.cadEstiloEsportivoLabel: 'Climbing Style',
  ChaveTexto.cadTentativasPegasLabel: 'Attempts / Burns',
  ChaveTexto.cadDataAscensaoLabel: 'Ascent Date',
  ChaveTexto.cadNotasPrivadasLabel: 'Private Notes (Crux / Beta)',
  ChaveTexto.cadNotasPrivadasHint:
      'e.g. Left heel hook at 3rd bolt crux, bring a long runner...',
  ChaveTexto.cadCadenaSalvaToast: 'Send saved to logbook!',
  ChaveTexto.cadTentativaSalvaToast: 'Attempt saved to logbook!',
  ChaveTexto.cadContribuicaoPublica: 'PUBLIC CONTRIBUTION',
  ChaveTexto.cadPercepcaoGrau: 'How did the grade feel?',
  ChaveTexto.cadBetaOpcionalLabel: 'Community Beta (optional)',
  ChaveTexto.cadBetaOpcionalHint:
      'e.g. Extend draw #3; good sequence out left at the crux.',
  ChaveTexto.cadConecteParaContribuir:
      'Sign in on the Profile tab to share grade votes and public beta with the community guide.',
  ChaveTexto.cadEditarModalTitulo: 'Edit Ascent',
  ChaveTexto.cadRegistrarModalTitulo: 'Log Ascent',
  ChaveTexto.cadSalvarEContribuir: 'Save Send & Share Beta',
  ChaveTexto.cadSalvarNaCaderneta: 'Save to Logbook',
  ChaveTexto.cadEncadenadaEm: 'Sent on {data} ({estilo})',
  ChaveTexto.cadTentativaEm: 'Attempt on {data}',
  ChaveTexto.cadNovaAscensaoBtn: 'Log New Ascent / Attempt',
  ChaveTexto.cadRegistrarCadenaBtn: 'Log Send / Attempt',
  ChaveTexto.comunidadeHeader: 'MEDIA, SUPPORT & COMMUNITY',
  ChaveTexto.comunidadeSobreTimeTitulo: 'ABOUT THE TEAM',
  ChaveTexto.comunidadeSobreTimeSub:
      'Meet the developers and contributors behind Aresta.',
  ChaveTexto.comunidadeWhatsappTitulo: 'WHATSAPP GROUP',
  ChaveTexto.comunidadeWhatsappSub:
      'Join to ask questions, share ideas, and get Aresta updates.',
  ChaveTexto.comunidadeInstagramTitulo: 'OFFICIAL INSTAGRAM',
  ChaveTexto.comunidadeInstagramSub:
      'Follow the latest crag releases, updates, and behind-the-scenes.',
  ChaveTexto.comunidadeLinkedinTitulo: 'PROJECT LINKEDIN',
  ChaveTexto.comunidadeLinkedinSub:
      'Follow news, milestones, and institutional updates from Aresta.',
  ChaveTexto.comunidadeDiscordTitulo: 'DEVELOPER DISCORD',
  ChaveTexto.comunidadeDiscordSub:
      'Chat with the team, follow the code, and help shape Aresta.',
  ChaveTexto.comunidadeGithubTitulo: 'ARESTA GITHUB',
  ChaveTexto.comunidadeGithubSub: 'Browse our open-source GitHub repositories.',
  ChaveTexto.comunidadeTermosTitulo: 'Terms of Use & Privacy',
  ChaveTexto.comunidadeTermosSub:
      'Outdoor risk assumption and offline-first privacy guidelines.',
  ChaveTexto.comunidadeRodapeVersao: 'Aresta Climb v{versao} • Open Beta',
  ChaveTexto.comunidadeIniciativaLivre:
      'An independent initiative for free outdoor climbing.',
  ChaveTexto.comunidadeTermosModalHeader: 'TERMS & PRIVACY',
  ChaveTexto.comunidadePoliticaModalHeader: 'PRIVACY POLICY',
  ChaveTexto.timeConhecaSubtitulo: 'EVERYONE WHO HAS BUILT ARESTA',
  ChaveTexto.timeToqueFotoLinhaTempo:
      'Tap a photo to see their work and time in the project',
  ChaveTexto.timePeriodoAtividade: 'In the project from {inicio} to {fim}',
  ChaveTexto.timePeriodoAtePresente: 'In the project from {inicio} to present',
  ChaveTexto.timePresente: 'present',
  ChaveTexto.timeFecharLinhaTempo: 'Close details',
  ChaveTexto.timeAreaCodigo: 'Code',
  ChaveTexto.timeAreaDesign: 'Design',
  ChaveTexto.timeAreaMarketing: 'Marketing',
  ChaveTexto.timeAreaGrowth: 'Growth',
  ChaveTexto.timeOpenSourceTitulo: 'ARESTA IS OPEN SOURCE',
  ChaveTexto.timeOpenSourceCorpo:
      'Want to contribute? Hop into our Discord and send us a message!',
  ChaveTexto.timeMantenedoresTitulo: 'TOPO MAINTAINERS & AUTHORS',
  ChaveTexto.timeMantenedoresSubtitulo:
      'Route-setters, authors, and local climbing associations who map, bolt, and care for the crags cataloged on Aresta.',
  ChaveTexto.timeMantenedoresReivindicar:
      'Are you a topo author? Learn how to claim official review',
  ChaveTexto.timeMantenedoresVerTodos: 'See all {n} topos',
  ChaveTexto.timeMantenedoresMostrarMenos: 'Show less',
  ChaveTexto.legalTermosTitulo: 'Terms of Use',
  ChaveTexto.legalPoliticaTitulo: 'Privacy Policy',
  ChaveTexto.legalErroTermos:
      'Error loading terms. Please try again later.',
  ChaveTexto.legalErroPolitica: 'Error loading privacy policy.',
  ChaveTexto.legalBannerAtualizacao:
      '🌟 We updated our legal documents. Please review and confirm your acceptance.',
  ChaveTexto.legalDataAtualizacao: 'Updated on: {data}',
  ChaveTexto.legalAceitoEm: 'Accepted on {data} at {hora}',
  ChaveTexto.legalConcordoCheckbox:
      'I have read and agree to the Terms of Use and Privacy Policy.',
  ChaveTexto.legalAceitarContinuar: 'Accept Terms & Continue',
  ChaveTexto.configTitulo: 'Settings',
  ChaveTexto.configIdiomaTitulo: 'LANGUAGE',
  ChaveTexto.configIdiomaSubtitulo:
      'Instantly switch the display language across the entire app.',
  ChaveTexto.configAparenciaTitulo: 'APPEARANCE',
  ChaveTexto.configAparenciaSub: 'Customize the app theme.',
  ChaveTexto.configEscolherTemaManual: 'Choose theme manually',
  ChaveTexto.configTemaEscuro: 'DARK',
  ChaveTexto.configPerfilCadernetaTitulo: 'PROFILE & LOGBOOK',
  ChaveTexto.configPerfilCadernetaSub:
      'Show or hide your profile and ascent logging on routes without erasing local data.',
  ChaveTexto.configExibirPerfilSwitch: 'Show Profile & Logbook on screens',
  ChaveTexto.configExploracaoClimaBetaTitulo: '3D MAP & WEATHER (EXPERIMENTAL)',
  ChaveTexto.configExploracaoClimaBetaSub:
      'Replaces the classic map with the experimental 3D/2D map with rain & fire radar on the Explore tab and enables the rock wetness indicator on crag pages.',
  ChaveTexto.configExploracaoClimaBetaSwitch:
      'Enable new Explore & wetness indicator',
  ChaveTexto.configConectarEditorTitulo: 'Connect Editor',
  ChaveTexto.configConectarEditorInstrucao:
      'Enter the 8-character code from Desktop Editor or scan the QR Code.',
  ChaveTexto.configConectarEditorHint: 'e.g. k9x2-p83a or full URL',
  ChaveTexto.configEscanearQrBtn: 'SCAN QR CODE',
  ChaveTexto.configComoFuncionaEditor:
      'How does Desktop Editor work? Learn more',
  ChaveTexto.configConectarBtn: 'CONNECT',
  ChaveTexto.configModoExperimentalTitulo: 'EXPERIMENTAL / PREVIEW MODE',
  ChaveTexto.configModoExperimentalSub:
      'Viewing live-synced topos from Desktop Editor.',
  ChaveTexto.configVoltarModoOficialBtn: 'RETURN TO OFFICIAL MODE',
  ChaveTexto.configModoOficialTitulo: 'OFFICIAL MODE',
  ChaveTexto.configModoOficialSub:
      'Connected to the official Aresta Climb catalog. You can pair with Desktop Editor to preview new topos live.',
  ChaveTexto.configConectarEditorPreviaBtn: 'CONNECT TO EDITOR / PREVIEW',
  ChaveTexto.configComoFazerSaibaMais: 'How does it work? Learn more',
  ChaveTexto.configVoltandoOficialToast: 'Returning to official catalog...',
  ChaveTexto.configReativandoExpToast: 'Restoring local experimental data...',
  ChaveTexto.configReativarExpBtn: 'REACTIVATE EXPERIMENTAL MODE',
  ChaveTexto.configApagarTudoTitulo: 'Erase Everything?',
  ChaveTexto.configApagarTudoCorpo:
      'This will permanently erase the experimental index and all topos downloaded in preview mode. Continue?',
  ChaveTexto.configApagarTudoBtn: 'ERASE ALL',
  ChaveTexto.configAmbienteExpLimpoToast: 'Experimental environment cleared.',
  ChaveTexto.configLimparExpBtn: 'CLEAR EXPERIMENTAL DATA',
  ChaveTexto.configConectadoEditorToast: 'Connected to editor repository!',
  ChaveTexto.configErroIndiceStatus:
      'Error: Could not reach index (Status {status})',
  ChaveTexto.configErroConexaoUrl: 'Connection error: Check the URL',
  ChaveTexto.qrTituloPagina: 'Scan QR Code',
  ChaveTexto.qrAponteCamera: 'Point your camera at the\nrepository QR Code',
  ChaveTexto.feedbackPerguntaTipo: 'What is your feedback about?',
  ChaveTexto.feedbackSobreCroqui: 'About the Topo',
  ChaveTexto.feedbackSobreApp: 'About the App',
  ChaveTexto.feedbackHintDescricao: 'Describe the issue or suggestion...',
  ChaveTexto.feedbackAvisoPublico:
      'Public feedback. No personal data is exposed.',
  ChaveTexto.feedbackEnviarBtn: 'Send',
  ChaveTexto.shareConfiraPico:
      'Check out the topo for {pico}{loc} on Aresta:\n{url}',
  ChaveTexto.shareConfiraGrupo: 'Check out {grupo} at {pico} on Aresta:\n{url}',
  ChaveTexto.shareConfiraSetor: 'Check out {setor} at {pico} on Aresta:\n{url}',
  ChaveTexto.shareConfiraEscalada:
      'Check out {via}{grau}{setor} at {pico} on Aresta:\n{url}',
  ChaveTexto.shareModalTitulo: 'Share',
  ChaveTexto.shareModalSubtitulo:
      'Choose between a visual card for Stories or a clickable link',
  ChaveTexto.shareBtnImagemStories: 'Share Image (Stories)',
  ChaveTexto.shareBtnLinkRapido: 'Share Link (WhatsApp)',
  ChaveTexto.shareLinkCopiadoParaStoriesToast:
      'Link copied! Paste it into the Link sticker on Stories if you like.',
  ChaveTexto.shareAcaoToastCaderneta: 'Share',
  ChaveTexto.shareSeloAscensaoTooltip: 'Share ascent',
  ChaveTexto.shareCardTipoPico: 'CLIMBING CRAG',
  ChaveTexto.shareCardTipoGrupo: 'SECTOR GROUP',
  ChaveTexto.shareCardTipoSetor: 'CLIMBING SECTOR',
  ChaveTexto.shareCardContagemSetores: '{n} sectors',
  ChaveTexto.shareCardContagemUmSetor: '1 sector',
  ChaveTexto.shareCardContagemEscaladas: '{n} climbs',
  ChaveTexto.shareCardContagemUmaEscalada: '1 climb',
  ChaveTexto.shareCardFaixaGraus: 'Grades {faixa}',
  ChaveTexto.gpsDesligadoUltimaConhecida:
      'GPS is off; centering on your last known location.',
  ChaveTexto.gpsAtiveAparelho:
      'Turn on device GPS to center on your location.',
  ChaveTexto.gpsPermissaoNegada: 'Location permission denied.',
  ChaveTexto.gpsSinalIndisponivel: 'Could not get a GPS signal right now.',
  ChaveTexto.filtroSecaoFiltros: 'FILTERS',
  ChaveTexto.filtroModalidadesTitulo: 'Disciplines',
  ChaveTexto.setorNenhumaEscaladaFiltrosAtuais:
      'No climbs match the active filters.',
  ChaveTexto.modEsportivaMinusculo: 'sport route',
  ChaveTexto.modMovelMinusculo: 'trad route',
  ChaveTexto.modBoulderMinusculo: 'boulder',
  ChaveTexto.modMultienfiadaMinusculo: 'multi-pitch',
  ChaveTexto.modMultienfiadasMinusculo: 'multi-pitches',
  ChaveTexto.modHighlineMinusculo: 'highline',
  ChaveTexto.comumFecharCaixaAlta: 'CLOSE',
  ChaveTexto.authValidacaoCodigo6Digitos:
      'Enter the 6 to 8-digit numeric code sent by email.',
  ChaveTexto.authServicoIndisponivel:
      'Authentication service is currently unavailable.',
  ChaveTexto.configTestarObsolescenciaBtn: 'TEST DEPRECATION NOTICE',
  ChaveTexto.configTestarBloqueioBtn: 'TEST HARD-BLOCK SCREEN',
  ChaveTexto.notifBaixandoPct: 'Downloading... {pct}%',
  ChaveTexto.notifCroquiSalvoOffline: '✓ Topo saved for offline use.',
  ChaveTexto.notifFalhaBaixarCroqui:
      'Failed to download topo. Check your connection.',
  ChaveTexto.feedbackRecebidoObrigado:
      'Feedback received! Thank you so much for helping improve the app.',
  ChaveTexto.feedbackIndisponivelSemAtestacao:
      'Automatic verification is unavailable on this custom Android system. Please share your report through our community channels (WhatsApp or GitHub)!',
  ChaveTexto.sistemaMigracaoTentarNovamente: 'Try Again',
  ChaveTexto.explorarClimaAtualizadoAgora: 'Updated just now',
  ChaveTexto.explorarClimaAtualizadoHaMin: 'Updated {min} min ago',
  ChaveTexto.explorarClimaDadosAntigosHaMin: 'Stale data ({min} min)',
  ChaveTexto.explorarClimaRadarIndisponivelDesde:
      'Radar unavailable since {hora}',
  ChaveTexto.cadVerNaCaderneta: 'View in logbook',
  ChaveTexto.viaConsensoEmFormacao: 'Forming',
  ChaveTexto.viaMinimoVotosConsenso:
      'Minimum {minimo} votes ({atual}/{minimo})',
  ChaveTexto.cadVotoGrauSomenteCadena:
      'Log a proper send (Onsight, Flash, or Redpoint) to vote on route difficulty.',
  ChaveTexto.perfilCompletarTitulo: 'Complete Profile',
  ChaveTexto.perfilAvisoNomePublico:
      'Other users will see this display name on your contributions, comments, and votes.',
  ChaveTexto.perfilUsarAvatarPadrao: 'Use default Aresta avatar',
  ChaveTexto.perfilClubeAssociacaoLabel: 'Climbing club or association (optional)',
  ChaveTexto.perfilClubeOutroLabel: 'Club or association name',
  ChaveTexto.perfilClubePesquisarHint: 'Filter club or association...',
  ChaveTexto.perfilNomeObrigatorioErro:
      'Enter your public display name (up to 50 characters).',
  ChaveTexto.perfilConcluirCadastroBtn: 'Save and continue',
};
