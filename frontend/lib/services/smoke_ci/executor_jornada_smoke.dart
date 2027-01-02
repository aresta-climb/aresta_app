// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../constants/constantes_rede.dart';
import '../../data/modelos/interacao_via.dart';
import '../../navigation/arvore_navegacao.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../navigation/wrapper_navegacao_arvore.dart';
import '../../utils/formatador_escalada.dart';
import '../autenticacao/servico_autenticacao.dart';
import '../caderneta/repositorio_caderneta.dart';
import '../comunidade/repositorio_interacoes_via.dart';
import '../firebase/app_logger.dart';
import '../http/cliente_http_aresta.dart';
import '../http/sync_dinamico_service.dart';
import '../http/sync_service.dart';
import '../repositorio_dataset.dart';
import 'configuracao_smoke_ci.dart';
import 'etapas_conta_e_catalogo_smoke.dart';
import 'piloto_arvore_ui_smoke.dart';
import 'verificador_invariantes_servidor_smoke.dart';

/// Executa a jornada completa de ponta a ponta do Smoke Test pós-build no binário descartável de CI.
class ExecutorJornadaSmoke {
  static const String idCroquiSmoke = 'serra_smoke_ci';
  static const String codigoOtpSmoke = '654321';

  final ConfiguracaoSmokeCi configuracao;
  final DatasetRepository datasetRepo;
  final SyncService syncService;
  final SyncDinamicoService? syncDinamicoService;
  final RepositorioCaderneta repositorioCaderneta;
  final ServicoAutenticacao servicoAutenticacao;
  final RepositorioInteracoesVia repositorioInteracoes;
  final PilotoArvoreUiSmoke pilotoUi;
  final Future<void> Function()? aoRemontarArvoreRaiz;
  final Future<void> Function() _aguardarFrameUi;
  final Duration timeoutInvarianteAssincrona;

  ExecutorJornadaSmoke({
    required this.configuracao,
    required this.datasetRepo,
    required this.syncService,
    this.syncDinamicoService,
    required this.repositorioCaderneta,
    required this.servicoAutenticacao,
    RepositorioInteracoesVia? repositorioInteracoes,
    PilotoArvoreUiSmoke? pilotoUi,
    this.aoRemontarArvoreRaiz,
    Future<void> Function()? aguardarFrameUi,
    this.timeoutInvarianteAssincrona = const Duration(seconds: 8),
  }) : repositorioInteracoes =
           repositorioInteracoes ?? RepositorioInteracoesViaMemoria.instancia,
       pilotoUi = pilotoUi ?? PilotoArvoreUiSmoke(),
       _aguardarFrameUi = aguardarFrameUi ?? _aguardarProximoFramePadrao;

  static Future<void> _aguardarProximoFramePadrao() async {
    SchedulerBinding.instance.scheduleFrame();
    await Future<void>.delayed(const Duration(milliseconds: 16));
  }

  static bool _executarSeContextoMontado(
    void Function(BuildContext context) acao,
  ) {
    final ctx = TreeNavigationWrapper.navKey.currentContext;
    if (ctx != null && ctx.mounted) {
      acao(ctx);
      return true;
    }
    return false;
  }

  static void _exigirInvariante(bool condicao, String mensagem) =>
      VerificadorInvariantesServidorSmoke.exigirInvariante(condicao, mensagem);

  Future<void> _aguardarInvarianteAssincrona(
    bool Function() condicao,
    String mensagem,
  ) async {
    if (condicao()) return;
    final limite = DateTime.now().add(timeoutInvarianteAssincrona);
    while (DateTime.now().isBefore(limite)) {
      await _aguardarFrameUi();
      if (condicao()) return;
    }
    throw StateError(mensagem);
  }

