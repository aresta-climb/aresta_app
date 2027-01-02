// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../caderneta/repositorio_caderneta.dart';
import '../editor_croqui.dart';
import '../feedback/gravador_breadcrumbs.dart';
import '../firebase/app_logger.dart';
import '../firebase/remote_config.dart';
import '../firebase/telemetria.dart';
import 'armazenamento_avaliacao_loja.dart';
import 'canal_avaliacao_loja.dart';
import 'formatador_trilha_breadcrumbs.dart';
import 'resolvedor_url_loja.dart';

/// Gatilhos de momento calmo que podem acionar o convite nativo de avaliação (`PMA-0056`).
enum GatilhoAvaliacaoLoja {
  /// Disparo imediatamente após o salvamento de uma nova cadena concluída (`isCadena`).
  cadena('cadena'),

  /// Disparo após retorno calmo de um croqui para tela raiz sem Guardião de Saída.
  retornoCroqui('retorno_croqui');

  /// Valor serializado no parâmetro `gatilho` da telemetria GA4.
  final String valorTelemetria;

  const GatilhoAvaliacaoLoja(this.valorTelemetria);
}

/// Origens da Camada 1 (atalho passivo sob demanda) registradas no GA4.
enum OrigemAvaliacaoManual {
  /// Cartão na Seção 2 ("Aplicativo e Comunidade") da aba Perfil (`HubPerfilCadernetaPage`).
  comunidade('comunidade'),

  /// Botão secundário no modal de Beta Aberto (`ModalBetaAberto`).
  modalBeta('modal_beta');

  /// Valor serializado no parâmetro `origem` da telemetria GA4.
  final String valorTelemetria;

  const OrigemAvaliacaoManual(this.valorTelemetria);
}

/// Contexto transitório da interface fornecido ao orquestrador sem acoplar `lib/services/` a ViewModels.
@immutable
class ContextoAvaliacaoLoja {
  /// Indica se algum modo especial bloqueador está ativo (modo experimental, Editor Desktop,
  /// aviso de atualização obrigatória/suave ou conta em carência de exclusão).
  final bool modoEspecialAtivo;

  /// Indica se o modal Guardião de Saída (`ModalConfirmacaoSaida`) foi exibido nesta transição.
  final bool guardiaoSaidaExibido;

  /// Cria um [ContextoAvaliacaoLoja] imutável.
  const ContextoAvaliacaoLoja({
    this.modoEspecialAtivo = false,
    this.guardiaoSaidaExibido = false,
  });
}

/// Coordenador central de elegibilidade, proteções, abertura manual e telemetria
/// da avaliação não invasiva nas lojas (`PMA-0056`).
///
/// Opera 100% offline-first (acumulando sinais locais sem rede e suprimindo o diálogo
/// nativo quando sem conexão), mantém orçamento `< 4 ms` na thread principal e reporta
/// apenas falhas inesperadas ao Sentry via [AppLogger.logError].
class OrquestradorAvaliacaoLoja {
  final ArmazenamentoAvaliacaoLoja _armazenamento;
  final RemoteConfigService? _remoteConfigInjetado;
  final TelemetryService? _telemetriaInjetada;
  final CanalAvaliacaoLoja? _canalInjetado;
  final GravadorBreadcrumbs? _breadcrumbsInjetados;
  final Future<bool> Function() _verificarOnline;
  final Future<String> Function() _obterVersaoApp;
  final LancadorUrlExterno? _lancadorUrl;
  final DateTime Function() _relogioUtc;
  final bool? _ehIosOverride;
  final bool? _emAmbienteTesteOverride;

  bool _avaliacaoEmAndamento = false;

  static OrquestradorAvaliacaoLoja? _instanciaCompartilhada;
  static final Set<Object> _fontesAvisoVersaoAtivo = <Object>{};

  /// Instância compartilhada padrão do orquestrador de avaliação nas lojas.
  static OrquestradorAvaliacaoLoja get instancia =>
      _instanciaCompartilhada ??= OrquestradorAvaliacaoLoja();

  /// Permite substituir a instância compartilhada em testes de integração.
  static set instancia(OrquestradorAvaliacaoLoja valor) {
    _instanciaCompartilhada = valor;
  }

  /// Registra ou remove uma fonte de aviso/bloqueio de versão ativo na interface
  /// (`exigeBloqueioDuro`, `exibirBannerSuave` ou `exibirBannerRecomendado`).
  static void registrarAvisoVersaoAtivo(Object fonte, {required bool ativo}) {
    if (ativo) {
      _fontesAvisoVersaoAtivo.add(fonte);
    } else {
      _fontesAvisoVersaoAtivo.remove(fonte);
    }
  }

