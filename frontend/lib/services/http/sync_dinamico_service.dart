// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../aresta_api/openapi/generated/dart/clima_dinamico.dart';
import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../../constants/constantes_rede.dart';
import '../clima/decodificador_indice_dinamico.dart';
import '../firebase/app_logger.dart';
import 'armazem_artefato_sha256.dart';
import 'buscador_indice_etag.dart';
import 'sync_armazenamento.dart';

/// Resultado estruturado de uma rodada de sincronização de `dinamico.arestaclimb.com`.
class ResultadoSyncDinamico {
  /// Indica se a Fase 1 (índice) concluiu sem erro definitivo e sem falhas pendentes na Fase 2.
  final bool sucesso;

  /// Verdadeiro quando o índice global trouxe novos bytes válidos (`HTTP 200`).
  final bool indiceAtualizado;

  /// Verdadeiro quando a chamada não forçada foi pulada pelo TTL configurado (10 min).
  final bool ignoradoPorTtl;

  /// Verdadeiro quando a política de rede do aplicativo desabilitou o tráfego de sincronização.
  final bool ignoradoPorRedeDesabilitada;

  /// Quantidade de artefatos offline baixados/promovidos na Fase 2.
  final int artefatosAtualizados;

  /// Quantidade de artefatos offline que falharam na Fase 2 (isolados sem invalidar o índice).
  final int artefatosComFalha;

  /// Verdadeiro quando a falha decorreu de ausência de conectividade/transporte na Fase 1
  /// (`IndiceEtagOffline`) ou na Fase 2, permanecendo `false` em erros HTTP do servidor R2 (ex.: `HTTP 500`).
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

class _EntradaPrevisaoRam {
  final String checksum;
  final PrevisaoPicoDetalhada previsao;

  const _EntradaPrevisaoRam({
    required this.checksum,
    required this.previsao,
  });
}

class _EntradaComunidadeRam {
  final String checksum;
  final ComunidadePico comunidade;

  const _EntradaComunidadeRam({
    required this.checksum,
    required this.comunidade,
  });
}

/// Contrato de leitura da camada comunitária aberta (`ComunidadePico`) em borda.
///
/// Implementado por [SyncDinamicoService] em produção e por uma biblioteca Fake
/// determinística em memória nos testes `FakeAsync` de widget e caos.
abstract interface class LeitorComunidadeDinamica implements Listenable {
  /// Último Protobuf [IndiceDinamico] validado em memória, ou `null` se ausente.
  IndiceDinamico? get indiceAtual;