  Future<void> _voltarParaHomeEncerrandoCroquiOnline() async {
    _executarSeContextoMontado(AppNav.home);
    await _aguardarFrameUi();
    await pilotoUi.bombarDurante(const Duration(milliseconds: 300));
    if (pilotoUi.existeElementoVisivelPorKey('btn_sair_sem_salvar_guardiao')) {
      await pilotoUi.tocarPorKey('btn_sair_sem_salvar_guardiao');
      await _aguardarFrameUi();
      await pilotoUi.bombarDurante(const Duration(milliseconds: 300));
    }
    await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
  }

  /// Executa todas as etapas e envia o relatório final para `/__smoke__/relatorio`.
  Future<Map<String, dynamic>> executarEEnviarRelatorio() async {
    final etapas = <String>[];
    final erros = <String>[];

    try {
      await _prepararTermosECroqui(etapas);

      final contextoInicial = TreeNavigationWrapper.navKey.currentContext;
      final arvoreMontada = contextoInicial != null && contextoInicial.mounted;

      if (!arvoreMontada) {
        await VerificadorInvariantesServidorSmoke.executarJornadaSemArvore(
          idCroquiSmoke: idCroquiSmoke,
          datasetRepo: datasetRepo,
          servicoAutenticacao: servicoAutenticacao,
          repositorioCaderneta: repositorioCaderneta,
          etapas: etapas,
        );
      } else {
        await _executarJornadaComUiReal(etapas);
      }
    } catch (erro, stackTrace) {
      AppLogger.instance.logError(
        '[SmokeCI] Falha durante execução da jornada pós-build',
        error: erro,
        stackTrace: stackTrace,
      );
      erros.add('$erro\n$stackTrace');
    }

    final relatorio = <String, dynamic>{
      'token': configuracao.token,
      'sucesso': erros.isEmpty,
      'etapas': etapas,
      'erros': erros,
    };

    await ClienteHttpAresta.instancia.post(
      configuracao.construirUriRelatorio(),
      headers: const <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(relatorio),
    );

    return relatorio;
  }

  Future<void> _prepararTermosECroqui(List<String> etapas) async {
    AppLogger.instance.logInfo(
      '[SmokeCI] 1. Registrando aceite dos Termos Legais e inicializando caderneta...',
    );
    final prefs = await SharedPreferences.getInstance();
    await EtapasContaECatalogoSmoke.aceitarTermosLegaisSeMontados(
      pilotoUi: pilotoUi,
      prefs: prefs,
      etapas: etapas,
    );

    await prefs.setInt('cached_data_version', NetworkConstants.kDataVersion);
    await repositorioCaderneta.inicializar();
    etapas.add('termos_legais_aceitos');

    AppLogger.instance.logInfo(
      '[SmokeCI] 2. Sincronizando índice e abrindo croqui Protobuf v5...',
    );
    SyncService.baseUrlOverride = configuracao.uriBase.toString();
    await syncService.syncIndex(auto: false);
    await syncService.tarefaMidiasEmSegundoPlano;

    final croqui = await datasetRepo.getCroqui(
      idCroquiSmoke,
      indiceJaSincronizado: true,
    );
    _exigirInvariante(
      croqui != null && croqui.picos.isNotEmpty,
      'Croqui $idCroquiSmoke não foi carregado após sincronização.',
    );
    etapas.add('croqui_protobuf_aberto');

    await VerificadorInvariantesServidorSmoke.validarIndiceDinamicoEPrevisao(
      configuracao: configuracao,
      idCroquiSmoke: idCroquiSmoke,
      datasetRepo: datasetRepo,
      syncService: syncService,
      syncDinamicoService: syncDinamicoService,
    );
    etapas.add('indice_dinamico_e_previsao_validados');
  }

