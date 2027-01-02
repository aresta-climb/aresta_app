// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/modelos/modelos_clima_pico.dart';
import '../../utils/codificador_malha_binaria.dart';
import '../firebase/app_logger.dart';
import '../http/sync_dinamico_service.dart';
import 'armazenamento_clima_local.dart';
import 'calculadora_umidade_pico.dart';
import 'cliente_clima_altimetria.dart';
import 'decodificador_indice_dinamico.dart';
import 'projetor_historico_chuva_pico.dart';

/// Serviço reativo que coordena a semente offline de altimetria, o cache rotativo local, o
/// histórico de chuva observada (PEA-0015) e a avaliação do selo de umidade para a aba
/// `Explorar` e `PicoDetailsPage`.
class ServicoClimaAltimetria extends ChangeNotifier {
  static const Duration ttlSincronizacao = Duration(minutes: 10);

  /// Cooldown curto após falha de conectividade/transporte antes de nova tentativa automática.
  static const Duration cooldownFalhaConectividade = Duration(seconds: 30);

  /// Cooldown longo após erro HTTP definitivo ou falha de parse antes de nova tentativa automática.
  static const Duration cooldownFalhaServidor = Duration(minutes: 5);

  /// Intervalo mínimo entre consultas ao histórico diário (fechado uma vez por dia no servidor).
  static const Duration ttlHistoricoChuva = Duration(hours: 6);
  static const String caminhoAssetSementeAltimetria =
      'assets/dados/altimetria_picos_inicial.bin';

  static ServicoClimaAltimetria? _instanciaCompartilhada;

  /// Instância compartilhada entre `Explorar` e `PicoDetailsPage` para leitura imediata em memória.
  static ServicoClimaAltimetria get instancia =>
      _instanciaCompartilhada ??= ServicoClimaAltimetria();

  /// Permite substituir a instância compartilhada em testes de integração e smoke local.
  @visibleForTesting
  static set instancia(ServicoClimaAltimetria? valor) {
    if (!identical(_instanciaCompartilhada, valor)) {
      _instanciaCompartilhada?.dispose();
    }
    _instanciaCompartilhada = valor;
  }

  /// Restaura a instância compartilhada entre testes.
  @visibleForTesting
  static void redefinirParaTestes() {
    _instanciaCompartilhada?.dispose();
    _instanciaCompartilhada = null;
  }

  final ArmazenamentoClimaLocal _armazenamento;
  final FonteRemotaClimaAltimetria _fonteRemota;
  final DateTime Function() _relogioUtc;
  final DateTime Function() _relogioLocal;
  final AssetBundle _assetBundle;

  final Map<String, CotaAltimetricaPico> _altimetriaPorPico = {};
  Map<String, Chuva24hPico> _chuva24hPorPico = const {};
  Set<String> _picosSobRadar = const {};
  Map<String, List<RegistroHistoricoChuvaPico>> _historicoPorPico = const {};
  DateTime? _historicoAtualizadoEmUtc;
  Map<String, EstadoSaudeFonteClima> _saudeFontes = const {};
  List<BolhaChuvaRegional> _bolhasBrutas = const [];
  List<BolhaIncendioRegional> _incendiosBrutos = const [];
  DateTime? _geradoEmClimaUtc;
  String? _etagIndiceDinamico;
  DateTime? _ultimaSincronizacaoUtc;
  DateTime? _proximaTentativaSincronizacaoEm;
  DateTime? _proximaTentativaHistoricoEm;
  Future<bool>? _sincronizacaoEmAndamento;
  Future<void>? _inicializacaoEmVoo;
  SyncDinamicoService? _syncDinamicoService;
  bool _inicializado = false;
  bool _descartado = false;