  /// Indica se há algum aviso ou bloqueio de versão ativo na interface.
  static bool get existeAvisoVersaoAtivo => _fontesAvisoVersaoAtivo.isNotEmpty;

  /// Restaura a instância compartilhada e os registros estáticos de contexto após testes.
  static void redefinirParaTestes() {
    _instanciaCompartilhada = null;
    _fontesAvisoVersaoAtivo.clear();
  }

  static bool get _modoExperimentalAtivo {
    final editor = EditorDeCroqui.instanciaOuNula;
    return editor != null &&
        (editor.isExperimentalMode.value || editor.isLiveReloadConectado);
  }

  /// Compõe o [ContextoAvaliacaoLoja] observando modo experimental / Editor Desktop,
  /// carência de exclusão agendada da conta e avisos de versão ativos na tela.
  ContextoAvaliacaoLoja construirContextoAtual({
    bool guardiaoSaidaExibido = false,
  }) {
    final emCarenciaExclusao =
        RepositorioCadernetaLocal
            .instanciaOuNula
            ?.perfilNotifier
            .value
            .estaEmCarenciaExclusao ??
        false;
    return ContextoAvaliacaoLoja(
      modoEspecialAtivo:
          _modoExperimentalAtivo || emCarenciaExclusao || existeAvisoVersaoAtivo,
      guardiaoSaidaExibido: guardiaoSaidaExibido,
    );
  }

  /// Cria um [OrquestradorAvaliacaoLoja] com fronteiras injetáveis para testes determinísticos.
  OrquestradorAvaliacaoLoja({
    ArmazenamentoAvaliacaoLoja? armazenamento,
    RemoteConfigService? remoteConfig,
    TelemetryService? telemetria,
    CanalAvaliacaoLoja? canal,
    GravadorBreadcrumbs? breadcrumbs,
    Future<bool> Function()? verificarOnline,
    Future<String> Function()? obterVersaoApp,
    LancadorUrlExterno? lancadorUrl,
    DateTime Function()? relogioLocal,
    DateTime Function()? relogioUtc,
    bool? ehIosOverride,
    bool? emAmbienteTesteOverride,
  }) : _armazenamento =
           armazenamento ??
           ArmazenamentoAvaliacaoLoja(relogioLocal: relogioLocal),
       _remoteConfigInjetado = remoteConfig,
       _telemetriaInjetada = telemetria,
       _canalInjetado = canal,
       _breadcrumbsInjetados = breadcrumbs,
       _verificarOnline = verificarOnline ?? _verificarConectividadePadrao,
       _obterVersaoApp = obterVersaoApp ?? _obterVersaoPadrao,
       _lancadorUrl = lancadorUrl,
       _relogioUtc = relogioUtc ?? (() => DateTime.now().toUtc()),
       _ehIosOverride = ehIosOverride,
       _emAmbienteTesteOverride = emAmbienteTesteOverride;

  RemoteConfigService get _remoteConfig =>
      _remoteConfigInjetado ?? RemoteConfigService.instance;

  TelemetryService get _telemetria =>
      _telemetriaInjetada ?? TelemetryService.instance;

  CanalAvaliacaoLoja get _canal =>
      _canalInjetado ?? CanalAvaliacaoLojaMetodo.instancia;

  GravadorBreadcrumbs get _breadcrumbs =>
      _breadcrumbsInjetados ?? GravadorBreadcrumbs.instance;

  bool get _ehIos =>
      _ehIosOverride ??
      (defaultTargetPlatform == TargetPlatform.iOS || Platform.isIOS);

  String get _plataformaTelemetria => _ehIos ? 'ios' : 'android';

  static Future<bool> _verificarConectividadePadrao() async {
    final resultados = await Connectivity().checkConnectivity();
    return resultados.any((tipo) => tipo != ConnectivityResult.none);
  }

  static Future<String> _obterVersaoPadrao() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

  /// Registra o dia calendário local atual como dia ativo de uso do aplicativo.
  Future<void> registrarDiaUsoApp() => _armazenamento.registrarDiaUsoApp();

  /// Registra o dia calendário local atual como dia de abertura de croqui,
  /// ignorando sessões efêmeras do Modo Experimental / Editor Desktop.
  Future<void> registrarDiaUsoCroqui() async {
    if (_modoExperimentalAtivo) return;
    await _armazenamento.registrarDiaUsoCroqui();
  }

