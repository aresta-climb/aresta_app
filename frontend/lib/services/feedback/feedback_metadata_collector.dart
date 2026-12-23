// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Este arquivo atua como o 'Trabalhador' (Worker) de Sistema/Dispositivo.
/// É responsável por vasculhar o SO do aparelho (versão, modelo, conectividade) para popular os metadados.
library;

import 'dart:io';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/main.dart'; // Para acessar TreeNavigationWrapper
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import 'gravador_breadcrumbs.dart';
import '../repositorio_dataset.dart';
import '../../data/modelos/metadados_feedback.dart';

/// Serviço responsável por coletar informações de contexto e ambiente no momento
/// em que o usuário decide enviar um feedback ou relatar um bug.
///
/// Os dados coletados incluem:
/// - ID da Instância do App (Firebase Analytics)
/// - Sistema Operacional
/// - Versão do SO e Modelo do Celular
/// - Versão do App
/// - Resolução da Tela e Modo Escuro
/// - Status da Conexão com a Internet
/// - Árvore de navegação atual (`TreeNavigationController`)
/// - Auditoria de integridade criptográfica de hash (`indice.binarypb`, `compilado.binarypb`, `thumbnail.webp`)
/// - Modo de acesso do croqui ('online' sob demanda vs 'offline' baixado)
/// - Trilha recente de telemetria e ações (breadcrumbs)
class FeedbackMetadataCollector {
  /// Override opcional para substituir a representação string do nó ativo (último nó da árvore)
  static String? globalActiveNodeOverride;

  /// Função opcional para sobrescrever a obtenção do ID da instância (útil para testes).
  final Future<String?> Function()? getAppInstanceIdOverride;

  /// Função opcional para sobrescrever a obtenção das informações do pacote.
  final Future<PackageInfo> Function()? getPackageInfoOverride;

  /// Função opcional para sobrescrever a obtenção do Sistema Operacional.
  final String Function()? getOSOverride;

  /// Função opcional para sobrescrever a obtenção da árvore de navegação.
  final String Function()? getNavigationTreeOverride;

  /// Função opcional para sobrescrever a obtenção de informações do dispositivo.
  final Future<BaseDeviceInfo> Function()? getDeviceInfoOverride;

  /// Função opcional para sobrescrever a obtenção de status de conectividade.
  final Future<List<ConnectivityResult>> Function()? getConnectivityOverride;

  /// Função opcional para sobrescrever a data/hora do feedback.
  final DateTime Function()? getTimestampOverride;

  /// Função opcional para sobrescrever o UUID (útil para testes).
  final String Function()? getUuidOverride;

  /// Função opcional para sobrescrever o diretório de documentos (útil para testes).
  final Future<String> Function()? getDocsPathOverride;

  /// Função opcional para sobrescrever o diretório de cache temporário (útil para testes).
  final Future<String> Function()? getTempCachePathOverride;

  /// Função opcional para sobrescrever o identificador do croqui ativo (útil para testes).
  final String? Function()? getCragIdOverride;

  /// Função opcional para sobrescrever a verificação se o croqui está baixado offline (útil para testes).
  final bool Function(String picoId)? getIsPicoDownloadedOverride;

  /// Função opcional para sobrescrever a obtenção dos breadcrumbs (útil para testes).
  final List<Map<String, dynamic>> Function()? getBreadcrumbsOverride;

  /// Cria um coletor de metadados de feedback.
  ///
  /// É possível passar funções *override* para facilitar o isolamento em testes unitários.
  FeedbackMetadataCollector({
    this.getAppInstanceIdOverride,
    this.getPackageInfoOverride,
    this.getOSOverride,
    this.getNavigationTreeOverride,
    this.getDeviceInfoOverride,
    this.getConnectivityOverride,
    this.getTimestampOverride,
    this.getUuidOverride,
    this.getDocsPathOverride,
    this.getTempCachePathOverride,
    this.getCragIdOverride,
    this.getIsPicoDownloadedOverride,
    this.getBreadcrumbsOverride,
  });

