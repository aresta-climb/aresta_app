// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../navigation/wrapper_navegacao_arvore.dart';
import '../../theme/cores_app.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../utils/calculadora_distancia_estrada.dart';
import '../../widgets/home/secao_croquis_salvos_home.dart';
import '../../widgets/home/secao_guia_rapido_home.dart';
import '../../widgets/carrossel_picos_proximos.dart';
import '../../widgets/busca_global.dart';
import '../../widgets/app_bar_home_aresta.dart';
import '../view_models/home_view_model.dart';
import 'biblioteca_funcoes_comuns.dart';
import '../view_models/orquestrador_sincronizacao_abertura_view_model.dart';
import '../view_models/pico_proximo_view_model.dart';

/// Formata uma distância em quilômetros para leitura humana (ex: `'450 m'` ou `'12.3 km'`).
///
/// Retorna string vazia quando [distanciaKm] é nulo.
String formatarDistanciaKm(double? distanciaKm) {
  if (distanciaKm == null) return '';
  if (distanciaKm < 1.0) {
    final metros = (distanciaKm * 1000).round();
    return '$metros m';
  }
  return '${distanciaKm.toStringAsFixed(1)} km';
}

/// Compara dois [PicoProximo] aplicando a ordenação em duas faixas:
/// 1. Picos com estimativa de tempo ([PicoProximo.duracaoMinutos] != `null`) vêm sempre primeiro,
///    ordenados por minutos crescentes (e desempatados por distância em km e nome);
/// 2. Demais picos vêm em seguida, ordenados por distância em km crescente (e desempatados por nome).
int compararPicosPorProximidade(PicoProximo a, PicoProximo b) {
  final aTemTempo = a.duracaoMinutos != null;
  final bTemTempo = b.duracaoMinutos != null;
  if (aTemTempo != bTemTempo) {
    return aTemTempo ? -1 : 1;
  }
  if (aTemTempo && bTemTempo) {
    final cmpTempo = a.duracaoMinutos!.compareTo(b.duracaoMinutos!);
    if (cmpTempo != 0) return cmpTempo;
  }
  final cmpDist = a.distanciaKm.compareTo(b.distanciaKm);
  if (cmpDist != 0) return cmpDist;
  return a.nome.compareTo(b.nome);
}

/// Calcula o tempo estimado sem trânsito e as distâncias rodoviárias (quando [calculadoraDistancia] possui malha)
/// ou geodésicas entre o usuário e uma lista de picos, retornando os picos mais próximos
/// ordenados em duas faixas por [compararPicosPorProximidade].
///
/// Quando [limite] é informado (padrão `6`), retorna no máximo [limite] picos.
/// Quando [limite] é `null`, retorna todos os picos com coordenadas válidas ordenados.
List<PicoProximo> calcularPicosMaisProximos({
  required double userLat,
  required double userLon,
  required List<dynamic> picosDisponiveis,
  int? limite = 6,
  CalculadoraDistanciaEstrada? calculadoraDistancia,
}) {
  final List<PicoProximo> picosComDistancia = [];
  final bool usarMalha =
      calculadoraDistancia != null && calculadoraDistancia.possuiMalha;
  final List<NoEstrada>? nosProximos = usarMalha
      ? calculadoraDistancia.buscarNosProximos(
          latitudeUsuario: userLat,
          longitudeUsuario: userLon,
        )
      : null;

  for (final item in picosDisponiveis) {
    final extraido = extrairCoordenadasItemCatalogo(item);
    if (extraido == null) continue;
    final double? picoLat = extraido.latitude;
    final double? picoLon = extraido.longitude;
    final String idCroqui = extraido.id;

    if (picoLat != null && picoLon != null) {
      if (usarMalha) {
        final estimativa = calculadoraDistancia.calcularEstimativaViagem(
          latitudeUsuario: userLat,
          longitudeUsuario: userLon,
          identificadorCroqui: idCroqui,
          latitudePico: picoLat,
          longitudePico: picoLon,
          nosProximosPrecalculados: nosProximos,
        );
        picosComDistancia.add(
          PicoProximo(
            pico: item,
            distanciaKm: estimativa.distanciaMetros / 1000,
            duracaoMinutos: estimativa.duracaoMinutos,
          ),
        );
      } else {
        final double distanceInMeters = Geolocator.distanceBetween(
          userLat,
          userLon,
          picoLat,
          picoLon,
        );
        picosComDistancia.add(
          PicoProximo(
            pico: item,
            distanciaKm: distanceInMeters / 1000,
          ),
        );
      }
    }
  }

  picosComDistancia.sort(compararPicosPorProximidade);

  if (limite == null) {
    return picosComDistancia;
  }
  return picosComDistancia.take(limite).toList();
}

