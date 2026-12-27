// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:path_provider/path_provider.dart';
import 'package:yaml/yaml.dart';
import '../aresta_api/openapi/generated/dart/previa.dart';
import 'editor_croqui/modelos/configuracao_editor.dart';
import 'editor_croqui/validador_codigo_e_lan_editor.dart';
import 'http/cliente_http_aresta.dart';

export 'editor_croqui/validador_codigo_e_lan_editor.dart' show LiveReloadEvent;

/// Gerencia a conexão com um repositório editor externo (servidor local / prévia) e o modo experimental.
class EditorDeCroqui {
  static String get _officialBaseUrl =>
      RemoteConfigService.instance.officialServerUrl;
  static const String _configFileName = 'editor_config.yaml';
  static String get dominioPrevia => ValidadorCodigoELanEditor.dominioPrevia;

  static EditorDeCroqui? _instance;
  static EditorDeCroqui? get instanciaOuNula => _instance;
  static EditorDeCroqui get instance {
    assert(_instance != null, 'EditorDeCroqui não foi inicializado.');
    return _instance!;
  }

  final ValueNotifier<String?> editorUrl = ValueNotifier(null);
  final ValueNotifier<bool> isExperimentalMode = ValueNotifier(false);
  final ValueNotifier<bool> isDevModeEnabled = ValueNotifier(false);
  final ValueNotifier<LiveReloadEvent?> eventoLiveReload = ValueNotifier(null);
  final ValueNotifier<int> notificadorGatilhoRecarregamento = ValueNotifier(0);

  void dispararPulsoRecarregamento() {
    notificadorGatilhoRecarregamento.value++;
  }

  final ValueNotifier<int> notificadorSessaoExpirada = ValueNotifier(0);

  void notificarSessaoExperimentalExpirada() {
    notificadorSessaoExpirada.value++;
  }

  WebSocket? _wsLiveReload;
  Future<void> Function()? aoAntesDeLimparDadosExperimentais;
  bool get isLiveReloadConectado => _wsLiveReload != null;
  final Duration intervaloReconexaoLiveReload;

  EditorDeCroqui({
    this.intervaloReconexaoLiveReload = const Duration(seconds: 4),
  }) {
    _instance = this;
  }

  String get activeBaseUrl {
    if (!isExperimentalMode.value) return _officialBaseUrl;
    var url = editorUrl.value;
    if (url == null || url.isEmpty) return '';
    if (!url.contains('://')) {
      url = 'https://$url';
    }
    return url;
  }

  bool get isEditorActive => isExperimentalMode.value;

  static String normalizarCodigo(String codigo) =>
      ValidadorCodigoELanEditor.normalizarCodigo(codigo);

  static String formatarCodigo(String codigo) =>
      ValidadorCodigoELanEditor.formatarCodigo(codigo);

  static bool ehCodigoPullRequest(String codigoOuUrl) =>
      ValidadorCodigoELanEditor.ehCodigoPullRequest(codigoOuUrl);

  static String? extrairCodigoPrevia(String input) =>
      ValidadorCodigoELanEditor.extrairCodigoPrevia(input);

  static String? extrairCodigoPreviaDeLink(dynamic entrada) =>
      ValidadorCodigoELanEditor.extrairCodigoPreviaDeLink(entrada);

  static bool ehIpv4PrivadoRfc1918(String host) =>
      ValidadorCodigoELanEditor.ehIpv4PrivadoRfc1918(host);

  static String? normalizarUrlLanRfc1918(String? bruta) =>
      ValidadorCodigoELanEditor.normalizarUrlLanRfc1918(bruta);

  static String urlPreviaParaCodigo(String codigo, {bool comHifen = true}) =>
      ValidadorCodigoELanEditor.urlPreviaParaCodigo(
        codigo,
        comHifen: comHifen,
      );

  /// Verifica se uma [url] pertence a uma sessão efêmera do Modo Experimental.
  static bool isUrlExperimental(String url) {
    final limpo = url.trim();
    if (limpo.isEmpty) return false;
    if (extrairCodigoPrevia(limpo) != null) return true;

    final uri = Uri.tryParse(limpo.contains('://') ? limpo : 'https://$limpo');
    if (uri != null) {
      final host = uri.host.toLowerCase();
      if (host == 'serving.arestaclimb.com') return false;
      if (host == dominioPrevia) return true;
      if (ehIpv4PrivadoRfc1918(host)) return true;
    }

    return _instance != null && _instance!.isExperimentalMode.value;
  }