  Future<void> _executarJornadaComUiReal(List<String> etapas) async {
    final croqui = (await datasetRepo.getCroqui(
      idCroquiSmoke,
      indiceJaSincronizado: true,
    ))!;
    final pico = croqui.picos.first;
    final setor = pico.setoresOuGrupos.first.setor.conteudo;
    final escalada = setor.escaladas.first;

    await EtapasContaECatalogoSmoke.validarModoPadraoClassicoAntesDoBeta(
      idCroquiSmoke: idCroquiSmoke,
      croqui: croqui,
      pico: pico,
      pilotoUi: pilotoUi,
      aguardarFrameUi: _aguardarFrameUi,
      executarEmContexto: _executarSeContextoMontado,
      voltarParaHomeEncerrandoCroquiOnline: _voltarParaHomeEncerrandoCroquiOnline,
      etapas: etapas,
    );
    await EtapasContaECatalogoSmoke.executarConfiguracoesOtpClubeEOutboxIsolado(
      configuracao: configuracao,
      codigoOtpSmoke: codigoOtpSmoke,
      croqui: croqui,
      pico: pico,
      setor: setor,
      escalada: escalada,
      servicoAutenticacao: servicoAutenticacao,
      repositorioInteracoes: repositorioInteracoes,
      pilotoUi: pilotoUi,
      aguardarFrameUi: _aguardarFrameUi,
      executarEmContexto: _executarSeContextoMontado,
      etapas: etapas,
    );
    await EtapasContaECatalogoSmoke.executarLoginAppleEGoogleContextualComAvatar(
      configuracao: configuracao,
      idCroquiSmoke: idCroquiSmoke,
      croqui: croqui,
      pico: pico,
      setor: setor,
      escalada: escalada,
      codigoGrauOficial: obterCodigoGrauOficial(escalada),
      servicoAutenticacao: servicoAutenticacao,
      repositorioInteracoes: repositorioInteracoes,
      pilotoUi: pilotoUi,
      aguardarFrameUi: _aguardarFrameUi,
      executarEmContexto: _executarSeContextoMontado,
      aguardarInvarianteAssincrona: _aguardarInvarianteAssincrona,
      etapas: etapas,
    );
    await _executarQuorumTentativaCadenaComentariosEAlertas(
      croqui,
      setor,
      escalada,
      etapas,
    );
    await _executarCadernetaRefreshEExclusao(escalada, etapas);
  }

