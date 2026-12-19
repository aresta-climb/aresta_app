// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';

import '../../idioma/controlador_idioma_app.dart';
import '../../services/clima/localizador_gps_usuario.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/http/servico_download_segundo_plano.dart';
import '../../services/http/sync_service.dart';
import '../../services/repositorio_dataset.dart';
import 'mapa_pico_view_model.dart';

/// Modelo de apresentação e gerenciador de estado para a tela `MapaGlobalPage` (MVVM).
///
/// Resolve identificadores de picos filtrados junto ao catálogo ativo com fallback seguro
/// para todos os picos com coordenadas, gerencia downloads em segundo plano, encapsula
/// consultas de GPS via [LocalizadorGpsUsuario] e reporta falhas inesperadas ao [AppLogger].
class MapaGlobalViewModel extends ChangeNotifier {
  /// Centro geográfico do Brasil utilizado quando não há picos com coordenadas válidas.
  static const ({double latitude, double longitude}) centroBrasilPadrao = (
    latitude: -14.2350,
    longitude: -51.9253,
  );

  /// Repositório de dados com o catálogo e os croquis baixados localmente.
  final DatasetRepository repositorioDataset;

  /// Serviço de sincronização e download dos arquivos binários dos croquis.
  final SyncService servicoSincronizacao;

  /// Lista opcional de identificadores de picos filtrados a destacar inicialmente no mapa.
  final List<String> picoIdsIniciais;

  final LocalizadorGpsUsuario _localizadorGps;
  bool _avisoLocalizacaoInicialExibido = false;

  MapaGlobalViewModel({
    required this.repositorioDataset,
    required this.servicoSincronizacao,
    this.picoIdsIniciais = const [],
    LocalizadorGpsUsuario localizadorGps = const LocalizadorGpsUsuario(),
  }) : _localizadorGps = localizadorGps {
    repositorioDataset.activeDataset.addListener(_aoAtualizar);
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(_aoAtualizar);
  }

  void _aoAtualizar() => notifyListeners();

  @override
  void dispose() {
    repositorioDataset.activeDataset.removeListener(_aoAtualizar);
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(_aoAtualizar);
    super.dispose();
  }

  /// Monitoramento reativo dos downloads de croquis em andamento.
  ValueListenable<Map<String, double>> get picosEmDownload =>
      servicoSincronizacao.downloadingCrags;

  /// Verifica se o croqui de um pico específico já está salvo offline no dispositivo.
  bool estaBaixado(String picoId) {
    final dataset = repositorioDataset.activeDataset.value;
    if (dataset == null) return false;
    return dataset.croquisBaixados.any((c) => c.id == picoId);
  }

  /// Lista de picos válidos com coordenadas geográficas para plotagem no Mapa Global clássico.
  ///
  /// Quando [picoIdsIniciais] é fornecido, resolve cada identificador no catálogo ativo;
  /// se nenhum identificador resultar em marcador com coordenadas válidas, recorre
  /// automaticamente a todos os picos com coordenadas do catálogo para evitar mapa vazio.
  List<MapaPicoViewModel> get picosNoMapa {
    final dataset = repositorioDataset.activeDataset.value;
    if (dataset == null) return const [];

    final baseUrl = repositorioDataset.editorDeCroqui.activeBaseUrl;

    if (picoIdsIniciais.isNotEmpty) {
      final metadadosPorId = {
        for (final m in dataset.metadadosDisponiveis) m.id: m,
      };
      final vistos = <String>{};
      final selecionados = <MapaPicoViewModel>[];

      for (final picoId in picoIdsIniciais) {
        if (!vistos.add(picoId)) continue;
        final meta = metadadosPorId[picoId];
        if (meta == null) continue;
        final dto = MapaPicoViewModel.deMetadados(
          metadados: meta,
          estaBaixado: estaBaixado(picoId),
          baseUrl: baseUrl,
        );
        if (dto.temCoordenadasValidas) {
          selecionados.add(dto);
        }
      }

      if (selecionados.isNotEmpty) {
        return selecionados;
      }
    }

    return dataset.metadadosDisponiveis
        .map(
          (m) => MapaPicoViewModel.deMetadados(
            metadados: m,
            estaBaixado: estaBaixado(m.id),
            baseUrl: baseUrl,
          ),
        )
        .where((dto) => dto.temCoordenadasValidas)
        .toList();
  }

  /// Coordenada inicial de enquadramento da câmera no mapa.
  ({double latitude, double longitude}) get coordenadaInicialCamera {
    final picos = picosNoMapa;
    if (picos.isEmpty) return centroBrasilPadrao;
    final primeiro = picos.first;
    return (latitude: primeiro.latitude!, longitude: primeiro.longitude!);
  }

  /// Aciona o download dos dados binários de um pico pelo seu identificador único.
  Future<bool> baixarPico(String picoId) async {
    final indice = repositorioDataset.indiceData.value;
    if (indice == null) return false;

    final resumos = indice.croquis.where((r) => r.id == picoId).toList();
    if (resumos.isEmpty) return false;

    final servicoDownload = ServicoDownloadSegundoPlano(
      syncService: servicoSincronizacao,
    );
    return servicoDownload.executarDownload(resumos.first);
  }

  /// Consulta a localização atual do usuário via [LocalizadorGpsUsuario],
  /// suprimindo avisos automáticos duplicados e registrando falhas inesperadas no [AppLogger].
  Future<ResultadoLocalizacaoGps> consultarLocalizacaoUsuario({
    bool solicitadoPeloBotao = false,
  }) async {
    try {
      final resultado = await _localizadorGps.obterPosicaoAtual();
      if (resultado.aviso != null) {
        if (!solicitadoPeloBotao && _avisoLocalizacaoInicialExibido) {
          return (coordenada: resultado.coordenada, aviso: null);
        }
        _avisoLocalizacaoInicialExibido = true;
      }
      return resultado;
    } catch (erro, stackTrace) {
      registrarErro(
        'Falha ao consultar localização no Mapa Global',
        erro: erro,
        stackTrace: stackTrace,
      );
      return (coordenada: null, aviso: null);
    }
  }

  /// Encaminha falhas inesperadas da superfície do mapa ao [AppLogger] (Sentry/Crashlytics).
  void registrarErro(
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
}
