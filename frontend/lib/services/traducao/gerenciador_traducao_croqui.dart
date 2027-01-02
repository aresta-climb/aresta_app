// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/traducao_croqui.dart';
import '../firebase/app_logger.dart';
import '../http/servico_croqui_online.dart';

/// Resolvedor assíncrono que retorna o diretório local de um croqui baixado offline (ou `null`).
typedef ResolvedorDiretorioOffline = Future<String?> Function(String picoId);

/// Resolvedor síncrono que retorna a URL remota do diretório do croqui para carregamento online (ou `null`).
typedef ResolvedorUrlDiretorioOnline = String? Function(String picoId);

/// Orquestra o carregamento, cache em memória, troca reativa de idioma e toggle `exibirOriginal`
/// dos pacotes `PacoteTraducaoCroqui` tanto para croquis offline quanto para sessões online.
///
/// Toda leitura de disco, validação SHA-256 e desserialização Protobuf é executada fora do
/// UI Isolate via [Isolate.run], emitindo atualizações atômicas nos [ValueNotifier]s por pico.
class GerenciadorTraducaoCroqui {
  final String Function() _obterIdiomaAtivo;
  final Listenable? _notificadorIdioma;
  final ResolvedorDiretorioOffline _resolverDiretorioOffline;
  final ResolvedorUrlDiretorioOnline _resolverUrlDiretorioOnline;
  final ServicoCroquiOnline? _servicoCroquiOnline;

  final Map<String, _NotificadorEstadoTraducao> _estadosPorPico = {};
  final Map<String, Croqui> _croquisRegistrados = {};
  final Map<String, int> _geracaoPorPico = {};
  final Map<String, String> _chaveCarregadaPorPico = {};

  bool _descartado = false;

  GerenciadorTraducaoCroqui({
    required String Function() obterIdiomaAtivo,
    Listenable? notificadorIdioma,
    required ResolvedorDiretorioOffline resolverDiretorioOffline,
    required ResolvedorUrlDiretorioOnline resolverUrlDiretorioOnline,
    ServicoCroquiOnline? servicoCroquiOnline,
  })  : _obterIdiomaAtivo = obterIdiomaAtivo,
        _notificadorIdioma = notificadorIdioma,
        _resolverDiretorioOffline = resolverDiretorioOffline,
        _resolverUrlDiretorioOnline = resolverUrlDiretorioOnline,
        _servicoCroquiOnline = servicoCroquiOnline {
    _notificadorIdioma?.addListener(_aoTrocarIdiomaGlobal);
  }

  /// Tag BCP 47 canônica do idioma ativo (ex.: `'pt-BR'`, `'en'`, `'ja'`).
  String get idiomaAtivo =>
      ResolvedorTraducaoCroqui.normalizarCodigoIdioma(_obterIdiomaAtivo());

  /// Obtém (ou cria) o [ValueListenable] reativo de tradução para [picoId].
  ValueNotifier<EstadoTraducaoCroqui> obterNotificador(
    String picoId, {
    Croqui? croqui,
  }) {
    final existente = _estadosPorPico[picoId];
    if (existente != null) return existente;
    final idiomaOrig = croqui?.idiomaOriginal ?? 'pt-BR';
    final novo = _NotificadorEstadoTraducao(
      EstadoTraducaoCroqui.inicial(
        idiomaOriginal: idiomaOrig,
        idiomaAtivo: idiomaAtivo,
      ),
    );
    _estadosPorPico[picoId] = novo;
    return novo;
  }

  /// Retorna o estado atual de tradução de [picoId] (ou neutro quando ainda não carregado).
  EstadoTraducaoCroqui obterEstado(String picoId, {Croqui? croqui}) {
    return obterNotificador(picoId, croqui: croqui).value;
  }

  /// Alterna instantaneamente a flag local `exibirOriginal` da sessão de [picoId]
  /// sem qualquer I/O de disco ou rede.
  void alternarExibirOriginal(String picoId) {
    final notificador = _estadosPorPico[picoId];
    if (notificador == null) return;
    notificador.value = notificador.value.copiarCom(
      exibirOriginal: !notificador.value.exibirOriginal,
    );
  }