  /// Lê e decodifica `ComunidadePico` de [picoId], ou `null` quando o pico não
  /// possui contribuições públicas anunciadas no índice dinâmico.
  Future<ComunidadePico?> obterComunidadePico(String picoId);
}

/// Orquestrador independente dos dados dinâmicos servidos em `dinamico.arestaclimb.com`.
///
/// Compõe [BuscadorIndiceEtag], [ArmazemArtefatoSha256], [SyncStorage] e
/// [DecodificadorIndiceDinamico] sem duplicar lógica de rede ou escrita atômica:
/// - Isola todo estado persistido em `<docs>/dinamico/` e `<temp>/temp_cache/dinamico/`,
///   jamais tocando ou lendo o diretório do Modo Experimental.
/// - Serializa mutações offline por `picoId` e revalida posse em `<docs>/downloads/` antes
///   do commit atômico para impedir arquivos zumbis após exclusão concorrente de croquis.
/// - Notifica ouvintes (como `ServicoClimaAltimetria` e `RepositorioInteracoesViaMemoria`)
///   sempre que um novo `IndiceDinamico` válido é hidratado ou sincronizado.
class SyncDinamicoService extends ChangeNotifier
    implements LeitorComunidadeDinamica {
  /// Intervalo padrão de TTL e atualização periódica em primeiro plano (10 minutos).
  static const Duration intervaloPadrao = Duration(minutes: 10);

  /// Cooldown curto após falha de conectividade/transporte antes de nova tentativa automática.
  static const Duration cooldownFalhaConectividade = Duration(seconds: 30);

  /// Cooldown longo após erro definitivo do servidor ou validação Fail-Fast antes de nova tentativa automática.
  static const Duration cooldownFalhaServidor = Duration(minutes: 5);

  /// Tipos de artefatos dinâmicos consumidos por esta versão do aplicativo.
  static const Set<TipoArtefatoDinamico_Enum> tiposSuportados =
      <TipoArtefatoDinamico_Enum>{
    TipoArtefatoDinamico_Enum.PREVISAO,
    TipoArtefatoDinamico_Enum.COMUNIDADE,
  };

  /// Nomes de arquivo fallback derivados dos contratos canônicos em `aresta_api`.
  static final Map<TipoArtefatoDinamico_Enum, String>
      _nomeArquivoFallbackPorTipo = <TipoArtefatoDinamico_Enum, String>{
    TipoArtefatoDinamico_Enum.PREVISAO: rotaObterPrevisaoPico.split('/').last,
    TipoArtefatoDinamico_Enum.COMUNIDADE:
        rotaObterComunidadePico.split('/').last,
  };

  final Uri _uriBase;
  final BuscadorIndiceEtag _buscadorIndice;
  final ArmazemArtefatoSha256 _armazemArtefato;
  final SyncStorage _storage;
  final Future<Directory> Function() _obterDiretorioDocumentos;
  final Future<Directory> Function() _obterDiretorioTemporario;
  final DateTime Function() _relogio;
  final Duration _intervaloSincronizacao;
  final Future<bool> Function()? _redeDesabilitada;

  IndiceDinamico? _indiceAtual;
  String? _etagAtual;
  Map<String, ResumoDinamicoPico> _resumosPorPico = const {};
  DateTime? _ultimaSincronizacaoEm;
  DateTime? _proximaTentativaAposFalhaEm;
  bool _ultimaFalhaFoiConectividade = false;
  Future<void>? _inicializacaoEmVoo;
  bool _inicializado = false;
  Future<ResultadoSyncDinamico>? _sincronizacaoEmVoo;
  bool _emVooEhForcado = false;
  Completer<ResultadoSyncDinamico>? _completerForcadaPendente;
  final Map<String, Future<void>> _travasPorPico = {};
  final Map<String, _EntradaPrevisaoRam> _cachePrevisaoRam = {};
  final Map<String, _EntradaComunidadeRam> _cacheComunidadeRam = {};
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
  })  : _uriBase = uriBase ?? Uri.parse(NetworkConstants.urlPadraoClimaDinamico),
        _buscadorIndice = buscadorIndice ?? BuscadorIndiceEtag(),
        _armazemArtefato = armazemArtefato ?? ArmazemArtefatoSha256(),
        _storage = storage ?? const SyncStorage(),
        _obterDiretorioDocumentos =
            obterDiretorioDocumentos ?? getApplicationDocumentsDirectory,
        _obterDiretorioTemporario =
            obterDiretorioTemporario ?? getTemporaryDirectory,
        _relogio = relogio ?? (() => DateTime.now().toUtc()),
        _intervaloSincronizacao = intervaloSincronizacao,
        _redeDesabilitada = redeDesabilitada;

  /// Último Protobuf [IndiceDinamico] validado em memória, ou `null` se ausente.
  @override
  IndiceDinamico? get indiceAtual => _indiceAtual;

  /// Último cabeçalho `ETag` (RFC 9110) associado a [indiceAtual], ou `null` se ausente.
  String? get etagAtual => _etagAtual;

  /// Índice O(1) de [ResumoDinamicoPico] por `pico_id` derivado de [indiceAtual].
  Map<String, ResumoDinamicoPico> get resumosPorPico => _resumosPorPico;

  /// Timestamp UTC da última rodada bem-sucedida para controle de TTL/cooldown.
  DateTime? get ultimaSincronizacaoEm => _ultimaSincronizacaoEm;

  /// Verdadeiro enquanto há uma rodada de sincronização em execução.
  bool get sincronizando => _sincronizacaoEmVoo != null;

  /// Origem base configurada (produção: `https://dinamico.arestaclimb.com`).
  Uri get uriBase => _uriBase;

  /// Resolve [caminhoRelativo] contra [uriBase] garantindo invariante anti-SSRF de mesma origem.
  static Uri resolverUriArtefatoSegura(Uri uriBase, String caminhoRelativo) {
    final baseNormalizada = uriBase.path.endsWith('/')
        ? uriBase
        : uriBase.replace(path: '${uriBase.path}/');
    final uriResolvida = baseNormalizada.resolve(caminhoRelativo);
    if (uriResolvida.origin != uriBase.origin) {
      throw FormatException(
        'URI de artefato dinâmico fora da origem autorizada: $uriResolvida',
      );
    }
    return uriResolvida;
  }

  /// Hidrata `<docs>/dinamico/indice.binarypb` e `.etag` em segundo plano (`Isolate.run`),
  /// tolerando ausência inicial ou arquivo corrompido sem propagar falha ao boot.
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
        final indice = await DecodificadorIndiceDinamico
            .decodificarIndiceEmSegundoPlano(bytes);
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

  /// Indica se a rede está bloqueada por política de versão obsoleta (`softMinVersion`).
  Future<bool> estaComRedeDesabilitada() async =>
      await _redeDesabilitada?.call() ?? false;

  /// Sincroniza `v1/indice.binarypb` (Fase 1) e os sub-arquivos suportados de todos os picos
  /// oficiais baixados em `<docs>/downloads/` (Fase 2).
  ///
  /// - Coalesce chamadas simultâneas e enfileira no máximo 1 rodada de bypass quando
  ///   `forcar: true` chega durante um ciclo automático em andamento.
  /// - Mesmo em `HTTP 304`, executa a verificação somente-leitura da Fase 2 para retomar
  ///   artefatos faltantes ou parcialmente baixados.
  /// - Em divergência de SHA-256 ou `HTTP 4xx`, dispara 1 retentativa forçada sem
  ///   `If-None-Match` para atualizar índice e artefatos de forma consistente.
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
      return const ResultadoSyncDinamico(
        sucesso: true,
        ignoradoPorTtl: true,
      );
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

    var rodada = await _executarRodada(
      forcar: forcar,
      bypassSemEtag: false,
    );
    if (rodada.teveDivergenciaIntegridade) {
      rodada = await _executarRodada(
        forcar: true,
        bypassSemEtag: true,
      );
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
      _executarRodada({
    required bool forcar,
    required bool bypassSemEtag,
  }) async {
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

    bool indiceAtualizado = false;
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
          final indice = await DecodificadorIndiceDinamico
              .decodificarIndiceEmSegundoPlano(bytes);
          await _storage.writeLocalIndice(caminhoIndice, bytes);
          if (novoEtag != null) {
            await _storage.writeETag(caminhoEtag, novoEtag);
          } else {
            await _storage.deleteETag(caminhoEtag);
          }
          _definirIndiceAtual(indice, etag: novoEtag);
          _invalidarCacheRamObsoleto();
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

    final lote = await _sincronizarArtefatosPicosOficiais();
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

  Future<ResultadoLoteOffline> _sincronizarArtefatosPicosOficiais() async {
    const loteVazio = ResultadoLoteOffline(
      atualizados: <String>[],
      jaAtualizados: <String>[],
      falhas: <String>[],
      teveDivergenciaIntegridade: false,
      teveFalhaConectividade: false,
    );
    final picosOficiais = await _listarPicosBaixadosOficiais();
    if (picosOficiais.isEmpty) return loteVazio;

    final dirDocs = await _obterDiretorioDocumentos();
    final dirTemp = await _obterDiretorioTemporario();
    if (_indiceAtual != null) {
      for (final picoId in picosOficiais) {
        if (_resumosPorPico[picoId]
                ?.obterArtefato(TipoArtefatoDinamico_Enum.COMUNIDADE) ==
            null) {
          await _purgarComunidadeObsoletaDoPico(
            picoId,
            dirDocs: dirDocs,
            dirTemp: dirTemp,
          );
        }
      }
    }
    final specs = <EspecificacaoArtefatoSha256>[
      for (final picoId in picosOficiais)
        if (_resumosPorPico[picoId] case final resumo?)
          for (final artefato in resumo.arquivos)
            if (tiposSuportados.contains(artefato.tipo))
              _criarSpecArtefato(
                picoId: picoId,
                artefato: artefato,
                dirDocs: dirDocs,
                dirTemp: dirTemp,
              ),
    ];
    if (specs.isEmpty) return loteVazio;

    return _armazemArtefato.sincronizarLoteOffline(
      specs,
      confirmarPosseAntesDoCommit: (spec) => _picoOficialAindaExiste(spec.picoId),
      envolverItem: (spec, executar) =>
          _executarSerializadoPorPico(spec.picoId, executar),
    );
  }

  /// Garante em modo *best-effort* que os sub-arquivos dinâmicos suportados de [picoId]
  /// estejam persistidos em `<docs>/dinamico/picos/<picoId>/`, serializando contra exclusões.
  Future<bool> garantirArtefatosOfflinePico(String picoId) async {
    DecodificadorIndiceDinamico.validarPicoId(picoId);
    await inicializar();
    if (_indiceAtual == null) {
      await sincronizar();
    }
    if (_indiceAtual == null) return false;

    final dirDocs = await _obterDiretorioDocumentos();
    final dirTemp = await _obterDiretorioTemporario();
    final resumo = _resumosPorPico[picoId];
    if (resumo?.obterArtefato(TipoArtefatoDinamico_Enum.COMUNIDADE) == null) {
      await _purgarComunidadeObsoletaDoPico(
        picoId,
        dirDocs: dirDocs,
        dirTemp: dirTemp,
      );
    }
    if (resumo == null) return true;

    final artefatosSuportados = resumo.arquivos
        .where((a) => tiposSuportados.contains(a.tipo))
        .toList(growable: false);
    if (artefatosSuportados.isEmpty) return true;

    return _executarSerializadoPorPico(picoId, () async {
      var todosOk = true;
      for (final artefato in artefatosSuportados) {
        final spec = _criarSpecArtefato(
          picoId: picoId,
          artefato: artefato,
          dirDocs: dirDocs,
          dirTemp: dirTemp,
        );
        final res = await _armazemArtefato.garantirOffline(
          spec,
          confirmarPosseAntesDoCommit: () => _picoOficialAindaExiste(picoId),
        );
        if (!res.sucesso) {
          todosOk = false;
          if (res.falhaConectividade) {
            break;
          }
        }
      }
      return todosOk;
    });
  }

  /// Remove atomicamente `<docs>/dinamico/picos/<picoId>/` e limpa o cache em RAM,
  /// serializado com qualquer download em voo do mesmo `picoId`.
  Future<void> removerArtefatosOfflinePico(String picoId) async {
    DecodificadorIndiceDinamico.validarPicoId(picoId);
    final dirDocs = await _obterDiretorioDocumentos();
    await _executarSerializadoPorPico(picoId, () async {
      await _armazemArtefato.removerOffline(
        '${dirDocs.path}/dinamico/picos/$picoId',
      );
      _cachePrevisaoRam.remove(picoId);
      _cacheComunidadeRam.remove(picoId);
    });
  }

  /// Obtém bytes brutos de um artefato tipado de [picoId] seguindo a hierarquia
  /// offline → `temp_cache` → CDN (`?v=<sha>`) → salva-vidas, com hidratação sob demanda.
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

    final dirDocs = await _obterDiretorioDocumentos();
    final dirTemp = await _obterDiretorioTemporario();
    final artefato = _resumosPorPico[picoId]?.obterArtefato(tipo);
    if (tipo == TipoArtefatoDinamico_Enum.COMUNIDADE &&
        _indiceAtual != null &&
        artefato == null) {
      await _purgarComunidadeObsoletaDoPico(
        picoId,
        dirDocs: dirDocs,
        dirTemp: dirTemp,
      );
      return null;
    }

    final spec = artefato != null
        ? _criarSpecArtefato(
            picoId: picoId,
            artefato: artefato,
            dirDocs: dirDocs,
            dirTemp: dirTemp,
          )
        : EspecificacaoArtefatoSha256(
            picoId: picoId,
            nomeArquivo: _nomeArquivoFallbackPorTipo[tipo]!,
            urlRemota: Uri(),
            checksumSha256: '',
            diretorioOffline: '${dirDocs.path}/dinamico/picos/$picoId',
            diretorioCacheVolatil: '${dirTemp.path}/temp_cache/dinamico/$picoId',
            tratarErrosComoExperimental: false,
          );

    return _armazemArtefato.obterComCacheOnline(
      spec,
      validarBytes: validarBytes,
    );
  }

  /// Lê e decodifica `PrevisaoPicoDetalhada` de [picoId] em 4 camadas (RAM → offline →
  /// `temp_cache` → CDN/salva-vidas), validando Protobuf em `Isolate.run` contra portal cativo.
  Future<PrevisaoPicoDetalhada?> obterPrevisaoPico(String picoId) async {
    DecodificadorIndiceDinamico.validarPicoId(picoId);
    await inicializar();

    final artefatoDeclarado =
        _resumosPorPico[picoId]?.obterArtefato(TipoArtefatoDinamico_Enum.PREVISAO);
    final emRam = _cachePrevisaoRam[picoId];
    if (emRam != null &&
        (artefatoDeclarado == null ||
            emRam.checksum == artefatoDeclarado.checksumSha256)) {
      return emRam.previsao;
    }

    PrevisaoPicoDetalhada? decodificadaDuranteValidacao;
    final leitura = await obterArtefatoPico(
      picoId,
      TipoArtefatoDinamico_Enum.PREVISAO,
      validarBytes: (bytes) async {
        final decodificada = await DecodificadorIndiceDinamico
            .decodificarPrevisaoEmSegundoPlano(bytes);
        if (decodificada.picoId != picoId) {
          throw FormatException(
            'PrevisaoPicoDetalhada diverge do pico "$picoId": '
            'recebido "${decodificada.picoId}".',
          );
        }
        decodificadaDuranteValidacao = decodificada;
      },
    );
    if (leitura == null) return null;

    try {
      final previsao = decodificadaDuranteValidacao ??
          await DecodificadorIndiceDinamico.decodificarPrevisaoEmSegundoPlano(
            leitura.bytes,
          );
      if (previsao.picoId != picoId) {
        throw FormatException(
          'PrevisaoPicoDetalhada local diverge do pico "$picoId": '
          'recebido "${previsao.picoId}".',
        );
      }
      _cachePrevisaoRam[picoId] = _EntradaPrevisaoRam(
        checksum: leitura.checksumEfetivo,
        previsao: previsao,
      );
      return previsao;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[SyncDinamicoService] Falha ao decodificar previsão local de "$picoId"',
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Lê e decodifica `ComunidadePico` de [picoId] em 4 camadas (`RAM → offline →
  /// temp_cache → CDN`), validando Protobuf em `Isolate.run` e retornando `null`
  /// sem ler vestígios antigos quando o índice carregado não anuncia `COMUNIDADE`.
  @override
  Future<ComunidadePico?> obterComunidadePico(String picoId) async {
    DecodificadorIndiceDinamico.validarPicoId(picoId);
    await inicializar();

    final artefatoDeclarado = _resumosPorPico[picoId]
        ?.obterArtefato(TipoArtefatoDinamico_Enum.COMUNIDADE);
    if (_indiceAtual != null && artefatoDeclarado == null) {
      final dirDocs = await _obterDiretorioDocumentos();
      final dirTemp = await _obterDiretorioTemporario();
      await _purgarComunidadeObsoletaDoPico(
        picoId,
        dirDocs: dirDocs,
        dirTemp: dirTemp,
      );
      return null;
    }

    final emRam = _cacheComunidadeRam[picoId];
    if (emRam != null &&
        (artefatoDeclarado == null ||
            emRam.checksum == artefatoDeclarado.checksumSha256)) {
      return emRam.comunidade;
    }

    ComunidadePico? decodificadaDuranteValidacao;
    final leitura = await obterArtefatoPico(
      picoId,
      TipoArtefatoDinamico_Enum.COMUNIDADE,
      validarBytes: (bytes) async {
        final decodificada = await DecodificadorIndiceDinamico
            .decodificarComunidadeEmSegundoPlano(bytes);
        if (decodificada.picoId != picoId) {
          throw FormatException(
            'ComunidadePico diverge do pico "$picoId": '
            'recebido "${decodificada.picoId}".',
          );
        }
        decodificadaDuranteValidacao = decodificada;
      },
    );
    if (leitura == null) return null;

    try {
      final comunidade = decodificadaDuranteValidacao ??
          await DecodificadorIndiceDinamico.decodificarComunidadeEmSegundoPlano(
            leitura.bytes,
          );
      if (comunidade.picoId != picoId) {
        throw FormatException(
          'ComunidadePico local diverge do pico "$picoId": '
          'recebido "${comunidade.picoId}".',
        );
      }
      _cacheComunidadeRam[picoId] = _EntradaComunidadeRam(
        checksum: leitura.checksumEfetivo,
        comunidade: comunidade,
      );
      return comunidade;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[SyncDinamicoService] Falha ao decodificar comunidade local de "$picoId"',
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Inicia o temporizador periódico de primeiro plano (10 min por padrão).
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

  /// Cancela o temporizador periódico (ex.: ao pausar, ocultar ou encerrar o app).
  void pararAgendamentoPeriodico() {
    _timerPeriodico?.cancel();
    _timerPeriodico = null;
  }

  /// Retoma o agendamento periódico e dispara sincronização protegida pelo TTL de 10 min.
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

  EspecificacaoArtefatoSha256 _criarSpecArtefato({
    required String picoId,
    required ArtefatoDinamicoPico artefato,
    required Directory dirDocs,
    required Directory dirTemp,
  }) {
    final nomeArquivo =
        DecodificadorIndiceDinamico.extrairNomeArquivoSeguro(artefato.caminhoRelativo);
    return EspecificacaoArtefatoSha256(
      picoId: picoId,
      nomeArquivo: nomeArquivo,
      urlRemota: resolverUriArtefatoSegura(_uriBase, artefato.caminhoRelativo),
      checksumSha256: artefato.checksumSha256,
      diretorioOffline: '${dirDocs.path}/dinamico/picos/$picoId',
      diretorioCacheVolatil: '${dirTemp.path}/temp_cache/dinamico/$picoId',
      tratarErrosComoExperimental: false,
    );
  }

  Future<String> _caminhoIndiceLocal() async {
    final dirDocs = await _obterDiretorioDocumentos();
    return '${dirDocs.path}/dinamico/indice.binarypb';
  }

  Future<Set<String>> _listarPicosBaixadosOficiais() async {
    final dirDocs = await _obterDiretorioDocumentos();
    final dirDownloads = Directory('${dirDocs.path}/downloads');
    if (!await dirDownloads.exists()) return const <String>{};

    final picos = <String>{};
    await for (final entity in dirDownloads.list()) {
      if (entity is! Directory) continue;
      final nome = entity.path.replaceAll(r'\', '/').split('/').last;
      if (nome == 'thumbnails' ||
          !DecodificadorIndiceDinamico.regexPicoIdValido.hasMatch(nome)) {
        continue;
      }
      if (await File('${entity.path}/compilado.binarypb').exists() ||
          await File('${entity.path}/$nome.binarypb').exists()) {
        picos.add(nome);
      }
    }
    return picos;
  }

  Future<bool> _picoOficialAindaExiste(String picoId) async {
    final dirDocs = await _obterDiretorioDocumentos();
    final dirPico = Directory('${dirDocs.path}/downloads/$picoId');
    return await File('${dirPico.path}/compilado.binarypb').exists() ||
        await File('${dirPico.path}/$picoId.binarypb').exists();
  }

  Future<T> _executarSerializadoPorPico<T>(
    String picoId,
    Future<T> Function() operacao,
  ) async {
    final anterior = _travasPorPico[picoId];
    final atual = Completer<void>();
    _travasPorPico[picoId] = atual.future;
    if (anterior != null) {
      await anterior;
    }
    try {
      return await operacao();
    } finally {
      if (identical(_travasPorPico[picoId], atual.future)) {
        _travasPorPico.remove(picoId);
      }
      atual.complete();
    }
  }

  void _definirIndiceAtual(IndiceDinamico indice, {required String? etag}) {
    _indiceAtual = indice;
    _etagAtual = etag;
    _resumosPorPico = Map<String, ResumoDinamicoPico>.unmodifiable({
      for (final resumo in indice.resumosPicos) resumo.picoId: resumo,
    });
  }

  Future<void> _purgarComunidadeObsoletaDoPico(
    String picoId, {
    required Directory dirDocs,
    required Directory dirTemp,
  }) {
    final nomeComunidade =
        _nomeArquivoFallbackPorTipo[TipoArtefatoDinamico_Enum.COMUNIDADE]!;
    return _executarSerializadoPorPico(picoId, () async {
      final prefixo = '$nomeComunidade.';
      for (final diretorio in [
        Directory('${dirDocs.path}/dinamico/picos/$picoId'),
        Directory('${dirTemp.path}/temp_cache/dinamico/$picoId'),
      ]) {
        if (!await diretorio.exists()) continue;
        await for (final entity in diretorio.list()) {
          if (entity is! File) continue;
          final fileName = entity.path.replaceAll(r'\', '/').split('/').last;
          if (fileName == nomeComunidade || fileName.startsWith(prefixo)) {
            await _storage.deleteFile(entity.path);
          }
        }
      }
      _cacheComunidadeRam.remove(picoId);
    });
  }

  void _invalidarCacheRamObsoleto() {
    _cachePrevisaoRam.removeWhere((picoId, entrada) {
      final artefato =
          _resumosPorPico[picoId]?.obterArtefato(TipoArtefatoDinamico_Enum.PREVISAO);
      return artefato == null || artefato.checksumSha256 != entrada.checksum;
    });
    _cacheComunidadeRam.removeWhere((picoId, entrada) {
      final artefato = _resumosPorPico[picoId]
          ?.obterArtefato(TipoArtefatoDinamico_Enum.COMUNIDADE);
      return artefato == null || artefato.checksumSha256 != entrada.checksum;
    });
  }

  void _notificarSeAtivo() {
    if (!_descartado) {
      notifyListeners();
    }
  }
}
