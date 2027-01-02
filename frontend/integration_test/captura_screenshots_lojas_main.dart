// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';

import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/constants/legal_version.g.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/idioma/delegado_localizacao_feedback.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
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

/// UID canônico do `Setor Família I` em Igarameca (`br_mg_igarape_pedra_grande`),
/// utilizado como referência para a tela de detalhes de setor e via.
const String _uidSetorFamiliaI = 'ZTPu3KeCXIJisV';

/// UID canônico do setor `Estacionamento - Bloco Mega drive` em Igarameca,
/// que possui foto vertical nítida de parede (`1773x2364`) com linhas vetoriais de croqui.
const String _uidSetorCroquiInterativo = 'BHZYeEEiafGcj0';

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
  await Future<void>.delayed(const Duration(milliseconds: 700));
}

List<({Setor setor, Grupo? grupo})> _coletarSetoresDoPico(Pico pico) {
  final setores = <({Setor setor, Grupo? grupo})>[];
  for (final item in pico.setoresOuGrupos) {
    if (item.hasSetor() && item.setor.hasConteudo()) {
      setores.add((setor: item.setor.conteudo, grupo: null));
    }
    if (item.hasGrupo() && item.grupo.hasConteudo()) {
      final grupo = item.grupo.conteudo;
      for (final sub in grupo.setores) {
        if (sub.hasConteudo()) {
          setores.add((setor: sub.conteudo, grupo: grupo));
        }
      }
    }
  }
  return setores;
}

({Setor setor, Grupo? grupo})? _encontrarSetorAlvo(
  Pico pico, {
  required String uidPreferido,
  bool exigirMapas = false,
}) {
  final setores = _coletarSetoresDoPico(pico);
  if (setores.isEmpty) return null;

  for (final entrada in setores) {
    if (entrada.setor.uid == uidPreferido &&
        (!exigirMapas || entrada.setor.mapas.isNotEmpty)) {
      return entrada;
    }
  }
  if (exigirMapas) {
    for (final entrada in setores) {
      if (entrada.setor.mapas.isNotEmpty) return entrada;
    }
  }
  return setores.first;
}

({Setor setor, Grupo? grupo, Escalada escalada})? _encontrarViaAlvo(Pico pico) {
  final preferido = _encontrarSetorAlvo(
    pico,
    uidPreferido: _uidSetorFamiliaI,
  );
  if (preferido != null && preferido.setor.escaladas.isNotEmpty) {
    return (
      setor: preferido.setor,
      grupo: preferido.grupo,
      escalada: preferido.setor.escaladas.first,
    );
  }
  for (final entrada in _coletarSetoresDoPico(pico)) {
    if (entrada.setor.escaladas.isNotEmpty) {
      return (
        setor: entrada.setor,
        grupo: entrada.grupo,
        escalada: entrada.setor.escaladas.first,
      );
    }
  }
  return null;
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
    case 'home_offline':
      AppNav.home(context);
      TreeNavigationWrapper.switchTab(0);
    case 'explorar_escaladas':
      AppNav.home(context);
      TreeNavigationWrapper.switchTab(1);
    case 'setor_detalhes':
      AppNav.home(context);
      if (pico != null) {
        final alvo = _encontrarSetorAlvo(
          pico,
          uidPreferido: _uidSetorFamiliaI,
          exigirMapas: true,
        );
        if (alvo != null) {
          AppNav.toPico(
            context,
            pico: pico,
            croqui: croqui,
            cragId: croquiSlug,
          );
          AppNav.toSetor(
            context,
            setor: alvo.setor,
            grupoContext: alvo.grupo,
            pico: pico,
            croqui: croqui,
            cragId: croquiSlug,
          );
        }
      }
    case 'croqui_interativo':
      AppNav.home(context);
      if (pico != null) {
        final alvo = _encontrarSetorAlvo(
          pico,
          uidPreferido: _uidSetorCroquiInterativo,
          exigirMapas: true,
        );
        if (alvo != null && alvo.setor.mapas.isNotEmpty) {
          AppNav.toPico(
            context,
            pico: pico,
            croqui: croqui,
            cragId: croquiSlug,
          );
          AppNav.toMapas(
            context,
            cragId: croquiSlug,
            mapas: <CarrosselItemData>[
              for (final m in alvo.setor.mapas)
                CarrosselItemData(
                  mapaCaminhoImagem: m.caminhoImagemMapa,
                  setorContextNome: alvo.setor.nome,
                  grupoContextNome: alvo.grupo?.nome,
                ),
            ],
          );
        }
      }
    case 'detalhes_via':
      AppNav.home(context);
      if (pico != null) {
        final alvo = _encontrarViaAlvo(pico);
        if (alvo != null) {
          AppNav.toPico(
            context,
            pico: pico,
            croqui: croqui,
            cragId: croquiSlug,
          );
          AppNav.toVia(
            context,
            escalada: alvo.escalada,
            setor: alvo.setor,
            grupo: alvo.grupo,
            pico: pico,
            croqui: croqui,
            cragId: croquiSlug,
          );
        }
      }
  }
}

/// Inicializa o aplicativo contra o servidor loopback do orquestrador de captura
/// (isolando todos os singletons de rede para `configuracao.uriBase`, baixando o
/// croqui de referência offline com todas as imagens/thumbnails/traduções e
/// navegando pelas 5 telas canônicas do roteiro em cada um dos 9 idiomas).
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

  late final DatasetRepository datasetRepo;
  final syncDinamicoService = SyncDinamicoService(
    uriBase: configuracao.uriBase,
    resolverCroquiUidPorPicoId: (picoId) =>
        datasetRepo.obterCroquiUidPorPicoId(picoId),
  );
  datasetRepo = DatasetRepository(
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
    SyncService.catalogoUrlOverride =
        configuracao.uriBase.replace(path: '/catalogo.db').toString();
    await syncService.syncIndex(auto: false);
    await syncService.tarefaMidiasEmSegundoPlano;

    // Salva o croqui de referência offline para exibir o selo "SALVO OFFLINE"
    // na aba Explorar e garantir renderização instantânea de fotos/croquis.
    final indiceCarregado = datasetRepo.indiceData.value;
    if (indiceCarregado != null) {
      for (final resumo in indiceCarregado.croquis) {
        if (resumo.id == croquiSlug) {
          await syncService.downloadCrag(resumo);
          break;
        }
      }
    }

    final croqui = await datasetRepo.getCroqui(
      croquiSlug,
      indiceJaSincronizado: true,
    );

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