  /// Garante que o pacote de tradução do idioma ativo está carregado para [picoId]/[croqui].
  ///
  /// Executa leitura de disco + SHA-256 + parse Protobuf em [Isolate.run] quando offline,
  /// ou download sob demanda via [ServicoCroquiOnline.carregarPacoteTraducaoRemoto] quando online.
  /// Qualquer corrupção de arquivo, divergência SHA-256 ou falha inesperada é reportada ao Sentry
  /// via [AppLogger] seguindo com fallback explícito para `idioma_original`.
  Future<EstadoTraducaoCroqui> garantirCarregado(
    String picoId,
    Croqui croqui, {
    bool forcarRecarga = false,
  }) async {
    _croquisRegistrados[picoId] = croqui;
    final notificador = obterNotificador(picoId, croqui: croqui);
    final alvo = idiomaAtivo;
    final original =
        ResolvedorTraducaoCroqui.normalizarCodigoIdioma(croqui.idiomaOriginal);
    final localizado =
        ResolvedorTraducaoCroqui.localizarPacoteDisponivel(croqui, alvo);
    final idiomaArquivo = localizado?.idiomaResolvido ?? alvo;
    final entrada = localizado?.entrada;
    final checksumEsperado = entrada?.checksumSha256.trim() ?? '';
    final chave = '$idiomaArquivo::$original::$checksumEsperado';

    if (!forcarRecarga &&
        _chaveCarregadaPorPico[picoId] == chave &&
        !notificador.value.carregando) {
      return notificador.value;
    }

    final geracao = (_geracaoPorPico[picoId] ?? 0) + 1;
    _geracaoPorPico[picoId] = geracao;

    if (ResolvedorTraducaoCroqui.idiomasEquivalentes(alvo, original) ||
        entrada == null ||
        checksumEsperado.isEmpty) {
      final semTraducao = EstadoTraducaoCroqui(
        resolvedor: ResolvedorTraducaoCroqui.semTraducao(
          idiomaOriginal: original,
          idiomaAtivo: alvo,
        ),
        exibirOriginal: false,
        carregando: false,
      );
      _chaveCarregadaPorPico[picoId] = chave;
      notificador.value = semTraducao;
      return semTraducao;
    }

    notificador.value = notificador.value.copiarCom(carregando: true);

    Uint8List? bytesPacote;
    final dirOffline = await _resolverDiretorioOffline(picoId);
    if (dirOffline != null && dirOffline.isNotEmpty) {
      bytesPacote = await _lerEValidarOfflineEmIsolate(
        caminhoArquivo: '$dirOffline/traducoes/$idiomaArquivo.binarypb',
        checksumEsperado: checksumEsperado,
        picoId: picoId,
        idioma: idiomaArquivo,
      );
    } else if (_servicoCroquiOnline != null) {
      final urlDir = _resolverUrlDiretorioOnline(picoId);
      if (urlDir != null && urlDir.isNotEmpty) {
        bytesPacote = await _servicoCroquiOnline.carregarPacoteTraducaoRemoto(
          urlDiretorioCroqui: urlDir,
          picoId: picoId,
          croqui: croqui,
          idioma: idiomaArquivo,
        );
      }
    }

    ResolvedorTraducaoCroqui resolvedor;
    if (bytesPacote != null && bytesPacote.isNotEmpty) {
      try {
        resolvedor = await ResolvedorTraducaoCroqui.deBytesEmIsolate(
          bytesPacote,
          idiomaOriginalFallback: original,
          idiomaAtivoFallback: alvo,
        );
      } catch (e, stackTrace) {
        AppLogger.instance.logError(
          '[GerenciadorTraducaoCroqui] Pacote Protobuf de tradução corrompido '
          '(picoId=$picoId, idioma=$alvo, checksum=$checksumEsperado)',
          error: e,
          stackTrace: stackTrace,
        );
        resolvedor = ResolvedorTraducaoCroqui.semTraducao(
          idiomaOriginal: original,
          idiomaAtivo: alvo,
        );
      }
    } else {
      resolvedor = ResolvedorTraducaoCroqui.semTraducao(
        idiomaOriginal: original,
        idiomaAtivo: alvo,
      );
    }

    if (_descartado || _geracaoPorPico[picoId] != geracao) {
      return notificador.value;
    }

    final estadoFinal = EstadoTraducaoCroqui(
      resolvedor: resolvedor,
      exibirOriginal: false,
      carregando: false,
    );
    _chaveCarregadaPorPico[picoId] = chave;
    notificador.value = estadoFinal;
    return estadoFinal;
  }