  /// Resolve a melhor URL (Direct LAN RFC-1918 vs Cloudflare Relay) consultando `GET /{codigo}/meta`.
  Future<String> resolverUrlHibrida(
    String codigoOuUrl, {
    ClienteHttpAresta? client,
    Duration timeoutLan = const Duration(milliseconds: 1000),
  }) async {
    final codigo = extrairCodigoPrevia(codigoOuUrl);
    if (codigo == null) {
      return codigoOuUrl;
    }

    final httpClient = client ?? ClienteHttpAresta.instancia;
    final urlRelay = urlPreviaParaCodigo(codigo);
    final rotaMeta = rotaObterMetaSessaoPrevia.replaceFirst('{codigo}', codigo);

    try {
      final metaResponse = await httpClient
          .get(Uri.parse('$urlServidorPadraoPrevia$rotaMeta'))
          .timeout(const Duration(seconds: 3));

      if (metaResponse.statusCode == 200) {
        final jsonBruto = jsonDecode(metaResponse.body);
        if (jsonBruto is Map<String, dynamic>) {
          final metadados = MetadadosSessaoPrevia.fromJson(jsonBruto);
          final candidataBruta =
              (metadados.urlLocal != null &&
                  metadados.urlLocal!.trim().isNotEmpty)
              ? metadados.urlLocal
              : (metadados.ipLocal != null && metadados.portaLocal != null)
              ? 'http://${metadados.ipLocal}:${metadados.portaLocal}'
              : null;
          final localUrl = normalizarUrlLanRfc1918(candidataBruta);

          if (localUrl != null) {
            try {
              final handshakeResponse = await httpClient
                  .get(Uri.parse('$localUrl/handshake'))
                  .timeout(timeoutLan);

              if (handshakeResponse.statusCode == 200 &&
                  ValidadorCodigoELanEditor.ehHandshakeEditorValido(
                    handshakeResponse.body,
                  )) {
                AppLogger.instance.logInfo(
                  '[EditorCroqui] Conectado via Direct LAN: $localUrl',
                );
                return localUrl;
              }
            } catch (_) {}
          }
        }
      }
    } catch (e) {
      AppLogger.instance.logInfo(
        '[EditorCroqui] Descoberta LAN via broker indisponível ($e). Usando Cloudflare Relay.',
      );
    }

    AppLogger.instance.logInfo(
      '[EditorCroqui] Conectado via Cloudflare Relay: $urlRelay',
    );
    return urlRelay;
  }

  Timer? _reconnectLiveReloadTimer;

  /// Inicia a escuta de eventos WebSocket para Live Reload (exceto sessões estáticas `pr*`).
  void iniciarEscutaLiveReload(String urlBase) {
    encerrarEscutaLiveReload();
    if (ehCodigoPullRequest(urlBase)) return;

    Uri? wsUri;
    final codigo = extrairCodigoPrevia(urlBase);
    if (codigo != null) {
      wsUri = Uri.parse('wss://$dominioPrevia/$codigo/events');
    } else {
      final uri = Uri.tryParse(urlBase);
      if (uri != null && uri.host.isNotEmpty) {
        final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
        final portSuffix = uri.hasPort ? ':${uri.port}' : '';
        wsUri = Uri.parse('$scheme://${uri.host}$portSuffix/events');
      }
    }

    if (wsUri == null) return;

    AppLogger.instance.logInfo(
      '[EditorCroqui] Conectando WebSocket de Live Reload em $wsUri...',
    );
    WebSocket.connect(wsUri.toString())
        .then((ws) {
          _wsLiveReload = ws;
          AppLogger.instance.logInfo(
            '[EditorCroqui] 🟢 WebSocket de Live Reload conectado com sucesso!',
          );
          ws.listen(
            (event) {
              final reloadEvent = LiveReloadEvent.deMensagem(event.toString());
              if (reloadEvent != null) {
                AppLogger.instance.logInfo(
                  '[EditorCroqui] ⚡ Evento Live Reload recebido! Setor/ID: ${reloadEvent.setorId}',
                );
                eventoLiveReload.value = reloadEvent;
                dispararPulsoRecarregamento();
              }
            },
            onDone: () {
              _wsLiveReload = null;
              _agendarReconexaoLiveReload(urlBase);
            },
          );
        })
        .catchError((_) {
          _agendarReconexaoLiveReload(urlBase);
        });
  }

  void _agendarReconexaoLiveReload(String urlBase) {
    if (!isExperimentalMode.value) return;
    _reconnectLiveReloadTimer?.cancel();
    _reconnectLiveReloadTimer = Timer(intervaloReconexaoLiveReload, () {
      if (isExperimentalMode.value && _wsLiveReload == null) {
        iniciarEscutaLiveReload(urlBase);
      }
    });
  }

  void encerrarEscutaLiveReload() {
    _reconnectLiveReloadTimer?.cancel();
    _reconnectLiveReloadTimer = null;
    _wsLiveReload?.close();
    _wsLiveReload = null;
  }

