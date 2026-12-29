// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:frontend/aresta_api/openapi/generated/dart/midia_perfil.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/data/modelos/modelos_rede_viaria_aresta.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/services/autenticacao/cliente_supabase_autenticacao.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/armazenamento_local_caderneta.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/clima/localizador_gps_usuario.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/clima/servico_malha_viaria_offline.dart';
import 'package:frontend/services/comunidade/armazenamento_fila_interacoes.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/notificacoes/gerenciador_notificacao_download.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'armazenamento_seguro_sessao_fake.dart';
import 'asset_bundle_fake.dart';
import 'autenticador_nativo_fake.dart';
import 'backend_auth_http_fake.dart';
import 'cliente_cadenas_supabase_fake.dart';
import 'cliente_clima_altimetria_fake.dart';
import 'cliente_http_fake.dart';
import 'cliente_interacoes_comunidade_supabase_fake.dart';
import 'firebase_remote_config_fake.dart';
import 'fonte_malha_viaria_fake.dart';
import 'geolocator_platform_fake.dart';
import 'leitor_comunidade_dinamica_fake.dart';
import 'path_provider_platform_fake.dart';
import 'plugin_notificacoes_locais_fake.dart';
import 'shared_preferences_platform_fake.dart';

/// Fábrica de instâncias reais de [RemoteConfigService] acopladas apenas ao
/// [FirebaseRemoteConfigFake] na fronteira do SDK Firebase.
///
/// Substitui stubs inline de `RemoteConfigService` preservando toda a lógica real de
/// validação de domínios HTTPS, defaults offline e notificação reativa (`ChangeNotifier`).
({RemoteConfigService servico, FirebaseRemoteConfigFake sdkFake})
criarRemoteConfigRealTeste({
  int hardMinVersion = 0,
  int softMinVersion = 0,
  int recommendedVersion = 0,
  String storeUrlIos = '',
  String? whatsappCommunityUrl,
  String? discordCommunityUrl,
  String? servingBaseUrl,
  String? feedbackEdgeFunctionUrl,
  String? supabaseUrl,
  String? supabaseAnonKey,
  Map<String, Object> valoresExtras = const {},
  bool instalarComoInstanciaGlobal = false,
}) {
  final sdkFake = FirebaseRemoteConfigFake();
  sdkFake.valoresRemotos.addAll({
    'hard_min_version': hardMinVersion,
    'soft_min_version': softMinVersion,
    'recommended_version': recommendedVersion,
    'store_url_ios': storeUrlIos,
    'whatsapp_community_url':
        whatsappCommunityUrl ?? NetworkConstants.kDefaultWhatsappCommunityUrl,
    'discord_community_url':
        discordCommunityUrl ?? NetworkConstants.kDefaultDiscordCommunityUrl,
    'serving_base_url':
        servingBaseUrl ?? NetworkConstants.kDefaultServingBaseUrl,
    'feedback_edge_function_url':
        feedbackEdgeFunctionUrl ??
        NetworkConstants.kDefaultFeedbackEdgeFunctionUrl,
    'supabase_url': supabaseUrl ?? NetworkConstants.kDefaultSupabaseUrl,
    'supabase_anon_key':
        supabaseAnonKey ?? NetworkConstants.kDefaultSupabaseAnonKey,
    ...valoresExtras,
  });

  final servico = RemoteConfigService.paraTestes(remoteConfig: sdkFake);
  if (instalarComoInstanciaGlobal) {
    RemoteConfigService.instance = servico;
  }
  return (servico: servico, sdkFake: sdkFake);
}

/// Fábrica de instâncias reais de [EditorDeCroqui], [RepositorioCatalogo],
/// [DatasetRepository] e [SyncService] apoiadas exclusivamente em diretório temporário real
/// (`PathProviderPlatformFake`), SQLite FFI (`sqflite_common_ffi`) e [ClienteHttpFake].
Future<
  ({
    Directory dirTemp,
    PathProviderPlatformFake pathProvider,
    ClienteHttpFake clienteHttp,
    EditorDeCroqui editor,
    RepositorioCatalogo catalogo,
    DatasetRepository datasetRepo,
    SyncService syncService,
    Future<void> Function() limpar,
  })