  Future<void> _executarQuorumTentativaCadenaComentariosEAlertas(
    Croqui croqui,
    Setor setor,
    Escalada escalada,
    List<String> etapas,
  ) async {
    AppLogger.instance.logInfo(
      '[SmokeCI] 6. Validando quórum 2/3 -> Tentativa sem voto -> Cadena com voto +1 (3/3) na ViaPage...',
    );
    await repositorioInteracoes.sincronizarEscalada(
      escalada.uid,
      picoId: idCroquiSmoke,
      codigoGrauOficial: obterCodigoGrauOficial(escalada),
    );
    await pilotoUi.bombarDurante(const Duration(milliseconds: 220));
    final dadosQuorum2 = repositorioInteracoes.obterDadosEscalada(escalada.uid);
    _exigirInvariante(
      dadosQuorum2.consensoGrau.totalVotos == 2 &&
          !dadosQuorum2.consensoGrau.possuiConsensoMinimo &&
          !pilotoUi.existeElementoVisivelPorKey('anel_consenso_grau_via') &&
          !pilotoUi.existeElementoVisivelPorKey('grafico_distribuicao_grau_via'),
      'Com 2 votos de terceiros, consenso deve permanecer em formação (2/3) sem anel nem gráfico.',
    );

    // 6a. Registrar Tentativa (sem voto de grau) mantendo quórum 2/3
    await pilotoUi.tocarPorKey('btn_registrar_cadena');
    await pilotoUi.tocarPorKey('chip_estilo_ascensao_tentativa');
    await pilotoUi.aguardarElementoPorKey('aviso_voto_somente_cadena');
    _exigirInvariante(
      !pilotoUi.existeElementoVisivelPorKey('chip_delta_grau_1'),
      'Modal de Tentativa não deve exibir chips de voto de grau.',
    );
    await pilotoUi.digitarPorKey(
      'campo_notas_privadas',
      'Tentativa inicial no Smoke CI',
    );
    await pilotoUi.tocarPorKey('btn_salvar_cadena');
    await pilotoUi.aguardarAusenciaPorKey('btn_salvar_cadena');
    final dadosAposTentativa = repositorioInteracoes.obterDadosEscalada(
      escalada.uid,
    );
    _exigirInvariante(
      repositorioCaderneta.cadenasNotifier.value.any((c) => !c.isCadena) &&
          dadosAposTentativa.consensoGrau.totalVotos == 2 &&
          !pilotoUi.existeElementoVisivelPorKey('grafico_distribuicao_grau_via'),
      'Salvar Tentativa não deve enviar voto de grau nem liberar quórum 3/3.',
    );
    etapas.add('tentativa_sem_voto_quorum_2_de_3_ui');

    // 6b. Registrar Cadena (Trabalhado) com voto +1 e beta atingindo quórum 3/3
    await pilotoUi.tocarPorKey('btn_registrar_cadena');
    await pilotoUi.tocarPorKey('chip_estilo_ascensao_trabalhado');
    await pilotoUi.tocarPorKey('chip_delta_grau_1');
    await pilotoUi.digitarPorKey(
      'campo_comentario_publico_cadena',
      'Beta validado via modal real no Smoke CI.',
    );
    await pilotoUi.tocarPorKey('btn_salvar_cadena');
    await pilotoUi.aguardarAusenciaPorKey('btn_salvar_cadena');
    await pilotoUi.aguardarElementoPorKey('anel_consenso_grau_via');
    await pilotoUi.aguardarElementoPorKey('grafico_distribuicao_grau_via');

    final melhor = repositorioCaderneta.obterMelhorAscensao(escalada.uid);
    final estatisticas = repositorioCaderneta.calcularEstatisticas();
    final dadosAposCadena = repositorioInteracoes.obterDadosEscalada(
      escalada.uid,
    );
    _exigirInvariante(
      melhor != null && estatisticas.totalCadenas >= 1,
      'Cadena salva pelo modal não foi contabilizada na caderneta.',
    );
    _exigirInvariante(
      dadosAposCadena.consensoGrau.possuiConsensoMinimo &&
          dadosAposCadena.consensoGrau.totalVotos == 3 &&
          dadosAposCadena.comentarios.isNotEmpty,
      'Voto de grau (quórum 3/3) e comentário público não apareceram na ViaPage.',
    );
    etapas.add('cadena_voto_e_beta_modal_ui_registrados');
    etapas.add('quorum_consenso_3_de_3_atingido_ui');

    _exigirInvariante(
      !pilotoUi.existeElementoVisivelPorKey('pilula_voto_grau_0') &&
          !pilotoUi.existeElementoVisivelPorKey('pilula_voto_grau_-1'),
      'Cartão de grau na ViaPage deve permanecer estático sem pílulas de voto direto.',
    );
    etapas.add('consenso_estatico_sem_pilulas_via_ui');

    AppLogger.instance.logInfo(
      '[SmokeCI] 7. Editando e excluindo comentário público na ViaPage...',
    );
    final comentarioUid = dadosAposCadena.comentarios.first.uid;
    await pilotoUi.tocarPorKey('cabecalho_betas_comunidade_via');
    await pilotoUi.tocarPorKey('btn_editar_comentario_$comentarioUid');
    await pilotoUi.digitarPorKey(
      'campo_editar_comentario_via',
      'Beta revisado na rocha pelo Smoke CI.',
    );
    await pilotoUi.tocarPorKey('btn_salvar_comentario_editado_via');
    await pilotoUi.aguardarAusenciaPorKey('btn_salvar_comentario_editado_via');
    await _aguardarInvarianteAssincrona(
      () => repositorioInteracoes
          .obterDadosEscalada(escalada.uid)
          .comentarios
          .any((c) => c.texto == 'Beta revisado na rocha pelo Smoke CI.'),
      'Edição do comentário público não foi refletida no estado da via.',
    );
    final dadosAposEdicao = repositorioInteracoes.obterDadosEscalada(
      escalada.uid,
    );
    etapas.add('comentario_editado_modal_ui');

    final comentarioEditadoUid = dadosAposEdicao.comentarios.first.uid;
    await pilotoUi.tocarPorKey('btn_excluir_comentario_$comentarioEditadoUid');
    await pilotoUi.tocarPorKey('btn_confirmar_exclusao_interacao_via');
    await pilotoUi.aguardarAusenciaPorKey(
      'btn_confirmar_exclusao_interacao_via',
    );
    await _aguardarInvarianteAssincrona(
      () => repositorioInteracoes
          .obterDadosEscalada(escalada.uid)
          .comentarios
          .isEmpty,
      'Exclusão do comentário público pelo autor não removeu a nota da ViaPage.',
    );
    etapas.add('comentario_excluido_pelo_autor_ui');

    AppLogger.instance.logInfo(
      '[SmokeCI] 8. Testando bolha no MapaInterativoPage (+1) e alerta Waze (outbox 503, edição e Desfazer)...',
    );
    _executarSeContextoMontado(
      (ctx) => AppNav.toMapas(
        ctx,
        cragId: croqui.id,
        mapas: <CarrosselItemData>[
          CarrosselItemData(
            mapaCaminhoImagem: setor.mapas.first.caminhoImagemMapa,
            setorContextNome: setor.nome,
            escaladaContextNome: escalada.viaEsportiva.nome,
          ),
        ],
      ),
    );
    await _aguardarFrameUi();
    await pilotoUi.aguardarElementoPorKey('bolha_mapa_${escalada.uid}_FAUNA');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 200));
    await pilotoUi.tocarPorKey('bolha_mapa_${escalada.uid}_FAUNA');
    await pilotoUi.tocarPorKey('btn_confirmar_alerta_ativo');
    await pilotoUi.aguardarAusenciaPorKey('btn_confirmar_alerta_ativo');
    etapas.add('bolha_alerta_mapa_interativo_confirmada_ui');

    _executarSeContextoMontado(AppNav.back);
    await _aguardarFrameUi();
    await pilotoUi.aguardarElementoPorKey('btn_reportar_alerta_via');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 450));

    await VerificadorInvariantesServidorSmoke.armarFalhaProximaEscritaFila(
      configuracao,
    );

    await pilotoUi.tocarPorKey('btn_reportar_alerta_via');
    await pilotoUi.tocarPorKey('opcao_alerta_PROTECAO_PRECARIA');
    await pilotoUi.digitarPorKey(
      'campo_detalhe_alerta_via',
      'Chapeleta 2 girando',
    );
    await pilotoUi.tocarPorKey('btn_enviar_alerta_via');
    await pilotoUi.aguardarAusenciaPorKey('btn_enviar_alerta_via');
    await pilotoUi.aguardarElementoPorKey('bolha_alerta_PROTECAO_PRECARIA');

    await repositorioInteracoes.sincronizarEscalada(
      escalada.uid,
      picoId: idCroquiSmoke,
      codigoGrauOficial: obterCodigoGrauOficial(escalada),
    );
    await pilotoUi.bombarDurante(const Duration(milliseconds: 120));

    await pilotoUi.tocarPorKey('bolha_alerta_PROTECAO_PRECARIA');
    await pilotoUi.tocarPorKey('btn_editar_alerta_modal');
    await pilotoUi.tocarPorKey('opcao_alerta_ROCHA_AGARRA_INSTAVEL');
    await pilotoUi.digitarPorKey(
      'campo_detalhe_alerta_via',
      'Laca oca no crux',
    );
    await pilotoUi.tocarPorKey('btn_enviar_alerta_via');
    await pilotoUi.aguardarAusenciaPorKey('btn_enviar_alerta_via');
    await pilotoUi.aguardarElementoPorKey('bolha_alerta_ROCHA_AGARRA_INSTAVEL');
    etapas.add('alerta_editado_pelo_autor_ui');

    await pilotoUi.tocarPorKey('bolha_alerta_ROCHA_AGARRA_INSTAVEL');
    await pilotoUi.tocarPorKey(
      'btn_confirmar_alerta_resolvido',
      esperaPosToque: const Duration(milliseconds: 180),
    );
    await pilotoUi.aguardarAusenciaPorKey('btn_confirmar_alerta_resolvido');
    await pilotoUi.tocarAcaoSnackBarVisivel();
    await pilotoUi.aguardarElementoPorKey('bolha_alerta_ROCHA_AGARRA_INSTAVEL');
    etapas.add('alerta_resolucao_desfeita_snackbar_ui');

    final alertasFinais = repositorioInteracoes
        .obterDadosEscalada(escalada.uid)
        .alertasAtivos;
    final alertaFauna = alertasFinais.firstWhere(
      (a) => a.categoria == CategoriaAlertaSeguranca.fauna,
    );
    _exigirInvariante(
      alertaFauna.confirmacoesAtivas == 2 &&
          alertasFinais.any(
            (a) => a.categoria == CategoriaAlertaSeguranca.rochaAgarraInstavel,
          ),
      'Ciclo de confirmação +1 no MapaInterativoPage ou preservação do alerta após Desfazer falhou.',
    );
    etapas.add('alerta_waze_outbox_e_confirmacao_ui');
  }

  Future<void> _executarCadernetaRefreshEExclusao(
    Escalada escalada,
    List<String> etapas,
  ) async {
    AppLogger.instance.logInfo(
      '[SmokeCI] 9. Validando CadernetaPage (filtros, busca, CRUD cadena + exclusão alerta próprio), refresh_token e exclusão de conta...',
    );
    await _voltarParaHomeEncerrandoCroquiOnline();
    await VerificadorInvariantesServidorSmoke.garantirCroquiSmokeBaixado(
      idCroquiSmoke: idCroquiSmoke,
      datasetRepo: datasetRepo,
      syncService: syncService,
    );
    await pilotoUi.bombarDurante(const Duration(milliseconds: 300));
    await pilotoUi.tocarPorKey('btn_nav_perfil');
    await pilotoUi.tocarPorKey('item_menu_minha_caderneta');
    await pilotoUi.aguardarElementoPorKey('item_meu_alerta_altFaunaSmk001');

    // 9a. Excluir alerta próprio em Meus Alertas
    final alertaProprioUid = repositorioInteracoes
        .obterDadosEscalada(escalada.uid)
        .alertasAtivos
        .firstWhere(
          (a) => a.categoria == CategoriaAlertaSeguranca.rochaAgarraInstavel,
        )
        .uid;
    await pilotoUi.aguardarElementoPorKey('item_meu_alerta_$alertaProprioUid');
    await pilotoUi.tocarPorKey('btn_excluir_meu_alerta_$alertaProprioUid');
    await pilotoUi.tocarPorKey('btn_confirmar_exclusao_interacao_via');
    await pilotoUi.aguardarAusenciaPorKey(
      'btn_confirmar_exclusao_interacao_via',
    );
    await pilotoUi.aguardarAusenciaPorKey('item_meu_alerta_$alertaProprioUid');
    _exigirInvariante(
      !repositorioInteracoes
          .obterDadosEscalada(escalada.uid)
          .alertasAtivos
          .any((a) => a.uid == alertaProprioUid),
      'Exclusão do próprio alerta na CadernetaPage não removeu o alerta ativo.',
    );
    etapas.add('meu_alerta_excluido_caderneta_ui');

    // 9b. Editar e excluir tentativa no histórico da CadernetaPage preservando a cadena real
    final tentativaId = repositorioCaderneta.cadenasNotifier.value
        .firstWhere((c) => !c.isCadena)
        .id;
    await pilotoUi.tocarPorKey('btn_editar_cadena_$tentativaId');
    await pilotoUi.aguardarElementoPorKey('campo_notas_privadas');
    await pilotoUi.digitarPorKey(
      'campo_notas_privadas',
      'Tentativa revisada na Caderneta',
    );
    await pilotoUi.tocarPorKey('btn_salvar_cadena');
    await pilotoUi.aguardarAusenciaPorKey('btn_salvar_cadena');
    await _aguardarInvarianteAssincrona(
      () => repositorioCaderneta.cadenasNotifier.value.any(
        (c) =>
            c.id == tentativaId &&
            c.notasPrivadas == 'Tentativa revisada na Caderneta',
      ),
      'Edição da tentativa pela CadernetaPage não atualizou notasPrivadas.',
    );

    // 9c. Exercita filtro de Pico hidratado + busca textual + estado vazio reversível
    final cadenaRealId = repositorioCaderneta.cadenasNotifier.value
        .firstWhere((c) => c.isCadena)
        .id;
    await pilotoUi.tocarPorKey('btn_secao_filtro_pico');
    await pilotoUi.tocarPorKey('chip_filtro_pico_crqSmokeCi0001');
    await pilotoUi.aguardarElementoPorKey('banner_filtro_ativo_caderneta');
    await pilotoUi.digitarPorKey('campo_busca_caderneta', 'smoke revisada');
    await pilotoUi.aguardarAusenciaPorKey('item_historico_cadena_$cadenaRealId');
    await pilotoUi.aguardarElementoPorKey('item_historico_cadena_$tentativaId');

    await pilotoUi.digitarPorKey(
      'campo_busca_caderneta',
      'termo_inexistente_smoke_ci',
    );
    await pilotoUi.tocarPorKey('btn_limpar_filtros_estado_vazio');
    await pilotoUi.aguardarAusenciaPorKey('banner_filtro_ativo_caderneta');
    await pilotoUi.aguardarElementoPorKey('item_historico_cadena_$cadenaRealId');
    etapas.add('filtros_e_busca_caderneta_ui');

    await pilotoUi.tocarPorKey('btn_excluir_cadena_$tentativaId');
    await pilotoUi.tocarPorKey('btn_confirmar_exclusao');
    await pilotoUi.aguardarAusenciaPorKey('btn_confirmar_exclusao');
    await pilotoUi.aguardarAusenciaPorKey('item_historico_cadena_$tentativaId');
    _exigirInvariante(
      !repositorioCaderneta.cadenasNotifier.value.any((c) => c.id == tentativaId) &&
          repositorioCaderneta.calcularEstatisticas().totalCadenas >= 1,
      'Exclusão da tentativa na CadernetaPage falhou ou afetou a cadena real.',
    );
    etapas.add('crud_cadena_caderneta_ui');

    final perfilRenovado = await servicoAutenticacao
        .garantirSessaoEPerfilSincronizados(forcarRenovacaoToken: true);
    _exigirInvariante(
      (perfilRenovado.accessToken ?? '').contains('renovado'),
      'Renovação de sessão via refresh_token não atualizou o accessToken.',
    );

    await VerificadorInvariantesServidorSmoke.executarCicloExclusaoContaECarenciaUi(
      configuracao: configuracao,
      idCroquiSmoke: idCroquiSmoke,
      datasetRepo: datasetRepo,
      syncService: syncService,
      syncDinamicoService: syncDinamicoService,
      servicoAutenticacao: servicoAutenticacao,
      repositorioCaderneta: repositorioCaderneta,
      pilotoUi: pilotoUi,
      executarEmContextoNavegacao: (acao) =>
          _executarSeContextoMontado((ctx) => acao(ctx)),
      aoRemontarArvoreRaiz: aoRemontarArvoreRaiz,
      aguardarInvarianteAssincrona: _aguardarInvarianteAssincrona,
      etapas: etapas,
    );
  }
}
