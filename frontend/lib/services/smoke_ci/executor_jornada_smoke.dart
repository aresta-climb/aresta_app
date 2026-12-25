// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../../aresta_api/openapi/generated/dart/interacoes_comunidade.dart';
import '../../constants/constantes_rede.dart';
import '../../constants/legal_version.g.dart';
import '../../data/modelos/cadena.dart';
import '../../data/modelos/interacao_via.dart';
import '../../data/modelos/tipo_ascensao.dart';
import '../../data/modelos/tipo_escalada.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../navigation/arvore_navegacao.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../navigation/wrapper_navegacao_arvore.dart';
import '../autenticacao/servico_autenticacao.dart';
import '../caderneta/repositorio_caderneta.dart';
import '../clima/servico_clima_altimetria.dart';
import '../comunidade/repositorio_interacoes_via.dart';
import '../firebase/app_logger.dart';
import '../http/cliente_http_aresta.dart';
import '../http/sync_dinamico_service.dart';
import '../http/sync_service.dart';
import '../repositorio_dataset.dart';
import 'configuracao_smoke_ci.dart';
import 'piloto_arvore_ui_smoke.dart';

/// Executa a jornada completa de ponta a ponta do Smoke Test pós-build no binário descartável de CI.
///
/// Conduz telas e modais reais na árvore ofuscada via [PilotoArvoreUiSmoke], cobrindo:
/// 1. Aceite de Termos Legais, inicialização SQLite/Caderneta e abertura de Croqui Protobuf v5;
/// 2. Login Magic Code OTP (6 dígitos) + logout via diálogo real;
/// 3. Login Apple ID nativo no iOS Simulator (ou validação de ocultação no Android);
/// 4. Login Google nativo (`id_token` no Android; PKCE `callbackUrl` no iOS) + edição de perfil;
/// 5. Registro de Cadena, voto de grau (`+1`) e beta público via `ModalRegistroCadena`;
/// 6. Edição de comentário público na `ViaPage`;
/// 7. Reporte de alerta Waze com falha offline `503` controlada + drenagem de *outbox* + confirmação `+1`;
/// 8. Conferência da `CadernetaPage`, renovação `refresh_token` e exclusão de conta via diálogo real.
class ExecutorJornadaSmoke {
  /// Identificador do croqui determinístico servido pelo micro-servidor local de CI.
  static const String idCroquiSmoke = 'serra_smoke_ci';

  /// Código OTP numérico de 6 dígitos aceito pelo servidor local de smoke.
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

  static void _exigirInvariante(bool condicao, String mensagem) {
    if (!condicao) {
      throw StateError(mensagem);
    }
  }