  /// Incrementa a contagem acumulada de novas cadenas concluídas (`isCadena`),
  /// ignorando sessões efêmeras do Modo Experimental / Editor Desktop.
  Future<int> registrarNovaCadenaConcluida() async {
    if (_modoExperimentalAtivo) {
      return (await _armazenamento.carregarEstado()).totalCadenas;
    }
    return _armazenamento.incrementarCadenasConcluidas();
  }

  /// Registra o instante UTC de um atrito elegível (feedback enviado ou falha definitiva de croqui),
  /// ignorando sessões efêmeras do Modo Experimental / Editor Desktop.
  Future<void> registrarAtrito() async {
    if (_modoExperimentalAtivo) return;
    await _armazenamento.registrarAtrito(instanteUtc: _relogioUtc());
  }

  /// Aciona o atalho passivo da Camada 1, silenciando convites automáticos por `silencioManualDias`
  /// e abrindo diretamente a loja oficial (com `action=write-review` no iOS e fallback HTTPS no Android).
  Future<bool> abrirLojaManualmente({
    required OrigemAvaliacaoManual origem,
  }) async {
    await _armazenamento.registrarCliqueManual(instanteUtc: _relogioUtc());
    final abriu = await ResolvedorUrlLoja.abrirLojaExterna(
      isIOS: _ehIos,
      urlStoreIos: _remoteConfig.storeUrlIos,
      paraAvaliacao: true,
      lancador: _lancadorUrl,
    );
    await _telemetria.logAcaoAvaliacaoLoja(
      acao: 'abrir_loja_manual',
      origem: origem.valorTelemetria,
      plataforma: _plataformaTelemetria,
      sucesso: abriu,
    );
    return abriu;
  }

  static bool _dentroDaJanelaDias({
    required int? instanteAnteriorMs,
    required DateTime agoraUtc,
    required int diasJanela,
  }) {
    if (instanteAnteriorMs == null) return false;
    final decorridoMs = agoraUtc.millisecondsSinceEpoch - instanteAnteriorMs;
    return decorridoMs >= 0 &&
        decorridoMs < Duration(days: diasJanela).inMilliseconds;
  }

  Future<void> _emitirSuprimido({
    required GatilhoAvaliacaoLoja gatilho,
    required String motivo,
  }) => _telemetria.logAcaoAvaliacaoLoja(
    acao: 'suprimido_elegivel',
    gatilho: gatilho.valorTelemetria,
    motivo: motivo,
    plataforma: _plataformaTelemetria,
  );

