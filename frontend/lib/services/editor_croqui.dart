// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:yaml/yaml.dart';
import '../aresta_api/openapi/generated/dart/previa.dart';
import 'editor_croqui/modelos/configuracao_editor.dart';
import 'http/cliente_http_aresta.dart';

/// Evento disparado quando o Editor Desktop solicita uma atualização em tempo real (Live Reload).
class LiveReloadEvent {
  final String? setorId;
  final DateTime timestamp;

  const LiveReloadEvent({this.setorId, required this.timestamp});

  /// Instancia o evento a partir do payload bruto recebido via WebSocket.
  static LiveReloadEvent? deMensagem(String mensagem) {
    try {
      final decodificado = jsonDecode(mensagem);
      return decodificado is Map
          ? deMapa(Map<String, dynamic>.from(decodificado))
          : null;
    } catch (_) {
      return null;
    }
  }

  /// Constrói o evento a partir do mapa do evento WebSocket.
  static LiveReloadEvent? deMapa(Map<String, dynamic> dados) {
    final tipo = dados['tipo'];
    final evento = dados['evento'];
    if (tipo == 'recarregar' ||
        evento == 'recarregar' ||
        tipo == 'evento' ||
        dados.containsKey('setor')) {
      final subDados = dados['dados'] is Map
          ? Map<String, dynamic>.from(dados['dados'] as Map)
          : null;
      final setorId = (dados['setor'] ??
          subDados?['setor'] ??
          subDados?['id_croqui'])?.toString();
      return LiveReloadEvent(setorId: setorId, timestamp: DateTime.now());
    }
    return null;
  }
}

/// Gerencia a conexão com um repositório editor externo (servidor local) e o modo experimental.
class EditorDeCroqui {
  static String get _officialBaseUrl =>
      RemoteConfigService.instance.officialServerUrl;
  static const String _configFileName = 'editor_config.yaml';
  static final String dominioPrevia = Uri.parse(urlServidorPadraoPrevia).host;

  static EditorDeCroqui? _instance;
  static EditorDeCroqui? get instanciaOuNula => _instance;
  static EditorDeCroqui get instance {
    assert(_instance != null, 'EditorDeCroqui não foi inicializado.');
    return _instance!;
  }

  /// URL do editor ativo. Null = modo oficial.
  final ValueNotifier<String?> editorUrl = ValueNotifier(null);

  /// Se o modo experimental (conectado ao Editor Desktop) está ativo.
  final ValueNotifier<bool> isExperimentalMode = ValueNotifier(false);

  /// Se as opções de desenvolvedor/experimental estão visíveis na UI.
  final ValueNotifier<bool> isDevModeEnabled = ValueNotifier(false);

  /// Notificador de eventos push de recarregamento em tempo real.
  final ValueNotifier<LiveReloadEvent?> eventoLiveReload = ValueNotifier(null);

  /// Notificador de gatilho para feedback visual de recarga (pulso luminoso no banner).
  final ValueNotifier<int> notificadorGatilhoRecarregamento = ValueNotifier(0);

  /// Dispara um pulso de recarregamento para animar o feedback visual nos componentes ouvintes.
  void dispararPulsoRecarregamento() {
    notificadorGatilhoRecarregamento.value++;
  }

  /// Notificador incrementado sempre que uma sessão experimental expira automaticamente
  /// (por exemplo, quando o Editor Desktop é fechado e o servidor responde HTTP 404).
  final ValueNotifier<int> notificadorSessaoExpirada = ValueNotifier(0);

  /// Emite um sinal reativo informando que a sessão experimental ativa expirou e foi encerrada.
  void notificarSessaoExperimentalExpirada() {
    notificadorSessaoExpirada.value++;
  }

  WebSocket? _wsLiveReload;

  /// Callback assíncrono executado antes de remover recursivamente o diretório experimental,
  /// permitindo fechar conexões abertas (como o arquivo `catalogo.db` do SQLite) e evitar locks de SO.
  Future<void> Function()? aoAntesDeLimparDadosExperimentais;

  /// Indica se o canal WebSocket de Live Reload está ativamente conectado.
  bool get isLiveReloadConectado => _wsLiveReload != null;

  /// Intervalo de reconexão automática do WebSocket de Live Reload.
  final Duration intervaloReconexaoLiveReload;