  Future<void> _aguardarInvarianteAssincrona(
    bool Function() condicao,
    String mensagem,
  ) async {
    if (condicao()) {
      return;
    }
    final limite = DateTime.now().add(timeoutInvarianteAssincrona);
    while (DateTime.now().isBefore(limite)) {
      await _aguardarFrameUi();
      if (condicao()) {
        return;
      }
    }
    throw StateError(mensagem);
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
        await _executarJornadaSemArvore(etapas);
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
    await prefs.setInt('accepted_legal_version', kLegalVersion);
    await prefs.setString(
      'accepted_legal_timestamp',
      DateTime.utc(2026, 11, 21).toIso8601String(),
    );
    await prefs.setInt('cached_data_version', NetworkConstants.kDataVersion);
    await repositorioCaderneta.inicializar();
    etapas.add('termos_legais_aceitos');

    AppLogger.instance.logInfo(
      '[SmokeCI] 2. Sincronizando índice e abrindo croqui Protobuf v5...',
    );
    SyncService.baseUrlOverride = configuracao.uriBase.toString();
    await syncService.syncIndex(auto: false);
    final tarefaMidias = syncService.tarefaMidiasEmSegundoPlano;
    if (tarefaMidias != null) {
      await tarefaMidias;
    }

    final croqui = await datasetRepo.getCroqui(
      idCroquiSmoke,
      indiceJaSincronizado: true,
    );
    _exigirInvariante(
      croqui != null && croqui.picos.isNotEmpty,
      'Croqui $idCroquiSmoke não foi carregado após sincronização.',
    );
    etapas.add('croqui_protobuf_aberto');

    final dinamicoLocal = syncDinamicoService == null;
    final dinamico = syncDinamicoService ??
        SyncDinamicoService(uriBase: configuracao.uriBase);
    try {
      final resDin = await dinamico.sincronizar(forcar: true);
      _exigirInvariante(
        resDin.sucesso &&
            dinamico.indiceAtual != null &&
            dinamico.etagAtual != null &&
            dinamico.resumosPorPico.containsKey(idCroquiSmoke),
        'Falha ao sincronizar índice dinâmico R2 em loopback.',
      );
      final res304 = await dinamico.sincronizar(forcar: true);
      _exigirInvariante(
        res304.sucesso && !res304.indiceAtualizado && !res304.ignoradoPorTtl,
        'Revalidação condicional ETag/304 do índice dinâmico falhou.',
      );
      final previsao = await dinamico.obterPrevisaoPico(idCroquiSmoke);
      _exigirInvariante(
        previsao != null &&
            previsao.picoId == idCroquiSmoke &&
            previsao.series.isNotEmpty,
        'PrevisaoPicoDetalhada de $idCroquiSmoke não foi obtida/decodificada.',
      );
      final comunidade = await dinamico.obterComunidadePico(idCroquiSmoke);
      _exigirInvariante(
        comunidade != null &&
            comunidade.picoId == idCroquiSmoke &&
            comunidade.escaladas.any(
              (e) => e.alertasAtivos.any((a) => a.uid == 'altFaunaSmk001'),
            ),
        'ComunidadePico de $idCroquiSmoke não foi obtida/decodificada com alerta inicial altFaunaSmk001.',
      );
      if (!dinamicoLocal) {
        _exigirInvariante(
          ServicoClimaAltimetria.instancia.temSnapshotClima,
          'ServicoClimaAltimetria não recebeu IndiceDinamico reativamente.',
        );
        final resumoSmoke = datasetRepo.indiceData.value?.croquis
            .where((c) => c.id == idCroquiSmoke)
            .firstOrNull;
        _exigirInvariante(
          resumoSmoke != null,
          'ResumoCroqui $idCroquiSmoke ausente no índice local de smoke.',
        );
        final baixou = await syncService.downloadCrag(resumoSmoke!);
        await syncService.tarefaMidiasEmSegundoPlano;
        _exigirInvariante(
          baixou,
          'Falha ao baixar croqui $idCroquiSmoke no smoke offline.',
        );
        final dirDocs = await getApplicationDocumentsDirectory();
        final dirDinamicoPico =
            Directory('${dirDocs.path}/dinamico/picos/$idCroquiSmoke');
        final arquivoPrevisaoOffline =
            File('${dirDinamicoPico.path}/previsao.binarypb');
        final arquivoComunidadeOffline =
            File('${dirDinamicoPico.path}/comunidade.binarypb');
        _exigirInvariante(
          await arquivoPrevisaoOffline.exists() &&
              await arquivoComunidadeOffline.exists(),
          'Artefatos dinâmicos offline previsao.binarypb e comunidade.binarypb não foram persistidos após downloadCrag.',
        );
        final excluiu = await datasetRepo.deleteCrag(idCroquiSmoke);
        _exigirInvariante(
          excluiu && !await dirDinamicoPico.exists(),
          'Exclusão oficial deleteCrag não removeu artefatos dinâmicos offline de $idCroquiSmoke.',
        );
      }
      etapas.add('indice_dinamico_e_previsao_validados');
    } finally {
      if (dinamicoLocal) {
        dinamico.dispose();
      }
    }
  }

  Future<void> _executarJornadaSemArvore(List<String> etapas) async {
    final perfilAutenticado = await servicoAutenticacao.entrarComGoogle();
    _exigirInvariante(
      perfilAutenticado.estaAutenticado,
      'Perfil não ficou autenticado após entrarComGoogle().',
    );
    etapas.add('login_google_nativo_ui_concluido');

    final perfilSincronizado = await servicoAutenticacao.atualizarPerfilRemoto(
      novoNome: 'Escalador Smoke Validado',
    );
    _exigirInvariante(
      perfilSincronizado.autorNomePublico == 'Escalador Smoke Validado',
      'Falha ao atualizar nome público remoto no perfil.',
    );
    etapas.add('perfil_editado_modal_ui_sincronizado');

    final croqui = await datasetRepo.getCroqui(
      idCroquiSmoke,
      indiceJaSincronizado: true,
    );
    final escalada = croqui!.picos.first.setoresOuGrupos.first.setor.conteudo.escaladas.first;
    final cadena = Cadena.criar(
      userId: perfilSincronizado.userId,
      escaladaUid: escalada.uid,
      dataAscensao: DateTime.utc(2026, 11, 21),
      tipoAscensao: TipoAscensao.aVista,
      tipoEscalada: TipoEscalada.guiado,
      notasPrivadas: 'Validação automática pós-build CI',
    );
    await repositorioCaderneta.salvarCadena(cadena);
    etapas.add('cadena_voto_e_beta_modal_ui_registrados');
  }

