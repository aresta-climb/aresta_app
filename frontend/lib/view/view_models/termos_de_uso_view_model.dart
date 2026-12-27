// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/telemetria.dart';

/// Modelo de apresentação (MVVM) da página de Termos de Uso e Política de Privacidade.
///
/// Gerencia o carregamento assíncrono dos documentos Markdown por idioma, a leitura do
/// carimbo de aceite prévio em [SharedPreferences], a abertura de links externos e a
/// observabilidade em [TelemetryService] e [AppLogger] sem depender de `material.dart` ou `BuildContext`.
class TermosDeUsoViewModel extends ChangeNotifier {
  bool _aceitoMarcado = false;
  bool _falhaCarregamento = false;
  String? _termosMarkdown;
  String? _politicaMarkdown;
  String? _carimboAceite;
  int _geracaoCarga = 0;
  bool _descartado = false;

  /// Indica se a caixa de concordância com os Termos foi marcada pelo usuário.
  bool get aceitoMarcado => _aceitoMarcado;

  /// Indica se a última tentativa de leitura dos assets legais falhou.
  bool get falhaCarregamento => _falhaCarregamento;

  /// Conteúdo Markdown carregado dos Termos de Uso (ou mensagem de erro localizada).
  String? get termosMarkdown =>
      _falhaCarregamento ? t.legal.erroTermos : _termosMarkdown;

  /// Conteúdo Markdown carregado da Política de Privacidade (ou mensagem de erro localizada).
  String? get politicaMarkdown =>
      _falhaCarregamento ? t.legal.erroPolitica : _politicaMarkdown;

  /// Carimbo ISO-8601 do aceite legal registrado em `SharedPreferences`, quando existente.
  String? get carimboAceite => _carimboAceite;

  /// Atualiza o estado da caixa de concordância.
  void definirAceitoMarcado(bool valor) {
    if (_descartado || _aceitoMarcado == valor) return;
    _aceitoMarcado = valor;
    notifyListeners();
  }

  /// Carrega os documentos legais do [bundle] para o [idioma] ativo, protegendo contra
  /// respostas fora de ordem em trocas rápidas de idioma.
  Future<void> carregarDocumentos({
    required AssetBundle bundle,
    required bool exibirBotaoAceite,
    IdiomaApp? idiomaOverride,
  }) async {
    final geracao = ++_geracaoCarga;
    final idioma = idiomaOverride ?? ControladorIdiomaApp.instancia.idiomaAtual;
    try {
      String? timestampAceite = _carimboAceite;
      if (!exibirBotaoAceite && timestampAceite == null) {
        final prefs = await SharedPreferences.getInstance();
        timestampAceite = prefs.getString('accepted_legal_timestamp');
      }

      final prefixo = idioma == IdiomaApp.portugues
          ? 'legal/repo/public/docs'
          : 'legal/repo/public/docs/${idioma.codigoIso}';
      final termos = await bundle.loadString('$prefixo/termos-de-uso.md');
      final politica = await bundle.loadString(
        '$prefixo/politica-de-privacidade.md',
      );
      if (_descartado || geracao != _geracaoCarga) return;
      _carimboAceite = timestampAceite;
      _falhaCarregamento = false;
      _termosMarkdown = termos;
      _politicaMarkdown = politica;
      notifyListeners();
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'carregar_documentos_legais',
        error: e,
        stackTrace: stackTrace,
      );
      if (_descartado || geracao != _geracaoCarga) return;
      _falhaCarregamento = true;
      _termosMarkdown = t.legal.erroTermos;
      _politicaMarkdown = t.legal.erroPolitica;
      notifyListeners();
    }
  }

  /// Processa o toque em um hiperlink Markdown; retorna `true` quando o destino é a
  /// Política de Privacidade interna (para que a camada de View abra o modal correspondente).
  Future<bool> processarToqueLink(String? href) async {
    if (href == null) return false;
    if (href == '#privacy-policy' ||
        href.toUpperCase().contains('PRIVACIDADE')) {
      return true;
    }

    TelemetryService.instance.logLinkExterno(href, 'termos_uso');
    final url = Uri.parse(href);
    try {
      final abriu = await launchUrl(url, mode: LaunchMode.platformDefault);
      if (!abriu) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'abrir_link_termos',
        error: e,
        stackTrace: stackTrace,
      );
    }
    return false;
  }

  /// Registra a abertura do modal da Política de Privacidade.
  void registrarAberturaPoliticaPrivacidade() {
    TelemetryService.instance.logAcaoConfiguracoes(
      'abrir_politica_privacidade',
    );
  }

  /// Registra a confirmação de aceite dos Termos de Uso.
  void registrarAceiteTermos() {
    TelemetryService.instance.logAcaoConfiguracoes('aceitar_termos_uso');
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