  EditorDeCroqui({
    this.intervaloReconexaoLiveReload = const Duration(seconds: 4),
  }) {
    _instance = this;
  }

  String get activeBaseUrl {
    if (!isExperimentalMode.value) return _officialBaseUrl;

    String? url = editorUrl.value;
    if (url == null || url.isEmpty) return '';

    // Garante que tenha scheme
    if (!url.contains('://')) {
      url = 'https://$url';
    }

    return url;
  }

  bool get isEditorActive => isExperimentalMode.value;

  /// Normaliza códigos alfanuméricos em Base36 (>= 8 caracteres).
  static String normalizarCodigo(String codigo) {
    return codigo.replaceAll(RegExp(r'[\s\-]+'), '').toLowerCase();
  }

  /// Formata um código de 8 ou mais caracteres adicionando um hífen após o quarto caractere (ex: k9x2-p83a, pr12-34567).
  static String formatarCodigo(String codigo) {
    final norm = normalizarCodigo(codigo);
    if (norm.length >= 8) {
      return '${norm.substring(0, 4)}-${norm.substring(4)}';
    }
    return norm;
  }

  static bool _ehSegmentoCodigoValido(String bruto) {
    final limpo = bruto.trim().toLowerCase();
    if (!RegExp(r'^[0-9a-z]{4}[\s\-]?[0-9a-z]{4,}$').hasMatch(limpo)) {
      return false;
    }
    final norm = normalizarCodigo(limpo);
    if (norm.startsWith('pr')) {
      return RegExp(r'^pr0*[1-9]\d*$').hasMatch(norm);
    }
    return norm.length == 8 && RegExp(r'^[0-9a-z]{8}$').hasMatch(norm);
  }

  /// Verifica se o código ou URL pertence a uma instância estática de Pull Request (`pr*`).
  static bool ehCodigoPullRequest(String codigoOuUrl) {
    final codigo = extrairCodigoPrevia(codigoOuUrl) ?? normalizarCodigo(codigoOuUrl);
    return codigo.length >= 8 && RegExp(r'^pr0*[1-9]\d*$').hasMatch(codigo);
  }

  /// Extrai o código de sessão de prévia (>= 8 caracteres) de uma URL canônica previa.arestaclimb.com ou de uma string digitada.
  /// Suporta tanto o formato contínuo ("abcdefgh") quanto o formato com hífen ("abcd-efgh") e códigos de PR ("pr00-0042", "pr12-34567").
  static String? extrairCodigoPrevia(String input) {
    final limpo = input.trim();
    if (limpo.isEmpty) return null;

    final uri = Uri.tryParse(limpo.contains('://') ? limpo : 'https://$limpo');
    if (uri != null) {
      if (uri.host.toLowerCase() == dominioPrevia) {
        final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
        if (segments.isNotEmpty) {
          if (segments.first.toLowerCase() == 'resumo') {
            return null;
          }
          if (_ehSegmentoCodigoValido(segments.first)) {
            return normalizarCodigo(segments.first);
          }
        }
      }
    }

    // Se for apenas o código digitado
    if (_ehSegmentoCodigoValido(limpo)) {
      return normalizarCodigo(limpo);
    }

    return null;
  }

  /// Extrai o código de sessão de prévia a partir de um Deep Link (`https://previa.arestaclimb.com/<codigo>` ou `aresta://previa/<codigo>`).
  static String? extrairCodigoPreviaDeLink(dynamic entrada) {
    if (entrada == null) return null;
    final uri = entrada is Uri
        ? entrada
        : Uri.tryParse(entrada.toString().trim());
    if (uri == null) return null;

    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();

    if ((scheme == 'https' || scheme == 'http') && host == dominioPrevia) {
      if (segments.isNotEmpty && segments.first.toLowerCase() != 'resumo') {
        if (_ehSegmentoCodigoValido(segments.first)) {
          return normalizarCodigo(segments.first);
        }
      }
    } else if (scheme == 'aresta' && host == 'previa') {
      if (segments.isNotEmpty && _ehSegmentoCodigoValido(segments.first)) {
        return normalizarCodigo(segments.first);
      }
    }
    return null;
  }

