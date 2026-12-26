// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../services/dataset/modelos/metadados_indice.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/registro_primeira_visita.dart';
import '../../services/http/servico_download_segundo_plano.dart';
import '../../services/http/sync_service.dart';
import '../../services/repositorio_dataset.dart';
import '../function_library/funcoes_home.dart' show calcularPicosMaisProximos;
import 'card_croqui_view_model.dart';
import 'orquestrador_sincronizacao_abertura_view_model.dart';
import 'pico_proximo_view_model.dart';

/// Modelo de apresentação e gerenciador de estado puro para a tela `HomePage` (MVVM).
///
/// Encapsula o cálculo geodésico/rodoviário de picos próximos ao usuário, monitoramento de downloads,
/// sincronização manual e resolução de abertura de croquis sem importar `material.dart` nem `BuildContext`.
class HomeViewModel extends ChangeNotifier {
  /// Repositório central de dados de escalada.
  final DatasetRepository datasetRepo;

  /// Serviço de sincronização e download de arquivos binários.
  final SyncService syncService;

  /// Callback opcional invocado sempre que a coordenada geográfica do usuário é atualizada.
  final void Function(double lat, double lon)? aoAtualizarLocalizacao;

  /// Callback opcional invocado quando o usuário aciona o card "VER MAIS ->" no carrossel.
  final VoidCallback? aoVerMaisProximos;

  double? _userLat;
  double? _userLon;
  List<PicoProximoViewModel>? _cachePicosProximos;

  HomeViewModel({
    required this.datasetRepo,
    required this.syncService,
    this.aoAtualizarLocalizacao,
    this.aoVerMaisProximos,
  }) {
    datasetRepo.activeDataset.addListener(_aoAtualizarDataset);
    datasetRepo.homeResetTrigger.addListener(_aoAtualizarDataset);
    datasetRepo.calculadoraDistanciaEstrada.addListener(_aoAtualizarDataset);
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(
      _aoAtualizarDataset,
    );
  }

  void _aoAtualizarDataset() {
    _cachePicosProximos = null;
    notifyListeners();
  }

