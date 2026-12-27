// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../../aresta_api/openapi/generated/dart/clima_dinamico.dart';
import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../clima/decodificador_indice_dinamico.dart';
import '../firebase/app_logger.dart';
import 'armazem_artefato_sha256.dart';
import 'sync_armazenamento.dart';

/// Gerenciador de armazenamento em 4 camadas (`RAM -> offline -> temp_cache -> CDN`),
/// exclusão mútua por `picoId` e expurgo de artefatos obsoletos para `SyncDinamicoService`.
class GerenciadorArtefatosDinamicosPico {
  /// Tipos de artefatos dinâmicos consumidos por esta versão do aplicativo.
  static const Set<TipoArtefatoDinamico_Enum> tiposSuportados =
      <TipoArtefatoDinamico_Enum>{
        TipoArtefatoDinamico_Enum.PREVISAO,
        TipoArtefatoDinamico_Enum.COMUNIDADE,
      };

  static final Map<TipoArtefatoDinamico_Enum, String>
  _nomeArquivoFallbackPorTipo = <TipoArtefatoDinamico_Enum, String>{
    TipoArtefatoDinamico_Enum.PREVISAO: rotaObterPrevisaoPico.split('/').last,
    TipoArtefatoDinamico_Enum.COMUNIDADE:
        rotaObterComunidadePico.split('/').last,
  };

  final Uri uriBase;
  final ArmazemArtefatoSha256 armazemArtefato;
  final SyncStorage storage;
  final Future<Directory> Function() obterDiretorioDocumentos;
  final Future<Directory> Function() obterDiretorioTemporario;

  final Map<String, Future<void>> _travasPorPico = {};
  final Map<String, ({String checksum, PrevisaoPicoDetalhada previsao})>
  _cachePrevisaoRam = {};
  final Map<String, ({String checksum, ComunidadePico comunidade})>
  _cacheComunidadeRam = {};

  GerenciadorArtefatosDinamicosPico({
    required this.uriBase,
    required this.armazemArtefato,
    required this.storage,
    required this.obterDiretorioDocumentos,
    required this.obterDiretorioTemporario,
  });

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

  /// Sincroniza em lote os artefatos dinâmicos suportados para todos os picos oficiais baixados.
  Future<ResultadoLoteOffline> sincronizarArtefatosPicosOficiais({
    required IndiceDinamico? indiceAtual,
    required Map<String, ResumoDinamicoPico> resumosPorPico,
  }) async {
    const loteVazio = ResultadoLoteOffline(
      atualizados: <String>[],
      jaAtualizados: <String>[],
      falhas: <String>[],
      teveDivergenciaIntegridade: false,
      teveFalhaConectividade: false,
    );
    final picosOficiais = await _listarPicosBaixadosOficiais();
    if (picosOficiais.isEmpty) return loteVazio;

    final dirDocs = await obterDiretorioDocumentos();
    final dirTemp = await obterDiretorioTemporario();
    if (indiceAtual != null) {
      for (final picoId in picosOficiais) {
        if (resumosPorPico[picoId]?.obterArtefato(
              TipoArtefatoDinamico_Enum.COMUNIDADE,
            ) ==
            null) {
          await purgarComunidadeObsoletaDoPico(
            picoId,
            dirDocs: dirDocs,
            dirTemp: dirTemp,
          );
        }
      }
    }
    final specs = <EspecificacaoArtefatoSha256>[
      for (final picoId in picosOficiais)
        if (resumosPorPico[picoId] case final resumo?)
          for (final artefato in resumo.arquivos)
            if (tiposSuportados.contains(artefato.tipo))
              criarSpecArtefato(
                picoId: picoId,
                artefato: artefato,
                dirDocs: dirDocs,
                dirTemp: dirTemp,
              ),
    ];
    if (specs.isEmpty) return loteVazio;

    return armazemArtefato.sincronizarLoteOffline(
      specs,
      confirmarPosseAntesDoCommit: (spec) =>
          _picoOficialAindaExiste(spec.picoId),
      envolverItem: (spec, executar) =>
          executarSerializadoPorPico(spec.picoId, executar),
    );
  }

