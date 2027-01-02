// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import '../../services/avaliacao_loja/resolvedor_url_loja.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/remote_config.dart';
import '../../services/firebase/telemetria.dart';

/// Modelo de apresentação (MVVM) do verificador não bloqueante de versão instalada do aplicativo.
///
/// Consulta `PackageInfo` em segundo plano, escuta [RemoteConfigService] reativamente,
/// classifica o estado entre bloqueio duro (*Hard Block*), aviso permanente (*Soft Block*)
/// e sugestão descartável (*Recommended*), e emite os eventos analíticos correspondentes.
class VerificadorVersaoAppViewModel extends ChangeNotifier {
  RemoteConfigService _remoteConfig;
  final Future<PackageInfo> Function() _carregarPackageInfoFn;
  int _numeroBuildAtual = 0;
  bool _bannerRecomendadoFechado = false;
  bool _descartado = false;

  /// Cria uma instância de [VerificadorVersaoAppViewModel] e inicia a leitura assíncrona da versão.
  VerificadorVersaoAppViewModel({
    Object? remoteConfigService,
    Future<PackageInfo> Function()? carregarPackageInfo,
  }) : _remoteConfig =
           (remoteConfigService as RemoteConfigService?) ??
           RemoteConfigService.instance,
       _carregarPackageInfoFn = carregarPackageInfo ?? PackageInfo.fromPlatform {
    _remoteConfig.addListener(_aoMudarRemoteConfig);
    unawaited(_remoteConfig.initialize());
    unawaited(_carregarPackageInfo());
  }

  /// Resolve a URL da loja oficial correspondente à plataforma (`iOS` via Remote Config com padrão oficial ou `Android` via Play Store).
  static String obterUrlLojaDeFonte(
    Object? remoteConfigService, {
    required bool isIOS,
  }) {
    final servico =
        (remoteConfigService as RemoteConfigService?) ??
        RemoteConfigService.instance;
    return ResolvedorUrlLoja.obterUrlLoja(
      isIOS: isIOS,
      urlStoreIos: servico.storeUrlIos,
    );
  }

  bool get _ehPlataformaIos =>
      defaultTargetPlatform == TargetPlatform.iOS || Platform.isIOS;

  /// URL da loja oficial aplicável à plataforma em execução.
  String get urlLojaPlataformaAtual =>
      obterUrlLojaDeFonte(_remoteConfig, isIOS: _ehPlataformaIos);

  /// Indica se a versão instalada é inferior à `hard_min_version` e exige bloqueio integral.
  bool get exigeBloqueioDuro =>
      _remoteConfig.hardMinVersion > 0 &&
      _numeroBuildAtual > 0 &&
      _numeroBuildAtual < _remoteConfig.hardMinVersion;

  /// Indica se deve ser exibido o banner laranja permanente (`soft_min_version`).
  bool get exibirBannerSuave =>
      !exigeBloqueioDuro &&
      _remoteConfig.softMinVersion > 0 &&
      _numeroBuildAtual > 0 &&
      _numeroBuildAtual < _remoteConfig.softMinVersion;

  /// Indica se deve ser exibido o banner azul descartável (`recommended_version`).
  bool get exibirBannerRecomendado =>
      !exigeBloqueioDuro &&
      !exibirBannerSuave &&
      _remoteConfig.recommendedVersion > 0 &&
      _numeroBuildAtual > 0 &&
      _numeroBuildAtual < _remoteConfig.recommendedVersion &&
      !_bannerRecomendadoFechado;

  /// Atualiza a instância observada de [RemoteConfigService] caso o widget pai seja reconstruído com outra fonte.
  void atualizarFonteRemota(Object? novaFonte) {
    final novoServico =
        (novaFonte as RemoteConfigService?) ?? RemoteConfigService.instance;
    if (!identical(novoServico, _remoteConfig)) {
      _remoteConfig.removeListener(_aoMudarRemoteConfig);
      _remoteConfig = novoServico;
      _remoteConfig.addListener(_aoMudarRemoteConfig);
      _aoMudarRemoteConfig();
    }
  }

  /// Fecha o banner de atualização recomendada durante a sessão atual.
  void fecharBannerRecomendado() {
    if (_descartado || _bannerRecomendadoFechado) return;
    _bannerRecomendadoFechado = true;
    _sincronizarAvisoVersao();
    notifyListeners();
  }

  /// Abre a loja oficial de aplicativos correspondente ao sistema operacional (com fallback HTTPS no Android).
  Future<void> abrirLoja() async {
    await ResolvedorUrlLoja.abrirLojaExterna(
      isIOS: _ehPlataformaIos,
      urlStoreIos: _remoteConfig.storeUrlIos,
    );
  }

  void _sincronizarAvisoVersao() {
    OrquestradorAvaliacaoLoja.registrarAvisoVersaoAtivo(
      this,
      ativo: exigeBloqueioDuro || exibirBannerSuave || exibirBannerRecomendado,
    );
  }

  void _aoMudarRemoteConfig() {
    if (_descartado) return;
    _sincronizarAvisoVersao();
    _verificarERegistrarTelemetria();
    notifyListeners();
  }

  Future<void> _carregarPackageInfo() async {
    try {
      final info = await _carregarPackageInfoFn();
      final buildNumber = int.tryParse(info.buildNumber) ?? 0;
      if (_descartado) return;
      _numeroBuildAtual = buildNumber;
      _sincronizarAvisoVersao();
      _verificarERegistrarTelemetria();
      notifyListeners();
    } on MissingPluginException {
      AppLogger.instance.logAviso(
        'PackageInfo indisponível neste ambiente; verificação de versão mantida inativa.',
        origem: 'verificador_versao',
        acao: 'package_info_indisponivel',
      );
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro inesperado ao consultar PackageInfo no verificador de versão',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  void _verificarERegistrarTelemetria() {
    if (_numeroBuildAtual <= 0) return;
    final hardMin = _remoteConfig.hardMinVersion;
    final softMin = _remoteConfig.softMinVersion;
    final recMin = _remoteConfig.recommendedVersion;

    if (hardMin > 0 && _numeroBuildAtual < hardMin) {
      TelemetryService.instance.logAppVersionHardBlock();
    } else if (softMin > 0 && _numeroBuildAtual < softMin) {
      TelemetryService.instance.logAppVersionSoftBlock();
    } else if (recMin > 0 && _numeroBuildAtual < recMin) {
      TelemetryService.instance.logAppVersionRecommendedUpdate();
    }
  }

  @override
  void dispose() {
    _descartado = true;
    OrquestradorAvaliacaoLoja.registrarAvisoVersaoAtivo(this, ativo: false);
    _remoteConfig.removeListener(_aoMudarRemoteConfig);
    super.dispose();
  }
}