  @override
  void dispose() {
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _aoAtualizarDataset,
    );
    datasetRepo.activeDataset.removeListener(_aoAtualizarDataset);
    datasetRepo.homeResetTrigger.removeListener(_aoAtualizarDataset);
    datasetRepo.calculadoraDistanciaEstrada.removeListener(_aoAtualizarDataset);
    super.dispose();
  }

  /// Indica se os dados do catálogo ainda estão sendo inicializados.
  bool get carregando => datasetRepo.activeDataset.value == null;

  /// Latitude atual do usuário, se já resolvida.
  double? get latitudeUsuario => _userLat;

  /// Longitude atual do usuário, se já resolvida.
  double? get longitudeUsuario => _userLon;

  /// Monitoramento reativo do progresso percentual dos picos atualmente em download.
  ValueListenable<Map<String, double>> get downloadingCrags =>
      syncService.downloadingCrags;

  /// Atualiza a coordenada geográfica do usuário para cálculo de distâncias.
  void atualizarLocalizacaoUsuario(double lat, double lon) {
    _userLat = lat;
    _userLon = lon;
    _cachePicosProximos = null;
    aoAtualizarLocalizacao?.call(lat, lon);
    notifyListeners();
  }

  /// Aciona o callback de transição para explorar mais picos próximos.
  void acionarVerMaisProximos() {
    aoVerMaisProximos?.call();
  }

  /// Verifica se um pico específico já foi baixado para o armazenamento local.
  bool estaBaixado(String picoId) {
    final dataset = datasetRepo.activeDataset.value;
    if (dataset == null) return false;
    return dataset.croquisBaixados.any((c) => c.id == picoId) ||
        dataset.picosBaixados.any((p) => p.id == picoId);
  }

  /// Retorna a lista de croquis salvos offline projetados em memória como [CardCroquiViewModel].
  List<CardCroquiViewModel> get croquisSalvos =>
      projetarCroquisSalvosOffline(datasetRepo.activeDataset.value);

  /// Indica se há ao menos um croqui salvo localmente para exibição rápida na Home.
  bool get possuiCroquisSalvos => croquisSalvos.isNotEmpty;

  /// Retorna os resumos de picos baixados no dataset ativo para consumo desacoplado pela Busca Global.
  List<ResumoPico> get picosBaixadosParaBusca =>
      datasetRepo.activeDataset.value?.downloadedPicos ?? const <ResumoPico>[];

  /// Registra no [AppLogger] falhas de leitura ou gravação do cache local de coordenadas GPS do carrossel.
  void registrarErroLocalizacaoCache(
    String mensagem, {
    required Object erro,
    required StackTrace stackTrace,
  }) {
    AppLogger.instance.logError(
      mensagem,
      error: erro,
      stackTrace: stackTrace,
    );
  }

  List<MetadadosIndice> get _picosDisponiveis {
    final dataset = datasetRepo.activeDataset.value;
    if (dataset == null) return const [];
    return dataset.metadadosDisponiveis;
  }

  /// Indica se o catálogo possui mais picos disponíveis além dos 6 exibidos no carrossel.
  bool get temMaisPicosParaExplorar => _picosDisponiveis.length > 6;

  /// Retorna os picos mais próximos ao usuário formatados como [PicoProximoViewModel].
  List<PicoProximoViewModel> get picosProximos {
    final availablePicos = _picosDisponiveis;
    if (availablePicos.isEmpty) return const [];

    if (_userLat == null || _userLon == null) {
      return const [];
    }

    final emCache = _cachePicosProximos;
    if (emCache != null) {
      return emCache;
    }

    final proximos = calcularPicosMaisProximos(
      userLat: _userLat!,
      userLon: _userLon!,
      picosDisponiveis: availablePicos,
      calculadoraDistancia: datasetRepo.calculadoraDistanciaEstrada.value,
    );

    final resultado = proximos.map((item) {
      final pico = item.pico as MetadadosIndice;
      return PicoProximoViewModel.deMetadados(
        metadados: pico,
        distanciaKm: item.distanciaKm,
        duracaoMinutos: item.duracaoMinutos,
        estaBaixado: estaBaixado(pico.id),
      );
    }).toList();
    _cachePicosProximos = resultado;
    return resultado;
  }

  /// Executa a sincronização manual dos dados retornando o desfecho tipado para a View.
  Future<ResultadoSincronizacaoManual> sincronizarManual({
    VoidCallback? aoIniciarVerificacao,
  }) =>
      executarSincronizacaoManualDominio(
        datasetRepo,
        syncService,
        aoIniciarVerificacao: aoIniciarVerificacao,
      );

  /// Aciona o download dos dados de um pico específico em segundo plano.
  Future<bool> baixarPico(String picoId) async {
    final indice = datasetRepo.indiceData.value;
    if (indice != null) {
      final resumos = indice.croquis.where((r) => r.id == picoId).toList();
      if (resumos.isNotEmpty) {
        final servicoDownload = ServicoDownloadSegundoPlano(syncService: syncService);
        return await servicoDownload.executarDownload(resumos.first);
      }
    }
    final resumoFallback = ResumoCroqui()
      ..id = picoId
      ..nome = picoId;
    return await syncService.downloadCrag(resumoFallback);
  }

  /// Resolve a abertura de um pico a partir do seu identificador único, retornando
  /// [ResultadoAberturaCroqui] para a camada de View navegar ou exibir aviso de conectividade.
  Future<ResultadoAberturaCroqui> abrirPico(
    String picoId, {
    required String origem,
    RegistroPrimeiraVisita? registroPrimeiraVisita,
  }) async {
    if (datasetRepo.activeDataset.value == null) {
      return const ResultadoAberturaCroqui(
        status: StatusAberturaCroqui.entradaVazia,
        cragId: '',
      );
    }
    return resolverAberturaCroquiDominio(
      datasetRepo,
      picoId,
      origem: origem,
      registroPrimeiraVisita: registroPrimeiraVisita,
      agendarResetHome: true,
    );
  }
}