>
criarSyncEDatasetReaisTeste({
  String prefixoDir = 'aresta_sync_real_teste_',
  ClienteHttpFake? clienteHttp,
  RemoteConfigService? remoteConfigService,
  SyncDinamicoService? syncDinamicoService,
  bool registrarComoInstanciaGlobal = true,
}) async {
  sqfliteFfiInit();
  final dirTemp = await Directory.systemTemp.createTemp(prefixoDir);
  final pathProvider = PathProviderPlatformFake(
    dirTemp.path,
    caminhoTemporario: '${dirTemp.path}/temp_cache',
  );
  PathProviderPlatform.instance = pathProvider;

  final httpFake = clienteHttp ?? ClienteHttpFake();
  final editor = EditorDeCroqui();
  final catalogo = RepositorioCatalogo(
    provedorCaminhoBanco: () async => '${dirTemp.path}/catalogo.db',
    fabricaBanco: databaseFactoryFfiNoIsolate,
  );
  final datasetRepo = DatasetRepository(
    editorDeCroqui: editor,
    repositorioCatalogo: catalogo,
    assetBundle: AssetBundleFake(),
  );
  final clienteAresta = ClienteHttpAresta.paraTestes(httpFake);
  final syncService = SyncService(
    datasetRepository: datasetRepo,
    client: clienteAresta,
    network: SyncNetwork(clienteAresta, Duration.zero),
    remoteConfigService: remoteConfigService,
    syncDinamicoService: syncDinamicoService,
    registrarComoInstanciaGlobal: registrarComoInstanciaGlobal,
  );

  Future<void> limpar() async {
    await syncService.tarefaMidiasEmSegundoPlano;
    await catalogo.fechar();
    excluirDiretorioTemporarioSeguro(dirTemp);
  }

  return (
    dirTemp: dirTemp,
    pathProvider: pathProvider,
    clienteHttp: httpFake,
    editor: editor,
    catalogo: catalogo,
    datasetRepo: datasetRepo,
    syncService: syncService,
    limpar: limpar,
  );
}

/// Fábrica de instância real de [ServicoAutenticacaoLocal] acoplada exclusivamente às
/// fronteiras HTTP ([BackendAuthHttpFake] + [ClienteHttpFake]), cofre seguro em memória
/// ([ArmazenamentoSeguroSessaoFake]), canais OIDC nativos ([AutenticadorNativoFake]) e
/// banco de cadenas ([ClienteCadenasFake]).
Future<
  ({
    ServicoAutenticacaoLocal servico,
    RepositorioCadernetaLocal repositorio,
    BackendAuthHttpFake backend,
    AutenticadorNativoFake autenticadorNativo,
    ArmazenamentoSeguroSessaoFake cofreSessao,
    ClienteCadenasFake clienteCadenas,
  })
