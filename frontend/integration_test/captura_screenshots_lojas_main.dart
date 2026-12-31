// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';

import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/constants/legal_version.g.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/idioma/delegado_localizacao_feedback.dart';
import 'package:frontend/navigation/funcoes_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/cliente_cadenas_supabase.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/clima/cliente_clima_altimetria.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/comunidade/cliente_interacoes_comunidade_supabase.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/smoke_ci/configuracao_smoke_ci.dart';
import 'package:frontend/theme/temas.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Entrypoint descartável para captura determinística de screenshots das lojas
/// em emulador Android KVM (`--target=integration_test/captura_screenshots_lojas_main.dart`).
///
/// Reside estritamente fora de `lib/`, nunca entrando nos pacotes oficiais das lojas.
void main() {
  unawaited(executarCapturaScreenshotsLojas());
}

Future<void> _aguardarEstabilizacaoQuadros() async {
  for (var i = 0; i < 4; i++) {
    final completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!completer.isCompleted) completer.complete();
    });
    WidgetsBinding.instance.scheduleFrame();
    await completer.future;
  }
  await Future<void>.delayed(const Duration(milliseconds: 500));
}

List<({Setor setor, Escalada escalada})> _coletarViasDoPico(Pico pico) {
  final vias = <({Setor setor, Escalada escalada})>[];
  for (final item in pico.setoresOuGrupos) {
    if (item.hasSetor() && item.setor.hasConteudo()) {
      final setor = item.setor.conteudo;
      for (final esc in setor.escaladas) {
        vias.add((setor: setor, escalada: esc));
      }
    }
    if (item.hasGrupo() && item.grupo.hasConteudo()) {
      for (final sub in item.grupo.conteudo.setores) {
        if (sub.hasConteudo()) {
          for (final esc in sub.conteudo.escaladas) {
            vias.add((setor: sub.conteudo, escalada: esc));
          }
        }
      }
    }
  }
  return vias;
}

void _navegarParaTelaRoteiro({
  required BuildContext context,
  required String telaId,
  required String croquiSlug,
  required Croqui? croqui,
}) {
  final pico = (croqui != null && croqui.picos.isNotEmpty)
      ? croqui.picos.first
      : null;
  switch (telaId) {
    case 'home_catalogo':
      AppNav.home(context);
      TreeNavigationWrapper.switchTab(0);
    case 'detalhes_pico':
      AppNav.home(context);
      if (pico != null) {
        AppNav.toPico(
          context,
          pico: pico,
          croqui: croqui,
          cragId: croquiSlug,
        );
      }
    case 'mapa_navegacao':
      AppNav.home(context);
      if (pico != null) {
        AppNav.toPico(
          context,
          pico: pico,
          croqui: croqui,
          cragId: croquiSlug,
          scrollToMapaGeral: true,
        );
      }
    case 'croqui_via':
      AppNav.home(context);
      if (pico != null) {
        final vias = _coletarViasDoPico(pico);
        if (vias.isNotEmpty) {
          AppNav.toVia(
            context,
            escalada: vias.first.escalada,
            setor: vias.first.setor,
            pico: pico,
            croqui: croqui,
            cragId: croquiSlug,
          );
        }
      }
    case 'caderneta_offline':
      // Abre diretamente a CadernetaPage (sem desviar para LoginPage quando deslogado).
      AppNav.home(context);
      AppNav.toCaderneta(context);
  }
}

