// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../aresta_api/openapi/generated/dart/clima_dinamico.dart';
import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../../constants/constantes_rede.dart';
import '../clima/decodificador_comunidade_dinamica.dart';
import '../clima/decodificador_indice_dinamico.dart';
import '../firebase/app_logger.dart';
import 'armazem_artefato_sha256.dart';
import 'buscador_indice_etag.dart';
import 'gerenciador_artefatos_dinamicos_pico.dart';
import 'sync_armazenamento.dart';

/// Resultado estruturado de uma rodada de sincronização de `dinamico.arestaclimb.com`.
class ResultadoSyncDinamico {
  final bool sucesso;
  final bool indiceAtualizado;
  final bool ignoradoPorTtl;
  final bool ignoradoPorRedeDesabilitada;
  final int artefatosAtualizados;
  final int artefatosComFalha;
  final bool teveFalhaConectividade;

  const ResultadoSyncDinamico({
    required this.sucesso,
    this.indiceAtualizado = false,
    this.ignoradoPorTtl = false,
    this.ignoradoPorRedeDesabilitada = false,
    this.artefatosAtualizados = 0,
    this.artefatosComFalha = 0,
    this.teveFalhaConectividade = false,
  });
}

/// Contrato de leitura da camada comunitária aberta (`ComunidadePico`) em borda.
abstract interface class LeitorComunidadeDinamica implements Listenable {
  IndiceDinamico? get indiceAtual;
  Future<ComunidadePico?> obterComunidadePico(String picoId);
}