  /// Garante em modo *best-effort* os artefatos dinâmicos offline de [picoId].
  Future<bool> garantirArtefatosOfflinePico({
    required String picoId,
    required Map<String, ResumoDinamicoPico> resumosPorPico,
  }) async {
    final dirDocs = await obterDiretorioDocumentos();
    final dirTemp = await obterDiretorioTemporario();
    final resumo = resumosPorPico[picoId];
    if (resumo?.obterArtefato(TipoArtefatoDinamico_Enum.COMUNIDADE) == null) {
      await purgarComunidadeObsoletaDoPico(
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

    return executarSerializadoPorPico(picoId, () async {
      var todosOk = true;
      for (final artefato in artefatosSuportados) {
        final spec = criarSpecArtefato(
          picoId: picoId,
          artefato: artefato,
          dirDocs: dirDocs,
          dirTemp: dirTemp,
        );
        final res = await armazemArtefato.garantirOffline(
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

  /// Remove atomicamente `<docs>/dinamico/picos/<picoId>/` e limpa o cache em RAM.
  Future<void> removerArtefatosOfflinePico(String picoId) async {
    final dirDocs = await obterDiretorioDocumentos();
    await executarSerializadoPorPico(picoId, () async {
      await armazemArtefato.removerOffline(
        '${dirDocs.path}/dinamico/picos/$picoId',
      );
      _cachePrevisaoRam.remove(picoId);
      _cacheComunidadeRam.remove(picoId);
    });
  }

  /// Obtém bytes brutos de um artefato tipado de [picoId].
  Future<ResultadoLeituraArtefato?> obterArtefatoPico({
    required String picoId,
    required TipoArtefatoDinamico_Enum tipo,
    required IndiceDinamico? indiceAtual,
    required Map<String, ResumoDinamicoPico> resumosPorPico,
    FutureOr<void> Function(Uint8List bytes)? validarBytes,
  }) async {
    final dirDocs = await obterDiretorioDocumentos();
    final dirTemp = await obterDiretorioTemporario();
    final artefato = resumosPorPico[picoId]?.obterArtefato(tipo);
    if (tipo == TipoArtefatoDinamico_Enum.COMUNIDADE &&
        indiceAtual != null &&
        artefato == null) {
      await purgarComunidadeObsoletaDoPico(
        picoId,
        dirDocs: dirDocs,
        dirTemp: dirTemp,
      );
      return null;
    }

    final spec = artefato != null
        ? criarSpecArtefato(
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
            diretorioCacheVolatil:
                '${dirTemp.path}/temp_cache/dinamico/$picoId',
            tratarErrosComoExperimental: false,
          );

    return armazemArtefato.obterComCacheOnline(
      spec,
      validarBytes: validarBytes,
    );
  }

  /// Lê e decodifica `PrevisaoPicoDetalhada` de [picoId] em 4 camadas.
  Future<PrevisaoPicoDetalhada?> obterPrevisaoPico({
    required String picoId,
    required IndiceDinamico? indiceAtual,
    required Map<String, ResumoDinamicoPico> resumosPorPico,
  }) async {
    final artefatoDeclarado = resumosPorPico[picoId]?.obterArtefato(
      TipoArtefatoDinamico_Enum.PREVISAO,
    );
    final emRam = _cachePrevisaoRam[picoId];
    if (emRam != null &&
        (artefatoDeclarado == null ||
            emRam.checksum == artefatoDeclarado.checksumSha256)) {
      return emRam.previsao;
    }

    PrevisaoPicoDetalhada? decodificadaDuranteValidacao;
    final leitura = await obterArtefatoPico(
      picoId: picoId,
      tipo: TipoArtefatoDinamico_Enum.PREVISAO,
      indiceAtual: indiceAtual,
      resumosPorPico: resumosPorPico,
      validarBytes: (bytes) async {
        final decodificada =
            await DecodificadorIndiceDinamico.decodificarPrevisaoEmSegundoPlano(
              bytes,
            );
        if (decodificada.picoId != picoId) {
          throw FormatException(
            'PrevisaoPicoDetalhada diverge do pico "$picoId": recebido "${decodificada.picoId}".',
          );
        }
        decodificadaDuranteValidacao = decodificada;
      },
    );
    if (leitura == null) return null;

    try {
      final previsao =
          decodificadaDuranteValidacao ??
          await DecodificadorIndiceDinamico.decodificarPrevisaoEmSegundoPlano(
            leitura.bytes,
          );
      if (previsao.picoId != picoId) {
        throw FormatException(
          'PrevisaoPicoDetalhada local diverge do pico "$picoId": recebido "${previsao.picoId}".',
        );
      }
      _cachePrevisaoRam[picoId] = (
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

  /// Lê e decodifica `ComunidadePico` de [picoId] em 4 camadas.
  Future<ComunidadePico?> obterComunidadePico({
    required String picoId,
    required IndiceDinamico? indiceAtual,
    required Map<String, ResumoDinamicoPico> resumosPorPico,
  }) async {
    final artefatoDeclarado = resumosPorPico[picoId]?.obterArtefato(
      TipoArtefatoDinamico_Enum.COMUNIDADE,
    );
    if (indiceAtual != null && artefatoDeclarado == null) {
      final dirDocs = await obterDiretorioDocumentos();
      final dirTemp = await obterDiretorioTemporario();
      await purgarComunidadeObsoletaDoPico(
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
      picoId: picoId,
      tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
      indiceAtual: indiceAtual,
      resumosPorPico: resumosPorPico,
      validarBytes: (bytes) async {
        final decodificada =
            await DecodificadorIndiceDinamico.decodificarComunidadeEmSegundoPlano(
              bytes,
            );
        if (decodificada.picoId != picoId) {
          throw FormatException(
            'ComunidadePico diverge do pico "$picoId": recebido "${decodificada.picoId}".',
          );
        }
        decodificadaDuranteValidacao = decodificada;
      },
    );
    if (leitura == null) return null;

    try {
      final comunidade =
          decodificadaDuranteValidacao ??
          await DecodificadorIndiceDinamico.decodificarComunidadeEmSegundoPlano(
            leitura.bytes,
          );
      if (comunidade.picoId != picoId) {
        throw FormatException(
          'ComunidadePico local diverge do pico "$picoId": recebido "${comunidade.picoId}".',
        );
      }
      _cacheComunidadeRam[picoId] = (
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

  void invalidarCacheRamObsoleto(
    Map<String, ResumoDinamicoPico> resumosPorPico,
  ) {
    _cachePrevisaoRam.removeWhere((picoId, entrada) {
      final artefato = resumosPorPico[picoId]?.obterArtefato(
        TipoArtefatoDinamico_Enum.PREVISAO,
      );
      return artefato == null || artefato.checksumSha256 != entrada.checksum;
    });
    _cacheComunidadeRam.removeWhere((picoId, entrada) {
      final artefato = resumosPorPico[picoId]?.obterArtefato(
        TipoArtefatoDinamico_Enum.COMUNIDADE,
      );
      return artefato == null || artefato.checksumSha256 != entrada.checksum;
    });
  }

  EspecificacaoArtefatoSha256 criarSpecArtefato({
    required String picoId,
    required ArtefatoDinamicoPico artefato,
    required Directory dirDocs,
    required Directory dirTemp,
  }) {
    final nomeArquivo = DecodificadorIndiceDinamico.extrairNomeArquivoSeguro(
      artefato.caminhoRelativo,
    );
    return EspecificacaoArtefatoSha256(
      picoId: picoId,
      nomeArquivo: nomeArquivo,
      urlRemota: resolverUriArtefatoSegura(uriBase, artefato.caminhoRelativo),
      checksumSha256: artefato.checksumSha256,
      diretorioOffline: '${dirDocs.path}/dinamico/picos/$picoId',
      diretorioCacheVolatil: '${dirTemp.path}/temp_cache/dinamico/$picoId',
      tratarErrosComoExperimental: false,
    );
  }

  Future<Set<String>> _listarPicosBaixadosOficiais() async {
    final dirDocs = await obterDiretorioDocumentos();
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
    final dirDocs = await obterDiretorioDocumentos();
    final dirPico = Directory('${dirDocs.path}/downloads/$picoId');
    return await File('${dirPico.path}/compilado.binarypb').exists() ||
        await File('${dirPico.path}/$picoId.binarypb').exists();
  }

  Future<T> executarSerializadoPorPico<T>(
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

  Future<void> purgarComunidadeObsoletaDoPico(
    String picoId, {
    required Directory dirDocs,
    required Directory dirTemp,
  }) {
    final nomeComunidade =
        _nomeArquivoFallbackPorTipo[TipoArtefatoDinamico_Enum.COMUNIDADE]!;
    return executarSerializadoPorPico(picoId, () async {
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
            await storage.deleteFile(entity.path);
          }
        }
      }
      _cacheComunidadeRam.remove(picoId);
    });
  }
}