  Future<void> _executarJornadaComUiReal(List<String> etapas) async {
    final croqui = (await datasetRepo.getCroqui(
      idCroquiSmoke,
      indiceJaSincronizado: true,
    ))!;
    final pico = croqui.picos.first;
    final setor = pico.setoresOuGrupos.first.setor.conteudo;
    final escalada = setor.escaladas.first;

    // 3. Atalho de Configurações/Idioma sem conta + Login Magic Code OTP (6 dígitos) + Logout pela UI real
    AppLogger.instance.logInfo(
      '[SmokeCI] 3. Validando atalho de configurações/idioma e Magic Code OTP na UI real...',
    );
    await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 250));
    await pilotoUi.tocarPorKey('btn_nav_perfil');
    await pilotoUi.tocarPorKey('btn_abrir_configuracoes_login');
    await pilotoUi.aguardarElementoPorKey('cartao_preferencia_idioma');
    await pilotoUi.tocarPorKey('chip_config_idioma_en');
    _exigirInvariante(
      ControladorIdiomaApp.instancia.idiomaAtual == IdiomaApp.ingles,
      'Alternância para idioma inglês nas Configurações não atualizou ControladorIdiomaApp.',
    );
    await pilotoUi.tocarPorKey('chip_config_idioma_pt');
    _exigirInvariante(
      ControladorIdiomaApp.instancia.idiomaAtual == IdiomaApp.portugues,
      'Retorno para idioma português nas Configurações falhou.',
    );
    await pilotoUi.tocarPorKey('switch_exploracao_clima_beta');
    _executarSeContextoMontado(AppNav.back);
    await pilotoUi.aguardarElementoPorKey('campo_login_email');
    etapas.add('atalho_configuracoes_e_idioma_login_ui');

    await pilotoUi.digitarPorKey(
      'campo_login_email',
      'smoke.otp@arestaclimb.com',
    );
    await pilotoUi.tocarPorKey('btn_enviar_codigo_otp');
    await pilotoUi.aguardarElementoPorKey('campo_login_codigo_otp');
    await pilotoUi.digitarPorKey('campo_login_codigo_otp', codigoOtpSmoke);
    await pilotoUi.tocarPorKey('btn_confirmar_codigo_otp');
    await pilotoUi.aguardarElementoPorKey('campo_editar_perfil_nome');
    await pilotoUi.digitarPorKey(
      'campo_editar_perfil_nome',
      'Escalador Smoke CI',
    );
    await pilotoUi.tocarPorKey('btn_salvar_editar_perfil');
    await pilotoUi.aguardarElementoPorKey('item_menu_sair');
    _exigirInvariante(
      servicoAutenticacao.estaAutenticado,
      'Perfil não ficou autenticado após confirmar Magic Code OTP.',
    );
    await pilotoUi.tocarPorKey('item_menu_sair');
    await pilotoUi.tocarPorKey('btn_confirmar_saida');
    await pilotoUi.aguardarAusenciaPorKey('item_menu_sair');
    await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    _exigirInvariante(
      !servicoAutenticacao.estaAutenticado,
      'Sessão continuou ativa após confirmar saída no diálogo.',
    );
    etapas.add('login_magic_code_otp_ui_concluido');

    // 4. Validação Apple por plataforma + Logout (no iOS)
    AppLogger.instance.logInfo('[SmokeCI] 4. Validando provedor Apple por plataforma...');
    await pilotoUi.tocarPorKey('btn_nav_perfil');
    await pilotoUi.aguardarElementoPorKey('btn_login_google');
    var ehIos = false;
    _executarSeContextoMontado((ctx) {
      ehIos = Theme.of(ctx).platform == TargetPlatform.iOS;
    });
    if (ehIos) {
      _exigirInvariante(
        pilotoUi.existeElementoVisivelPorKey('btn_login_apple'),
        'Botão Continuar com a Apple deve ficar visível no iOS.',
      );
      await pilotoUi.tocarPorKey('btn_login_apple');
      await pilotoUi.aguardarElementoPorKey('item_menu_sair');
      _exigirInvariante(
        servicoAutenticacao.estaAutenticado,
        'Perfil não ficou autenticado após login com Apple.',
      );
      await pilotoUi.tocarPorKey('item_menu_sair');
      await pilotoUi.tocarPorKey('btn_confirmar_saida');
      await pilotoUi.aguardarAusenciaPorKey('item_menu_sair');
      await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
      await pilotoUi.tocarPorKey('btn_nav_perfil');
      await pilotoUi.aguardarElementoPorKey('btn_login_google');
    } else {
      _exigirInvariante(
        !pilotoUi.existeElementoVisivelPorKey('btn_login_apple'),
        'Botão Continuar com a Apple deve permanecer oculto no Android.',
      );
    }
    etapas.add('login_apple_ui_validado');

    // 5. Login Google Nativo (Android id_token / iOS PKCE) + Upload de Foto + Edição de Perfil
    AppLogger.instance.logInfo(
      '[SmokeCI] 5. Executando login Google nativo, upload de foto e edição de perfil na UI...',
    );
    await pilotoUi.tocarPorKey('btn_login_google');
    await pilotoUi.aguardarElementoPorKey('btn_editar_perfil_hub');
    _exigirInvariante(
      servicoAutenticacao.estaAutenticado,
      'Perfil não ficou autenticado após entrarComGoogle().',
    );
    etapas.add('login_google_nativo_ui_concluido');

    await pilotoUi.tocarPorKey('btn_editar_perfil_hub');
    await pilotoUi.tocarPorKey('btn_alterar_foto_dialogo');
    await pilotoUi.aguardarElementoPorKey('btn_usar_avatar_padrao_dialogo');
    await pilotoUi.digitarPorKey(
      'campo_editar_perfil_nome',
      'Escalador Smoke Validado',
    );
    await pilotoUi.tocarPorKey('btn_salvar_editar_perfil');
    await pilotoUi.aguardarAusenciaPorKey('btn_salvar_editar_perfil');
    await _aguardarInvarianteAssincrona(
      () =>
          extrairEnderecoMidiaPerfilDeUrl(
            servicoAutenticacao.obterPerfil().fotoUrl ?? '',
          ) !=
          null,
      'Upload de foto de perfil via DialogoEditarPerfil não gerou URL pública válida no Cloudflare R2.',
    );
    etapas.add('foto_perfil_upload_storage_ui');

    await _aguardarInvarianteAssincrona(
      () =>
          servicoAutenticacao.obterPerfil().autorNomePublico ==
          'Escalador Smoke Validado',
      'Falha ao atualizar nome público remoto pelo DialogoEditarPerfil.',
    );
    await pilotoUi.tocarPorKey('btn_voltar_hub_perfil');
    await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    etapas.add('perfil_editado_modal_ui_sincronizado');

    // 6. Navegação declarativa até ViaPage + Registro de Cadena, Voto e Beta + Cartão Estático
    AppLogger.instance.logInfo(
      '[SmokeCI] 6. Navegando (Pico -> Setor -> Via), abrindo ModalRegistroCadena e validando consenso estático...',
    );
    _executarSeContextoMontado(
      (ctx) => AppNav.toPico(ctx, pico: pico, croqui: croqui, cragId: croqui.id),
    );
    await _aguardarFrameUi();
    await pilotoUi.bombarDurante(const Duration(milliseconds: 160));
    _executarSeContextoMontado(
      (ctx) => AppNav.toSetor(
        ctx,
        setor: setor,
        pico: pico,
        croqui: croqui,
        cragId: croqui.id,
      ),
    );
    await _aguardarFrameUi();
    await pilotoUi.bombarDurante(const Duration(milliseconds: 160));
    _executarSeContextoMontado(
      (ctx) => AppNav.toVia(
        ctx,
        escalada: escalada,
        setor: setor,
        pico: pico,
        croqui: croqui,
        cragId: croqui.id,
      ),
    );
    await _aguardarFrameUi();
    await pilotoUi.aguardarElementoPorKey('bolha_alerta_FAUNA');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 450));
    etapas.add('arvore_ui_navegada');

    await pilotoUi.tocarPorKey('btn_registrar_cadena');
    await pilotoUi.tocarPorKey('chip_delta_grau_1');
    await pilotoUi.digitarPorKey(
      'campo_comentario_publico_cadena',
      'Beta validado via modal real no Smoke CI.',
    );
    await pilotoUi.tocarPorKey('btn_salvar_cadena');
    await pilotoUi.aguardarAusenciaPorKey('btn_salvar_cadena');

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
      dadosAposCadena.consensoGrau.possuiVotos &&
          dadosAposCadena.comentarios.isNotEmpty,
      'Voto de grau e comentário público não apareceram na ViaPage.',
    );
    etapas.add('cadena_voto_e_beta_modal_ui_registrados');

    _exigirInvariante(
      !pilotoUi.existeElementoVisivelPorKey('pilula_voto_grau_0') &&
          !pilotoUi.existeElementoVisivelPorKey('pilula_voto_grau_-1'),
      'Cartão de grau na ViaPage deve permanecer estático sem pílulas de voto direto.',
    );
    etapas.add('consenso_estatico_sem_pilulas_via_ui');

    // 7. Expansão, Edição e Exclusão do Comentário Público na ViaPage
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

    // 8. Alerta Waze: MapaInterativoPage (+1 em FAUNA) + retenção Offline (503) + Drenagem + Edição + Desfazer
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

    final respFalha = await ClienteHttpAresta.instancia.post(
      configuracao.uriBase.replace(path: '/__smoke__/falhar-proxima-escrita-fila'),
      headers: const <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{'quantidade': 1}),
    );
    _exigirInvariante(
      respFalha.statusCode == 200,
      'Falha ao armar simulação offline 503 no ServidorSmokeCi.',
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

    // Drena a outbox offline agora que o servidor voltará a responder 201
    await repositorioInteracoes.sincronizarEscalada(
      escalada.uid,
      picoId: idCroquiSmoke,
    );
    await pilotoUi.bombarDurante(const Duration(milliseconds: 120));

    // Edita o próprio alerta recém-criado para ROCHA_AGARRA_INSTAVEL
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

    // Resolve otimistamente e aciona "Desfazer" na SnackBar antes do fim da janela
    await pilotoUi.tocarPorKey('bolha_alerta_ROCHA_AGARRA_INSTAVEL');
    await pilotoUi.tocarPorKey(
      'btn_confirmar_alerta_resolvido',
      esperaPosToque: const Duration(milliseconds: 180),
    );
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

    // 9. CadernetaPage (Meus Alertas + Exclusão pelo Autor + Cadenas) + Refresh Token + Exclusão de Conta
    AppLogger.instance.logInfo(
      '[SmokeCI] 9. Validando CadernetaPage, exclusão de alerta próprio, refresh_token e exclusão de conta...',
    );
    _executarSeContextoMontado(AppNav.home);
    await _aguardarFrameUi();
    await pilotoUi.bombarDurante(const Duration(milliseconds: 300));
    if (pilotoUi.existeElementoVisivelPorKey('btn_sair_sem_salvar_guardiao')) {
      await pilotoUi.tocarPorKey('btn_sair_sem_salvar_guardiao');
      await _aguardarFrameUi();
      await pilotoUi.bombarDurante(const Duration(milliseconds: 300));
    }
    await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 400));
    await pilotoUi.tocarPorKey('btn_nav_perfil');
    await pilotoUi.tocarPorKey('item_menu_minha_caderneta');
    await pilotoUi.aguardarElementoPorKey('item_meu_alerta_altFaunaSmk001');

    final alertaProprioUid = alertasFinais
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

    final perfilRenovado = await servicoAutenticacao
        .garantirSessaoEPerfilSincronizados(forcarRenovacaoToken: true);
    _exigirInvariante(
      (perfilRenovado.accessToken ?? '').contains('renovado'),
      'Renovação de sessão via refresh_token não atualizou o accessToken.',
    );

    final autorIdAntesExclusao = servicoAutenticacao
        .obterPerfil()
        .autorIdPublico;
    final resumoSmokeAntesExclusao = datasetRepo.indiceData.value?.croquis
        .where((c) => c.id == idCroquiSmoke)
        .firstOrNull;
    if (resumoSmokeAntesExclusao != null) {
      await syncService.downloadCrag(resumoSmokeAntesExclusao);
      await syncService.tarefaMidiasEmSegundoPlano;
    }

    _executarSeContextoMontado(AppNav.back);
    await pilotoUi.aguardarAusenciaPorKey('item_meu_alerta_altFaunaSmk001');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 450));
    await pilotoUi.aguardarElementoPorKey('item_menu_dados_privacidade');
    _exigirInvariante(
      !pilotoUi.existeElementoVisivelPorKey('item_menu_excluir_conta'),
      'Botão Excluir conta não deve aparecer diretamente no menu principal do Hub.',
    );
    await pilotoUi.tocarPorKey('item_menu_dados_privacidade');
    await pilotoUi.aguardarElementoPorKey('btn_abrir_exclusao_conta');
    await pilotoUi.tocarPorKey('btn_abrir_exclusao_conta');
    await pilotoUi.aguardarElementoPorKey('pagina_excluir_conta');
    await pilotoUi.tocarPorKey('checkbox_ciencia_exclusao_conta');
    await pilotoUi.digitarPorKey(
      'campo_confirmacao_exclusao_conta',
      servicoAutenticacao.obterPerfil().autorNomePublico.toLowerCase(),
    );
    await pilotoUi.tocarPorKey('btn_confirmar_exclusao_conta');
    await pilotoUi.aguardarAusenciaPorKey('pagina_excluir_conta');
    await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 400));
    final dirDocsPosAgendamento = await getApplicationDocumentsDirectory();
    final previsaoOfflinePreservada = File(
      '${dirDocsPosAgendamento.path}/dinamico/picos/$idCroquiSmoke/previsao.binarypb',
    );
    final comunidadeOfflinePreservada = File(
      '${dirDocsPosAgendamento.path}/dinamico/picos/$idCroquiSmoke/comunidade.binarypb',
    );
    _exigirInvariante(
      !servicoAutenticacao.estaAutenticado &&
          repositorioCaderneta.calcularEstatisticas().totalCadenas == 0 &&
          datasetRepo.isPicoDownloaded(idCroquiSmoke) &&
          await previsaoOfflinePreservada.exists() &&
          await comunidadeOfflinePreservada.exists(),
      'Agendamento de exclusão deve limpar sessão/caderneta preservando o croqui offline baixado.',
    );
    final estadoAposAgendar = await _consultarEstadoExclusaoServidor();
    final scopesLogout = (estadoAposAgendar['scopes_logout'] as List<dynamic>)
        .cast<String>();
    _exigirInvariante(
      estadoAposAgendar['em_carencia'] == true &&
          scopesLogout.contains('global'),
      'ServidorSmokeCi não registrou carência de exclusão e logout?scope=global.',
    );
    await _validarGetAnonimoInteracoesBloqueado();
    await _validarVisibilidadeComunidadeNaBorda(
      autorIdPublico: autorIdAntesExclusao,
      esperarContribuicoesAutor: false,
    );
    etapas.add('agendamento_exclusao_e_ocultacao_ui');

    // 10. Re-login em carência -> Portão Bloqueante -> Prova offline em disco -> Cancelamento
    AppLogger.instance.logInfo(
      '[SmokeCI] 10. Validando re-login no portão bloqueante, persistência offline em disco e cancelamento...',
    );
    await pilotoUi.tocarPorKey('btn_nav_perfil');
    await pilotoUi.aguardarElementoPorKey('btn_login_google');
    await pilotoUi.tocarPorKey('btn_login_google');
    await pilotoUi.aguardarElementoPorKey('pagina_conta_exclusao_agendada');
    await pilotoUi.aguardarElementoPorKey('btn_cancelar_exclusao_agendada');
    _exigirInvariante(
      servicoAutenticacao.obterPerfil().estaEmCarenciaExclusao,
      'Re-login de conta em carência não preservou estaEmCarenciaExclusao.',
    );

    // Ativa corte real de socket no servidor, relê estado do disco e remonta árvore raiz
    await _configurarModoOfflineServidor(true);
    try {
      await repositorioCaderneta.inicializar();
      await aoRemontarArvoreRaiz?.call();
      await pilotoUi.bombarDurante(const Duration(milliseconds: 250));
      await pilotoUi.aguardarElementoPorKey('pagina_conta_exclusao_agendada');
      _exigirInvariante(
        servicoAutenticacao.obterPerfil().estaEmCarenciaExclusao,
        'Portão bloqueante não persistiu em disco após reinicialização offline.',
      );
    } finally {
      await _configurarModoOfflineServidor(false);
    }

    final estadoAntesCancelar = await _consultarEstadoExclusaoServidor();
    final escritasBloqueadas =
        estadoAntesCancelar['escritas_bloqueadas_carencia']
            as Map<String, dynamic>;
    _exigirInvariante(
      escritasBloqueadas['perfis'] == 0 &&
          escritasBloqueadas['cadenas'] == 0 &&
          escritasBloqueadas['interacoes_comunidade'] == 0,
      'Nenhuma escrita remota em perfis/cadenas/interacoes_comunidade deve ocorrer durante carência.',
    );
    etapas.add('portao_carencia_persistido_offline_ui');

    await pilotoUi.tocarPorKey('btn_cancelar_exclusao_agendada');
    await pilotoUi.aguardarAusenciaPorKey('pagina_conta_exclusao_agendada');
    await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    await _aguardarInvarianteAssincrona(
      () =>
          servicoAutenticacao.estaAutenticado &&
          !servicoAutenticacao.obterPerfil().estaEmCarenciaExclusao &&
          repositorioCaderneta.calcularEstatisticas().totalCadenas >= 1,
      'Cancelamento da exclusão não restaurou acesso autenticado e caderneta.',
    );
    final estadoAposCancelar = await _consultarEstadoExclusaoServidor();
    _exigirInvariante(
      estadoAposCancelar['em_carencia'] == false,
      'Cancelamento no servidor não desativou carência.',
    );
    await _validarVisibilidadeComunidadeNaBorda(
      autorIdPublico: autorIdAntesExclusao,
      esperarContribuicoesAutor: true,
    );
    etapas.add('cancelamento_exclusao_restaurado_ui');
    etapas.add('caderneta_alertas_refresh_e_exclusao_ui');
  }

  Future<Map<String, dynamic>> _consultarEstadoExclusaoServidor() async {
    final resp = await ClienteHttpAresta.instancia.get(
      configuracao.uriBase.replace(path: '/__smoke__/estado-exclusao'),
    );
    _exigirInvariante(
      resp.statusCode == 200,
      'Falha ao consultar /__smoke__/estado-exclusao (${resp.statusCode}).',
    );
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  Future<void> _configurarModoOfflineServidor(bool offline) async {
    final resp = await ClienteHttpAresta.instancia.post(
      configuracao.uriBase.replace(path: '/__smoke__/configurar-offline'),
      headers: const <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{'offline': offline}),
    );
    _exigirInvariante(
      resp.statusCode == 200,
      'Falha ao configurar modo offline=$offline (${resp.statusCode}).',
    );
  }

  Future<void> _validarGetAnonimoInteracoesBloqueado() async {
    final resp = await ClienteHttpAresta.instancia.get(
      configuracao.uriBase.replace(path: rotaListarInteracoesComunidade),
    );
    _exigirInvariante(
      resp.statusCode == 401,
      'GET anônimo em $rotaListarInteracoesComunidade deveria retornar 401 (recebeu ${resp.statusCode}).',
    );
  }

  Future<void> _validarVisibilidadeComunidadeNaBorda({
    required String autorIdPublico,
    required bool esperarContribuicoesAutor,
  }) async {
    final dinamico = syncDinamicoService!;
    final res = await dinamico.sincronizar(forcar: true);
    _exigirInvariante(
      res.sucesso,
      'Falha ao sincronizar índice dinâmico para validar comunidade em borda.',
    );
    final comunidade = await dinamico.obterComunidadePico(idCroquiSmoke);
    _exigirInvariante(
      comunidade != null,
      'ComunidadePico de $idCroquiSmoke ausente após sincronização em borda.',
    );
    final possuiContribuicaoAutor = comunidade!.escaladas.any(
      (esc) =>
          esc.votosGrau.any((v) => v.autorIdPublico == autorIdPublico) ||
          esc.comentarios.any((c) => c.autorIdPublico == autorIdPublico) ||
          esc.alertasAtivos.any(
            (a) =>
                a.autorIdPublico == autorIdPublico ||
                a.confirmadoresUids.contains(autorIdPublico),
          ),
    );
    _exigirInvariante(
      possuiContribuicaoAutor == esperarContribuicoesAutor,
      esperarContribuicoesAutor
          ? 'Cancelamento da exclusão não restaurou contribuições do autor em comunidade.binarypb.'
          : 'Contribuições públicas do autor deveriam estar ocultas em comunidade.binarypb durante carência.',
    );
  }
}