>
criarAutenticacaoRealTeste({
  RepositorioCadernetaLocal? repositorio,
  BackendAuthHttpFake? backend,
  AutenticadorNativoFake? autenticadorNativo,
  ArmazenamentoSeguroSessaoFake? cofreSessao,
  ClienteCadenasFake? clienteCadenas,
  PerfilEscalador? perfilInicial,
  bool instalarComoInstanciaGlobal = false,
  Future<void> Function()? aoLimparInteracoesLocais,
  String Function()? obterCodigoIdiomaAtual,
}) async {
  final cofre = cofreSessao ?? ArmazenamentoSeguroSessaoFake();
  final cadenas = clienteCadenas ?? ClienteCadenasFake();
  final RepositorioCadernetaLocal repoEfetivo;
  if (repositorio != null) {
    repoEfetivo = repositorio;
  } else {
    final prefs = await SharedPreferences.getInstance();
    repoEfetivo = RepositorioCadernetaLocal(
      armazenamento: ArmazenamentoLocalCaderneta(
        preferencias: prefs,
        armazenamentoSeguro: cofre,
      ),
      clienteCadenas: cadenas,
    );
    await repoEfetivo.inicializar();
  }

  if (perfilInicial != null) {
    await repoEfetivo.salvarPerfil(perfilInicial);
  }

  final perfilAtual = repoEfetivo.obterPerfil();
  final backendEfetivo =
      backend ??
      BackendAuthHttpFake(
        userIdRemoto: perfilAtual.userId ?? 'usr_fake_google',
        autorIdPublicoRemoto: perfilAtual.autorIdPublico,
        nomePublicoRemoto: perfilAtual.autorNomePublico.isEmpty
            ? null
            : perfilAtual.autorNomePublico,
        avatarUrlRemoto: perfilAtual.fotoUrl,
        clubeAssociacaoRemoto: perfilAtual.clubeAssociacao,
        exclusaoAgendadaEm: perfilAtual.exclusaoAgendadaEm,
      );
  backendEfetivo.autorIdPublicoRemoto ??= perfilAtual.autorIdPublico;
  if (perfilAtual.userId != null && perfilAtual.userId!.isNotEmpty) {
    backendEfetivo.userIdRemoto = perfilAtual.userId!;
  }

  final nativo = autenticadorNativo ?? AutenticadorNativoFake.jwtDeterministico();
  final clienteSupabase = ClienteSupabaseAutenticacao(
    clienteHttp: ClienteHttpAresta.paraTestes(backendEfetivo.clienteHttp),
    obterUrlSupabase: () => NetworkConstants.kDefaultSupabaseUrl,
    obterUrlMidiaPerfil: () => urlServidorPadraoMidiaPerfil,
    autenticadorNativo: nativo,
  );
  final servico = ServicoAutenticacaoLocal(
    repositorio: repoEfetivo,
    clienteSupabase: clienteSupabase,
    obterAnonKeySupabase: () => 'anon-key-teste-deterministica',
    aoLimparInteracoesLocais: aoLimparInteracoesLocais ?? () async {},
    obterCodigoIdiomaAtual: obterCodigoIdiomaAtual ?? () => 'pt-BR',
  );

  if (instalarComoInstanciaGlobal) {
    RepositorioCadernetaLocal.instancia = repoEfetivo;
    ServicoAutenticacaoLocal.instancia = servico;
  }

  return (
    servico: servico,
    repositorio: repoEfetivo,
    backend: backendEfetivo,
    autenticadorNativo: nativo,
    cofreSessao: cofre,
    clienteCadenas: cadenas,
  );
}

/// Fábrica de instância real de [RepositorioInteracoesViaMemoria] acoplada exclusivamente
/// às fronteiras [ClienteInteracoesComunidadeFake], [LeitorComunidadeDinamicaFake] e
/// [SharedPreferences] em memória.
Future<
  ({
    RepositorioInteracoesViaMemoria repositorio,
    ClienteInteracoesComunidadeFake clienteRemoto,
    LeitorComunidadeDinamicaFake leitorComunidade,
    RepositorioCadernetaLocal repositorioCaderneta,
    ServicoAutenticacaoLocal servicoAutenticacao,
    BackendAuthHttpFake backendAuth,
    SharedPreferencesPlatformFake prefsPlataforma,
  })
>
criarInteracoesViaRealTeste({
  RepositorioCadernetaLocal? repositorioCaderneta,
  ServicoAutenticacaoLocal? servicoAutenticacao,
  BackendAuthHttpFake? backendAuth,
  ClienteInteracoesComunidadeFake? clienteRemoto,
  LeitorComunidadeDinamicaFake? leitorComunidade,
  bool autenticadoPorPadrao = true,
  String autorIdSimulado = 'c3Lk9P1x4Vw8Mn',
  String autorNomeSimulado = 'Escalador Teste',
  bool instalarComoInstanciaGlobal = false,
  DateTime Function()? relogio,
}) async {
  final storeAtual = SharedPreferencesStorePlatform.instance;
  final Map<String, Object> dadosAtuaisPrefs;
  if (storeAtual is InMemorySharedPreferencesStore ||
      storeAtual is SharedPreferencesPlatformFake) {
    dadosAtuaisPrefs = await storeAtual.getAll();
  } else {
    SharedPreferences.setMockInitialValues({});
    dadosAtuaisPrefs = const <String, Object>{};
  }
  final prefsPlataforma = SharedPreferencesPlatformFake(dadosAtuaisPrefs);
  SharedPreferencesStorePlatform.instance = prefsPlataforma;

  late RepositorioCadernetaLocal repoCaderneta;
  late ServicoAutenticacaoLocal servicoAuth;
  late BackendAuthHttpFake backendEfetivo;

  if (servicoAutenticacao != null && repositorioCaderneta != null) {
    repoCaderneta = repositorioCaderneta;
    servicoAuth = servicoAutenticacao;
    backendEfetivo = backendAuth ?? BackendAuthHttpFake();
  } else {
    final perfilJaAutenticado =
        repositorioCaderneta != null &&
        repositorioCaderneta.obterPerfil().estaAutenticado;
    final perfilInicial = perfilJaAutenticado
        ? null
        : (autenticadoPorPadrao
              ? PerfilEscalador(
                  autorIdPublico: autorIdSimulado,
                  autorNomePublico: autorNomeSimulado,
                  userId: 'usr_real_teste',
                  accessToken: 'jwt_real_teste',
                  refreshToken: 'refresh_real_teste',
                  perfilRemotoConfirmado: true,
                )
              : PerfilEscalador(
                  autorIdPublico: autorIdSimulado,
                  autorNomePublico: '',
                ));
    final authBundle = await criarAutenticacaoRealTeste(
      repositorio: repositorioCaderneta,
      backend: backendAuth,
      perfilInicial: perfilInicial,
    );
    repoCaderneta = authBundle.repositorio;
    servicoAuth = authBundle.servico;
    backendEfetivo = authBundle.backend;
  }

  final cliente = clienteRemoto ?? ClienteInteracoesComunidadeFake();
  final leitor = leitorComunidade ?? LeitorComunidadeDinamicaFake();
  final prefs = await SharedPreferences.getInstance();
  final repositorio = RepositorioInteracoesViaMemoria(
    repositorioCaderneta: repoCaderneta,
    servicoAutenticacao: servicoAuth,
    clienteFila: cliente,
    leitorComunidade: leitor,
    armazenamentoFila: ArmazenamentoFilaInteracoes(preferencias: prefs),
    relogio: relogio,
  );

  if (instalarComoInstanciaGlobal) {
    RepositorioInteracoesViaMemoria.instancia = repositorio;
  }

  return (
    repositorio: repositorio,
    clienteRemoto: cliente,
    leitorComunidade: leitor,
    repositorioCaderneta: repoCaderneta,
    servicoAutenticacao: servicoAuth,
    backendAuth: backendEfetivo,
    prefsPlataforma: prefsPlataforma,
  );
}