/// Navega para a página de detalhes de um pico selecionado (local ou sob demanda online).
///
/// Registra evento de telemetria [abrir_croqui] com a [source] de origem, a camada
/// real de resolução em `modo_acesso`, o status permanente em `detalhe` (`'offline'`
/// se previamente baixado ou `'online'` se sob demanda) e se é a [primeiraVisita].
///
/// Caso o carregamento retorne nulo ou sem picos:
/// - Se o croqui não estiver salvo localmente (`!isBaixado`), registra apenas aviso operacional
///   ([AppLogger.logAviso], pois a falha de rede já foi classificada pelo [ServicoCroquiOnline])
///   e exibe [SnackBar] contextualizada informando a necessidade de conexão com ação `"Tentar novamente"`.
/// - Se o croqui constava como salvo offline (`isBaixado`), registra erro de integridade no
///   Crashlytics ([AppLogger.logError]) e orienta o usuário a sincronizar novamente.
/// Executa na camada de View a abertura de um croqui resolvida por uma função de domínio
/// (exibindo indicador de carregamento no `Navigator` raiz, navegando via [AppNav.toPico]
/// ou apresentando [SnackBar] de erro/conectividade com ação de nova tentativa).
Future<void> executarAberturaCroquiNaView(
  BuildContext context, {
  required Future<ResultadoAberturaCroqui> Function() resolverAbertura,
  required VoidCallback aoTentarNovamente,
}) async {
  if (!context.mounted) return;

  final navegadorRaiz = Navigator.of(context, rootNavigator: true);
  final coresIniciais = context.colors;
  final rotaCarregamento = RawDialogRoute<void>(
    barrierDismissible: false,
    barrierColor: Colors.black54,
    pageBuilder: (_, _, _) => PopScope(
      canPop: false,
      child: Center(
        child: CircularProgressIndicator(color: coresIniciais.beastHide),
      ),
    ),
  );
  unawaited(navegadorRaiz.push<void>(rotaCarregamento));

  final ResultadoAberturaCroqui resultado;
  try {
    resultado = await resolverAbertura();
  } finally {
    if (rotaCarregamento.isActive && navegadorRaiz.mounted) {
      navegadorRaiz.removeRoute(rotaCarregamento);
    }
  }

  if (resultado.status == StatusAberturaCroqui.entradaVazia) return;

  final ctxAtivo = context.mounted
      ? context
      : (TreeNavigationWrapper.navKey.currentContext ?? navegadorRaiz.context);
  if (!navegadorRaiz.mounted || !ctxAtivo.mounted) return;
  final coresAtivas =
      Theme.of(ctxAtivo).extension<AppColors>() ?? coresIniciais;

  if (resultado.sucesso) {
    AppNav.toPico(
      ctxAtivo,
      pico: resultado.pico!,
      croqui: resultado.croqui!,
      cragId: resultado.cragId,
    );
    await resultado.concluirTelemetriaPosNavegacao?.call();
  } else if (resultado.status == StatusAberturaCroqui.erroIntegridadeOffline) {
    ScaffoldMessenger.maybeOf(ctxAtivo)?.showSnackBar(
      SnackBar(content: Text(t.home.erroAbrirSalvo)),
    );
  } else {
    ScaffoldMessenger.maybeOf(ctxAtivo)?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: coresAtivas.caveShadow,
        content: Row(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              color: coresAtivas.beastHide,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                t.home.croquiNaoSalvoOffline,
                style: TextStyle(color: coresAtivas.chalkWhite),
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: t.comum.tentarNovamente,
          textColor: coresAtivas.beastHide,
          onPressed: () {
            if (ctxAtivo.mounted) {
              aoTentarNovamente();
            }
          },
        ),
      ),
    );
  }
}

/// Aciona a abertura de um pico na tela inicial delegando a resolução ao [HomeViewModel].
Future<void> acionarAberturaPicoHome(
  BuildContext context,
  HomeViewModel viewModel,
  String picoId, {
  required String origem,
}) async {
  if (viewModel.carregando || picoId.isEmpty) return;
  await executarAberturaCroquiNaView(
    context,
    resolverAbertura: () => viewModel.abrirPico(picoId, origem: origem),
    aoTentarNovamente: () =>
        acionarAberturaPicoHome(context, viewModel, picoId, origem: origem),
  );
}

