// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../aresta_api/openapi/generated/dart/interacoes_comunidade.dart';
import '../../data/modelos/cadena.dart';
import '../../data/modelos/tipo_ascensao.dart';
import '../../data/modelos/tipo_escalada.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../autenticacao/servico_autenticacao.dart';
import '../caderneta/repositorio_caderneta.dart';
import '../clima/servico_clima_altimetria.dart';
import '../firebase/app_logger.dart';
import '../http/cliente_http_aresta.dart';
import '../http/sync_dinamico_service.dart';
import '../http/sync_service.dart';
import '../repositorio_dataset.dart';
import 'configuracao_smoke_ci.dart';
import 'piloto_arvore_ui_smoke.dart';

/// Verificador auxiliar das invariantes de protocolo HTTP, R2 em borda e modo headless do Smoke CI.
abstract final class VerificadorInvariantesServidorSmoke {
  /// Lança [StateError] caso [condicao] seja violada.
  static void exigirInvariante(bool condicao, String mensagem) {
    if (!condicao) {
      throw StateError(mensagem);
    }
  }

  /// Valida a sincronização do `IndiceDinamico`, `PrevisaoPicoDetalhada`, `ComunidadePico`
  /// e o ciclo de persistência/remoção offline de artefatos dinâmicos junto com `downloadCrag`/`deleteCrag`.
  static Future<void> validarIndiceDinamicoEPrevisao({
    required ConfiguracaoSmokeCi configuracao,
    required String idCroquiSmoke,
    required DatasetRepository datasetRepo,
    required SyncService syncService,
    required SyncDinamicoService? syncDinamicoService,
  }) async {
    final dinamicoLocal = syncDinamicoService == null;
    final dinamico =
        syncDinamicoService ??
        SyncDinamicoService(uriBase: configuracao.uriBase);
    try {
      final resDin = await dinamico.sincronizar(forcar: true);
      exigirInvariante(
        resDin.sucesso &&
            dinamico.indiceAtual != null &&
            dinamico.etagAtual != null &&
            dinamico.resumosPorPico.containsKey(idCroquiSmoke),
        'Falha ao sincronizar índice dinâmico R2 em loopback.',
      );
      final res304 = await dinamico.sincronizar(forcar: true);
      exigirInvariante(
        res304.sucesso && !res304.indiceAtualizado && !res304.ignoradoPorTtl,
        'Revalidação condicional ETag/304 do índice dinâmico falhou.',
      );
      final previsao = await dinamico.obterPrevisaoPico(idCroquiSmoke);
      exigirInvariante(
        previsao != null &&
            previsao.picoId == idCroquiSmoke &&
            previsao.series.isNotEmpty,
        'PrevisaoPicoDetalhada de $idCroquiSmoke não foi obtida/decodificada.',
      );
      final comunidade = await dinamico.obterComunidadePico(idCroquiSmoke);
      exigirInvariante(
        comunidade != null &&
            comunidade.picoId == idCroquiSmoke &&
            comunidade.escaladas.any(
              (e) => e.alertasAtivos.any((a) => a.uid == 'altFaunaSmk001'),
            ),
        'ComunidadePico de $idCroquiSmoke não foi obtida/decodificada com alerta inicial altFaunaSmk001.',
      );
      if (!dinamicoLocal) {
        exigirInvariante(
          ServicoClimaAltimetria.instancia.temSnapshotClima,
          'ServicoClimaAltimetria não recebeu IndiceDinamico reativamente.',
        );
        final resumoSmoke = datasetRepo.indiceData.value?.croquis
            .where((c) => c.id == idCroquiSmoke)
            .firstOrNull;
        exigirInvariante(
          resumoSmoke != null,
          'ResumoCroqui $idCroquiSmoke ausente no índice local de smoke.',
        );
        final baixou = await syncService.downloadCrag(resumoSmoke!);
        await syncService.tarefaMidiasEmSegundoPlano;
        exigirInvariante(
          baixou,
          'Falha ao baixar croqui $idCroquiSmoke no smoke offline.',
        );
        final dirDocs = await getApplicationDocumentsDirectory();
        final dirDinamicoPico = Directory(
          '${dirDocs.path}/dinamico/picos/$idCroquiSmoke',
        );
        final arquivoPrevisaoOffline = File(
          '${dirDinamicoPico.path}/previsao.binarypb',
        );
        final arquivoComunidadeOffline = File(
          '${dirDinamicoPico.path}/comunidade.binarypb',
        );
        exigirInvariante(
          await arquivoPrevisaoOffline.exists() &&
              await arquivoComunidadeOffline.exists(),
          'Artefatos dinâmicos offline previsao.binarypb e comunidade.binarypb não foram persistidos após downloadCrag.',
        );
        final excluiu = await datasetRepo.deleteCrag(idCroquiSmoke);
        exigirInvariante(
          excluiu && !await dirDinamicoPico.exists(),
          'Exclusão oficial deleteCrag não removeu artefatos dinâmicos offline de $idCroquiSmoke.',
        );
      }
    } finally {
      if (dinamicoLocal) {
        dinamico.dispose();
      }
    }
  }