  /// Avalia a pré-condição de elegibilidade e as 9 guardas determinísticas da `PMA-0056`,
  /// disparando o canal nativo quando todas forem satisfeitas.
  ///
  /// Retorna `true` apenas quando o canal nativo confirma `StatusAvaliacaoLojaNativa.solicitado`.
  Future<bool> avaliarEDispararSeElegivel({
    required GatilhoAvaliacaoLoja gatilho,
    ContextoAvaliacaoLoja contexto = const ContextoAvaliacaoLoja(),
  }) async {
    if (_avaliacaoEmAndamento) return false;
    _avaliacaoEmAndamento = true;
    try {
      final estado = await _armazenamento.carregarEstado();
      final diasApp = estado.diasUsoApp.length;
      final diasCroqui = estado.diasUsoCroqui.length;
      final totalCadenas = estado.totalCadenas;

      final elegivel =
          diasApp >= _remoteConfig.avaliacaoLojaMinDiasApp &&
          (totalCadenas >= _remoteConfig.avaliacaoLojaMinCadenas ||
              diasCroqui >= _remoteConfig.avaliacaoLojaMinDiasCroqui);
      if (!elegivel) {
        return false;
      }

      // Guarda 1 — Ambiente de testes automatizados (aborto silencioso sem telemetria nem persistência)
      final emTeste =
          _emAmbienteTesteOverride ?? await _canal.estaEmAmbienteTeste();
      if (emTeste) {
        return false;
      }

      // Guarda 2 — Kill-switch remoto
      if (!_remoteConfig.avaliacaoLojaAtiva) {
        await _emitirSuprimido(gatilho: gatilho, motivo: 'flag_desligada');
        return false;
      }

      // Guarda 3 — Contexto especial ou Guardião de Saída
      if (contexto.guardiaoSaidaExibido) {
        await _emitirSuprimido(gatilho: gatilho, motivo: 'guardiao_saida');
        return false;
      }
      if (contexto.modoEspecialAtivo) {
        await _emitirSuprimido(gatilho: gatilho, motivo: 'modo_especial');
        return false;
      }

      final agoraUtc = _relogioUtc();

      // Guarda 4 — Silêncio pós-clique manual (365 dias)
      if (_dentroDaJanelaDias(
        instanteAnteriorMs: estado.ultimoCliqueManualMs,
        agoraUtc: agoraUtc,
        diasJanela: _remoteConfig.avaliacaoLojaSilencioManualDias,
      )) {
        await _emitirSuprimido(gatilho: gatilho, motivo: 'pos_clique_manual');
        return false;
      }

      final versaoAtual = (await _obterVersaoApp()).trim();

      // Guarda 5 — Trava de mesma versão
      if (_remoteConfig.avaliacaoLojaBloquearMesmaVersao &&
          estado.ultimaVersaoPedida != null &&
          estado.ultimaVersaoPedida == versaoAtual) {
        await _emitirSuprimido(gatilho: gatilho, motivo: 'mesma_versao');
        return false;
      }

      // Guarda 6 — Cooldown entre pedidos (120 dias)
      if (_dentroDaJanelaDias(
        instanteAnteriorMs: estado.ultimoPedidoMs,
        agoraUtc: agoraUtc,
        diasJanela: _remoteConfig.avaliacaoLojaCooldownDias,
      )) {
        await _emitirSuprimido(gatilho: gatilho, motivo: 'cooldown');
        return false;
      }

      // Guarda 7 — Pausa de atrito recente (14 dias)
      if (_dentroDaJanelaDias(
        instanteAnteriorMs: estado.ultimoAtritoMs,
        agoraUtc: agoraUtc,
        diasJanela: _remoteConfig.avaliacaoLojaCooldownAtritoDias,
      )) {
        await _emitirSuprimido(gatilho: gatilho, motivo: 'atrito_recente');
        return false;
      }

      // Guarda 8 — Conectividade ativa
      if (!await _verificarOnline()) {
        await _emitirSuprimido(gatilho: gatilho, motivo: 'offline');
        return false;
      }

      // Passo 9 — Breadcrumbs + Telemetria + Persistência pré-chamada + Disparo nativo
      final trilhaAcoes = formatarTrilhaBreadcrumbs(
        _breadcrumbs.obterBreadcrumbs(),
      );
      AppLogger.instance.logInfo(
        'Solicitando avaliação nativa nas lojas '
        '(gatilho=${gatilho.valorTelemetria}, versao=$versaoAtual, trilha=$trilhaAcoes).',
      );
      await _telemetria.logAcaoAvaliacaoLoja(
        acao: 'solicitar_nativo',
        gatilho: gatilho.valorTelemetria,
        trilhaAcoes: trilhaAcoes,
        diasUsoApp: diasApp,
        diasCroqui: diasCroqui,
        totalCadenas: totalCadenas,
        versaoApp: versaoAtual,
        plataforma: _plataformaTelemetria,
      );
      await _armazenamento.registrarPedidoNativo(
        instanteUtc: agoraUtc,
        versaoApp: versaoAtual,
      );

      final resultado = await _canal.solicitarAvaliacaoNativa();
      switch (resultado.status) {
        case StatusAvaliacaoLojaNativa.solicitado:
          return true;
        case StatusAvaliacaoLojaNativa.indisponivel:
          if (resultado.codigoErro == 'ambiente_teste') {
            return false;
          }
          final codigo = resultado.codigoErro ?? 'indisponivel';
          AppLogger.instance.logAviso(
            'Loja indisponível para avaliação nativa ($codigo).',
            origem: 'avaliacao_loja',
            acao: 'loja_indisponivel',
          );
          await _telemetria.logAcaoAvaliacaoLoja(
            acao: 'indisponivel_loja',
            gatilho: gatilho.valorTelemetria,
            codigoErro: codigo,
            plataforma: _plataformaTelemetria,
          );
          return false;
        case StatusAvaliacaoLojaNativa.erro:
          final codigo = resultado.codigoErro ?? 'erro_desconhecido';
          final detalhe = resultado.mensagemErro ?? codigo;
          AppLogger.instance.logError(
            'Falha inesperada ao solicitar avaliação nativa nas lojas ($codigo)',
            error: StateError(detalhe),
            stackTrace: StackTrace.current,
          );
          return false;
      }
    } on MissingPluginException {
      return false;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro inesperado ao avaliar elegibilidade de avaliação nas lojas',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    } finally {
      _avaliacaoEmAndamento = false;
    }
  }
}
