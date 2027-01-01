// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/legal_version.g.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../idioma/delegado_localizacao_feedback.dart';
import '../../navigation/wrapper_navegacao_arvore.dart';
import '../../pages/termos_de_uso.dart';
import '../../theme/temas.dart';
import '../../widgets/portao_conta_exclusao_agendada.dart';
import '../autenticacao/servico_autenticacao.dart';
import '../caderneta/cliente_cadenas_supabase.dart';
import '../caderneta/repositorio_caderneta.dart';
import '../clima/cliente_clima_altimetria.dart';
import '../clima/servico_clima_altimetria.dart';
import '../comunidade/cliente_interacoes_comunidade_supabase.dart';
import '../comunidade/repositorio_interacoes_via.dart';
import '../editor_croqui.dart';
import '../http/sync_dinamico_service.dart';
import '../http/sync_service.dart';
import '../preferencias/controlador_exploracao_clima_beta.dart';
import '../repositorio_dataset.dart';
import 'configuracao_smoke_ci.dart';
import 'executor_jornada_smoke.dart';

/// Entrypoint dedicado exclusivamente à compilação descartável de Smoke Test pós-build no CI.
///
/// Os pacotes oficiais publicados nas lojas (`.aab` e `.ipa`) são compilados a partir de
/// `lib/main.dart`, que não importa este módulo — garantindo remoção física total pelo
/// tree-shaking AOT do Dart e pelo R8/Xcode nos celulares de usuários reais.
void main() {
  unawaited(iniciarSmokeCi());
}

/// Inicializa a árvore real do aplicativo e dispara a jornada automatizada contra o loopback local.
Future<void> iniciarSmokeCi() async {
  WidgetsFlutterBinding.ensureInitialized();
  final configuracao = await ConfiguracaoSmokeCi.exigirDoCanalNativo();

  final editor = EditorDeCroqui();
  await Future.wait(<Future<void>>[
    editor.loadFromDisk(),
    ControladorIdiomaApp.garantirFormatacaoDatasInicializada(),
    ControladorIdiomaApp.instancia.carregarDoDisco(),
    ControladorExploracaoClimaBeta.instancia.carregarDoDisco(),
  ]);
  final syncDinamicoService = SyncDinamicoService(
    uriBase: configuracao.uriBase,
  );
  final datasetRepo = DatasetRepository(
    editorDeCroqui: editor,
    syncDinamicoService: syncDinamicoService,
  );
  final syncService = SyncService(
    datasetRepository: datasetRepo,
    syncDinamicoService: syncDinamicoService,
  );

  final servicoClima = ServicoClimaAltimetria(
    fonteRemota: ClienteClimaAltimetria(
      urlBaseSupabase: configuracao.uriBase.toString(),
      urlBaseClimaDinamico: configuracao.uriBase.toString(),
      chaveAnonima: 'smoke-anon-key-ci',
    ),
    syncDinamicoService: syncDinamicoService,
  );
  // ignore: invalid_use_of_visible_for_testing_member
  ServicoClimaAltimetria.instancia = servicoClima;

  final repoCaderneta = RepositorioCadernetaLocal(
    clienteCadenas: ClienteCadenasSupabase(
      resolvedorBaseUrl: () => configuracao.uriBase.toString(),
      resolvedorAnonKey: () => 'smoke-anon-key-ci',
    ),
  );
  // ignore: invalid_use_of_visible_for_testing_member
  RepositorioCadernetaLocal.instancia = repoCaderneta;

  final servicoAuth = ServicoAutenticacaoLocal(
    repositorio: repoCaderneta,
    obterUrlSupabase: () => configuracao.uriBase.toString(),
    obterAnonKeySupabase: () => 'smoke-anon-key-ci',
  );
  ServicoAutenticacaoLocal.instancia = servicoAuth;

  final repoInteracoes = RepositorioInteracoesViaMemoria(
    repositorioCaderneta: repoCaderneta,
    servicoAutenticacao: servicoAuth,
    clienteFila: ClienteInteracoesComunidadeSupabase(
      resolvedorBaseUrl: () => configuracao.uriBase.toString(),
      resolvedorAnonKey: () => 'smoke-anon-key-ci',
    ),
    leitorComunidade: syncDinamicoService,
  );
  // ignore: invalid_use_of_visible_for_testing_member
  RepositorioInteracoesViaMemoria.instancia = repoInteracoes;
  servicoAuth.configurarLimpadorInteracoesLocais(
    repoInteracoes.limparDadosContaLocal,
  );

  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt(
    'accepted_legal_version',
    kLegalVersion > 1 ? kLegalVersion - 1 : 0,
  );
  final termosAceitos = ValueNotifier<bool>(false);
  final navKeySmoke = GlobalKey<NavigatorState>();
  final geracaoArvoreRaiz = ValueNotifier<int>(0);

  runApp(
    TranslationProvider(
      child: ValueListenableBuilder<IdiomaApp>(
        valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
        builder: (context, idiomaAtual, _) {
          return BetterFeedback(
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              DelegadoLocalizacaoFeedback.instancia,
            ],
            localeOverride: idiomaAtual.locale,
            child: MaterialApp(
              navigatorKey: navKeySmoke,
              title: 'Aresta Climb Smoke CI',
              debugShowCheckedModeBanner: false,
              locale: idiomaAtual.locale,
              supportedLocales: AppLocaleUtils.supportedLocales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              themeMode: ThemeMode.dark,
              theme: construirTemaClaro(),
              darkTheme: construirTemaEscuro(),
              home: ValueListenableBuilder<bool>(
                valueListenable: termosAceitos,
                builder: (context, aceito, _) {
                  if (!aceito) {
                    return TermsOfUsePage(
                      isUpdatingTerms: kLegalVersion > 1,
                      onAccepted: () async {
                        final p = await SharedPreferences.getInstance();
                        await p.setInt('accepted_legal_version', kLegalVersion);
                        await p.setString(
                          'accepted_legal_timestamp',
                          DateTime.now().toIso8601String(),
                        );
                        termosAceitos.value = true;
                      },
                    );
                  }
                  return ValueListenableBuilder<int>(
                    valueListenable: geracaoArvoreRaiz,
                    builder: (context, geracao, _) =>
                        PortaoContaExclusaoAgendada(
                          key: ValueKey<int>(geracao),
                          navigatorKey: navKeySmoke,
                          servicoAutenticacao: servicoAuth,
                          child: TreeNavigationWrapper(
                            key: TreeNavigationWrapper.navKey,
                            datasetRepo: datasetRepo,
                            syncService: syncService,
                          ),
                        ),
                  );
                },
              ),
            ),
          );
        },
      ),
    ),
  );

  final executor = ExecutorJornadaSmoke(
    configuracao: configuracao,
    datasetRepo: datasetRepo,
    syncService: syncService,
    syncDinamicoService: syncDinamicoService,
    repositorioCaderneta: repoCaderneta,
    servicoAutenticacao: servicoAuth,
    repositorioInteracoes: repoInteracoes,
    aoRemontarArvoreRaiz: () async {
      geracaoArvoreRaiz.value++;
    },
  );
  await executor.executarEEnviarRelatorio();
}