  /// Verifica se uma [url] pertence a uma sessão efêmera do Modo Experimental
  /// (Cloudflare Relay `previa.arestaclimb.com`, IPs de rede local LAN,
  /// ou quando a instância ativa de [EditorDeCroqui] está com [isExperimentalMode] habilitado).
  ///
  /// Utilizado pela camada de rede para evitar o envio de alertas falsos ao Crashlytics
  /// quando o Editor Desktop é encerrado pelo autor.
  static bool isUrlExperimental(String url) {
    final limpo = url.trim();
    if (limpo.isEmpty) return false;

    if (extrairCodigoPrevia(limpo) != null) {
      return true;
    }

    final uri = Uri.tryParse(limpo.contains('://') ? limpo : 'https://$limpo');
    if (uri != null) {
      final host = uri.host.toLowerCase();
      if (host == 'serving.arestaclimb.com') {
        return false;
      }
      if (host == dominioPrevia) {
        return true;
      }
      if (_isHostRedeLocalPrivada(host)) {
        return true;
      }
    }

    if (_instance != null && _instance!.isExperimentalMode.value) {
      return true;
    }

    return false;
  }

  /// Identifica estritamente se [host] é um literal IPv4 pertencente às faixas privadas RFC-1918
  /// (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`).
  static bool ehIpv4PrivadoRfc1918(String host) {
    final partes = host.trim().split('.');
    if (partes.length != 4) return false;
    final octetos = <int>[];
    for (final parte in partes) {
      if (parte.isEmpty || parte.length > 3) return false;
      final valor = int.tryParse(parte);
      if (valor == null || valor < 0 || valor > 255 || valor.toString() != parte) {
        return false;
      }
      octetos.add(valor);
    }
    final o0 = octetos[0];
    final o1 = octetos[1];
    return o0 == 10 ||
        (o0 == 172 && o1 >= 16 && o1 <= 31) ||
        (o0 == 192 && o1 == 168);
  }

  /// Normaliza e valida uma URL candidata de atalho LAN (`http://{ip_rfc1918}:{1024..65535}`).
  ///
  /// Retorna `null` para qualquer esquema não-HTTP, credenciais embutidas, caminho/query/fragmento,
  /// porta privilegiada (`< 1024`) ou host fora de RFC-1918 (`127.0.0.1`, `169.254.169.254`, IPs públicos).
  static String? normalizarUrlLanRfc1918(String? bruta) {
    if (bruta == null || bruta.trim().isEmpty) return null;
    final uri = Uri.tryParse(bruta.trim());
    if (uri == null ||
        uri.scheme != 'http' ||
        uri.userInfo.isNotEmpty ||
        !uri.hasPort ||
        uri.port < 1024 ||
        uri.port > 65535 ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasQuery ||
        uri.hasFragment ||
        !ehIpv4PrivadoRfc1918(uri.host)) {
      return null;
    }
    return 'http://${uri.host}:${uri.port}';
  }

  static bool _isHostRedeLocalPrivada(String host) => ehIpv4PrivadoRfc1918(host);

  static bool _ehHandshakeEditorValido(String corpo) {
    try {
      final decodificado = jsonDecode(corpo);
      if (decodificado is Map) {
        return decodificado['status'] == 'conectado';
      }
    } catch (_) {}
    return false;
  }

  /// Constrói a URL canônica de prévia a partir de um código (com hífen por padrão para legibilidade: https://previa.arestaclimb.com/abcd-efgh).
  static String urlPreviaParaCodigo(String codigo, {bool comHifen = true}) {
    final norm = normalizarCodigo(codigo);
    final codExibicao = (comHifen && norm.length >= 8)
        ? '${norm.substring(0, 4)}-${norm.substring(4)}'
        : norm;
    return 'https://$dominioPrevia/$codExibicao';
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
      // 1. Consulta metadados tipados da sessão no relay oficial
      final metaResponse = await httpClient
          .get(Uri.parse('$urlServidorPadraoPrevia$rotaMeta'))
          .timeout(const Duration(seconds: 3));

      if (metaResponse.statusCode == 200) {
        final jsonBruto = jsonDecode(metaResponse.body);
        if (jsonBruto is Map<String, dynamic>) {
          final metadados = MetadadosSessaoPrevia.fromJson(jsonBruto);
          final candidataBruta =
              (metadados.urlLocal != null && metadados.urlLocal!.trim().isNotEmpty)
                  ? metadados.urlLocal
                  : (metadados.ipLocal != null && metadados.portaLocal != null)
                      ? 'http://${metadados.ipLocal}:${metadados.portaLocal}'
                      : null;
          final localUrl = normalizarUrlLanRfc1918(candidataBruta);

          if (localUrl != null) {
            // 2. Sonda a rede local apenas para origens RFC-1918 estritas
            try {
              final handshakeResponse = await httpClient
                  .get(Uri.parse('$localUrl/handshake'))
                  .timeout(timeoutLan);

              if (handshakeResponse.statusCode == 200 &&
                  _ehHandshakeEditorValido(handshakeResponse.body)) {
                AppLogger.instance.logInfo(
                  '[EditorCroqui] Conectado via Direct LAN: $localUrl',
                );
                return localUrl;
              }
            } catch (_) {
              // LAN inalcançável (4G ou Wi-Fi público com isolamento de clientes)
            }
          }
        }
      }
    } catch (e) {
      AppLogger.instance.logInfo(
        '[EditorCroqui] Descoberta LAN via broker indisponível ($e). Usando Cloudflare Relay.',
      );
    }

