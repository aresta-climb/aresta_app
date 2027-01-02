// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'package:frontend/application_managers/migracao/migracao_background_orchestrator.dart';
import 'package:frontend/application_managers/segundo_plano/despachante_segundo_plano.dart';
import 'package:frontend/constants/legal_version.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/localizador_destino_uid.dart';
import 'package:frontend/navigation/servico_navegacao_deep_link.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/classificador_dispositivo.dart';
import 'package:frontend/services/firebase/inicializar_firebase.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/firebase/redator_eventos_sentry.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/notificacoes/gerenciador_notificacao_download.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:frontend/theme/gerenciador_tema.dart';

/// Configura os parâmetros de gestão de memória e teto LRU do Flutter para
/// garantir conformidade com os novos requisitos técnicos do Google Play (Android Vitals).
///
/// Quando [tamanhoMaximoBytes] não é informado explicitamente, classifica o porte de memória RAM
/// do aparelho via [ClassificadorDispositivo] e define o teto adaptativo do
/// [PaintingBinding.instance.imageCache] (50 MB para tier `'baixo'`, 100 MB para `'medio'`/fallback
/// e 150 MB para `'alto'`).
void configurarGestaoMemoria({
  int? tamanhoMaximoBytes,
  int? ramTotalMb,
  String? caminhoMeminfo,
}) {
  if (tamanhoMaximoBytes != null) {
    PaintingBinding.instance.imageCache.maximumSizeBytes = tamanhoMaximoBytes;
    return;
  }
  final perfil = ClassificadorDispositivo.instancia.classificar(
    ramTotalMb: ramTotalMb,
    caminhoMeminfo: caminhoMeminfo,
  );
  PaintingBinding.instance.imageCache.maximumSizeBytes =
      perfil.limiteCacheImagensBytes;
}

/// Ativa o modo de interface de ponta a ponta (*edge-to-edge*) na inicialização do aplicativo
/// e configura o estilo de sobreposição das barras de status e de navegação como transparentes
/// e sem contraste forçado pelo sistema operacional.
///
/// Isso garante que aparelhos com Android 8 a 14 (SDK 26 a 34) operem com o mesmo layout de
/// janela de ponta a ponta imposto por padrão pelo Android 15+ (SDK 35+), atendendo às
/// recomendações de experiência do usuário do Google Play (Android Vitals).
Future<void> configurarExibicaoPontaAPonta() async {
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0x00000000),
      systemNavigationBarColor: Color(0x00000000),
      systemNavigationBarDividerColor: Color(0x00000000),
      systemStatusBarContrastEnforced: false,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
}

/// Realiza a migração silenciosa das versões antigas dos termos legais aceitos pelo usuário.
///
/// Anteriormente, a aceitação dos termos era armazenada como um booleano (`accepted_terms`).
/// Com a introdução do controle versionado (`accepted_legal_version`), migramos usuários
/// preexistentes para a versão base (1) e removemos a chave obsoleta para evitar inconsistências.
/// Retorna o valor de `accepted_legal_version` (ou `null` se nunca aceito).
Future<int?> migrarTermosLegais(SharedPreferences prefs) async {
  int? acceptedLegalVersion = prefs.getInt('accepted_legal_version');
  final bool oldAcceptedTerms = prefs.getBool('accepted_terms') ?? false;

  if (oldAcceptedTerms && acceptedLegalVersion == null) {
    await prefs.setInt('accepted_legal_version', 1);
    acceptedLegalVersion = 1;
    await prefs.remove('accepted_terms');
  } else if (oldAcceptedTerms) {
    await prefs.remove('accepted_terms');
  }

  return acceptedLegalVersion;
}