/// Orquestrador independente dos dados dinâmicos servidos em `dinamico.arestaclimb.com`.
class SyncDinamicoService extends ChangeNotifier
    implements LeitorComunidadeDinamica {
  static const Duration intervaloPadrao = Duration(minutes: 10);
  static const Duration cooldownFalhaConectividade = Duration(seconds: 30);
  static const Duration cooldownFalhaServidor = Duration(minutes: 5);
  static const Set<TipoArtefatoDinamico_Enum> tiposSuportados =
      GerenciadorArtefatosDinamicosPico.tiposSuportados;

  final Uri _uriBase;
  final BuscadorIndiceEtag _buscadorIndice;
  final SyncStorage _storage;
  final Future<Directory> Function() _obterDiretorioDocumentos;
  final DateTime Function() _relogio;
  final Duration _intervaloSincronizacao;
  final Future<bool> Function()? _redeDesabilitada;
  late final GerenciadorArtefatosDinamicosPico _gerenciadorArtefatos;

  IndiceDinamico? _indiceAtual;
  String? _etagAtual;
  Map<String, ResumoDinamicoPico> _resumosPorPico = const {};
  Map<int, MetadadoShardConsenso> _shardsConsensoPorId = const {};
  Map<String, ResumoConsensoPicoMapa> _consensosPorUid = const {};
  DateTime? _ultimaSincronizacaoEm;
  DateTime? _proximaTentativaAposFalhaEm;
  bool _ultimaFalhaFoiConectividade = false;
  Future<void>? _inicializacaoEmVoo;
  bool _inicializado = false;
  Future<ResultadoSyncDinamico>? _sincronizacaoEmVoo;
  bool _emVooEhForcado = false;
  Completer<ResultadoSyncDinamico>? _completerForcadaPendente;
  Timer? _timerPeriodico;
  bool _descartado = false;

  SyncDinamicoService({
    Uri? uriBase,
    BuscadorIndiceEtag? buscadorIndice,
    ArmazemArtefatoSha256? armazemArtefato,
    SyncStorage? storage,
    Future<Directory> Function()? obterDiretorioDocumentos,
    Future<Directory> Function()? obterDiretorioTemporario,
    DateTime Function()? relogio,
    Duration intervaloSincronizacao = intervaloPadrao,
    Future<bool> Function()? redeDesabilitada,
    FutureOr<String?> Function(String picoId)? resolverCroquiUidPorPicoId,
  }) : _uriBase = uriBase ?? Uri.parse(NetworkConstants.urlPadraoClimaDinamico),
       _buscadorIndice = buscadorIndice ?? BuscadorIndiceEtag(),
       _storage = storage ?? const SyncStorage(),
       _obterDiretorioDocumentos =
           obterDiretorioDocumentos ?? getApplicationDocumentsDirectory,
       _relogio = relogio ?? (() => DateTime.now().toUtc()),
       _intervaloSincronizacao = intervaloSincronizacao,
       _redeDesabilitada = redeDesabilitada {
    _gerenciadorArtefatos = GerenciadorArtefatosDinamicosPico(
      uriBase: _uriBase,
      armazemArtefato: armazemArtefato ?? ArmazemArtefatoSha256(),
      storage: _storage,
      obterDiretorioDocumentos: _obterDiretorioDocumentos,
      obterDiretorioTemporario:
          obterDiretorioTemporario ?? getTemporaryDirectory,
      resolverCroquiUidPorPicoId: resolverCroquiUidPorPicoId,
    );
  }

  @override
  IndiceDinamico? get indiceAtual => _indiceAtual;
  String? get etagAtual => _etagAtual;
  Map<String, ResumoDinamicoPico> get resumosPorPico => _resumosPorPico;
  Map<int, MetadadoShardConsenso> get shardsConsensoPorId =>
      _shardsConsensoPorId;
  Map<String, ResumoConsensoPicoMapa> get consensosPorUid => _consensosPorUid;
  DateTime? get ultimaSincronizacaoEm => _ultimaSincronizacaoEm;
  bool get sincronizando => _sincronizacaoEmVoo != null;
  Uri get uriBase => _uriBase;

  static Uri resolverUriArtefatoSegura(Uri uriBase, String caminhoRelativo) =>
      GerenciadorArtefatosDinamicosPico.resolverUriArtefatoSegura(
        uriBase,
        caminhoRelativo,
      );

  Future<void> inicializar() {
    if (_inicializado) return Future<void>.value();
    _inicializacaoEmVoo ??= _executarInicializacao().whenComplete(() {
      _inicializacaoEmVoo = null;
    });
    return _inicializacaoEmVoo!;
  }

  Future<void> _executarInicializacao() async {
    try {
      final caminhoIndice = await _caminhoIndiceLocal();
      final arquivo = File(caminhoIndice);
      if (await arquivo.exists()) {
        final bytes = await arquivo.readAsBytes();
        final etag = await _storage.readETag('$caminhoIndice.etag');
        final indice =
            await DecodificadorIndiceDinamico.decodificarIndiceEmSegundoPlano(
              bytes,
            );
        _definirIndiceAtual(indice, etag: etag);
        _notificarSeAtivo();
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[SyncDinamicoService] Índice dinâmico local inválido em disco; ignorando até próxima sincronização',
        error: e,
        stackTrace: stackTrace,
      );
    } finally {
      _inicializado = true;
    }
  }

  Future<bool> estaComRedeDesabilitada() async =>
      await _redeDesabilitada?.call() ?? false;

  Future<ResultadoSyncDinamico> sincronizar({bool forcar = false}) =>
      _sincronizarInterno(forcar: forcar, respeitarTtl: !forcar);

  Future<ResultadoSyncDinamico> _sincronizarInterno({
    required bool forcar,
    required bool respeitarTtl,
  }) async {
    if (await estaComRedeDesabilitada()) {
      return const ResultadoSyncDinamico(
        sucesso: false,
        ignoradoPorRedeDesabilitada: true,
      );
    }
    if (_descartado) {
      return const ResultadoSyncDinamico(sucesso: false);
    }

    if (_sincronizacaoEmVoo != null) {
      if (forcar && !_emVooEhForcado) {
        _completerForcadaPendente ??= Completer<ResultadoSyncDinamico>();
        return _completerForcadaPendente!.future;
      }
      return _sincronizacaoEmVoo!;
    }

    if (respeitarTtl &&
        _proximaTentativaAposFalhaEm != null &&
        _relogio().isBefore(_proximaTentativaAposFalhaEm!)) {
      return ResultadoSyncDinamico(
        sucesso: false,
        ignoradoPorTtl: true,
        teveFalhaConectividade: _ultimaFalhaFoiConectividade,
      );
    }

    if (respeitarTtl &&
        _indiceAtual != null &&
        _ultimaSincronizacaoEm != null &&
        _relogio().difference(_ultimaSincronizacaoEm!) <
            _intervaloSincronizacao) {
      return const ResultadoSyncDinamico(sucesso: true, ignoradoPorTtl: true);
    }

    return _iniciarCiclo(forcar: forcar);
  }

  Future<ResultadoSyncDinamico> _iniciarCiclo({required bool forcar}) {
    _emVooEhForcado = forcar;
    late final Future<ResultadoSyncDinamico> ciclo;
    ciclo = _executarCicloCompleto(forcar: forcar).whenComplete(() {
      if (!identical(_sincronizacaoEmVoo, ciclo)) return;
      final pendente = _completerForcadaPendente;
      _completerForcadaPendente = null;
      if (pendente != null && !_descartado) {
        final proximo = _iniciarCiclo(forcar: true);
        unawaited(
          proximo.then(pendente.complete, onError: pendente.completeError),
        );
      } else {
        _sincronizacaoEmVoo = null;
        _emVooEhForcado = false;
      }
    });
    _sincronizacaoEmVoo = ciclo;
    return ciclo;
  }

  Future<ResultadoSyncDinamico> _executarCicloCompleto({
    required bool forcar,
  }) async {
    await inicializar();

    var rodada = await _executarRodada(forcar: forcar, bypassSemEtag: false);
    if (rodada.teveDivergenciaIntegridade) {
      rodada = await _executarRodada(forcar: true, bypassSemEtag: true);
      if (rodada.teveDivergenciaIntegridade) {
        AppLogger.instance.logError(
          '[SyncDinamicoService] Divergência de integridade persistente após bypass de cache '
          '(artefatosComFalha=${rodada.resultado.artefatosComFalha}).',
          stackTrace: StackTrace.current,
          fingerprint: const <String>[
            'sync-dinamico',
            'divergencia-integridade-pos-bypass',
          ],
        );
      }
    }

    if (rodada.resultado.sucesso && rodada.resultado.artefatosComFalha == 0) {
      _ultimaSincronizacaoEm = _relogio();
      _proximaTentativaAposFalhaEm = null;
      _ultimaFalhaFoiConectividade = false;
    } else {
      _ultimaFalhaFoiConectividade = rodada.resultado.teveFalhaConectividade;
      final espera = _ultimaFalhaFoiConectividade
          ? cooldownFalhaConectividade
          : cooldownFalhaServidor;
      _proximaTentativaAposFalhaEm = _relogio().add(espera);
    }
    return rodada.resultado;
  }

  Future<({ResultadoSyncDinamico resultado, bool teveDivergenciaIntegridade})>
  _executarRodada({required bool forcar, required bool bypassSemEtag}) async {
    final caminhoIndice = await _caminhoIndiceLocal();
    final caminhoEtag = '$caminhoIndice.etag';
    final etagLocal = (bypassSemEtag || _indiceAtual == null)
        ? null
        : await _storage.readETag(caminhoEtag);
    final uriIndice = _uriBase.resolve(rotaObterIndiceDinamico);

    final busca = await _buscadorIndice.buscarBinarioComEtag(
      uriIndice,
      etagLocal: etagLocal,
      forceBypassCache: forcar || bypassSemEtag,
      tratarErrosComoExperimental: false,
      rejeitar304SemEtag: true,
    );

    var indiceAtualizado = false;
    switch (busca) {
      case IndiceEtagOffline():
        return (
          resultado: const ResultadoSyncDinamico(
            sucesso: false,
            teveFalhaConectividade: true,
          ),
          teveDivergenciaIntegridade: false,
        );
      case IndiceEtagErroServidor():
        return (
          resultado: const ResultadoSyncDinamico(sucesso: false),
          teveDivergenciaIntegridade: false,
        );
      case IndiceEtagNaoModificado(:final etagEfetivo):
        if (etagEfetivo != null && etagEfetivo != etagLocal) {
          await _storage.writeETag(caminhoEtag, etagEfetivo);
          _etagAtual = etagEfetivo;
        }
      case IndiceEtagAtualizado(:final bytes, :final novoEtag):
        try {
          final indice =
              await DecodificadorIndiceDinamico.decodificarIndiceEmSegundoPlano(
                bytes,
              );
          await _storage.writeLocalIndice(caminhoIndice, bytes);
          if (novoEtag != null) {
            await _storage.writeETag(caminhoEtag, novoEtag);
          } else {
            await _storage.deleteETag(caminhoEtag);
          }
          _definirIndiceAtual(indice, etag: novoEtag);
          _gerenciadorArtefatos.invalidarCacheRamObsoleto(
            _resumosPorPico,
            shardsConsensoPorId: _shardsConsensoPorId,
          );
          _notificarSeAtivo();
          indiceAtualizado = true;
        } catch (e, stackTrace) {
          AppLogger.instance.logError(
            '[SyncDinamicoService] Payload de v1/indice.binarypb rejeitado pela validação Fail-Fast',
            error: e,
            stackTrace: stackTrace,
            fingerprint: AppLogger.gerarFingerprintFalhaSync(
              servico: 'sync-dinamico',
              error: e,
              uri: uriIndice,
            ),
          );
          return (
            resultado: const ResultadoSyncDinamico(sucesso: false),
            teveDivergenciaIntegridade: false,
          );
        }
    }

    final lote = await _gerenciadorArtefatos.sincronizarArtefatosPicosOficiais(
      indiceAtual: _indiceAtual,
      resumosPorPico: _resumosPorPico,
      shardsConsensoPorId: _shardsConsensoPorId,
      consensosPorUid: _consensosPorUid,
    );
    return (
      resultado: ResultadoSyncDinamico(
        sucesso: lote.falhas.isEmpty,
        indiceAtualizado: indiceAtualizado,
        artefatosAtualizados: lote.atualizados.length,
        artefatosComFalha: lote.falhas.length,
        teveFalhaConectividade: lote.teveFalhaConectividade,
      ),
      teveDivergenciaIntegridade: lote.teveDivergenciaIntegridade,
    );
  }

  Future<bool> garantirArtefatosOfflinePico(
    String picoId, {
    String? croquiUid,
  }) async {
    DecodificadorIndiceDinamico.validarPicoId(picoId);
    await inicializar();
    if (_indiceAtual == null) {
      await sincronizar();
    }
    if (_indiceAtual == null) return false;
    return _gerenciadorArtefatos.garantirArtefatosOfflinePico(
      picoId: picoId,
      croquiUid: croquiUid,
      resumosPorPico: _resumosPorPico,
      shardsConsensoPorId: _shardsConsensoPorId,
      consensosPorUid: _consensosPorUid,
    );
  }

  Future<void> removerArtefatosOfflinePico(String picoId) async {
    DecodificadorIndiceDinamico.validarPicoId(picoId);
    await inicializar();
    await _gerenciadorArtefatos.removerArtefatosOfflinePico(
      picoId,
      indiceAtual: _indiceAtual,
      consensosPorUid: _consensosPorUid,
    );
  }

  Future<ResultadoLeituraArtefato?> obterArtefatoPico(
    String picoId,
    TipoArtefatoDinamico_Enum tipo, {
    FutureOr<void> Function(Uint8List bytes)? validarBytes,
  }) async {
    DecodificadorIndiceDinamico.validarPicoId(picoId);
    if (!tiposSuportados.contains(tipo)) {
      throw ArgumentError.value(
        tipo,
        'tipo',
        'TipoArtefatoDinamico não suportado por esta versão do aplicativo.',
      );
    }
    await inicializar();
    return _gerenciadorArtefatos.obterArtefatoPico(
      picoId: picoId,
      tipo: tipo,
      indiceAtual: _indiceAtual,
      resumosPorPico: _resumosPorPico,
      validarBytes: validarBytes,
    );
  }

  /// Lê e decodifica o [ConsensoClimaPico] do pico identificado por [croquiUid] (NanoID 14c)
  /// na hierarquia de 4 camadas (`RAM -> offline -> temp_cache -> CDN -> salva-vidas`).
  Future<ConsensoClimaPico?> obterConsensoPico(String croquiUid) async {
    DecodificadorComunidadeDinamica.validarUidNanoId(
      croquiUid,
      'obterConsensoPico.croquiUid',
    );
    await inicializar();
    return _gerenciadorArtefatos.obterConsensoPico(
      croquiUid: croquiUid,
      indiceAtual: _indiceAtual,
      shardsConsensoPorId: _shardsConsensoPorId,
      consensosPorUid: _consensosPorUid,
    );
  }

  @override
  Future<ComunidadePico?> obterComunidadePico(String picoId) async {
    DecodificadorIndiceDinamico.validarPicoId(picoId);
    await inicializar();
    return _gerenciadorArtefatos.obterComunidadePico(
      picoId: picoId,
      indiceAtual: _indiceAtual,
      resumosPorPico: _resumosPorPico,
    );
  }

  void iniciarAgendamentoPeriodico() {
    pararAgendamentoPeriodico();
    if (_descartado) return;
    _timerPeriodico = Timer.periodic(_intervaloSincronizacao, (_) {
      AppLogger.instance.supervisionar(
        _sincronizarInterno(forcar: false, respeitarTtl: false),
        '[SyncDinamicoService] Falha na rodada periódica de sincronização dinâmica',
        classificarRede: true,
      );
    });
  }

  void pararAgendamentoPeriodico() {
    _timerPeriodico?.cancel();
    _timerPeriodico = null;
  }

  void aoRetornarAoPrimeiroPlano() {
    iniciarAgendamentoPeriodico();
    AppLogger.instance.supervisionar(
      sincronizar(),
      '[SyncDinamicoService] Falha ao sincronizar no retorno ao primeiro plano',
      classificarRede: true,
    );
  }

  @override
  void dispose() {
    _descartado = true;
    pararAgendamentoPeriodico();
    final pendente = _completerForcadaPendente;
    _completerForcadaPendente = null;
    if (pendente != null && !pendente.isCompleted) {
      pendente.complete(const ResultadoSyncDinamico(sucesso: false));
    }
    super.dispose();
  }

  Future<String> _caminhoIndiceLocal() async {
    final dirDocs = await _obterDiretorioDocumentos();
    return '${dirDocs.path}/dinamico/indice.binarypb';
  }

  void _definirIndiceAtual(IndiceDinamico indice, {required String? etag}) {
    _indiceAtual = indice;
    _etagAtual = etag;
    _resumosPorPico = Map<String, ResumoDinamicoPico>.unmodifiable({
      for (final resumo in indice.resumosPicos) resumo.picoId: resumo,
    });
    _shardsConsensoPorId = Map<int, MetadadoShardConsenso>.unmodifiable({
      for (final shard in indice.shardsConsenso) shard.shardId: shard,
    });
    _consensosPorUid = Map<String, ResumoConsensoPicoMapa>.unmodifiable({
      for (final consenso in indice.consensosPicos)
        consenso.croquiUid: consenso,
    });
  }

  void _notificarSeAtivo() {
    if (!_descartado) {
      notifyListeners();
    }
  }
}