Future<void> handlePicoSelection(
  BuildContext context,
  Object datasetRepo,
  dynamic pico, {
  String source = 'home',
  Object? registroPrimeiraVisita,
}) async {
  final id = extrairIdentificadorAlvoCroqui(pico);
  if (id.isEmpty) return;
  await executarAberturaCroquiNaView(
    context,
    resolverAbertura: () => resolverAberturaCroquiPorFonte(
      datasetRepo,
      id,
      origem: source,
      registroPrimeiraVisita: registroPrimeiraVisita,
      agendarResetHome: true,
    ),
    aoTentarNovamente: () => handlePicoSelection(
      context,
      datasetRepo,
      pico,
      source: source,
      registroPrimeiraVisita: registroPrimeiraVisita,
    ),
  );
}

/// Constrói o corpo principal da página inicial refatorada (Dumb UI).
Widget buildHomeBody(
  BuildContext context,
  HomeViewModel viewModel, [
  void Function(int)? onSwitchTab,
]) {
  final void Function(int)? switchTabCallback = onSwitchTab;

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ArestaHomeAppBar(viewModel: viewModel),
      Expanded(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroWelcome(context),
              _buildSearchBar(context, viewModel),
              ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) {
                  return SecaoCroquisSalvosHome(
                    croquisSalvos: viewModel.croquisSalvos,
                    downloadingCrags: viewModel.downloadingCrags,
                    aoAbrirCroqui: (id) => acionarAberturaPicoHome(
                      context,
                      viewModel,
                      id,
                      origem: 'home_salvos_offline',
                    ),
                    aoVerTodos: () => AppNav.toMeusCroquis(context),
                  );
                },
              ),
              NearbyCragsCarousel(
                viewModel: viewModel,
                onVerMais: switchTabCallback != null
                    ? () => switchTabCallback(1)
                    : null,
              ),
              const SecaoGuiaRapidoHome(),
              _buildConservacao(context),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Constrói o texto de boas-vindas e introdução no topo da página inicial.
Widget _buildHeroWelcome(BuildContext context) {
  return Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.textos.home.boasVindas,
          style: TextStyle(
            color: context.colors.dryMoss,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.textos.home.boraPraPedra,
          style: TextStyle(
            color: context.colors.chalkWhite,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          context.textos.home.descricaoHeroi,
          style: TextStyle(
            color: context.colors.chalkWhite.withValues(alpha: 0.85),
            fontSize: 15,
            height: 1.4,
          ),
        ),
      ],
    ),
  );
}

Widget _buildSearchBar(BuildContext context, HomeViewModel viewModel) {
  return Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 30),
    child: GestureDetector(
      onTap: () {
        final controladorArvore =
            TreeNavigationWrapper.maybeOf(context)?.treeController;
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(
            builder: (rotaContext) => Scaffold(
              backgroundColor: rotaContext.colors.deepBasalt,
              appBar: AppBar(
                backgroundColor: rotaContext.colors.deepBasalt,
                elevation: 0,
                iconTheme: IconThemeData(
                  color: rotaContext.colors.chalkWhite,
                ),
                actions: [
                  buildFeedbackButton(
                    rotaContext,
                    color: rotaContext.colors.ashGrey,
                    forcarModoNeutroApp: true,
                  ),
                ],
              ),
              body: GlobalSearch(
                datasetRepo: viewModel.datasetRepo,
                treeController: controladorArvore,
                downloadedPicos: viewModel.picosBaixadosParaBusca,
              ),
            ),
          ),
        );
      },
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: context.colors.caveShadow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.colors.graniteEdge),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Icon(Icons.search, color: context.colors.ashGrey, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.textos.home.buscaHint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: context.colors.ashGrey, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _buildConservacao(BuildContext context) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.colors.darkPine,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.colors.graniteEdge),
      ),
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.shield_outlined, color: context.colors.fernGreen),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.textos.home.conservacaoTitulo,
                  style: TextStyle(
                    color: context.colors.fernGreen,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.textos.home.conservacaoCorpo,
                  style: TextStyle(
                    color: context.colors.fernGreen.withValues(alpha: 0.7),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