  /// Executa a coleta de todas as informações de metadados.
  /// Se um `context` for fornecido, coleta informações da árvore de Widgets (Tela e Tema).
  ///
  /// Retorna um objeto [FeedbackMetadata] fortemente tipado.
  /// Variáveis que falharem durante a coleta adotarão o valor `'unknown'`.
  Future<FeedbackMetadata> collect({BuildContext? context}) async {
    String screenSize = 'unknown';
    String isDarkMode = 'unknown';
    String deviceOrientation = 'unknown';
    try {
      if (context != null) {
        final size = MediaQuery.of(context).size;
        screenSize = '${size.width.toInt()}x${size.height.toInt()}';
        isDarkMode = Theme.of(context).brightness == Brightness.dark
            ? 'true'
            : 'false';
        deviceOrientation = MediaQuery.of(context).orientation.name;
      }
    } catch (_) {}

    String? appInstanceId;
    try {
      if (getAppInstanceIdOverride != null) {
        appInstanceId = await getAppInstanceIdOverride!();
      } else {
        appInstanceId = await TelemetryService.instance.getAppInstanceId();
      }
    } catch (_) {}

    PackageInfo? packageInfo;
    try {
      if (getPackageInfoOverride != null) {
        packageInfo = await getPackageInfoOverride!();
      } else {
        packageInfo = await PackageInfo.fromPlatform();
      }
    } catch (_) {}

    String os = '';
    try {
      if (getOSOverride != null) {
        os = getOSOverride!();
      } else {
        os = Platform.operatingSystem;
      }
    } catch (_) {}

    String deviceModel = 'unknown';
    String osVersion = 'unknown';
    try {
      if (getDeviceInfoOverride != null) {
        final info = await getDeviceInfoOverride!();
        if (info is AndroidDeviceInfo) {
          deviceModel = '${info.brand} ${info.model}';
          osVersion = info.version.release;
        } else if (info is IosDeviceInfo) {
          deviceModel = info.utsname.machine;
          osVersion = info.systemVersion;
        }
      } else {
        final deviceInfo = DeviceInfoPlugin();
        if (Platform.isAndroid) {
          final androidInfo = await deviceInfo.androidInfo;
          deviceModel = '${androidInfo.brand} ${androidInfo.model}';
          osVersion = androidInfo.version.release;
        } else if (Platform.isIOS) {
          final iosInfo = await deviceInfo.iosInfo;
          deviceModel = iosInfo.utsname.machine;
          osVersion = iosInfo.systemVersion;
        }
      }
    } catch (_) {}

    String navigationTree = '';
    try {
      if (getNavigationTreeOverride != null) {
        navigationTree = getNavigationTreeOverride!();
        if (globalActiveNodeOverride != null) {
          final parts = navigationTree.split(' -> ');
          if (parts.isNotEmpty) {
            parts[parts.length - 1] = globalActiveNodeOverride!;
            navigationTree = parts.join(' -> ');
          }
        }
      } else {
        final treeController = TreeNavigationWrapper.currentTreeController;
        if (treeController != null) {
          final node = treeController.currentNode;
          navigationTree = _getNodePath(node);
        } else if (globalActiveNodeOverride != null) {
          navigationTree = globalActiveNodeOverride!;
        }
      }
    } catch (_) {}

    String connectivity = 'unknown';
    try {
      List<ConnectivityResult> results = [];
      if (getConnectivityOverride != null) {
        results = await getConnectivityOverride!();
      } else {
        results = await Connectivity().checkConnectivity();
      }

      if (results.contains(ConnectivityResult.none)) {
        connectivity = 'offline';
      } else {
        connectivity = results.map((e) => e.name).join(',');
      }
    } catch (_) {}

    String submittedAt = 'unknown';
    String submittedAtTimestamp = 'unknown';
    try {
      DateTime utcTime;
      if (getTimestampOverride != null) {
        utcTime = getTimestampOverride!();
      } else {
        utcTime = DateTime.now().toUtc();
      }
      final gmt3Time = utcTime.subtract(const Duration(hours: 3));

      final day = gmt3Time.day.toString().padLeft(2, '0');

      final monthNames = [
        '',
        'janeiro',
        'fevereiro',
        'março',
        'abril',
        'maio',
        'junho',
        'julho',
        'agosto',
        'setembro',
        'outubro',
        'novembro',
        'dezembro',
      ];
      final monthName = monthNames[gmt3Time.month];

      final year = gmt3Time.year.toString();
      final hour = gmt3Time.hour.toString().padLeft(2, '0');
      final minute = gmt3Time.minute.toString().padLeft(2, '0');
      final second = gmt3Time.second.toString().padLeft(2, '0');

      submittedAtTimestamp =
          '${gmt3Time.toIso8601String().split('Z').first}-03:00';
      submittedAt =
          '$day de $monthName de $year às $hour:$minute:$second (GMT-3)';
    } catch (_) {}

    // Coleta de auditoria criptográfica de integridade (índice, croqui e miniatura)
    String? indiceSha256;
    String? croquiId;
    String? croquiSha256Esperado;
    String? croquiSha256Real;
    String? croquiStatus;
    String? thumbnailSha256Esperado;
    String? thumbnailSha256Real;
    String? thumbnailStatus;
    String? modoAcessoCroqui;

    try {
      final docsPath = getDocsPathOverride != null
          ? await getDocsPathOverride!()
          : (await getApplicationDocumentsDirectory()).path;

      final tempCachePath = getTempCachePathOverride != null
          ? await getTempCachePathOverride!()
          : '${(await getTemporaryDirectory()).path}/temp_cache';

      // Determina o cragId ativo em visualização antes de despachar para Isolate.run
      if (getCragIdOverride != null) {
        croquiId = getCragIdOverride!();
      } else {
        final treeController = TreeNavigationWrapper.currentTreeController;
        if (treeController != null) {
          NavNode? current = treeController.currentNode;
          while (current != null) {
            if (current is PicoContextNode) {
              croquiId = current.cragId;
              break;
            }
            current = current.parent;
          }
        }
      }

      bool? baixadoOfflineConhecido;
      if (croquiId != null && croquiId.isNotEmpty) {
        if (getIsPicoDownloadedOverride != null) {
          baixadoOfflineConhecido = getIsPicoDownloadedOverride!(croquiId);
        } else if (DatasetRepository.instance != null) {
          baixadoOfflineConhecido =
              DatasetRepository.instance!.isPicoDownloaded(croquiId);
        }
      }

      final downloadsPath = DatasetRepository.instance != null
          ? DatasetRepository.instance!.editorDeCroqui.downloadsPath(docsPath)
          : '$docsPath/downloads';

      final auditoria = await _auditarIntegridadeEmIsolate(
        docsPath: docsPath,
        downloadsPath: downloadsPath,
        tempCachePath: tempCachePath,
        croquiId: croquiId,
        baixadoOfflineConhecido: baixadoOfflineConhecido,
      );

      if (auditoria.erroDecodificacaoIndice != null) {
        AppLogger.instance.logAviso(
          '[FeedbackCollector] Erro ao decodificar indice.binarypb para auditoria: ${auditoria.erroDecodificacaoIndice}',
        );
      }

      indiceSha256 = auditoria.indiceSha256;
      croquiSha256Esperado = auditoria.croquiSha256Esperado;
      croquiSha256Real = auditoria.croquiSha256Real;
      croquiStatus = auditoria.croquiStatus;
      thumbnailSha256Esperado = auditoria.thumbnailSha256Esperado;
      thumbnailSha256Real = auditoria.thumbnailSha256Real;
      thumbnailStatus = auditoria.thumbnailStatus;
      modoAcessoCroqui = auditoria.modoAcessoCroqui;
    } catch (e, stackTrace) {
      AppLogger.instance.logAviso(
        '[FeedbackCollector] Falha ao coletar integridade criptográfica: $e\n$stackTrace',
      );
    }

    List<Map<String, dynamic>> breadcrumbs = const [];
    try {
      if (getBreadcrumbsOverride != null) {
        breadcrumbs = getBreadcrumbsOverride!();
      } else {
        breadcrumbs = GravadorBreadcrumbs.instance.obterBreadcrumbs();
      }
    } catch (_) {}

    return FeedbackMetadata(
      navigationTree: navigationTree.isEmpty ? 'unknown' : navigationTree,
      submittedAt: submittedAt,
      submittedAtTimestamp: submittedAtTimestamp,
      feedbackId: getUuidOverride != null
          ? getUuidOverride!()
          : const Uuid().v4(),
      appInstanceId: appInstanceId ?? 'unknown',
      os: os,
      osVersion: osVersion,
      deviceModel: deviceModel,
      appVersion: packageInfo?.version ?? 'unknown',
      screenSize: screenSize,
      deviceOrientation: deviceOrientation,
      isDarkMode: isDarkMode,
      connectivity: connectivity,
      indiceSha256: indiceSha256,
      croquiId: croquiId,
      croquiSha256Esperado: croquiSha256Esperado,
      croquiSha256Real: croquiSha256Real,
      croquiStatus: croquiStatus,
      thumbnailSha256Esperado: thumbnailSha256Esperado,
      thumbnailSha256Real: thumbnailSha256Real,
      thumbnailStatus: thumbnailStatus,
      modoAcessoCroqui: modoAcessoCroqui,
      breadcrumbs: breadcrumbs,
    );
  }