/// Inicializa os serviços de dados e sincronização no primeiro plano da aplicação.
///
/// Interrompe preventivamente qualquer migração em segundo plano em execução
/// (Foreground Takeover) para evitar conflitos de I/O de disco, inicializa o
/// [DatasetRepository] e verifica se a base local precisa de migração estrutural.
/// Caso não necessite, inicia a sincronização do índice em plano de fundo.
Future<bool> setupAppServices(
  DatasetRepository datasetRepo,
  SyncService syncService, {
  Workmanager? workmanager,
  SyncDinamicoService? syncDinamicoService,
  bool permitirRedeRemota = true,
  int? acceptedLegalVersion,
  int versaoLegalExigida = 0,
}) async {
  // Cancela com segurança qualquer migração em segundo plano ativa (Foreground Takeover)
  await MigracaoBackgroundOrchestrator.cancelarMigracaoSegundoPlano(
    workmanager: workmanager,
  );

  // Conecta na raiz de composição o limpador de interações sem ciclo de importação
  ServicoAutenticacaoLocal.instancia.configurarLimpadorInteracoesLocais(
    RepositorioInteracoesViaMemoria.instancia.limparDadosContaLocal,
  );
  if (syncDinamicoService != null) {
    final repoInteracoes = RepositorioInteracoesViaMemoria.instancia;
    if (repoInteracoes is RepositorioInteracoesViaMemoria) {
      repoInteracoes.configurarLeitorComunidade(syncDinamicoService);
    }
  }

  await Future.wait([
    datasetRepo.init(),
    RepositorioCadernetaLocal.instancia.inicializar(),
    if (syncDinamicoService != null) syncDinamicoService.inicializar(),
  ]);

  final termosAceitos =
      versaoLegalExigida <= 0 ||
      (acceptedLegalVersion ?? 0) >= versaoLegalExigida;
  final needsMigration = await syncService.checkNeedsMigration();
  if (!needsMigration && permitirRedeRemota && termosAceitos) {
    // Roda em background sem bloquear o fluxo principal (independente da flag beta)
    syncService.syncIndex();
    if (syncDinamicoService != null) {
      AppLogger.instance.supervisionar(
        syncDinamicoService.sincronizar(),
        '[InicializacaoApp] Falha ao sincronizar índice dinâmico no boot',
        classificarRede: true,
      );
    }
  }
  return needsMigration;
}

/// Registra ouvintes para eventos de Live Reload emitidos pelo Editor Desktop via WebSocket.
///
/// Dispara a sincronização do índice, recarrega sob demanda croquis que estejam abertos
/// em sessão online e purga cirurgicamente o cache inativo de imagens da GPU sem
/// descartar texturas atualmente renderizadas na tela.
void registrarOuvintesLiveReload(
  EditorDeCroqui editor,
  DatasetRepository datasetRepo,
  SyncService syncService, {
  ServicoCroquiOnline? servicoCroquiOnline,
  ImageCache? imageCache,
  Duration debounceDuration = const Duration(milliseconds: 50),
}) {
  Timer? debounceTimer;
  editor.eventoLiveReload.addListener(() {
    final evento = editor.eventoLiveReload.value;
    if (evento != null) {
      debounceTimer?.cancel();
      debounceTimer = Timer(debounceDuration, () async {
        AppLogger.instance.logInfo(
          '⚡ [LiveReload] Evento push recebido no Flutter! (Setor/ID: ${evento.setorId}). Disparando sync...',
        );
        await syncService.syncIndex(auto: false, forceBypassCache: true);

        // Recarrega sob demanda croquis que estejam abertos em sessão online
        final servicoOnline = servicoCroquiOnline ??
            ServicoCroquiOnline(sessaoOnline: datasetRepo.gerenciadorSessaoOnline);
        final croquisOnlineIds =
            datasetRepo.gerenciadorSessaoOnline.croquisEmMemoria.keys.toList();
        for (final picoId in croquisOnlineIds) {
          final picosDisponiveis =
              datasetRepo.activeDataset.value?.picosDisponiveis ?? [];
          for (final picoItem in picosDisponiveis) {
            if (picoItem.id == picoId && picoItem.url.isNotEmpty) {
              await servicoOnline.recarregarCroquiOnline(
                picoItem.url,
                picoId: picoId,
              );
              datasetRepo.notificarAtualizacaoSessaoOnline(picoId);
              break;
            }
          }
        }

        // Purgação cirúrgica do cache inativo do Flutter sem descartar texturas ativas da GPU
        final cache = imageCache ?? PaintingBinding.instance.imageCache;
        cache.clear();

        AppLogger.instance.logInfo(
          '⚡ [LiveReload] Sincronização automática concluída!',
        );
      });
    }
  });
}

/// Resultado da resolução antecipada de Deep Link durante o *Cold Start* do aplicativo.
class ResultadoResolucaoColdStart {
  /// Controlador de navegação já posicionado no nó de destino (ou na [HomeNode] padrão).
  final TreeNavigationController treeController;

  /// URI inicial processada durante o *Cold Start*, para deduplicação em `GerenciadorDeepLinks`.
  final Uri? linkInicialProcessado;