  ServicoClimaAltimetria({
    ArmazenamentoClimaLocal? armazenamento,
    FonteRemotaClimaAltimetria? fonteRemota,
    DateTime Function()? relogioUtc,
    DateTime Function()? relogioLocal,
    AssetBundle? assetBundle,
    SyncDinamicoService? syncDinamicoService,
  })  : _armazenamento = armazenamento ?? ArmazenamentoClimaLocal(),
        _fonteRemota = fonteRemota ?? ClienteClimaAltimetria(),
        _relogioUtc = relogioUtc ?? (() => DateTime.now().toUtc()),
        _relogioLocal = relogioLocal ?? (relogioUtc ?? DateTime.now),
        _assetBundle = assetBundle ?? rootBundle {
    if (syncDinamicoService != null) {
      vincularSyncDinamico(syncDinamicoService);
    }
  }

  /// Verdadeiro quando o índice dinâmico R2 está acoplado a um [SyncDinamicoService].
  bool get gerenciadoPorSyncDinamico => _syncDinamicoService != null;

  /// Acopla (ou desacopla quando nulo) este serviço a um [SyncDinamicoService] para
  /// absorver novos snapshots R2 reativamente sem duplicar requisições ou temporizadores.
  void vincularSyncDinamico(SyncDinamicoService? servico) {
    if (identical(_syncDinamicoService, servico)) return;
    _syncDinamicoService?.removeListener(_aoAtualizarSyncDinamico);
    _syncDinamicoService = servico;
    if (servico != null) {
      servico.addListener(_aoAtualizarSyncDinamico);
      if (servico.indiceAtual != null) {
        _aoAtualizarSyncDinamico();
      }
    }
  }

  /// Verdadeiro após carregar a semente embutida e o cache em disco.
  bool get inicializado => _inicializado;

  /// Verdadeiro quando já há um snapshot meteorológico carregado do disco ou da rede.
  bool get temSnapshotClima => _geradoEmClimaUtc != null;

  /// Verdadeiro quando o histórico de chuva observada já foi sincronizado ou carregado do disco.
  bool get temHistoricoChuva => _historicoAtualizadoEmUtc != null;

  /// Carrega a altimetria estática embarcada no APK/IPA e hidrata o cache local em disco.
  Future<void> inicializar() {
    if (_inicializado || _descartado) return Future<void>.value();
    return _inicializacaoEmVoo ??= _executarInicializacao().whenComplete(() {
      _inicializacaoEmVoo = null;
    });
  }

  Future<void> _executarInicializacao() async {
    await _carregarSementeAltimetriaAsset();
    if (_descartado) return;

    final cacheDisco = await _armazenamento.lerSnapshot();
    if (_descartado) return;
    if (cacheDisco != null) {
      _altimetriaPorPico.addAll(cacheDisco.altimetriaPorPico);
      if (!temSnapshotClima) {
        _aplicarClimaDinamicoEmMemoria(cacheDisco);
      }
    }
    final historicoDisco = await _armazenamento.lerHistoricoChuva();
    if (_descartado) return;
    if (historicoDisco != null) {
      _aplicarHistoricoEmMemoria(historicoDisco);
    }
    _inicializado = true;
    notifyListeners();
  }

  /// Projeta diretamente em memória o Protobuf [IndiceDinamico] mantido em disco pelo
  /// [SyncDinamicoService], sem duplicar o clima em JSON nem sobrescrever a altimetria SRTM.
  void _aoAtualizarSyncDinamico() {
    if (_descartado) return;
    final indice = _syncDinamicoService?.indiceAtual;
    if (indice == null) return;
    final snap = DecodificadorIndiceDinamico.extrairSnapshotClima(
      indice,
      etagIndiceDinamico: _syncDinamicoService?.etagAtual,
    );
    _aplicarClimaDinamicoEmMemoria(snap);
    _registrarAlertaObservabilidadeSeDegradado(snap.geradoEm);
    notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    _syncDinamicoService?.removeListener(_aoAtualizarSyncDinamico);
    _syncDinamicoService = null;
    super.dispose();
  }