  /// Executa toda leitura de bytes, hashing SHA-256 e desserialização `Indice.fromBuffer` fora do UI Isolate.
  static Future<
      ({
        String? indiceSha256,
        String? croquiSha256Esperado,
        String? croquiSha256Real,
        String? croquiStatus,
        String? thumbnailSha256Esperado,
        String? thumbnailSha256Real,
        String? thumbnailStatus,
        String? modoAcessoCroqui,
        String? erroDecodificacaoIndice,
      })> _auditarIntegridadeEmIsolate({
    required String docsPath,
    required String downloadsPath,
    required String tempCachePath,
    required String? croquiId,
    required bool? baixadoOfflineConhecido,
  }) =>
      Isolate.run(() async {
        Future<File?> primeiroExistente(List<String> caminhos) async {
          for (final c in caminhos) {
            final f = File(c);
            if (await f.exists()) return f;
          }
          return null;
        }

        Future<({String? hashReal, String status})> auditarArquivo(
          File? arquivo,
          String? hashEsperado,
        ) async {
          if (arquivo == null) {
            return (hashReal: null, status: 'NAO_BAIXADO');
          }
          final bytes = await arquivo.readAsBytes();
          final hashReal = sha256.convert(bytes).toString();
          final status = (hashEsperado == null || hashReal == hashEsperado)
              ? 'INTEGRO'
              : 'DIVERGENTE';
          return (hashReal: hashReal, status: status);
        }

        String? indiceSha256;
        String? erroIndice;
        Indice? indice;
        final indiceFile = File('$docsPath/indice.binarypb');
        if (await indiceFile.exists()) {
          final indiceBytes = await indiceFile.readAsBytes();
          indiceSha256 = sha256.convert(indiceBytes).toString();
          try {
            indice = Indice.fromBuffer(indiceBytes);
          } catch (e) {
            erroIndice = e.toString();
          }
        }

        if (croquiId == null || croquiId.isEmpty) {
          return (
            indiceSha256: indiceSha256,
            croquiSha256Esperado: null,
            croquiSha256Real: null,
            croquiStatus: null,
            thumbnailSha256Esperado: null,
            thumbnailSha256Real: null,
            thumbnailStatus: null,
            modoAcessoCroqui: null,
            erroDecodificacaoIndice: erroIndice,
          );
        }

        final caminhoPerm = '$docsPath/downloads/$croquiId/compilado.binarypb';
        final caminhoLeg = '$docsPath/downloads/$croquiId/$croquiId.binarypb';
        final baixadoOffline = baixadoOfflineConhecido ??
            (await File(caminhoPerm).exists() ||
                await File(caminhoLeg).exists());

        String? croquiSha256Esperado;
        String? thumbnailSha256Esperado;
        if (indice != null) {
          for (final r in indice.croquis) {
            if (r.id == croquiId) {
              if (r.hasChecksumSha256Croqui() &&
                  r.checksumSha256Croqui.isNotEmpty) {
                croquiSha256Esperado = r.checksumSha256Croqui;
              }
              if (r.hasChecksumSha256Thumbnail() &&
                  r.checksumSha256Thumbnail.isNotEmpty) {
                thumbnailSha256Esperado = r.checksumSha256Thumbnail;
              }
              break;
            }
          }
        }

        final croquiFile = await primeiroExistente([
          caminhoPerm,
          caminhoLeg,
          if (croquiSha256Esperado != null)
            '$tempCachePath/$croquiId/compilado.binarypb.$croquiSha256Esperado',
          '$tempCachePath/$croquiId/compilado.binarypb',
        ]);
        final resultadoCroqui = await auditarArquivo(
          croquiFile,
          croquiSha256Esperado,
        );

        final thumbFile = await primeiroExistente([
          '$downloadsPath/thumbnails/$croquiId.webp',
          if (thumbnailSha256Esperado != null)
            '$tempCachePath/thumbnails/$croquiId.webp.$thumbnailSha256Esperado',
          '$tempCachePath/thumbnails/$croquiId.webp',
        ]);
        final resultadoThumb = await auditarArquivo(
          thumbFile,
          thumbnailSha256Esperado,
        );

        return (
          indiceSha256: indiceSha256,
          croquiSha256Esperado: croquiSha256Esperado,
          croquiSha256Real: resultadoCroqui.hashReal,
          croquiStatus: resultadoCroqui.status,
          thumbnailSha256Esperado: thumbnailSha256Esperado,
          thumbnailSha256Real: resultadoThumb.hashReal,
          thumbnailStatus: resultadoThumb.status,
          modoAcessoCroqui: baixadoOffline ? 'offline' : 'online',
          erroDecodificacaoIndice: erroIndice,
        );
      });

  /// Constrói uma representação em string do caminho canônico mais curto percorrido na árvore.
  String _getNodePath(dynamic node) {
    if (node == null) return '';
    if (node is NavNode) {
      if (globalActiveNodeOverride != null) {
        final parentPath = node.parent?.obterCaminhoCurto();
        if (parentPath != null && parentPath.isNotEmpty) {
          return '$parentPath -> $globalActiveNodeOverride';
        }
        return globalActiveNodeOverride!;
      }
      return node.obterCaminhoCurto();
    }
    String path = globalActiveNodeOverride ?? node.toString();
    var current = node.parent;
    while (current != null) {
      path = '${current.toString()} -> $path';
      current = current.parent;
    }
    return path;
  }
}