  /// Mensagem de aviso gerada caso o link inicial aponte para um UID não encontrado.
  final String? mensagemAvisoInicial;

  /// Metadados da entidade/croqui quando o link inicial aponta para um croqui não baixado e sem conexão.
  final ItemCatalogoBusca? itemSemConexaoInicial;

  /// Link inicial de prévia experimental retido para confirmação explícita após a montagem da UI.
  final Uri? linkPreviaPendenteConfirmacao;

  const ResultadoResolucaoColdStart({
    required this.treeController,
    this.linkInicialProcessado,
    this.mensagemAvisoInicial,
    this.itemSemConexaoInicial,
    this.linkPreviaPendenteConfirmacao,
  });
}

/// Resolve antecipadamente o link inicial de *Cold Start* enquanto a splash screen está visível,
/// retornando o [TreeNavigationController] já posicionado no nó de destino para evitar
/// piscar a `HomePage` antes de navegar para o link.
///
/// Preserva o diagnóstico contextual de entidades offline ([ResultadoResolucaoColdStart.itemSemConexaoInicial])
/// para que o diálogo explicativo seja apresentado sobre a navegação principal, capturando
/// falhas para garantir que a splash reativa sempre conclua com segurança.
Future<ResultadoResolucaoColdStart> resolverDestinoInicialColdStart(
  DatasetRepository datasetRepo, {
  AppLinks? appLinks,
  SyncService? syncService,
  TreeNavigationController? treeController,
  int? acceptedLegalVersion,
  int versaoLegalExigida = 0,
}) async {
  final controller = treeController ?? TreeNavigationController();
  if (versaoLegalExigida > 0 &&
      (acceptedLegalVersion ?? 0) < versaoLegalExigida) {
    return ResultadoResolucaoColdStart(treeController: controller);
  }

  Uri? initialUri;

  try {
    initialUri = await (appLinks ?? AppLinks()).getInitialLink();
  } catch (e, st) {
    if (e is! MissingPluginException) {
      AppLogger.instance.logError(
        '[InicializacaoApp] Falha ao consultar getInitialLink no Cold Start',
        error: e,
        stackTrace: st,
      );
    }
  }

  if (initialUri == null) {
    return ResultadoResolucaoColdStart(treeController: controller);
  }

  if (EditorDeCroqui.extrairCodigoPreviaDeLink(initialUri) != null) {
    return ResultadoResolucaoColdStart(
      treeController: controller,
      linkInicialProcessado: initialUri,
      linkPreviaPendenteConfirmacao: initialUri,
    );
  }

  String? mensagemAviso;
  ItemCatalogoBusca? itemSemConexao;
  final navigator = DeepLinkNavigatorService(
    datasetRepo: datasetRepo,
    treeController: controller,
    syncService: syncService,
    localizadorUid: LocalizadorDestinoUid(
      datasetRepo: datasetRepo,
      syncService: syncService,
    ),
    onMensagemAviso: (msg) => mensagemAviso = msg,
    onCroquiSemConexao: (item, _) => itemSemConexao = item,
  );

  await navigator.processarLink(initialUri, tipoStart: 'cold_start');

  return ResultadoResolucaoColdStart(
    treeController: controller,
    linkInicialProcessado: initialUri,
    mensagemAvisoInicial: mensagemAviso,
    itemSemConexaoInicial: itemSemConexao,
  );
}

/// Canal nativo de ciclo de vida e introspecção de ambiente Android (`MainActivity.kt`).
const MethodChannel kCanalCicloVidaNativo = MethodChannel(
  'app.escalada.croquis/ciclo_vida',
);