  /// Executa o fluxo determinístico de autenticação, edição de perfil e registro de cadena quando sem árvore UI montada.
  static Future<void> executarJornadaSemArvore({
    required String idCroquiSmoke,
    required DatasetRepository datasetRepo,
    required ServicoAutenticacao servicoAutenticacao,
    required RepositorioCaderneta repositorioCaderneta,
    required List<String> etapas,
  }) async {
    final perfilAutenticado = await servicoAutenticacao.entrarComGoogle();
    exigirInvariante(
      perfilAutenticado.estaAutenticado,
      'Perfil não ficou autenticado após entrarComGoogle().',
    );
    etapas.add('login_google_nativo_ui_concluido');

    final perfilSincronizado = await servicoAutenticacao.atualizarPerfilRemoto(
      novoNome: 'Escalador Smoke Validado',
    );
    exigirInvariante(
      perfilSincronizado.autorNomePublico == 'Escalador Smoke Validado',
      'Falha ao atualizar nome público remoto no perfil.',
    );
    etapas.add('perfil_editado_modal_ui_sincronizado');

    final croqui = await datasetRepo.getCroqui(
      idCroquiSmoke,
      indiceJaSincronizado: true,
    );
    final escalada =
        croqui!.picos.first.setoresOuGrupos.first.setor.conteudo.escaladas.first;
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

  /// Consulta `/__smoke__/estado-exclusao` no micro-servidor local de CI.
  static Future<Map<String, dynamic>> consultarEstadoExclusaoServidor(
    ConfiguracaoSmokeCi configuracao,
  ) async {
    final resp = await ClienteHttpAresta.instancia.get(
      configuracao.uriBase.replace(path: '/__smoke__/estado-exclusao'),
    );
    exigirInvariante(
      resp.statusCode == 200,
      'Falha ao consultar /__smoke__/estado-exclusao (${resp.statusCode}).',
    );
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Ativa ou desativa a simulação de corte real de rede no micro-servidor de CI.
  static Future<void> configurarModoOfflineServidor(
    ConfiguracaoSmokeCi configuracao,
    bool offline,
  ) async {
    final resp = await ClienteHttpAresta.instancia.post(
      configuracao.uriBase.replace(path: '/__smoke__/configurar-offline'),
      headers: const <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{'offline': offline}),
    );
    exigirInvariante(
      resp.statusCode == 200,
      'Falha ao configurar modo offline=$offline (${resp.statusCode}).',
    );
  }

  /// Arma [quantidade] falhas HTTP 503 consecutivas na fila de interações do micro-servidor de CI.
  static Future<void> armarFalhaProximaEscritaFila(
    ConfiguracaoSmokeCi configuracao, {
    int quantidade = 1,
  }) async {
    final resp = await ClienteHttpAresta.instancia.post(
      configuracao.uriBase.replace(
        path: '/__smoke__/falhar-proxima-escrita-fila',
      ),
      headers: const <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{'quantidade': quantidade}),
    );
    exigirInvariante(
      resp.statusCode == 200,
      'Falha ao armar simulação offline 503 no ServidorSmokeCi.',
    );
  }