  Future<void> _carregarSementeAltimetriaAsset() async {
    try {
      final bd = await _assetBundle.load(caminhoAssetSementeAltimetria);
      final bytes = bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes);
      final decodificado =
          CodificadorMalhaBinaria.decodificarAltimetriaInicial(bytes);
      _altimetriaPorPico.addAll(decodificado.cotasPorPico);
    } catch (e, st) {
      AppLogger.instance.logError(
        '[ServicoClimaAltimetria] Falha ao carregar semente inicial de altimetria',
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Sincroniza o índice dinâmico (`v1/indice.binarypb`, ~6–10 KB com validação condicional `ETag`/`304`)
  /// caso o TTL de 10 minutos tenha expirado ou [forcar] seja verdadeiro, consultando
  /// `snapshots_altimetria_picos` apenas se surgir algum pico em [idsPicosCatalogo] ainda ausente
  /// da base altimétrica local.
  Future<bool> sincronizarSeNecessario({
    bool forcar = false,
    Iterable<String> idsPicosCatalogo = const [],
    bool sincronizarIndiceDinamico = true,
  }) {
    final emVoo = _sincronizacaoEmAndamento;
    if (emVoo != null) return emVoo;
    final futuro = _executarSincronizacao(
      forcar: forcar,
      idsPicosCatalogo: idsPicosCatalogo,
      sincronizarIndiceDinamico: sincronizarIndiceDinamico,
    );
    _sincronizacaoEmAndamento = futuro;
    return futuro.whenComplete(() => _sincronizacaoEmAndamento = null);
  }

  Future<bool> _executarSincronizacao({
    required bool forcar,
    required Iterable<String> idsPicosCatalogo,
    required bool sincronizarIndiceDinamico,
  }) async {
    final agora = _relogioUtc();
    if (!forcar &&
        _proximaTentativaSincronizacaoEm != null &&
        agora.isBefore(_proximaTentativaSincronizacaoEm!)) {
      return false;
    }

    final syncDinamico = _syncDinamicoService;
    if (syncDinamico != null) {
      try {
        final ok = await _executarSincronizacaoAcoplada(
          syncDinamico: syncDinamico,
          forcar: forcar,
          idsPicosCatalogo: idsPicosCatalogo,
          sincronizarIndiceDinamico: sincronizarIndiceDinamico,
          agora: agora,
        );
        if (ok) {
          _proximaTentativaSincronizacaoEm = null;
        }
        return ok;
      } catch (e, st) {
        final espera = AppLogger.isFalhaConexaoOuTimeout(e)
            ? cooldownFalhaConectividade
            : cooldownFalhaServidor;
        _proximaTentativaSincronizacaoEm = agora.add(espera);
        AppLogger.instance.logFalhaSyncOuDownload(
          '[ServicoClimaAltimetria] Sincronização remota indisponível; mantendo cache local',
          error: e,
          stackTrace: st,
          fingerprint: AppLogger.gerarFingerprintFalhaSync(
            servico: 'servico-clima-altimetria',
            error: e,
          ),
        );
        return false;
      }
    }

    final precisaAltimetria = _altimetriaPorPico.isEmpty ||
        idsPicosCatalogo.any(
          (id) => id.isNotEmpty && !_altimetriaPorPico.containsKey(id),
        );
    if (!forcar &&
        !precisaAltimetria &&
        _ultimaSincronizacaoUtc != null &&
        agora.difference(_ultimaSincronizacaoUtc!) < ttlSincronizacao) {
      return false;
    }

    try {
      if (_descartado) return false;
      final resultado = await _fonteRemota.buscarSnapshotRemoto(
        incluirAltimetria: forcar || precisaAltimetria,
        etagAnterior: temSnapshotClima ? _etagIndiceDinamico : null,
      );
      if (_descartado) return false;

      if (resultado.naoModificado) {
        final geradoAtual = _geradoEmClimaUtc;
        if (geradoAtual == null) {
          throw StateError(
            'Resposta naoModificado sem snapshot climático prévio em memória.',
          );
        }
        final etagEfetivo = resultado.etag ?? _etagIndiceDinamico;
        final etagMudou = etagEfetivo != _etagIndiceDinamico;
        if (resultado.altimetriaAtualizada.isNotEmpty || etagMudou) {
          final altMesclada = _mesclarAltimetria(resultado.altimetriaAtualizada);
          final consolidado = SnapshotClimaAltimetria(
            geradoEm: geradoAtual,
            bolhasChuva: _bolhasBrutas,
            bolhasIncendio: _incendiosBrutos,
            chuva24hPorPico: _chuva24hPorPico,
            picosSobRadar: _picosSobRadar,
            altimetriaPorPico: altMesclada,
            saudeFontes: _saudeFontes,
            etagIndiceDinamico: etagEfetivo,
          );
          await _armazenamento.salvarSnapshot(consolidado);
          if (_descartado) return false;
          _aplicarSnapshotEmMemoria(consolidado);
        }
        _ultimaSincronizacaoUtc = agora;
        _proximaTentativaSincronizacaoEm = null;
        _registrarAlertaObservabilidadeSeDegradado(geradoAtual);
        await _sincronizarHistoricoSeNecessario(agora, forcar: forcar);
        if (_descartado) return false;
        notifyListeners();
        return true;
      }

      final remoto = resultado.snapshot!;
      final altMesclada = _mesclarAltimetria(remoto.altimetriaPorPico);
      final consolidado = SnapshotClimaAltimetria(
        geradoEm: remoto.geradoEm,
        bolhasChuva: remoto.bolhasChuva,
        bolhasIncendio: remoto.bolhasIncendio,
        chuva24hPorPico: remoto.chuva24hPorPico,
        picosSobRadar: remoto.picosSobRadar,
        altimetriaPorPico: altMesclada,
        saudeFontes: remoto.saudeFontes,
        etagIndiceDinamico: resultado.etag ?? remoto.etagIndiceDinamico,
      );

      await _armazenamento.salvarSnapshot(consolidado);
      if (_descartado) return false;
      _aplicarSnapshotEmMemoria(consolidado);
      _ultimaSincronizacaoUtc = agora;
      _proximaTentativaSincronizacaoEm = null;
      _registrarAlertaObservabilidadeSeDegradado(remoto.geradoEm);
      await _sincronizarHistoricoSeNecessario(agora, forcar: forcar);
      if (_descartado) return false;
      notifyListeners();
      return true;
    } catch (e, st) {
      final espera = AppLogger.isFalhaConexaoOuTimeout(e)
          ? cooldownFalhaConectividade
          : cooldownFalhaServidor;
      _proximaTentativaSincronizacaoEm = agora.add(espera);
      AppLogger.instance.logFalhaSyncOuDownload(
        '[ServicoClimaAltimetria] Sincronização remota indisponível; mantendo cache local',
        error: e,
        stackTrace: st,
        fingerprint: AppLogger.gerarFingerprintFalhaSync(
          servico: 'servico-clima-altimetria',
          error: e,
        ),
      );
      return false;
    }
  }

  Future<bool> _executarSincronizacaoAcoplada({
    required SyncDinamicoService syncDinamico,
    required bool forcar,
    required Iterable<String> idsPicosCatalogo,
    required bool sincronizarIndiceDinamico,
    required DateTime agora,
  }) async {
    await inicializar();
    if (_descartado) return false;

    final precisaAltimetria = _altimetriaPorPico.isEmpty ||
        idsPicosCatalogo.any(
          (id) => id.isNotEmpty && !_altimetriaPorPico.containsKey(id),
        );
    var sucessoDinamico = true;
    if (sincronizarIndiceDinamico) {
      final resDinamico = await syncDinamico.sincronizar(forcar: forcar);
      if (_descartado ||
          resDinamico.ignoradoPorRedeDesabilitada ||
          resDinamico.teveFalhaConectividade) {
        return false;
      }
      sucessoDinamico = resDinamico.sucesso;
    } else if (await syncDinamico.estaComRedeDesabilitada()) {
      return false;
    }

    if (forcar || precisaAltimetria) {
      final novaAlt = await _fonteRemota.buscarAltimetriaRemota();
      if (_descartado) return false;
      if (novaAlt.isNotEmpty) {
        final altMesclada = _mesclarAltimetria(novaAlt);
        _altimetriaPorPico
          ..clear()
          ..addAll(altMesclada);
        final geradoAtual = _geradoEmClimaUtc;
        if (geradoAtual != null) {
          final consolidado = SnapshotClimaAltimetria(
            geradoEm: geradoAtual,
            bolhasChuva: _bolhasBrutas,
            bolhasIncendio: _incendiosBrutos,
            chuva24hPorPico: _chuva24hPorPico,
            picosSobRadar: _picosSobRadar,
            altimetriaPorPico: altMesclada,
            saudeFontes: _saudeFontes,
            etagIndiceDinamico: _etagIndiceDinamico,
          );
          await _armazenamento.salvarSnapshot(consolidado);
          if (_descartado) return false;
        }
      }
    }

    await _sincronizarHistoricoSeNecessario(agora, forcar: forcar);
    if (_descartado) return false;
    if (sucessoDinamico) {
      _ultimaSincronizacaoUtc = agora;
    }
    notifyListeners();
    return sucessoDinamico;
  }

  Map<String, CotaAltimetricaPico> _mesclarAltimetria(
    Map<String, CotaAltimetricaPico> novaAltimetria,
  ) {
    final altMesclada = <String, CotaAltimetricaPico>{..._altimetriaPorPico};
    for (final entry in novaAltimetria.entries) {
      altMesclada[entry.key] = entry.value.preservandoGradeSeAusente(
        _altimetriaPorPico[entry.key],
      );
    }
    return altMesclada;
  }

  void _registrarAlertaObservabilidadeSeDegradado(DateTime geradoEmUtc) {
    final obs = observabilidadeMapa;
    if (obs != null && obs.possuiAlertaDegradacao) {
      AppLogger.instance.logAviso(
        '[ServicoClimaAltimetria] Observabilidade degradada no snapshot ${geradoEmUtc.toIso8601String()} '
        '(radarIndisponivel=${obs.radarIndisponivel}, idadeMin=${obs.idadeDados.inMinutes}).',
        origem: 'clima',
        acao: 'observabilidade_degradada',
      );
    }
  }

  /// Atualiza o histórico de chuva observada quando o TTL de 6 h expira, persistindo-o para uso
  /// offline. Falhas são reportadas (offline vira apenas breadcrumb) com cooldown diferenciado
  /// (`30 s` conectividade / `5 min` erro definitivo) e preservam o cache anterior.
  Future<void> _sincronizarHistoricoSeNecessario(
    DateTime agoraUtc, {
    bool forcar = false,
  }) async {
    if (!forcar &&
        _proximaTentativaHistoricoEm != null &&
        agoraUtc.isBefore(_proximaTentativaHistoricoEm!)) {
      return;
    }
    final ultima = _historicoAtualizadoEmUtc;
    if (ultima != null && agoraUtc.difference(ultima) < ttlHistoricoChuva) {
      return;
    }
    try {
      final local = _relogioLocal();
      final registros = await _fonteRemota.buscarHistoricoChuva(
        dataMinima: DateTime(local.year, local.month, local.day)
            .subtract(const Duration(days: ProjetorHistoricoChuvaPico.totalDias)),
      );
      if (_descartado) return;
      final historico = HistoricoChuvaSincronizado(
        registros: registros,
        atualizadoEm: agoraUtc,
      );
      await _armazenamento.salvarHistoricoChuva(historico);
      _aplicarHistoricoEmMemoria(historico);
      _proximaTentativaHistoricoEm = null;
    } catch (e, st) {
      final espera = AppLogger.isFalhaConexaoOuTimeout(e)
          ? cooldownFalhaConectividade
          : cooldownFalhaServidor;
      _proximaTentativaHistoricoEm = agoraUtc.add(espera);
      AppLogger.instance.logFalhaSyncOuDownload(
        '[ServicoClimaAltimetria] Falha ao sincronizar o histórico de chuva observada',
        error: e,
        stackTrace: st,
        fingerprint: AppLogger.gerarFingerprintFalhaSync(
          servico: 'servico-clima-historico',
          error: e,
        ),
      );
    }
  }

  void _aplicarHistoricoEmMemoria(HistoricoChuvaSincronizado historico) {
    final porPico = <String, List<RegistroHistoricoChuvaPico>>{};
    for (final r in historico.registros) {
      (porPico[r.picoId] ??= []).add(r);
    }
    _historicoPorPico = porPico;
    _historicoAtualizadoEmUtc = historico.atualizadoEm;
  }

  void _aplicarSnapshotEmMemoria(SnapshotClimaAltimetria snap) {
    _altimetriaPorPico.addAll(snap.altimetriaPorPico);
    _aplicarClimaDinamicoEmMemoria(snap);
  }

  void _aplicarClimaDinamicoEmMemoria(SnapshotClimaAltimetria snap) {
    _chuva24hPorPico = snap.chuva24hPorPico;
    _picosSobRadar = snap.picosSobRadar;
    _bolhasBrutas = snap.bolhasChuva;
    _incendiosBrutos = snap.bolhasIncendio;
    _saudeFontes = snap.saudeFontes;
    _geradoEmClimaUtc = snap.geradoEm;
    _etagIndiceDinamico = snap.etagIndiceDinamico;
  }

  /// Diagnóstico atual da idade do snapshot e saúde do radar Doppler (ou `null` antes do primeiro carregamento).
  EstadoObservabilidadeClimaMapa? get observabilidadeMapa {
    final gerado = _geradoEmClimaUtc;
    if (gerado == null) return null;
    return EstadoObservabilidadeClimaMapa.avaliar(
      geradoEmUtc: gerado,
      agoraUtc: _relogioUtc(),
      saudeFontes: _saudeFontes,
    );
  }

  /// Retorna a altitude máxima do maciço em metros (ou `null` quando desconhecida).
  int? obterAltitudePico(String idSlug) =>
      _altimetriaPorPico[idSlug]?.altitudePicoMetros;

  /// Retorna a cota completa (`base` e `pico`) para escalonamento do relevo 3D no `LOD 3`.
  CotaAltimetricaPico? obterCotaAltimetrica(String idSlug) =>
      _altimetriaPorPico[idSlug];

  /// Estado vigente de umidade de [idSlug] na data civil local do dispositivo, derivado somente
  /// de dados observados (histórico medido, acumulado de 24 h e célula de radar).
  EstadoUmidadePico obterUmidadePico(String idSlug) {
    return CalculadoraUmidadePico.avaliarUmidadeObservada(
      registros: _historicoPorPico[idSlug] ?? const [],
      chuva24h: _chuva24hPorPico[idSlug],
      sobRadar: _picosSobRadar.contains(idSlug),
      dataReferencia: _relogioLocal(),
    );
  }

  /// Resumo dos últimos 14 dias de chuva medida de [idSlug] para o gráfico do cartão do pico.
  ResumoHistoricoChuvaPico obterResumoHistoricoChuva(String idSlug) {
    return ProjetorHistoricoChuvaPico.projetar(
      registros: _historicoPorPico[idSlug] ?? const [],
      chuva24h: _chuva24hPorPico[idSlug],
      hoje: _relogioLocal(),
      atualizadoEm: _historicoAtualizadoEmUtc,
    );
  }

  /// Lista de tempestades ao vivo vigentes para pintura animada nos `LODs 0–3`.
  List<BolhaAtivaRenderizavel> get bolhasAtivas {
    final gerado = _geradoEmClimaUtc;
    if (gerado == null || _bolhasBrutas.isEmpty) return const [];
    return CalculadoraUmidadePico.filtrarBolhasAtivas(
      bolhas: _bolhasBrutas,
      geradoEm: gerado,
      dataReferencia: _relogioUtc(),
    );
  }

  /// Lista de zonas de incêndio florestal vigentes (NASA FIRMS / INPE VIIRS-MODIS) nas últimas 24h.
  List<BolhaIncendioAtivaRenderizavel> get bolhasIncendioAtivas {
    final gerado = _geradoEmClimaUtc;
    if (gerado == null || _incendiosBrutos.isEmpty) return const [];
    return CalculadoraUmidadePico.filtrarIncendiosAtivos(
      incendios: _incendiosBrutos,
      geradoEm: gerado,
      dataReferencia: _relogioUtc(),
    );
  }
}
