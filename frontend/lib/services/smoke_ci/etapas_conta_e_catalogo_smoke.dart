// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../constants/legal_version.g.dart';
import '../../data/modelos/interacao_via.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../navigation/wrapper_navegacao_arvore.dart';
import '../autenticacao/servico_autenticacao.dart';
import '../comunidade/repositorio_interacoes_via.dart';
import '../firebase/app_logger.dart';
import '../preferencias/controlador_exploracao_clima_beta.dart';
import 'configuracao_smoke_ci.dart';
import 'piloto_arvore_ui_smoke.dart';
import 'verificador_invariantes_servidor_smoke.dart';

/// Etapas coesas de termos legais, catálogo clássico, autenticação multiplataforma (OTP/Apple/Google),
/// isolamento multiusuário offline e ciclo completo de avatar R2 na jornada UI real do Smoke CI.
abstract final class EtapasContaECatalogoSmoke {
  static void _exigir(bool condicao, String mensagem) =>
      VerificadorInvariantesServidorSmoke.exigirInvariante(condicao, mensagem);

  /// Conclui o aceite dos Termos Legais na `TermsOfUsePage` (com alternância de idiomas)
  /// quando a tela está montada na raiz, ou registra o aceite em [prefs] no modo headless.
  static Future<void> aceitarTermosLegaisSeMontados({
    required PilotoArvoreUiSmoke pilotoUi,
    required SharedPreferences prefs,
    required List<String> etapas,
  }) async {
    await pilotoUi.avancarQuadro();
    if (pilotoUi.existeElementoVisivelPorKey('seletor_idioma_termos')) {
      await pilotoUi.aguardarElementoPorKey('checkbox_aceite_termos');
      await pilotoUi.tocarPorKey('seletor_idioma_termos');
      await pilotoUi.tocarPorKey('item_idioma_termos_en');
      _exigir(
        ControladorIdiomaApp.instancia.idiomaAtual == IdiomaApp.ingles,
        'Alternância para idioma inglês em TermsOfUsePage falhou.',
      );
      await pilotoUi.aguardarElementoPorKey('checkbox_aceite_termos');
      await pilotoUi.tocarPorKey('seletor_idioma_termos');
      await pilotoUi.tocarPorKey('item_idioma_termos_pt');
      _exigir(
        ControladorIdiomaApp.instancia.idiomaAtual == IdiomaApp.portugues,
        'Retorno para idioma português em TermsOfUsePage falhou.',
      );
      await pilotoUi.aguardarElementoPorKey('checkbox_aceite_termos');
      await pilotoUi.tocarPorKey('checkbox_aceite_termos');
      await pilotoUi.tocarPorKey('btn_aceitar_termos');
      await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
      _exigir(
        prefs.getInt('accepted_legal_version') == kLegalVersion,
        'Aceite em TermsOfUsePage não gravou accepted_legal_version=$kLegalVersion.',
      );
      etapas.add('termos_legais_aceitos_ui');
      return;
    }

    await prefs.setInt('accepted_legal_version', kLegalVersion);
    await prefs.setString(
      'accepted_legal_timestamp',
      DateTime.utc(2026, 11, 21).toIso8601String(),
    );
  }

