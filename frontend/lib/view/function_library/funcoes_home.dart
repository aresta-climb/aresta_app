// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/repositorio_dataset.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../navigation/wrapper_navegacao_arvore.dart';
import '../../services/firebase/performance_telemetria.dart';
import '../../services/firebase/registro_primeira_visita.dart';
import '../../services/firebase/app_logger.dart';
import '../../theme/cores_app.dart';
import '../../idioma/tradutor_app.dart';
import '../../widgets/idioma/botao_bolha_idioma.dart';
import '../../widgets/home/secao_croquis_salvos_home.dart';
import '../../widgets/home/secao_guia_rapido_home.dart';
import '../../widgets/carrossel_picos_proximos.dart';
import '../../widgets/busca_global.dart';
import '../../widgets/app_bar_home_aresta.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../services/dataset/modelos/metadados_indice.dart';
import '../view_models/home_view_model.dart';
import '../view_models/card_croqui_view_model.dart';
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
    final double? picoLat;
    final double? picoLon;
    final String idCroqui;

    if (item is MetadadosIndice) {
      picoLat = item.latitude;
      picoLon = item.longitude;
      idCroqui = item.id.isNotEmpty ? item.id : item.croquiUid;
    } else if (item is ResumoPico) {
      picoLat = item.latitude;
      picoLon = item.longitude;
      idCroqui = item.id;
    } else if (item is Map) {
      final mapa = Map<String, dynamic>.from(item);
      picoLat = (mapa['latitude'] as num?)?.toDouble();
      picoLon = (mapa['longitude'] as num?)?.toDouble();
      idCroqui = mapa['id']?.toString() ?? '';
    } else {
      continue;
    }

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
/// Registra evento de telemetria [abrir_croqui] com a [source] de origem, o [modoAcesso]
/// (`'offline'` se estiver previamente baixado ou `'online'` se sob demanda) e se é
/// a [primeiraVisita] do usuário a este croqui.
///
/// Caso o carregamento retorne nulo ou sem picos:
/// - Se o croqui não estiver salvo localmente (`!isBaixado`), registra apenas aviso operacional
///   ([AppLogger.logAviso], pois a falha de rede já foi classificada pelo [ServicoCroquiOnline])
///   e exibe [SnackBar] contextualizada informando a necessidade de conexão com ação `"Tentar novamente"`.
/// - Se o croqui constava como salvo offline (`isBaixado`), registra erro de integridade no
///   Crashlytics ([AppLogger.logError]) e orienta o usuário a sincronizar novamente.
Future<void> handlePicoSelection(
  BuildContext context,
  DatasetRepository datasetRepo,
  dynamic pico, {
  String source = 'home',
  RegistroPrimeiraVisita? registroPrimeiraVisita,
}) async {
  String id = '';
  if (pico is CardCroquiViewModel) {
    id = pico.id;
  } else if (pico is PicoProximoViewModel) {
    id = pico.id;
  } else if (pico is MetadadosIndice) {
    id = pico.id;
  } else if (pico is ResumoPico) {
    id = pico.id;
  } else if (pico is Map) {
    id = pico['id']?.toString() ?? '';
  } else if (pico is String) {
    id = pico;
  }
  if (id.isEmpty) return;

  final cronometro = Stopwatch()..start();
  final isBaixado = datasetRepo.isPicoDownloaded(id);
  final modoAcesso = isBaixado ? 'offline' : 'online';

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

  Croqui? croqui;
  try {
    croqui = await datasetRepo.getCroqui(id);
  } finally {
    if (rotaCarregamento.isActive && navegadorRaiz.mounted) {
      navegadorRaiz.removeRoute(rotaCarregamento);
    }
  }

  final ctxAtivo = context.mounted
      ? context
      : (TreeNavigationWrapper.navKey.currentContext ?? navegadorRaiz.context);
  if (!navegadorRaiz.mounted || !ctxAtivo.mounted) return;
  final coresAtivas =
      Theme.of(ctxAtivo).extension<AppColors>() ?? coresIniciais;

  if (croqui != null && croqui.picos.isNotEmpty) {
    datasetRepo.gerenciadorSessaoOnline.registrarCroquiOnline(id, croqui);
    datasetRepo.indexarMidiasDoCroqui(id, croqui);

    AppNav.toPico(
      ctxAtivo,
      pico: croqui.picos.first,
      croqui: croqui,
      cragId: id,
    );

    final registro = registroPrimeiraVisita ?? RegistroPrimeiraVisita.instancia;
    final primeiraVisita = await registro.registrarEVerificarPrimeiraVisita(id);
    final String camadaResolucao =
        datasetRepo.obterUltimaOrigemResolucao(id) ?? modoAcesso;
    await ServicoPerformance.instancia.concluirMedicaoPosFrame(
      cronometro,
      (duracaoMs) => ServicoPerformance.instancia.registrarAbrirCroqui(
        idCroqui: id,
        origem: source,
        modoAcesso: camadaResolucao,
        primeiraVisita: primeiraVisita,
        duracaoMs: duracaoMs,
      ),
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      datasetRepo.updatePriorityAfterNavigation(id);
      datasetRepo.triggerHomeReset();
    });
  } else if (isBaixado) {
    AppLogger.instance.logError(
      'Falha de integridade ao abrir croqui salvo offline: $id (origem: $source)',
      error: Exception('Croqui nulo ou sem picos após consulta ao armazenamento local'),
      stackTrace: StackTrace.current,
    );
    ScaffoldMessenger.maybeOf(ctxAtivo)?.showSnackBar(
      SnackBar(
        content: Text(tr(ChaveTexto.homeErroAbrirSalvo)),
      ),
    );
  } else {
    AppLogger.instance.logAviso(
      'Não foi possível abrir o croqui online $id (origem: $source): sem conexão ou indisponível.',
    );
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
                tr(ChaveTexto.homeCroquiNaoSalvoOffline),
                style: TextStyle(color: coresAtivas.chalkWhite),
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: tr(ChaveTexto.comumTentarNovamente),
          textColor: coresAtivas.beastHide,
          onPressed: () {
            if (ctxAtivo.mounted) {
              handlePicoSelection(
                ctxAtivo,
                datasetRepo,
                pico,
                source: source,
                registroPrimeiraVisita: registroPrimeiraVisita,
              );
            }
          },
        ),
      ),
    );
  }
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
                    aoAbrirCroqui: (id) => viewModel.abrirPico(context, id),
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

/// Constrói o texto de boas-vindas, botão de bolha de idioma e introdução no topo da página inicial.
Widget _buildHeroWelcome(BuildContext context) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                context.tr(ChaveTexto.homeBoasVindas),
                style: TextStyle(
                  color: context.colors.dryMoss,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const BotaoBolhaIdioma(key: Key('bolha_idioma_home')),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          context.tr(ChaveTexto.homeBoraPraPedra),
          style: TextStyle(
            color: context.colors.chalkWhite,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          context.tr(ChaveTexto.homeDescricaoHeroi),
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
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 30),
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
              ),
              body: GlobalSearch(
                datasetRepo: viewModel.datasetRepo,
                treeController: controladorArvore,
                downloadedPicos:
                    viewModel.datasetRepo.activeDataset.value?.downloadedPicos ??
                        const <ResumoPico>[],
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
                context.tr(ChaveTexto.homeBuscaHint),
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
                  context.tr(ChaveTexto.homeConservacaoTitulo),
                  style: TextStyle(
                    color: context.colors.fernGreen,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(ChaveTexto.homeConservacaoCorpo),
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