/// Converte [CategoriaAlertaSeguranca] de domínio no enum Protobuf da borda R2.
CategoriaAlertaComunidade_Enum categoriaAlertaParaProto(
  CategoriaAlertaSeguranca categoria,
) => switch (categoria) {
  CategoriaAlertaSeguranca.fauna => CategoriaAlertaComunidade_Enum.FAUNA,
  CategoriaAlertaSeguranca.rochaAgarraInstavel =>
    CategoriaAlertaComunidade_Enum.ROCHA_AGARRA_INSTAVEL,
  CategoriaAlertaSeguranca.protecaoPrecaria =>
    CategoriaAlertaComunidade_Enum.PROTECAO_PRECARIA,
  CategoriaAlertaSeguranca.exposicaoE4Mais =>
    CategoriaAlertaComunidade_Enum.EXPOSICAO_E4_MAIS,
};

/// Converte [TipoAscensao] de domínio no enum Protobuf da borda R2.
TipoAscensaoComunidade_Enum tipoAscensaoParaProto(TipoAscensao tipo) =>
    switch (tipo) {
      TipoAscensao.aVista => TipoAscensaoComunidade_Enum.A_VISTA,
      TipoAscensao.flash => TipoAscensaoComunidade_Enum.FLASH,
      TipoAscensao.trabalhado => TipoAscensaoComunidade_Enum.TRABALHADO,
      TipoAscensao.tentativa => TipoAscensaoComunidade_Enum.TENTATIVA,
    };

/// Semeia ou atualiza o pacote Protobuf [ComunidadePico] no [LeitorComunidadeDinamicaFake]
/// para uma [escaladaUid] específica, preservando as demais vias do mesmo [picoId].
///
/// Garante que os testes alimentem o [RepositorioInteracoesViaMemoria] real exclusivamente
/// pela fronteira Protobuf da borda R2.
void semearComunidadeEscaladaNoLeitor(
  LeitorComunidadeDinamicaFake leitor, {
  required String picoId,
  required String escaladaUid,
  List<VotoGrauComunidade> votosGrau = const [],
  List<ComentarioComunidade> comentarios = const [],
  List<AlertaAtivoComunidade> alertasAtivos = const [],
  String geradoEmIso = '2026-11-20T12:00:00Z',
  bool notificar = true,
}) {
  final existente = leitor.comunidadeDoPicoEmMemoria(picoId);
  final outras = (existente?.escaladas ?? const <ComunidadeEscalada>[])
      .where((e) => e.escaladaUid != escaladaUid)
      .toList();
  final novaEscalada = ComunidadeEscalada(
    escaladaUid: escaladaUid,
    votosGrau: votosGrau,
    comentarios: comentarios,
    alertasAtivos: alertasAtivos,
  );
  final pacote = ComunidadePico(
    picoId: picoId,
    geradoEm: geradoEmIso,
    escaladas: [...outras, novaEscalada],
  );
  leitor.definirComunidadePico(picoId, pacote, notificar: notificar);
}