  Future<bool> hasExperimentalData() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final indexFile = File(
        '${directory.path}/editor/experimental/indice.binarypb',
      );
      return indexFile.existsSync();
    } catch (_) {
      return false;
    }
  }

  String downloadsPath(String docsPath) => !isExperimentalMode.value
      ? '$docsPath/downloads'
      : '$docsPath/editor/experimental/downloads';

  String indicePath(String docsPath) => !isExperimentalMode.value
      ? '$docsPath/indice.binarypb'
      : '$docsPath/editor/experimental/indice.binarypb';

  String catalogoPath(String docsPath) => !isExperimentalMode.value
      ? '$docsPath/catalogo.db'
      : '$docsPath/editor/experimental/catalogo.db';

  Future<ConfiguracaoEditor> _readConfig() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final configFile = File('${directory.path}/$_configFileName');
      if (!configFile.existsSync()) return ConfiguracaoEditor.vazia;
      final content = configFile.readAsStringSync();
      if (content.trim().isEmpty) return ConfiguracaoEditor.vazia;
      final yamlDoc = loadYaml(content);
      if (yamlDoc is YamlMap) {
        return ConfiguracaoEditor.deMapa(Map<String, dynamic>.from(yamlDoc));
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[EditorConfig] Erro ao ler yaml',
        error: e,
        stackTrace: stackTrace,
      );
    }
    return ConfiguracaoEditor.vazia;
  }

  Future<void> _writeConfig(ConfiguracaoEditor config) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final configFile = File('${directory.path}/$_configFileName');
      final mapa = config.paraMapa();
      final lines = <String>[];
      for (final entry in mapa.entries) {
        if (entry.value == null) continue;
        if (entry.value is String) {
          lines.add('${entry.key}: ${jsonEncode(entry.value)}');
        } else {
          lines.add('${entry.key}: ${entry.value}');
        }
      }
      configFile.writeAsStringSync(lines.join('\n'));
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[EditorConfig] Erro ao gravar yaml',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> loadFromDisk() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final oldJsonFile = File('${directory.path}/editor_config.json');
      if (await oldJsonFile.exists()) {
        try {
          await oldJsonFile.delete();
        } catch (_) {}
      }

      final config = await _readConfig();
      if (config.isNotEmpty) {
        if (config.isDevMode) {
          isDevModeEnabled.value = true;
          AppLogger.instance.logInfo(
            '[EditorConfig] Modo Desenvolvedor ativado via disco.',
          );
        }
        if (config.isExperimental) {
          AppLogger.instance.logInfo(
            '[EditorConfig] Modo experimental detectado no boot. Executando Nuke compulsório...',
          );
          await nukeExperimentalData();
          return;
        }
        final url = config.editorUrl;
        if (url != null && url.isNotEmpty) {
          editorUrl.value = url;
        }
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[EditorConfig] Erro ao carregar configuração',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> activateExperimental({String? url}) async {
    if (url != null) {
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        url = 'http://$url';
      }
      editorUrl.value = url;
    }

    final config = await _readConfig();
    await _writeConfig(
      config.copyWith(
        editorUrl: url,
        clearEditorUrl: url == null,
        isExperimental: true,
      ),
    );

    isExperimentalMode.value = true;
    if (url != null) {
      iniciarEscutaLiveReload(url);
    }
  }

  Future<void> setDevMode(bool enabled) async {
    isDevModeEnabled.value = enabled;
    final config = await _readConfig();
    await _writeConfig(config.copyWith(isDevMode: enabled));
  }

  Future<void> disconnect() async {
    encerrarEscutaLiveReload();
    final config = await _readConfig();
    await _writeConfig(config.copyWith(isExperimental: false));
    isExperimentalMode.value = false;
  }

  Future<void> nukeExperimentalData() async {
    encerrarEscutaLiveReload();
    try {
      await aoAntesDeLimparDadosExperimentais?.call();
      final directory = await getApplicationDocumentsDirectory();
      final experimentalDir = Directory(
        '${directory.path}/editor/experimental',
      );
      if (experimentalDir.existsSync()) {
        experimentalDir.deleteSync(recursive: true);
      }
      final editedDir = Directory('${directory.path}/edited');
      if (editedDir.existsSync()) {
        editedDir.deleteSync(recursive: true);
      }
      final config = await _readConfig();
      await _writeConfig(
        config.copyWith(clearEditorUrl: true, isExperimental: false),
      );
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[EditorConfig] Erro ao limpar dados',
        error: e,
        stackTrace: stackTrace,
      );
    } finally {
      isExperimentalMode.value = false;
      editorUrl.value = null;
    }
  }
}