/// Consulta o sistema Android (`Settings.System("firebase.test.lab")` e a assinatura
/// da sandbox virtualizada de análise dinâmica da Google Play via kernel interno
/// `android-build@*.mtv.corp.google.com` + ABI `x86_64`/`x86`) para identificar
/// execuções automatizadas do Firebase Test Lab, Smoke CI e revisão da Google Play.
///
/// Em plataformas sem esse canal nativo (iOS, desktop ou testes sem handler), retorna `false`.
Future<bool> detectarExecucaoFirebaseTestLab({
  MethodChannel canal = kCanalCicloVidaNativo,
}) async {
  try {
    final resposta = await canal.invokeMethod<bool>('estaEmFirebaseTestLab');
    return resposta == true;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}

/// DSN do projeto `aresta-app` no Sentry (pode ser sobrescrito via `--dart-define=SENTRY_DSN=...`).
const String kSentryDsn = String.fromEnvironment(
  'SENTRY_DSN',
  defaultValue:
      'https://a9b8f04560a98ff2186ca8cdb654d22a@o4511980548849664.ingest.us.sentry.io/4512313345966080',
);

/// SHA curto do commit Git injetado em tempo de compilação pelos workflows oficiais
/// de release (`--dart-define=GIT_SHA=...`).
const String kGitShaDefinido = String.fromEnvironment('GIT_SHA');

/// Data ISO (`YYYY-MM-DD`) do commit Git injetada em tempo de compilação pelos
/// workflows oficiais de release (`--dart-define=GIT_COMMIT_DATA=...`).
const String kGitCommitDataDefinida = String.fromEnvironment('GIT_COMMIT_DATA');

/// Resolve os metadados de rastreabilidade do commit (`gitSha` e `gitCommitData`) do build.
///
/// Prioriza os valores embutidos via `--dart-define` (injetados no CI de release Android/iOS).
/// Quando ausentes (ex.: `flutter run` local no Android), consulta `obterMetadadosBuild` no
/// canal nativo [kCanalCicloVidaNativo] (`BuildConfig.ARESTA_GIT_SHA`/`ARESTA_GIT_DATA`).
/// Em plataformas sem handler nativo (iOS local, desktop ou testes), retorna strings vazias.
Future<({String gitSha, String gitCommitData})> resolverMetadadosCommitBuild({
  String shaDefinido = kGitShaDefinido,
  String dataDefinida = kGitCommitDataDefinida,
  MethodChannel canal = kCanalCicloVidaNativo,
}) async {
  final shaLimpo = shaDefinido.trim();
  final dataLimpa = dataDefinida.trim();
  if (shaLimpo.isNotEmpty) {
    return (gitSha: shaLimpo, gitCommitData: dataLimpa);
  }
  try {
    final resposta = await canal.invokeMethod<Map<Object?, Object?>>(
      'obterMetadadosBuild',
    );
    final gitSha = (resposta?['gitSha'] as String?)?.trim() ?? '';
    final gitCommitData =
        (resposta?['gitCommitData'] as String?)?.trim() ?? '';
    return (gitSha: gitSha, gitCommitData: gitCommitData);
  } on MissingPluginException {
    return (gitSha: '', gitCommitData: '');
  } on PlatformException {
    return (gitSha: '', gitCommitData: '');
  }
}

void _configurarFiltrosETagsEventoSentry(
  SentryOptions options, {
  bool emRoboLoja = false,
  String gitSha = '',
  String gitCommitData = '',
}) {
  final shaLimpo = gitSha.trim();
  final dataLimpa = gitCommitData.trim();
  final tagsFixas = <String, String>{
    if (shaLimpo.isNotEmpty) 'git_sha': shaLimpo,
    if (dataLimpa.isNotEmpty) 'git_commit_data': dataLimpa,
  };
  options.beforeSend = (SentryEvent event, Hint hint) {
    final eventoRedigido = RedatorEventosSentry.redigirEvento(
      event,
      hint: hint,
      emRoboLoja: emRoboLoja,
    );
    if (tagsFixas.isNotEmpty) {
      eventoRedigido.tags = <String, String>{
        ...?eventoRedigido.tags,
        ...tagsFixas,
      };
    }
    return eventoRedigido;
  };
  options.beforeBreadcrumb = (Breadcrumb? breadcrumb, Hint hint) =>
      breadcrumb == null
      ? null
      : RedatorEventosSentry.redigirBreadcrumb(breadcrumb, hint);
}

/// Configura as opções de inicialização do [SentryFlutter] aplicando o ambiente operacional
/// (`development`, `pre_launch_report` ou `production`), habilitando tombstones nativos no
/// Android 11+, desativando captura automática de PII e hierarquia de views, registrando
/// [RedatorEventosSentry] em `beforeSend` e `beforeBreadcrumb` e injetando as tags
/// `robo_loja`, `git_sha` e `git_commit_data` sem alterar `options.release`
/// (preservando o vínculo com símbolos de desofuscação).
void configurarOpcoesInicializacaoSentry(
  SentryFlutterOptions options, {
  required String dsn,
  required bool emRoboLoja,
  bool emModoDesenvolvimento = kModoDesenvolvimento,
  String gitSha = kGitShaDefinido,
  String gitCommitData = kGitCommitDataDefinida,
}) {
  options.dsn = dsn;
  options.sendDefaultPii = false;
  options.attachViewHierarchy = false;
  options.reportViewHierarchyIdentifiers = false;
  options.maxBreadcrumbs = 100;
  options.enableTombstone = true;
  if (emModoDesenvolvimento) {
    options.environment = 'development';
  } else if (emRoboLoja) {
    options.environment = 'pre_launch_report';
  } else {
    options.environment = 'production';
  }
  _configurarFiltrosETagsEventoSentry(
    options,
    emRoboLoja: emRoboLoja,
    gitSha: gitSha,
    gitCommitData: gitCommitData,
  );
}

/// Configura as opções puras de Dart do [Sentry] para isolates em segundo plano (WorkManager),
/// aplicando [RedatorEventosSentry] em `beforeSend`/`beforeBreadcrumb` junto às tags de build
/// e evitando inicializar ou encerrar o SDK nativo compartilhado com o processo principal de UI.
void configurarOpcoesSentrySegundoPlano(
  SentryOptions options, {
  required String dsn,
  bool emModoDesenvolvimento = kModoDesenvolvimento,
  String gitSha = kGitShaDefinido,
  String gitCommitData = kGitCommitDataDefinida,
}) {
  options.dsn = dsn;
  options.sendDefaultPii = false;
  options.maxBreadcrumbs = 100;
  options.attachStacktrace = true;
  options.environment = emModoDesenvolvimento ? 'development' : 'production';
  _configurarFiltrosETagsEventoSentry(
    options,
    gitSha: gitSha,
    gitCommitData: gitCommitData,
  );
}

/// Inicializa o [SentryFlutter] antes de executar [appRunner] quando [dsn] não estiver vazio,
/// garantindo que erros e breadcrumbs disparados durante o Cold Start (`initFirebase`,
/// `setupAppServices` e resolução inicial de deep links) já sejam capturados e redigidos pelo Sentry.
Future<void> executarComSentryInicializado({
  required String dsn,
  required bool emRoboLoja,
  required Future<void> Function() appRunner,
  bool emModoDesenvolvimento = kModoDesenvolvimento,
  String gitSha = kGitShaDefinido,
  String gitCommitData = kGitCommitDataDefinida,
  FutureOr<void> Function(SentryFlutterOptions)? aoConfigurarOpcoes,
  Future<void> Function(
    FlutterOptionsConfiguration optionsConfiguration, {
    AppRunner? appRunner,
  })
  inicializadorSentry = SentryFlutter.init,
}) async {
  if (dsn.isEmpty) {
    await appRunner();
    return;
  }
  await inicializadorSentry(
    (options) async {
      configurarOpcoesInicializacaoSentry(
        options,
        dsn: dsn,
        emRoboLoja: emRoboLoja,
        emModoDesenvolvimento: emModoDesenvolvimento,
        gitSha: gitSha,
        gitCommitData: gitCommitData,
      );
      await aoConfigurarOpcoes?.call(options);
    },
    appRunner: appRunner,
  );
}

/// Estado inicializado entregue à fábrica do widget raiz em [executarBootstrapAplicativo].
typedef ContextoBootstrapApp = ({
  DatasetRepository datasetRepo,
  SyncService syncService,
  SyncDinamicoService syncDinamicoService,
  bool needsMigration,
  int acceptedLegalVersion,
  bool emRoboLoja,
  Future<ResultadoResolucaoColdStart>? resolucaoColdStart,
});

/// Fronteiras externas injetáveis para testar [executarBootstrapAplicativo] de ponta a ponta.
class ConfiguracaoBootstrapApp {
  final Workmanager? workmanager;
  final void Function(Widget)? executarApp;
  final Future<void> Function()? inicializarFirebase;
  final ClienteHttpAresta? clienteHttp;
  final AssetBundle? assetBundle;
  final Duration duracaoDebounceModo;
  final String? dsnSentry;

  const ConfiguracaoBootstrapApp({
    this.workmanager,
    this.executarApp,
    this.inicializarFirebase,
    this.clienteHttp,
    this.assetBundle,
    this.duracaoDebounceModo = const Duration(milliseconds: 50),
    this.dsnSentry,
  });
}

/// Orquestra o bootstrap integral do aplicativo (Cold Start, Sentry, Firebase, repositórios,
/// sincronização inicial e `runApp`), isolando fronteiras externas via [configuracao].
Future<void> executarBootstrapAplicativo({
  required Widget Function(ContextoBootstrapApp) construirApp,
  ConfiguracaoBootstrapApp? configuracao,
}) async {
  ServicoPerformance.instancia.iniciarCronometroColdStart();
  WidgetsFlutterBinding.ensureInitialized();

  final emRoboLoja = await detectarExecucaoFirebaseTestLab();
  final metadadosCommit = await resolverMetadadosCommitBuild();

  Future<void> inicializarEExecutarAplicativo() async {
    configurarGestaoMemoria();
    (configuracao?.workmanager ?? Workmanager()).initialize(callbackDispatcher);

    final editorDeCroqui = EditorDeCroqui();
    int? acceptedLegalVersion;

    await Future.wait([
      configurarExibicaoPontaAPonta(),
      GerenciadorNotificacaoDownload.instancia.inicializar(),
      (configuracao?.inicializarFirebase ?? initFirebase)(),
      ThemeController().loadTheme(),
      ControladorIdiomaApp.instancia.carregarDoDisco(),
      ControladorExploracaoClimaBeta.instancia.carregarDoDisco(),
      SharedPreferences.getInstance().then((prefs) async {
        acceptedLegalVersion = await migrarTermosLegais(prefs);
      }),
      editorDeCroqui.loadFromDisk(),
    ]);

    late final SyncService syncService;
    late final DatasetRepository datasetRepo;
    final clienteHttp = configuracao?.clienteHttp;
    final syncDinamicoService = SyncDinamicoService(
      buscadorIndice: clienteHttp != null
          ? BuscadorIndiceEtag(client: clienteHttp, retryDelay: Duration.zero)
          : null,
      redeDesabilitada: () => syncService.isNetworkDisabled(),
      resolverCroquiUidPorPicoId: (id) => datasetRepo.obterCroquiUidPorPicoId(id),
    );
    datasetRepo = DatasetRepository(
      editorDeCroqui: editorDeCroqui,
      syncDinamicoService: syncDinamicoService,
      assetBundle: configuracao?.assetBundle,
    );
    syncService = SyncService(
      datasetRepository: datasetRepo,
      client: clienteHttp,
      syncDinamicoService: syncDinamicoService,
    );
    ServicoClimaAltimetria.instancia.vincularSyncDinamico(syncDinamicoService);

    Timer? debounceModo;
    final atrasoDebounce =
        configuracao?.duracaoDebounceModo ?? const Duration(milliseconds: 50);
    void onModeChange() {
      debounceModo?.cancel();
      debounceModo = Timer(atrasoDebounce, () async {
        await datasetRepo.init();
        syncService.syncIndex();
      });
    }

    editorDeCroqui.editorUrl.addListener(onModeChange);
    editorDeCroqui.isExperimentalMode.addListener(onModeChange);
    registrarOuvintesLiveReload(editorDeCroqui, datasetRepo, syncService);

    final needsMigration = await setupAppServices(
      datasetRepo,
      syncService,
      syncDinamicoService: syncDinamicoService,
      acceptedLegalVersion: acceptedLegalVersion,
      versaoLegalExigida: kLegalVersion,
    );
    final resolucaoColdStart = needsMigration
        ? null
        : resolverDestinoInicialColdStart(
            datasetRepo,
            syncService: syncService,
            acceptedLegalVersion: acceptedLegalVersion,
            versaoLegalExigida: kLegalVersion,
          );

    final widgetRaiz = construirApp((
      datasetRepo: datasetRepo,
      syncService: syncService,
      syncDinamicoService: syncDinamicoService,
      needsMigration: needsMigration,
      acceptedLegalVersion: acceptedLegalVersion ?? 0,
      emRoboLoja: emRoboLoja,
      resolucaoColdStart: resolucaoColdStart,
    ));
    (configuracao?.executarApp ?? runApp)(widgetRaiz);
  }

  await executarComSentryInicializado(
    dsn: configuracao?.dsnSentry ?? kSentryDsn,
    emRoboLoja: emRoboLoja,
    gitSha: metadadosCommit.gitSha,
    gitCommitData: metadadosCommit.gitCommitData,
    appRunner: inicializarEExecutarAplicativo,
  );
}