/// Fábrica de instância real de [ServicoClimaAltimetria] acoplada apenas aos Fakes de
/// fronteira [ClienteClimaAltimetriaFake] e [ArmazenamentoClimaMemoriaFake].
({
  ServicoClimaAltimetria servico,
  ClienteClimaAltimetriaFake fonteRemota,
  ArmazenamentoClimaMemoriaFake armazenamento,
})
criarClimaRealTeste({
  SnapshotClimaAltimetria? snapshotInicial,
  HistoricoChuvaSincronizado? historicoInicial,
  ClienteClimaAltimetriaFake? fonteRemota,
  ArmazenamentoClimaMemoriaFake? armazenamento,
  DateTime Function()? relogio,
  bool instalarComoInstanciaGlobal = false,
}) {
  final fonte =
      fonteRemota ??
      ClienteClimaAltimetriaFake(snapshotInicial: snapshotInicial);
  final storage =
      armazenamento ??
      ArmazenamentoClimaMemoriaFake(
        snapshotInicial: snapshotInicial,
        historicoInicial: historicoInicial,
      );
  final servico = ServicoClimaAltimetria(
    armazenamento: storage,
    fonteRemota: fonte,
    relogioUtc: relogio,
    relogioLocal: relogio,
  );
  if (instalarComoInstanciaGlobal) {
    ServicoClimaAltimetria.instancia = servico;
  }
  return (servico: servico, fonteRemota: fonte, armazenamento: storage);
}

/// Fábrica de instância real de [LocalizadorGpsUsuario] acoplada apenas ao
/// [GeolocatorPlatformFake] na fronteira nativa de geolocalização.
({LocalizadorGpsUsuario localizador, GeolocatorPlatformFake geolocator})
criarLocalizadorGpsRealTeste({
  GeolocatorPlatformFake? geolocator,
  bool instalarPlataformaGlobal = true,
}) {
  final geoFake = geolocator ?? GeolocatorPlatformFake();
  if (instalarPlataformaGlobal) {
    GeolocatorPlatform.instance = geoFake;
  }
  return (localizador: const LocalizadorGpsUsuario(), geolocator: geoFake);
}

/// Fábrica de instância real de [GerenciadorNotificacaoDownload] acoplada apenas ao
/// [PluginNotificacoesLocaisFake] na fronteira nativa de notificações.
({
  GerenciadorNotificacaoDownload gerenciador,
  PluginNotificacoesLocaisFake plugin,
})
criarNotificacaoDownloadRealTeste({
  PluginNotificacoesLocaisFake? plugin,
  bool instalarComoInstanciaGlobal = false,
}) {
  final pluginFake = plugin ?? PluginNotificacoesLocaisFake();
  final gerenciador = GerenciadorNotificacaoDownload(plugin: pluginFake);
  if (instalarComoInstanciaGlobal) {
    GerenciadorNotificacaoDownload.instancia = gerenciador;
  }
  return (gerenciador: gerenciador, plugin: pluginFake);
}

/// Fábrica de instância real de [ServicoMalhaViariaOffline] acoplada apenas à fronteira
/// remota [FonteMalhaViariaFake] e armazenamento em diretório temporário opcional.
({ServicoMalhaViariaOffline servico, FonteMalhaViariaFake fonteRemota})
criarMalhaViariaRealTeste({
  FonteMalhaViariaFake? fonteRemota,
  SnapshotMalhaViariaOffline? snapshotInicial,
  Future<String?> Function()? provedorDiretorioBase,
}) {
  final fonte =
      fonteRemota ?? FonteMalhaViariaFake(snapshotInicial: snapshotInicial);
  final servico = ServicoMalhaViariaOffline(
    armazenamento: ArmazenamentoMalhaViariaLocal(
      provedorDiretorioBase: provedorDiretorioBase ?? () async => null,
    ),
    fonteRemota: fonte,
  );
  return (servico: servico, fonteRemota: fonte);
}