  /// Invalida o cache em memória de [picoId] (ex.: após atualização ETag ou novo download offline).
  void invalidarPico(String picoId) {
    _chaveCarregadaPorPico.remove(picoId);
    final croqui = _croquisRegistrados[picoId];
    if (croqui != null && !_descartado) {
      unawaited(garantirCarregado(picoId, croqui, forcarRecarga: true));
    }
  }

  /// Remove passivamente o cache em memória de [picoId] após exclusão do croqui offline,
  /// sem disparar recarga em [Isolate.run] nem requisições HTTP online.
  void removerCachePico(String picoId) {
    _chaveCarregadaPorPico.remove(picoId);
    _croquisRegistrados.remove(picoId);
    _geracaoPorPico[picoId] = (_geracaoPorPico[picoId] ?? 0) + 1;
    final notificador = _estadosPorPico[picoId];
    if (notificador == null) return;
    if (notificador.possuiOuvintes) {
      notificador.value = EstadoTraducaoCroqui.inicial(
        idiomaOriginal: notificador.value.resolvedor.idiomaOriginal,
        idiomaAtivo: idiomaAtivo,
      );
    } else {
      _estadosPorPico.remove(picoId);
      notificador.dispose();
    }
  }

  /// Limpa todas as traduções em cache em memória (ex.: troca de modo experimental/produção).
  void limparTudo() {
    _chaveCarregadaPorPico.clear();
    _croquisRegistrados.clear();
    _geracaoPorPico.clear();
    for (final entry in _estadosPorPico.entries) {
      entry.value.value = EstadoTraducaoCroqui.inicial(
        idiomaOriginal: entry.value.value.resolvedor.idiomaOriginal,
        idiomaAtivo: idiomaAtivo,
      );
    }
  }

  /// Libera listeners registrados pelo gerenciador.
  void dispose() {
    _descartado = true;
    _notificadorIdioma?.removeListener(_aoTrocarIdiomaGlobal);
    for (final notificador in _estadosPorPico.values) {
      notificador.dispose();
    }
    _estadosPorPico.clear();
    _croquisRegistrados.clear();
    _chaveCarregadaPorPico.clear();
  }

  void _aoTrocarIdiomaGlobal() {
    if (_descartado) return;
    for (final entrada in _croquisRegistrados.entries.toList()) {
      unawaited(
        garantirCarregado(entrada.key, entrada.value, forcarRecarga: true),
      );
    }
  }

  static Future<Uint8List?> _lerEValidarOfflineEmIsolate({
    required String caminhoArquivo,
    required String checksumEsperado,
    required String picoId,
    required String idioma,
  }) async {
    final resultado = await Isolate.run<({Uint8List? bytes, String? hashReal})>(
      () {
        final arq = File(caminhoArquivo);
        if (!arq.existsSync()) return (bytes: null, hashReal: null);
        final bytes = arq.readAsBytesSync();
        final hashReal = sha256.convert(bytes).toString();
        return (bytes: bytes, hashReal: hashReal);
      },
    );
    if (resultado.bytes == null) return null;
    if (resultado.hashReal != checksumEsperado) {
      AppLogger.instance.logError(
        '[GerenciadorTraducaoCroqui] Divergência SHA-256 em tradução offline '
        '(picoId=$picoId, idioma=$idioma, esperado=$checksumEsperado, real=${resultado.hashReal})',
        error: StateError(
          'SHA-256 inválido em $caminhoArquivo ($picoId)',
        ),
        stackTrace: StackTrace.current,
      );
      return null;
    }
    return resultado.bytes;
  }
}

class _NotificadorEstadoTraducao extends ValueNotifier<EstadoTraducaoCroqui> {
  _NotificadorEstadoTraducao(super.value);

  bool get possuiOuvintes => hasListeners;
}