  /// Valida a experiência padrão de produção antes de ativar a flag experimental:
  /// *Explorar clássico*, *Mapa Global clássico* e `PicoDetailsPage` sem tarja de umidade.
  static Future<void> validarModoPadraoClassicoAntesDoBeta({
    required String idCroquiSmoke,
    required Croqui croqui,
    required Pico pico,
    required PilotoArvoreUiSmoke pilotoUi,
    required Future<void> Function() aguardarFrameUi,
    required bool Function(void Function(BuildContext ctx)) executarEmContexto,
    required Future<void> Function() voltarParaHomeEncerrandoCroquiOnline,
    required List<String> etapas,
  }) async {
    AppLogger.instance.logInfo(
      '[SmokeCI] 3. Validando modo padrão clássico (Explorar, Mapa Global e pico sem umidade)...',
    );
    _exigir(
      !ControladorExploracaoClimaBeta.instancia.ativo,
      'Flag experimental de Mapa 3D e Clima deve iniciar desligada por padrão.',
    );
    await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 200));

    TreeNavigationWrapper.switchTab(1);
    await aguardarFrameUi();
    await pilotoUi.aguardarElementoPorKey('lista_catalogo_explorar_classica');
    await pilotoUi.aguardarElementoPorKey('botao_ver_no_mapa_classico');

    await pilotoUi.tocarPorKey('botao_ver_no_mapa_classico');
    await pilotoUi.aguardarElementoPorKey('btn_minha_localizacao_mapa_global');
    executarEmContexto(AppNav.back);
    await aguardarFrameUi();
    await pilotoUi.aguardarElementoPorKey('lista_catalogo_explorar_classica');

    executarEmContexto(
      (ctx) =>
          AppNav.toPico(ctx, pico: pico, croqui: croqui, cragId: croqui.id),
    );
    await aguardarFrameUi();
    await pilotoUi.aguardarAusenciaPorKey('lista_catalogo_explorar_classica');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 220));
    _exigir(
      !pilotoUi.existeElementoVisivelPorKey(
        'tarja_umidade_pico_$idCroquiSmoke',
      ),
      'Tarja de umidade não deve aparecer na PicoDetailsPage com flag experimental desligada.',
    );

    await voltarParaHomeEncerrandoCroquiOnline();
    etapas.add('modo_padrao_classico_sem_clima_beta_ui');
  }

  /// Valida atalho de configurações/idioma, ativação do switch beta, cancelamento de onboarding OTP
  /// sem perfil órfão, conclusão com clube/associação e isolamento de outbox offline ao sair.
  static Future<void> executarConfiguracoesOtpClubeEOutboxIsolado({
    required ConfiguracaoSmokeCi configuracao,
    required String codigoOtpSmoke,
    required Croqui croqui,
    required Pico pico,
    required Setor setor,
    required Escalada escalada,
    required ServicoAutenticacao servicoAutenticacao,
    required RepositorioInteracoesVia repositorioInteracoes,
    required PilotoArvoreUiSmoke pilotoUi,
    required Future<void> Function() aguardarFrameUi,
    required bool Function(void Function(BuildContext ctx)) executarEmContexto,
    required List<String> etapas,
  }) async {
    AppLogger.instance.logInfo(
      '[SmokeCI] 4. Validando configurações/idioma, switch beta, onboarding OTP (cancelado + clube) e isolamento offline...',
    );
    await pilotoUi.tocarPorKey('btn_nav_perfil');
    await pilotoUi.aguardarElementoPorKey('item_menu_entrar_conta');
    _exigir(
      !pilotoUi.existeElementoVisivelPorKey('item_menu_sair'),
      'Botão Sair não deve ficar visível no Perfil desautenticado.',
    );
    await pilotoUi.aguardarElementoPorKey('item_comunidade_avaliar_loja');
    etapas.add('atalho_avaliar_loja_visivel_perfil_ui');
    await pilotoUi.tocarPorKey('item_menu_configuracoes');
    await pilotoUi.aguardarElementoPorKey('cartao_preferencia_idioma');
    await pilotoUi.tocarPorKey('seletor_config_idioma');
    await pilotoUi.tocarPorKey('chip_config_idioma_en');
    _exigir(
      ControladorIdiomaApp.instancia.idiomaAtual == IdiomaApp.ingles,
      'Alternância para idioma inglês nas Configurações não atualizou ControladorIdiomaApp.',
    );
    await pilotoUi.tocarPorKey('switch_exploracao_clima_beta');
    executarEmContexto(AppNav.back);
    await pilotoUi.aguardarElementoPorKey('item_menu_entrar_conta');
    await pilotoUi.tocarPorKey('item_menu_entrar_conta');
    await pilotoUi.aguardarElementoPorKey('btn_continuar_email');
    await pilotoUi.tocarPorKey('btn_continuar_email');
    await pilotoUi.aguardarElementoPorKey('campo_login_email');
    etapas.add('atalho_configuracoes_e_idioma_login_ui');

    // 4a. Cancelamento de onboarding OTP sem criar perfil órfão (com idioma inglês ativo -> data.idioma_preferido = 'en')
    await pilotoUi.digitarPorKey(
      'campo_login_email',
      'smoke.otp@arestaclimb.com',
    );
    await pilotoUi.tocarPorKey('btn_enviar_codigo_otp');
    await pilotoUi.aguardarElementoPorKey('campo_login_codigo_otp');
    await pilotoUi.digitarPorKey('campo_login_codigo_otp', codigoOtpSmoke);
    await pilotoUi.tocarPorKey('btn_confirmar_codigo_otp');
    await pilotoUi.aguardarElementoPorKey('campo_editar_perfil_nome');
    await pilotoUi.tocarPorKey('btn_cancelar_editar_perfil');
    await pilotoUi.aguardarAusenciaPorKey('campo_editar_perfil_nome');
    await pilotoUi.aguardarElementoPorKey('campo_login_email');
    _exigir(
      !servicoAutenticacao.estaAutenticado,
      'Cancelar onboarding OTP deve encerrar a sessão recém-criada.',
    );
    final estadoAposCancelarOnboarding =
        await VerificadorInvariantesServidorSmoke.consultarEstadoExclusaoServidor(
          configuracao,
        );
    final idiomasOtp4a =
        (estadoAposCancelarOnboarding['idiomas_otp_solicitados']
                as List<dynamic>? ??
            const <dynamic>[])
            .cast<String>();
    _exigir(
      estadoAposCancelarOnboarding['possui_perfil_otp'] == false &&
          idiomasOtp4a.length == 1 &&
          idiomasOtp4a.first == 'en',
      'Cancelar onboarding OTP não preservou estado sem perfil órfão nem enviou data.idioma_preferido="en" (recebido: $idiomasOtp4a).',
    );
    etapas.add('onboarding_otp_cancelado_sem_perfil_ui');

    // Alterna de volta para Português nas Configurações pelo Hub do Perfil antes do onboarding OTP 4b
    executarEmContexto(AppNav.back);
    await pilotoUi.aguardarElementoPorKey('item_menu_configuracoes');
    await pilotoUi.tocarPorKey('item_menu_configuracoes');
    await pilotoUi.aguardarElementoPorKey('cartao_preferencia_idioma');
    await pilotoUi.tocarPorKey('seletor_config_idioma');
    await pilotoUi.tocarPorKey('chip_config_idioma_pt');
    _exigir(
      ControladorIdiomaApp.instancia.idiomaAtual == IdiomaApp.portugues,
      'Retorno para idioma português nas Configurações falhou.',
    );
    executarEmContexto(AppNav.back);
    await pilotoUi.aguardarElementoPorKey('item_menu_entrar_conta');
    await pilotoUi.tocarPorKey('item_menu_entrar_conta');
    await pilotoUi.aguardarElementoPorKey('btn_continuar_email');
    await pilotoUi.tocarPorKey('btn_continuar_email');
    await pilotoUi.aguardarElementoPorKey('campo_login_email');

    // 4b. Conclusão do onboarding OTP (tela cheia sem clube/associação, em pt-BR -> data.idioma_preferido = 'pt-BR') e edição de perfil sem clube
    await pilotoUi.digitarPorKey(
      'campo_login_email',
      'smoke.otp@arestaclimb.com',
    );
    await pilotoUi.tocarPorKey('btn_enviar_codigo_otp');
    await pilotoUi.aguardarElementoPorKey('campo_login_codigo_otp');
    await pilotoUi.digitarPorKey('campo_login_codigo_otp', codigoOtpSmoke);
    await pilotoUi.tocarPorKey('btn_confirmar_codigo_otp');
    await pilotoUi.aguardarElementoPorKey('campo_editar_perfil_nome');
    _exigir(
      !pilotoUi.existeElementoVisivelPorKey('btn_selecionar_clube_perfil'),
      'Seletor de clube/associação não deve aparecer durante o onboarding do 1º login.',
    );
    await pilotoUi.digitarPorKey(
      'campo_editar_perfil_nome',
      'Escalador Smoke OTP',
    );
    await pilotoUi.tocarPorKey('btn_salvar_editar_perfil');
    await pilotoUi.aguardarElementoPorKey('item_menu_sair');
    await pilotoUi.tocarPorKey('btn_editar_perfil_hub');
    await pilotoUi.aguardarElementoPorKey('campo_editar_perfil_nome');
    _exigir(
      !pilotoUi.existeElementoVisivelPorKey('btn_selecionar_clube_perfil'),
      'Seletor de clube/associação não deve aparecer na tela de Editar Perfil.',
    );
    await pilotoUi.tocarPorKey('btn_salvar_editar_perfil');
    await pilotoUi.aguardarAusenciaPorKey('btn_salvar_editar_perfil');
    _exigir(
      servicoAutenticacao.estaAutenticado &&
          servicoAutenticacao.obterPerfil().autorNomePublico ==
              'Escalador Smoke OTP',
      'Onboarding e edição de perfil OTP não persistiram sessão e nome público.',
    );
    final estadoAposOnboardingOtp =
        await VerificadorInvariantesServidorSmoke.consultarEstadoExclusaoServidor(
          configuracao,
        );
    final idiomasOtp4b =
        (estadoAposOnboardingOtp['idiomas_otp_solicitados'] as List<dynamic>? ??
                const <dynamic>[])
            .cast<String>();
    _exigir(
      estadoAposOnboardingOtp['possui_perfil_otp'] == true &&
          idiomasOtp4b.length == 2 &&
          idiomasOtp4b[0] == 'en' &&
          idiomasOtp4b[1] == 'pt-BR',
      'ServidorSmokeCi não persistiu o perfil OTP ou os idiomas esperados ["en", "pt-BR"] (recebido: $idiomasOtp4b).',
    );
    etapas.add('login_magic_code_otp_ui_concluido');

    // 4c. Enfileirar interação offline (503) na conta OTP e confirmar limpeza ao sair
    executarEmContexto(
      (ctx) => AppNav.toVia(
        ctx,
        escalada: escalada,
        setor: setor,
        pico: pico,
        croqui: croqui,
        cragId: croqui.id,
      ),
    );
    await aguardarFrameUi();
    await pilotoUi.aguardarElementoPorKey('btn_reportar_alerta_via');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 350));
    await VerificadorInvariantesServidorSmoke.armarFalhaProximaEscritaFila(
      configuracao,
    );
    await pilotoUi.tocarPorKey('btn_reportar_alerta_via');
    await pilotoUi.tocarPorKey('opcao_alerta_PROTECAO_PRECARIA');
    await pilotoUi.digitarPorKey(
      'campo_detalhe_alerta_via',
      'Alerta offline conta OTP',
    );
    await pilotoUi.tocarPorKey('btn_enviar_alerta_via');
    await pilotoUi.aguardarAusenciaPorKey('btn_enviar_alerta_via');
    await pilotoUi.aguardarElementoPorKey('bolha_alerta_PROTECAO_PRECARIA');

    executarEmContexto(AppNav.back);
    await aguardarFrameUi();
    await pilotoUi.aguardarElementoPorKey('item_menu_sair');
    await pilotoUi.tocarPorKey('item_menu_sair');
    await pilotoUi.tocarPorKey('btn_confirmar_saida');
    await pilotoUi.aguardarAusenciaPorKey('btn_confirmar_saida');
    await pilotoUi.aguardarAusenciaPorKey('item_menu_sair');
    await pilotoUi.aguardarAusenciaPorKey('btn_voltar_hub_perfil');
    await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    _exigir(
      !servicoAutenticacao.estaAutenticado &&
          repositorioInteracoes
              .obterDadosEscalada(escalada.uid)
              .alertasAtivos
              .isEmpty,
      'Saída da conta OTP não limpou sessão nem fila offline de interações locais.',
    );
  }

  /// Valida Apple OIDC no iOS (e ocultação no Android), retorno contextual pós-login Google da `ViaPage`,
  /// isolamento multiusuário OTP→Google no servidor e ciclo `PUT`/`DELETE`/`PUT` de avatar R2.
  static Future<void> executarLoginAppleEGoogleContextualComAvatar({
    required ConfiguracaoSmokeCi configuracao,
    required String idCroquiSmoke,
    required Croqui croqui,
    required Pico pico,
    required Setor setor,
    required Escalada escalada,
    required int? codigoGrauOficial,
    required ServicoAutenticacao servicoAutenticacao,
    required RepositorioInteracoesVia repositorioInteracoes,
    required PilotoArvoreUiSmoke pilotoUi,
    required Future<void> Function() aguardarFrameUi,
    required bool Function(void Function(BuildContext ctx)) executarEmContexto,
    required Future<void> Function(bool Function() condicao, String mensagem)
    aguardarInvarianteAssincrona,
    required List<String> etapas,
  }) async {
    AppLogger.instance.logInfo(
      '[SmokeCI] 5. Validando Apple por plataforma, retorno contextual pós-login Google na ViaPage e ciclo de avatar R2...',
    );
    await pilotoUi.tocarPorKey('btn_nav_perfil');
    await pilotoUi.aguardarElementoPorKey('item_menu_entrar_conta');
    await pilotoUi.tocarPorKey('item_menu_entrar_conta');
    await pilotoUi.aguardarElementoPorKey('btn_login_google');
    var ehIos = false;
    executarEmContexto((ctx) {
      ehIos = Theme.of(ctx).platform == TargetPlatform.iOS;
    });
    if (ehIos) {
      _exigir(
        pilotoUi.existeElementoVisivelPorKey('btn_login_apple'),
        'Botão Continuar com a Apple deve ficar visível no iOS.',
      );
      await pilotoUi.tocarPorKey('btn_login_apple');
      await pilotoUi.aguardarElementoPorKey('btn_salvar_editar_perfil');
      await pilotoUi.tocarPorKey('btn_salvar_editar_perfil');
      await pilotoUi.aguardarElementoPorKey('item_menu_sair');
      _exigir(
        servicoAutenticacao.estaAutenticado,
        'Perfil não ficou autenticado após login com Apple.',
      );
      await pilotoUi.tocarPorKey('item_menu_sair');
      await pilotoUi.tocarPorKey('btn_confirmar_saida');
      await pilotoUi.aguardarAusenciaPorKey('btn_confirmar_saida');
      await pilotoUi.aguardarAusenciaPorKey('item_menu_sair');
      await pilotoUi.aguardarAusenciaPorKey('btn_voltar_hub_perfil');
      await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    } else {
      _exigir(
        !pilotoUi.existeElementoVisivelPorKey('btn_login_apple'),
        'Botão Continuar com a Apple deve permanecer oculto no Android.',
      );
      executarEmContexto(AppNav.back);
      await aguardarFrameUi();
      await pilotoUi.aguardarElementoPorKey('item_menu_entrar_conta');
      executarEmContexto(AppNav.back);
      await aguardarFrameUi();
      await pilotoUi.aguardarAusenciaPorKey('btn_voltar_hub_perfil');
      await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    }
    etapas.add('login_apple_ui_validado');

    // Navega deslogado (Pico -> Setor -> Via) e dispara login Google contextual da ViaPage
    executarEmContexto(
      (ctx) =>
          AppNav.toPico(ctx, pico: pico, croqui: croqui, cragId: croqui.id),
    );
    await aguardarFrameUi();
    await pilotoUi.bombarDurante(const Duration(milliseconds: 160));
    executarEmContexto(
      (ctx) => AppNav.toSetor(
        ctx,
        setor: setor,
        pico: pico,
        croqui: croqui,
        cragId: croqui.id,
      ),
    );
    await aguardarFrameUi();
    await pilotoUi.bombarDurante(const Duration(milliseconds: 160));
    executarEmContexto(
      (ctx) => AppNav.toVia(
        ctx,
        escalada: escalada,
        setor: setor,
        pico: pico,
        croqui: croqui,
        cragId: croqui.id,
      ),
    );
    await aguardarFrameUi();
    await pilotoUi.aguardarElementoPorKey('bolha_alerta_FAUNA');
    await pilotoUi.aguardarElementoPorKey('btn_registrar_cadena');
    etapas.add('arvore_ui_navegada');

    executarEmContexto(AppNav.toLogin);
    await aguardarFrameUi();
    await pilotoUi.aguardarElementoPorKey('btn_login_google');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 350));
    await pilotoUi.tocarPorKey('btn_login_google');
    if (!ehIos) {
      await pilotoUi.aguardarElementoPorKey('btn_salvar_editar_perfil');
      await pilotoUi.tocarPorKey('btn_salvar_editar_perfil');
    }
    await pilotoUi.aguardarAusenciaPorKey('btn_login_google');
    await pilotoUi.aguardarElementoPorKey('btn_registrar_cadena');
    _exigir(
      servicoAutenticacao.estaAutenticado,
      'Perfil não ficou autenticado após entrarComGoogle() contextual.',
    );

    await repositorioInteracoes.sincronizarEscalada(
      escalada.uid,
      picoId: idCroquiSmoke,
      codigoGrauOficial: codigoGrauOficial,
    );
    final estadoIsolamento =
        await VerificadorInvariantesServidorSmoke.consultarEstadoExclusaoServidor(
          configuracao,
        );
    final porAutor =
        estadoIsolamento['interacoes_por_autor'] as Map<String, dynamic>;
    _exigir(
      porAutor['autSmokeOtp001'] == null &&
          !repositorioInteracoes
              .obterDadosEscalada(escalada.uid)
              .alertasAtivos
              .any(
                (a) => a.categoria == CategoriaAlertaSeguranca.protecaoPrecaria,
              ),
      'Item offline da conta OTP vazou após logout e login Google da conta subsequente.',
    );
    etapas.add('isolamento_multiusuario_offline_otp_google_ui');
    etapas.add('login_google_nativo_ui_concluido');
    etapas.add('retorno_contextual_pos_login_via_ui');

    // Abre Hub de Perfil sobre a ViaPage para validar Upload + DELETE R2 + novo Upload + edição de nome
    executarEmContexto(AppNav.toPerfil);
    await aguardarFrameUi();
    await pilotoUi.aguardarElementoPorKey('btn_editar_perfil_hub');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 350));

    await pilotoUi.tocarPorKey('btn_editar_perfil_hub');
    await pilotoUi.tocarPorKey('btn_alterar_foto_dialogo');
    await pilotoUi.aguardarElementoPorKey('opcao_foto_galeria');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 300));
    await pilotoUi.tocarPorKey('opcao_foto_galeria');
    await pilotoUi.aguardarElementoPorKey('visor_recorte_foto_perfil');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 350));
    await pilotoUi.tocarPorKey('btn_confirmar_recorte_foto');
    await pilotoUi.aguardarAusenciaPorKey('btn_confirmar_recorte_foto');
    await pilotoUi.aguardarElementoPorKey('btn_usar_avatar_padrao_dialogo');
    await pilotoUi.tocarPorKey('btn_salvar_editar_perfil');
    await pilotoUi.aguardarAusenciaPorKey('btn_salvar_editar_perfil');
    await aguardarInvarianteAssincrona(
      () =>
          extrairEnderecoMidiaPerfilDeUrl(
            servicoAutenticacao.obterPerfil().fotoUrl ?? '',
            baseUrl: configuracao.uriBase.toString(),
          ) !=
          null,
      'Upload de foto de perfil via DialogoEditarPerfil não gerou URL pública válida no Cloudflare R2.',
    );
    etapas.add('foto_perfil_upload_storage_ui');

    await pilotoUi.tocarPorKey('btn_editar_perfil_hub');
    await pilotoUi.tocarPorKey('btn_usar_avatar_padrao_dialogo');
    await pilotoUi.tocarPorKey('btn_salvar_editar_perfil');
    await pilotoUi.aguardarAusenciaPorKey('btn_salvar_editar_perfil');
    await aguardarInvarianteAssincrona(
      () => (servicoAutenticacao.obterPerfil().fotoUrl ?? '').isEmpty,
      'Remoção da foto de perfil não reverteu o avatar para o padrão.',
    );
    final estadoAposDeleteAvatar =
        await VerificadorInvariantesServidorSmoke.consultarEstadoExclusaoServidor(
          configuracao,
        );
    _exigir(
      (estadoAposDeleteAvatar['total_deletes_avatar_r2'] as int) >= 1,
      'Remoção de avatar não disparou DELETE no armazenamento R2.',
    );
    etapas.add('foto_perfil_removida_delete_r2_ui');

    await pilotoUi.tocarPorKey('btn_editar_perfil_hub');
    await pilotoUi.tocarPorKey('btn_alterar_foto_dialogo');
    await pilotoUi.aguardarElementoPorKey('opcao_foto_galeria');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 300));
    await pilotoUi.tocarPorKey('opcao_foto_galeria');
    await pilotoUi.aguardarElementoPorKey('visor_recorte_foto_perfil');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 350));
    await pilotoUi.tocarPorKey('btn_confirmar_recorte_foto');
    await pilotoUi.aguardarAusenciaPorKey('btn_confirmar_recorte_foto');
    await pilotoUi.aguardarElementoPorKey('btn_usar_avatar_padrao_dialogo');
    await pilotoUi.digitarPorKey(
      'campo_editar_perfil_nome',
      'Escalador Smoke Validado',
    );
    await pilotoUi.tocarPorKey('btn_salvar_editar_perfil');
    await pilotoUi.aguardarAusenciaPorKey('btn_salvar_editar_perfil');
    await aguardarInvarianteAssincrona(
      () =>
          servicoAutenticacao.obterPerfil().autorNomePublico ==
              'Escalador Smoke Validado' &&
          extrairEnderecoMidiaPerfilDeUrl(
                servicoAutenticacao.obterPerfil().fotoUrl ?? '',
                baseUrl: configuracao.uriBase.toString(),
              ) !=
              null,
      'Falha ao atualizar nome público remoto e reenviar avatar pelo DialogoEditarPerfil.',
    );
    await pilotoUi.tocarPorKey('btn_voltar_hub_perfil');
    await pilotoUi.aguardarElementoPorKey('btn_registrar_cadena');
    etapas.add('perfil_editado_modal_ui_sincronizado');
  }
}