    // Fallback: Retransmissor na Nuvem
    AppLogger.instance.logInfo(
      '[EditorCroqui] Conectado via Cloudflare Relay: $urlRelay',
    );
    return urlRelay;
  }

  Timer? _reconnectLiveReloadTimer;

  /// Inicia a escuta de eventos WebSocket para Live Reload.
  /// Sessões estáticas de Pull Request (`pr*`) não utilizam WebSocket de Live Reload.
  void iniciarEscutaLiveReload(String urlBase) {
    encerrarEscutaLiveReload();

    if (ehCodigoPullRequest(urlBase)) {
      return;
    }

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
    WebSocket.connect(wsUri.toString()).then((ws) {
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
    }).catchError((_) {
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

  /// Encerra a conexão WebSocket de Live Reload.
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

  String downloadsPath(String docsPath) {
    if (!isExperimentalMode.value) {
      return '$docsPath/downloads';
    }
    return '$docsPath/editor/experimental/downloads';
  }

  String indicePath(String docsPath) {
    if (!isExperimentalMode.value) {
      return '$docsPath/indice.binarypb';
    }
    return '$docsPath/editor/experimental/indice.binarypb';
  }

  /// Retorna o caminho do banco SQLite local `catalogo.db`, isolado por modo (oficial vs experimental).
  String catalogoPath(String docsPath) {
    if (!isExperimentalMode.value) {
      return '$docsPath/catalogo.db';
    }
    return '$docsPath/editor/experimental/catalogo.db';
  }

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

      // Migração: se existir o JSON antigo, tentamos excluir para limpar
      final oldJsonFile = File('${directory.path}/editor_config.json');
      if (await oldJsonFile.exists()) {
        try {
          await oldJsonFile.delete();
        } catch (_) {}
      }

      final config = await _readConfig();
      if (config.isNotEmpty) {
        final url = config.editorUrl;
        final experimental = config.isExperimental;
        final devMode = config.isDevMode;

        // Dev Mode sempre persiste
        if (devMode) {
          isDevModeEnabled.value = true;
          AppLogger.instance.logInfo(
            '[EditorConfig] Modo Desenvolvedor ativado via disco.',
          );
        }

        // Se o app foi fechado em modo experimental, limpamos tudo ao abrir (Sessão Volátil)
        if (experimental) {
          AppLogger.instance.logInfo(
            '[EditorConfig] Modo experimental detectado no boot. Executando Nuke compulsório...',
          );
          await nukeExperimentalData();
          return;
        }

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

  /// Ativa o modo experimental conectando à URL fornecida.
  /// No modo experimental simplificado, a sessão permanece ativa enquanto o aplicativo estiver aberto,
  /// sem limite de tempo ou temporizador regressivo.
  Future<void> activateExperimental({String? url}) async {
    if (url != null) {
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        url = 'http://$url';
      }
      editorUrl.value = url;
    }

    final config = await _readConfig();
    final novaConfig = config.copyWith(
      editorUrl: url,
      clearEditorUrl: url == null,
      isExperimental: true,
    );
    await _writeConfig(novaConfig);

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

  /// Limpa todos os dados experimentais baixados e desconecta do editor desktop.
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
        config.copyWith(
          clearEditorUrl: true,
          isExperimental: false,
        ),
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