  /// Verifica que consultas `GET` anônimas à tabela bruta de interações retornam `HTTP 401`.
  static Future<void> validarGetAnonimoInteracoesBloqueado(
    ConfiguracaoSmokeCi configuracao,
  ) async {
    final resp = await ClienteHttpAresta.instancia.get(
      configuracao.uriBase.replace(path: rotaListarInteracoesComunidade),
    );
    exigirInvariante(
      resp.statusCode == 401,
      'GET anônimo em $rotaListarInteracoesComunidade deveria retornar 401 (recebeu ${resp.statusCode}).',
    );
  }

  /// Verifica a ocultação/restauração das contribuições públicas de [autorIdPublico] em `comunidade.binarypb`.
  static Future<void> validarVisibilidadeComunidadeNaBorda({
    required SyncDinamicoService syncDinamicoService,
    required String idCroquiSmoke,
    required String autorIdPublico,
    required bool esperarContribuicoesAutor,
  }) async {
    final res = await syncDinamicoService.sincronizar(forcar: true);
    exigirInvariante(
      res.sucesso,
      'Falha ao sincronizar índice dinâmico para validar comunidade em borda.',
    );
    final comunidade = await syncDinamicoService.obterComunidadePico(
      idCroquiSmoke,
    );
    exigirInvariante(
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
    exigirInvariante(
      possuiContribuicaoAutor == esperarContribuicoesAutor,
      esperarContribuicoesAutor
          ? 'Cancelamento da exclusão não restaurou contribuições do autor em comunidade.binarypb.'
          : 'Contribuições públicas do autor deveriam estar ocultas em comunidade.binarypb durante carência.',
    );
  }

  /// Executa na UI real as etapas de agendamento de exclusão de conta (7 dias), ocultação em borda,
  /// portão bloqueante offline e cancelamento com restauração integral.
  static Future<void> executarCicloExclusaoContaECarenciaUi({
    required ConfiguracaoSmokeCi configuracao,
    required String idCroquiSmoke,
    required DatasetRepository datasetRepo,
    required SyncService syncService,
    required SyncDinamicoService? syncDinamicoService,
    required ServicoAutenticacao servicoAutenticacao,
    required RepositorioCaderneta repositorioCaderneta,
    required PilotoArvoreUiSmoke pilotoUi,
    required void Function(void Function(dynamic ctx)) executarEmContextoNavegacao,
    required Future<void> Function()? aoRemontarArvoreRaiz,
    required Future<void> Function(bool Function() condicao, String mensagem)
    aguardarInvarianteAssincrona,
    required List<String> etapas,
  }) async {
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

    executarEmContextoNavegacao((ctx) => AppNav.back(ctx));
    await pilotoUi.aguardarAusenciaPorKey('item_meu_alerta_altFaunaSmk001');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 450));
    await pilotoUi.aguardarElementoPorKey('item_menu_dados_privacidade');
    await validarGestaoMeusCroquisUi(
      idCroquiSmoke: idCroquiSmoke,
      datasetRepo: datasetRepo,
      pilotoUi: pilotoUi,
      etapas: etapas,
    );
    exigirInvariante(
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
    await pilotoUi.aguardarAusenciaPorKey('btn_voltar_hub_perfil');
    await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 400));
    final dirDocsPosAgendamento = await getApplicationDocumentsDirectory();
    final previsaoOfflinePreservada = File(
      '${dirDocsPosAgendamento.path}/dinamico/picos/$idCroquiSmoke/previsao.binarypb',
    );
    final comunidadeOfflinePreservada = File(
      '${dirDocsPosAgendamento.path}/dinamico/picos/$idCroquiSmoke/comunidade.binarypb',
    );
    exigirInvariante(
      !servicoAutenticacao.estaAutenticado &&
          repositorioCaderneta.calcularEstatisticas().totalCadenas == 0 &&
          datasetRepo.isPicoDownloaded(idCroquiSmoke) &&
          await previsaoOfflinePreservada.exists() &&
          await comunidadeOfflinePreservada.exists(),
      'Agendamento de exclusão deve limpar sessão/caderneta preservando o croqui offline baixado.',
    );
    final estadoAposAgendar = await consultarEstadoExclusaoServidor(
      configuracao,
    );
    final scopesLogout = (estadoAposAgendar['scopes_logout'] as List<dynamic>)
        .cast<String>();
    exigirInvariante(
      estadoAposAgendar['em_carencia'] == true &&
          scopesLogout.contains('global'),
      'ServidorSmokeCi não registrou carência de exclusão e logout?scope=global.',
    );
    await validarGetAnonimoInteracoesBloqueado(configuracao);
    await validarVisibilidadeComunidadeNaBorda(
      syncDinamicoService: syncDinamicoService!,
      idCroquiSmoke: idCroquiSmoke,
      autorIdPublico: autorIdAntesExclusao,
      esperarContribuicoesAutor: false,
    );
    etapas.add('agendamento_exclusao_e_ocultacao_ui');

    AppLogger.instance.logInfo(
      '[SmokeCI] 10. Validando re-login no portão bloqueante, persistência offline em disco e cancelamento...',
    );
    await pilotoUi.tocarPorKey('btn_nav_perfil');
    await pilotoUi.aguardarElementoPorKey('item_menu_entrar_conta');
    await pilotoUi.tocarPorKey('item_menu_entrar_conta');
    await pilotoUi.aguardarElementoPorKey('btn_login_google');
    await pilotoUi.tocarPorKey('btn_login_google');
    await pilotoUi.aguardarElementoPorKey('pagina_conta_exclusao_agendada');
    await pilotoUi.aguardarElementoPorKey('btn_cancelar_exclusao_agendada');
    exigirInvariante(
      servicoAutenticacao.obterPerfil().estaEmCarenciaExclusao,
      'Re-login de conta em carência não preservou estaEmCarenciaExclusao.',
    );

    await configurarModoOfflineServidor(configuracao, true);
    try {
      await repositorioCaderneta.inicializar();
      await aoRemontarArvoreRaiz?.call();
      await pilotoUi.bombarDurante(const Duration(milliseconds: 250));
      await pilotoUi.aguardarElementoPorKey('pagina_conta_exclusao_agendada');
      exigirInvariante(
        servicoAutenticacao.obterPerfil().estaEmCarenciaExclusao,
        'Portão bloqueante não persistiu em disco após reinicialização offline.',
      );

      await pilotoUi.tocarPorKey('btn_sair_conta_exclusao_agendada');
      await pilotoUi.aguardarAusenciaPorKey('pagina_conta_exclusao_agendada');
      await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
      exigirInvariante(
        !servicoAutenticacao.estaAutenticado &&
            datasetRepo.isPicoDownloaded(idCroquiSmoke) &&
            await previsaoOfflinePreservada.exists() &&
            await comunidadeOfflinePreservada.exists(),
        'Sair da conta offline pelo portão de carência deve encerrar sessão preservando croquis baixados.',
      );
      etapas.add('sair_conta_offline_portao_carencia_ui');
    } finally {
      await configurarModoOfflineServidor(configuracao, false);
    }

    final estadoAntesCancelar = await consultarEstadoExclusaoServidor(
      configuracao,
    );
    final escritasBloqueadas =
        estadoAntesCancelar['escritas_bloqueadas_carencia']
            as Map<String, dynamic>;
    exigirInvariante(
      escritasBloqueadas['perfis'] == 0 &&
          escritasBloqueadas['cadenas'] == 0 &&
          escritasBloqueadas['interacoes_comunidade'] == 0,
      'Nenhuma escrita remota em perfis/cadenas/interacoes_comunidade deve ocorrer durante carência.',
    );
    etapas.add('portao_carencia_persistido_offline_ui');

    await pilotoUi.tocarPorKey('btn_nav_perfil');
    await pilotoUi.aguardarElementoPorKey('item_menu_entrar_conta');
    await pilotoUi.tocarPorKey('item_menu_entrar_conta');
    await pilotoUi.aguardarElementoPorKey('btn_login_google');
    await pilotoUi.tocarPorKey('btn_login_google');
    await pilotoUi.aguardarElementoPorKey('pagina_conta_exclusao_agendada');
    await pilotoUi.tocarPorKey('btn_cancelar_exclusao_agendada');
    await pilotoUi.aguardarAusenciaPorKey('pagina_conta_exclusao_agendada');
    await pilotoUi.aguardarElementoPorKey('btn_nav_perfil');
    await aguardarInvarianteAssincrona(
      () =>
          servicoAutenticacao.estaAutenticado &&
          !servicoAutenticacao.obterPerfil().estaEmCarenciaExclusao &&
          repositorioCaderneta.calcularEstatisticas().totalCadenas >= 1,
      'Cancelamento da exclusão não restaurou acesso autenticado e caderneta.',
    );
    final estadoAposCancelar = await consultarEstadoExclusaoServidor(
      configuracao,
    );
    exigirInvariante(
      estadoAposCancelar['em_carencia'] == false,
      'Cancelamento no servidor não desativou carência.',
    );
    await validarVisibilidadeComunidadeNaBorda(
      syncDinamicoService: syncDinamicoService,
      idCroquiSmoke: idCroquiSmoke,
      autorIdPublico: autorIdAntesExclusao,
      esperarContribuicoesAutor: true,
    );
    etapas.add('cancelamento_exclusao_restaurado_ui');
    etapas.add('caderneta_alertas_refresh_e_exclusao_ui');
  }

  /// Valida na UI real da tela *Meus Croquis* o resumo de espaço ocupado, o selo de tamanho
  /// real do croqui baixado, a alternância dos modos de ordenação e a entrada/cancelamento
  /// do modo de seleção múltipla pelo 1º Voltar sem apagar o guia salvo (PMA-0063).
  static Future<void> validarGestaoMeusCroquisUi({
    required String idCroquiSmoke,
    required DatasetRepository datasetRepo,
    required PilotoArvoreUiSmoke pilotoUi,
    required List<String> etapas,
  }) async {
    await pilotoUi.aguardarElementoPorKey('item_menu_meus_croquis_offline');
    await pilotoUi.tocarPorKey('item_menu_meus_croquis_offline');
    await pilotoUi.aguardarElementoPorKey('resumo_armazenamento_meus_croquis');
    await pilotoUi.aguardarElementoPorKey('selo_tamanho_croqui_$idCroquiSmoke');

    await pilotoUi.tocarPorKey('chip_ordenacao_meus_croquis_maiorTamanho');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 120));
    await pilotoUi.tocarPorKey('chip_ordenacao_meus_croquis_alfabetica');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 120));
    await pilotoUi.tocarPorKey('chip_ordenacao_meus_croquis_recentes');
    await pilotoUi.bombarDurante(const Duration(milliseconds: 120));

    await pilotoUi.tocarPorKey('btn_selecionar_meus_croquis');
    await pilotoUi.aguardarElementoPorKey('barra_exclusao_lote_meus_croquis');

    // 1º Voltar: cancela apenas o modo de seleção mantendo MeusCroquisPage visível.
    await pilotoUi.tocarPorKey('btn_voltar_meus_croquis');
    await pilotoUi.aguardarAusenciaPorKey('barra_exclusao_lote_meus_croquis');
    exigirInvariante(
      pilotoUi.existeElementoVisivelPorKey('resumo_armazenamento_meus_croquis'),
      'Primeiro Voltar em MeusCroquisPage deve apenas cancelar o modo de seleção mantendo a página aberta.',
    );

    // 2º Voltar: desempilha MeusCroquisPage retornando ao Hub de Perfil com o croqui intacto em disco.
    await pilotoUi.tocarPorKey('btn_voltar_meus_croquis');
    await pilotoUi.aguardarAusenciaPorKey('resumo_armazenamento_meus_croquis');
    await pilotoUi.aguardarElementoPorKey('item_menu_dados_privacidade');
    exigirInvariante(
      datasetRepo.isPicoDownloaded(idCroquiSmoke),
      'Inspeção de MeusCroquisPage no smoke não deve remover o croqui salvo offline.',
    );
    etapas.add('meus_croquis_espaco_ordenacao_selecao_ui');
  }
}