/// Inicializa o aplicativo contra o servidor loopback do orquestrador de captura
/// (isolando todos os singletons de rede para `configuracao.uriBase`, inicializando
/// `datasetRepo.init()` e `RepositorioCadernetaLocal`, aguardando carregamento real
/// das traduções do croqui a cada idioma e navegando pelas 5 telas canônicas).
Future<void> executarCapturaScreenshotsLojas() async {
  WidgetsFlutterBinding.ensureInitialized();
  final configuracao = await ConfiguracaoSmokeCi.exigirDoCanalNativo();

  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt('accepted_legal_version', kLegalVersion);
  await prefs.setString(
    'accepted_legal_timestamp',
    DateTime.now().toUtc().toIso8601String(),
  );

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
  await datasetRepo.init();

  final syncService = SyncService(
    datasetRepository: datasetRepo,
    syncDinamicoService: syncDinamicoService,
  );

  // Isola todos os singletons de rede para o loopback local (zero tráfego externo).
  final servicoClima = ServicoClimaAltimetria(
    fonteRemota: ClienteClimaAltimetria(
      urlBaseSupabase: configuracao.uriBase.toString(),
      urlBaseClimaDinamico: configuracao.uriBase.toString(),
      chaveAnonima: 'captura-anon-key-ci',
    ),
    syncDinamicoService: syncDinamicoService,
  );
  // ignore: invalid_use_of_visible_for_testing_member
  ServicoClimaAltimetria.instancia = servicoClima;

  final repoCaderneta = RepositorioCadernetaLocal(
    clienteCadenas: ClienteCadenasSupabase(
      resolvedorBaseUrl: () => configuracao.uriBase.toString(),
      resolvedorAnonKey: () => 'captura-anon-key-ci',
    ),
  );
  // ignore: invalid_use_of_visible_for_testing_member
  RepositorioCadernetaLocal.instancia = repoCaderneta;
  await repoCaderneta.inicializar();

  final servicoAuth = ServicoAutenticacaoLocal(
    repositorio: repoCaderneta,
    obterUrlSupabase: () => configuracao.uriBase.toString(),
    obterAnonKeySupabase: () => 'captura-anon-key-ci',
  );
  ServicoAutenticacaoLocal.instancia = servicoAuth;

  final repoInteracoes = RepositorioInteracoesViaMemoria(
    repositorioCaderneta: repoCaderneta,
    servicoAutenticacao: servicoAuth,
    clienteFila: ClienteInteracoesComunidadeSupabase(
      resolvedorBaseUrl: () => configuracao.uriBase.toString(),
      resolvedorAnonKey: () => 'captura-anon-key-ci',
    ),
    leitorComunidade: syncDinamicoService,
  );
  // ignore: invalid_use_of_visible_for_testing_member
  RepositorioInteracoesViaMemoria.instancia = repoInteracoes;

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
              title: 'Aresta Climb Captura Lojas',
              debugShowCheckedModeBanner: false,
              locale: idiomaAtual.locale,
              supportedLocales: AppLocaleUtils.supportedLocales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              themeMode: ThemeMode.dark,
              theme: construirTemaClaro(),
              darkTheme: construirTemaEscuro(),
              home: TreeNavigationWrapper(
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

  final cliente = http.Client();
  final cabecalhos = <String, String>{
    'X-Captura-Token': configuracao.token,
    'Content-Type': 'application/json',
  };

  try {
    await _aguardarEstabilizacaoQuadros();
    final respRoteiro = await cliente.get(
      configuracao.uriBase.replace(path: '/__captura__/roteiro.json'),
      headers: cabecalhos,
    );
    if (respRoteiro.statusCode != 200) {
      throw StateError(
        'Falha ao consultar roteiro de captura (${respRoteiro.statusCode}).',
      );
    }

    final roteiro = jsonDecode(respRoteiro.body) as Map<String, dynamic>;
    final croquiSlug = roteiro['croqui_referencia'] as String;
    final idiomas = (roteiro['idiomas'] as List<dynamic>).cast<String>();
    final telas = (roteiro['telas'] as List<dynamic>).cast<String>();

    SyncService.baseUrlOverride = configuracao.uriBase.toString();
    await syncService.syncIndex(auto: false);
    await syncService.tarefaMidiasEmSegundoPlano;
    final croqui = await datasetRepo.getCroqui(
      croquiSlug,
      indiceJaSincronizado: true,
    );

    // Popula a caderneta local com ascensões sobre vias reais do croqui baixado.
    if (croqui != null && croqui.picos.isNotEmpty) {
      final vias = _coletarViasDoPico(croqui.picos.first);
      const estilos = <TipoAscensao>[
        TipoAscensao.aVista,
        TipoAscensao.flash,
        TipoAscensao.trabalhado,
      ];
      for (var i = 0; i < vias.length && i < 3; i++) {
        final via = vias[i].escalada;
        if (via.uid.isEmpty) continue;
        await repoCaderneta.salvarCadena(
          Cadena.criar(
            escaladaUid: via.uid,
            dataAscensao: DateTime.utc(2026, 12, 20 - i),
            tipoAscensao: estilos[i],
            tipoEscalada: TipoEscalada.guiado,
            tentativas: i == 2 ? 3 : 1,
          ),
        );
      }
    }

    for (final codigoBcp47 in idiomas) {
      final idioma = IdiomaApp.tentarDeCodigoIso(codigoBcp47) ?? IdiomaApp.ingles;
      await ControladorIdiomaApp.instancia.definirIdioma(idioma);
      if (croqui != null) {
        await datasetRepo.gerenciadorTraducao.garantirCarregado(
          croquiSlug,
          croqui,
          forcarRecarga: true,
        );
      }
      await _aguardarEstabilizacaoQuadros();

      for (final telaId in telas) {
        final ctx = TreeNavigationWrapper.navKey.currentContext;
        if (ctx != null && ctx.mounted) {
          _navegarParaTelaRoteiro(
            context: ctx,
            telaId: telaId,
            croquiSlug: croquiSlug,
            croqui: croqui,
          );
        }
        await _aguardarEstabilizacaoQuadros();
        final respTela = await cliente.post(
          configuracao.uriBase.replace(
            path: '/__captura__/tela-pronta',
            queryParameters: <String, String>{
              'locale': codigoBcp47,
              'tela': telaId,
            },
          ),
          headers: cabecalhos,
        );
        if (respTela.statusCode != 200) {
          throw StateError(
            'Orquestrador rejeitou tela $codigoBcp47/$telaId (${respTela.statusCode}).',
          );
        }
      }
    }

    await cliente.post(
      configuracao.uriBase.replace(path: '/__captura__/concluido'),
      headers: cabecalhos,
      body: jsonEncode(<String, Object>{'sucesso': true}),
    );
  } catch (e, stack) {
    await cliente.post(
      configuracao.uriBase.replace(path: '/__captura__/concluido'),
      headers: cabecalhos,
      body: jsonEncode(<String, Object>{
        'sucesso': false,
        'erro': '$e\n$stack',
      }),
    );
  } finally {
    cliente.close();
  }
}
