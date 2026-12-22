// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../idioma/tradutor_app.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../theme/cores_app.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:feedback/feedback.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:frontend/application_managers/feedback/caso_uso_enviar_feedback.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_service.dart';
import '../../widgets/feedback/construtor_feedback_usuario.dart';
import '../../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import '../../widgets/navegacao/icone_aba_perfil.dart';

// Paleta de Cores Compartilhada (Dinâmica por Tema)
bool get _isLight {
  // Temporary: locked to dark mode to match MaterialApp in main.dart
  // This prevents global getters from returning light colors on dark backgrounds.
  return false;
}

AppColors get _currentColors => _isLight ? AppColors.light : AppColors.dark;

Color get beastHide => _currentColors.beastHide;
Color get rustIron => _currentColors.rustIron;
Color get fishBone => _currentColors.fishBone;
Color get leatherWork => _currentColors.leatherWork;
Color get obsidianBrown => _currentColors.obsidianBrown;
Color get slateStone => _currentColors.slateStone;
Color get mossRock => _currentColors.mossRock;
Color get clayEarth => _currentColors.clayEarth;
Color get weatheredIron => _currentColors.weatheredIron;

Widget buildFeedbackButton(BuildContext context, {Color? color}) {
  return IconButton(
    icon: Icon(Icons.warning_amber_rounded, color: color ?? Colors.black),
    tooltip: context.tr(ChaveTexto.comumEnviarFeedbackTooltip),
    onPressed: () {
      if (!FeedbackOrchestrator.isConfigured) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(ChaveTexto.comumFeedbackIndisponivelDev),
            ),
            backgroundColor: Colors.red.shade800,
          ),
        );
        return;
      }

      final temCroqui = temCroquiAtivoNaArvore(context);
      final cragId = obterCragIdAtivoNaArvore();
      TelemetryService.instance.logAcaoFeedback(
        'abrir_feedback',
        origem: 'app_bar',
        temCroqui: temCroqui,
        idCroqui: cragId,
      );

      GerenciadorFeedbackSheet.sincronizarDimensoes(context);

      BetterFeedback.of(context).show((UserFeedback feedback) async {
        await processFeedbackSubmission(context, feedback);
      });
    },
  );
}

Widget buildOutlineStatCard(
  BuildContext context,
  String title,
  String value,
  IconData icon,
) {
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: context.colors.ashGrey.withValues(alpha: 0.3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.brandColor, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: TextStyle(
                  color: context.colors.slateStone,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            color: fishBone,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
}

Widget buildInfoCard(
  BuildContext context,
  String title,
  String description,
  IconData icon,
) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.brandColor.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.brandColor.withValues(alpha: 0.3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppColors.brandColor, size: 20),
            const SizedBox(width: 8),
            Text(
              title.toUpperCase(),
              style: TextStyle(
                color: AppColors.brandColor,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          description,
          style: TextStyle(color: fishBone, fontSize: 14, height: 1.4),
        ),
      ],
    ),
  );
}

/// Processa a submissão de feedback capturada pelo pacote [BetterFeedback].
Future<void> processFeedbackSubmission(
  BuildContext context,
  UserFeedback feedback, {
  @visibleForTesting SubmitFeedbackUseCase? useCase,
}) async {
  await (useCase ?? SubmitFeedbackUseCase()).execute(context, feedback);
}

PreferredSizeWidget buildCommonAppBar(
  BuildContext context,
  String title, {
  List<Widget>? actions,
  String? subtitle,
  VoidCallback? onBack,
  Color? backgroundColor,
  Color? foregroundColor,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final bgColor = backgroundColor ?? (isDark ? context.colors.deepBasalt : beastHide);
  final fgColor = foregroundColor ?? (isDark ? Colors.white : Colors.black);

  final feedbackButton = buildFeedbackButton(context, color: fgColor);

  final updatedActions = actions != null
      ? [...actions, feedbackButton]
      : [feedbackButton];

  Widget titleWidget = FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      title,
      maxLines: 1,
      style: TextStyle(
        color: fgColor,
        fontSize: 22,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
      ),
    ),
  );

  if (subtitle != null) {
    titleWidget = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            title,
            maxLines: 1,
            style: TextStyle(
              color: fgColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color:
                context.colors.dryMoss, // A nice subtle color for the subtitle
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  return AppBar(
    leading: ModalRoute.of(context)?.canPop == true || AppNav.canGoBack(context)
        ? BotaoVoltarComRetornoInicio(
            corIcone: fgColor,
            aoVoltar: onBack ?? () => AppNav.back(context),
          )
        : null,
    title: titleWidget,
    backgroundColor: bgColor,
    centerTitle: true,
    elevation: isDark ? 0 : 4,
    shadowColor: isDark
        ? Colors.transparent
        : Colors.black.withValues(alpha: 0.5),
    actions: updatedActions,
  );
}

/// Um widget de barra de pesquisa que lida com filtragem em tempo real
Widget buildSearchBar({
  required ValueChanged<String> onChanged,
  String hintText = 'Buscar picos para escalar...',
  VoidCallback? onFilterPressed,
  VoidCallback? onSyncPressed,
  bool showFeedback = false,
}) {
  return Builder(
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: context.colors.caveShadow,
                  border: Border.all(color: context.colors.graniteEdge),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: TextField(
                  onChanged: onChanged,
                  style: TextStyle(color: context.colors.chalkWhite),
                  cursorColor: const Color(0xFFC04F34),
                  decoration: InputDecoration(
                    hintText: hintText == 'Buscar picos para escalar...'
                        ? context.tr(ChaveTexto.comumBuscarPicosHint)
                        : hintText,
                    hintStyle: TextStyle(
                      color: context.colors.ashGrey,
                      fontSize: 14,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              height: 52,
              width: 52,
              decoration: BoxDecoration(
                color: context.colors.caveShadow,
                border: Border.all(color: context.colors.graniteEdge),
                borderRadius: BorderRadius.circular(16),
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.tune_rounded, // Filter icon similar to mockup
                  color: Color(0xFFC04F34), // Brand color
                ),
                onPressed: onFilterPressed ?? () {},
              ),
            ),
            if (onSyncPressed != null) ...[
              const SizedBox(width: 8),
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: context.colors.caveShadow,
                  border: Border.all(color: context.colors.graniteEdge),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: IconButton(
                  icon: Icon(
                    Icons.sync,
                    color: context.colors.ashGrey,
                  ),
                  tooltip: context.tr(ChaveTexto.comumSincronizarServingTooltip),
                  onPressed: onSyncPressed,
                ),
              ),
            ],
            if (showFeedback) ...[
              const SizedBox(width: 4),
              buildFeedbackButton(context, color: context.colors.ashGrey),
            ],
          ],
        ),
      );
    },
  );
}

/// Normaliza uma string de pesquisa convertendo para minúsculas e removendo acentos/diacríticos.
String normalizeSearchString(String value) {
  const withDia = 'ÀÁÂÃÄÅàáâãäåÒÓÔÕÖØòóôõöøÈÉÊËèéêëÇçÌÍÎÏìíîïÙÚÛÜùúûüÑñ';
  const withoutDia = 'AAAAAAaaaaaaOOOOOOooooooEEEEeeeeCcIIIIiiiiUUUUuuuuNn';

  String str = value;
  for (int i = 0; i < withDia.length; i++) {
    str = str.replaceAll(withDia[i], withoutDia[i]);
  }
  return str.toLowerCase();
}

/// Converte dados dinâmicos em uma string com segurança
/// Se o valor for nulo, ele retorna a string de fallback fornecida (o padrão é uma string vazia).
String safeString(dynamic value, {String fallback = ''}) {
  if (value == null) {
    return fallback;
  }
  return value.toString();
}

/// Formata uma string de data/timestamp (ISO 8601 ou YYYY-MM-DD) para
/// exibição como "DD/MM/YYYY HH:mm". Retorna string vazia se inválido.
String formatDataUpdate(String? rawDate) {
  if (rawDate == null || rawDate.isEmpty) return '';
  final DateTime? date = DateTime.tryParse(rawDate);
  if (date == null) return '';
  final local = date.toLocal();
  final d = local.day.toString().padLeft(2, '0');
  final m = local.month.toString().padLeft(2, '0');
  final y = local.year.toString();
  final h = local.hour.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  return '$d/$m/$y $h:$min';
}

/// Converte uma data (ISO 8601) em uma string de tempo relativo (ex: "há 2 dias").
String formatTimeAgo(String? rawDate) {
  if (rawDate == null || rawDate.isEmpty) return '';
  final DateTime? date = DateTime.tryParse(rawDate);
  if (date == null) return '';

  final now = DateTime.now();
  final difference = now.difference(date.toLocal());

  if (difference.inDays >= 365) {
    final years = (difference.inDays / 365).floor();
    return years == 1
        ? tr(ChaveTexto.comumAtualizadoHaAno)
        : tr(ChaveTexto.comumAtualizadoHaAnos, {'n': years});
  } else if (difference.inDays >= 30) {
    final months = (difference.inDays / 30).floor();
    return months == 1
        ? tr(ChaveTexto.comumAtualizadoHaMes)
        : tr(ChaveTexto.comumAtualizadoHaMeses, {'n': months});
  } else if (difference.inDays >= 1) {
    return difference.inDays == 1
        ? tr(ChaveTexto.comumAtualizadoHaDia)
        : tr(ChaveTexto.comumAtualizadoHaDias, {'n': difference.inDays});
  } else if (difference.inHours >= 1) {
    return difference.inHours == 1
        ? tr(ChaveTexto.comumAtualizadoHaHora)
        : tr(ChaveTexto.comumAtualizadoHaHoras, {'n': difference.inHours});
  } else if (difference.inMinutes >= 1) {
    return difference.inMinutes == 1
        ? tr(ChaveTexto.comumAtualizadoHaMinuto)
        : tr(ChaveTexto.comumAtualizadoHaMinutos, {'n': difference.inMinutes});
  } else {
    return tr(ChaveTexto.comumAtualizadoAgora);
  }
}

/// Determina se uma lista de escaladas é predominantemente de boulders.
/// Se metade ou mais das escaladas forem boulders, retorna verdadeiro.
bool isBoulderArea(List<Escalada> escaladas) {
  if (escaladas.isEmpty) return false;

  int boulderCount = 0;
  for (var escalada in escaladas) {
    if (escalada.whichTipo() == Escalada_Tipo.boulder) {
      boulderCount++;
    }
  }
  return boulderCount >= (escaladas.length / 2);
}

/// A barra de navegação inferior principal usada no MainNavigationWrapper raiz.
Widget buildPrimaryBottomNav(
  BuildContext context,
  int selectedIndex,
  Function(int) onItemTapped, {
  bool estaAutenticado = false,
  String? avatarPerfilUrl,
  VoidCallback? aoPressionarLongoPerfil,
}) {
  return Theme(
    data: Theme.of(context).copyWith(canvasColor: context.colors.deepBasalt),
    child: BottomNavigationBar(
      items: <BottomNavigationBarItem>[
        BottomNavigationBarItem(
          icon: const Icon(Icons.home_outlined),
          activeIcon: const Icon(Icons.home_rounded),
          label: context.tr(ChaveTexto.navInicio),
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.explore_outlined),
          activeIcon: const Icon(Icons.explore_rounded),
          label: context.tr(ChaveTexto.navExplorar),
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.people_outline),
          activeIcon: const Icon(Icons.people_alt_rounded),
          label: context.tr(ChaveTexto.navComunidade),
        ),
        BottomNavigationBarItem(
          icon: IconeAbaPerfil(
            key: const Key('btn_nav_perfil'),
            ativo: false,
            estaAutenticado: estaAutenticado,
            avatarUrl: avatarPerfilUrl,
            aoPressionarLongo: aoPressionarLongoPerfil,
          ),
          activeIcon: IconeAbaPerfil(
            key: const Key('btn_nav_perfil'),
            ativo: true,
            estaAutenticado: estaAutenticado,
            avatarUrl: avatarPerfilUrl,
            aoPressionarLongo: aoPressionarLongoPerfil,
          ),
          label: context.tr(ChaveTexto.navPerfil),
        ),
      ],
      currentIndex: selectedIndex,
      selectedItemColor: AppColors.brandColor,
      unselectedItemColor: context.colors.ashGrey,
      backgroundColor: context.colors.deepBasalt,
      onTap: (index) {
        const abas = ['home', 'explorar', 'comunidade', 'perfil'];
        final aba = index < abas.length ? abas[index] : 'desconhecida';
        TelemetryService.instance.logNavegarAba(aba);
        onItemTapped(index);
      },
      type: BottomNavigationBarType.fixed,
      selectedLabelStyle: const TextStyle(
        fontWeight: FontWeight.w900,
        fontSize: 10,
        letterSpacing: 0.5,
      ),
      unselectedLabelStyle: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 10,
        letterSpacing: 0.5,
      ),
    ),
  );
}

/// Uma barra de navegação inferior secundária usada em páginas mais profundas (Pico, Setor, Via).
/// Ela imita o design da MainNavBar, mas fornece especificamente atalhos para voltar apenas para as abas Home ou GPS.
Widget buildSecondaryBottomNav(BuildContext context) {
  return Container(
    color: Colors.black,
    child: SafeArea(
      child: Material(
        color: Colors.transparent,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              // Atalho para Início
              Expanded(
                child: InkWell(
                  onTap: () {
                    TelemetryService.instance.logNavegarAba('home_secondary');
                    AppNav.home(context);
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.home_rounded, color: beastHide),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(ChaveTexto.navInicioCurto),
                        style: TextStyle(
                          color: fishBone,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Atalho para GPS
              Expanded(
                child: InkWell(
                  onTap: () {
                    TelemetryService.instance.logNavegarAba('gps_secondary');
                    AppNav.toGPS(context);
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.location_on_rounded, color: beastHide),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(ChaveTexto.navGps),
                        style: TextStyle(
                          color: fishBone,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Um componente genérico para construir menus de ordenação.
///
/// Aceita qualquer tipo enum [T] e um mapa de [options] ligando os valores do enum
/// aos textos de exibição.
Widget buildSortMenu<T>({
  required T currentMode,
  required ValueChanged<T> onSelected,
  required Map<T, String> options,
}) {
  PopupMenuItem<T> buildSortItem(T mode, String text) {
    final isSelected = currentMode == mode;
    return PopupMenuItem<T>(
      value: mode,
      child: Text(
        text,
        style: TextStyle(
          color: isSelected ? beastHide : fishBone,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  return PopupMenuButton<T>(
    icon: Icon(Icons.sort, color: fishBone),
    color: Colors.black,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    onSelected: onSelected,
    itemBuilder: (BuildContext context) => options.entries
        .map((entry) => buildSortItem(entry.key, entry.value))
        .toList(),
  );
}

Future<void> handleManualSync(
  BuildContext context,
  DatasetRepository datasetRepo,
  SyncService syncService, {
  SyncDinamicoService? syncDinamicoService,
}) async {
  if (await syncService.isNetworkDisabled()) {
    if (context.mounted) {
      showDeprecatedAppVersionSnackBar(context);
    }
    return;
  }

  if (context.mounted) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(tr(ChaveTexto.comumVerificandoAtualizacoes))),
      );
  }

  final estavaEmModoExperimental =
      datasetRepo.editorDeCroqui.isExperimentalMode.value;
  final dataset = datasetRepo.activeDataset.value;
  final hasDownloaded = dataset != null && dataset.downloadedPicos.isNotEmpty;

  final dinamico = syncDinamicoService ?? syncService.syncDinamicoService;
  final futuroDinamico = dinamico?.sincronizar(forcar: true);

  await syncService.syncIndex(auto: false);
  final failed = await (syncService.tarefaMidiasEmSegundoPlano ??
      Future.value(<String>[]));
  if (futuroDinamico != null) {
    await futuroDinamico;
  }

  if (estavaEmModoExperimental &&
      !datasetRepo.editorDeCroqui.isExperimentalMode.value) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
    }
    return;
  }

  if (context.mounted) {
    final status = syncService.syncStatus.value;
    String message = '';
    Color bgColor = context.colors.dryMoss;

    if (status == SyncStatus.offline) {
      message = tr(ChaveTexto.comumSemConexao);
      bgColor = Theme.of(context).colorScheme.error;
    } else if (status == SyncStatus.error) {
      message = tr(ChaveTexto.comumErroVerificarAtualizacoes);
      bgColor = Theme.of(context).colorScheme.error;
    } else if (failed.isNotEmpty) {
      message = tr(
        ChaveTexto.comumConcluidoComFalhas,
        {'falhas': failed.join(', ')},
      );
      bgColor = Theme.of(context).colorScheme.error;
    } else if (!hasDownloaded) {
      if (status == SyncStatus.justUpdated) {
        message = tr(ChaveTexto.comumCatalogoAtualizadoSucesso);
        bgColor = context.colors.dryMoss;
      } else {
        message = tr(ChaveTexto.comumCatalogoJaAtualizado);
        bgColor = context.colors.ashGrey;
      }
    } else if (status == SyncStatus.noNewUpdates ||
        status == SyncStatus.updated) {
      message = tr(ChaveTexto.comumNenhumCroquiPrecisavaAtualizar);
      bgColor = context.colors.ashGrey;
    } else {
      message = tr(ChaveTexto.comumCroquisAtualizados);
      bgColor = context.colors.dryMoss;
    }

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(message), backgroundColor: bgColor),
      );
  }
}

/// Sincroniza o catálogo do aplicativo diretamente com o serving conectado (servidor CDN oficial ou local),
/// garantindo que a lista de croquis disponíveis esteja na versão mais recente do serving.
Future<void> handleSyncServing(
  BuildContext context,
  DatasetRepository datasetRepo,
  SyncService syncService, {
  SyncDinamicoService? syncDinamicoService,
}) async {
  if (await syncService.isNetworkDisabled()) {
    if (context.mounted) {
      showDeprecatedAppVersionSnackBar(context);
    }
    return;
  }

  if (context.mounted) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(tr(ChaveTexto.comumSincronizandoServing))),
      );
  }

  final estavaEmModoExperimental =
      datasetRepo.editorDeCroqui.isExperimentalMode.value;

  final dinamico = syncDinamicoService ?? syncService.syncDinamicoService;
  final futuroDinamico = dinamico?.sincronizar(forcar: true);

  await syncService.syncIndex(
    auto: false,
    forceBypassCache: true,
  );
  final failed = await (syncService.tarefaMidiasEmSegundoPlano ??
      Future.value(<String>[]));
  if (futuroDinamico != null) {
    await futuroDinamico;
  }

  if (estavaEmModoExperimental &&
      !datasetRepo.editorDeCroqui.isExperimentalMode.value) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
    }
    return;
  }

  if (context.mounted) {
    final status = syncService.syncStatus.value;
    String message = '';
    Color bgColor = context.colors.dryMoss;

    if (status == SyncStatus.offline) {
      message = tr(ChaveTexto.comumSemConexaoServing);
      bgColor = Theme.of(context).colorScheme.error;
    } else if (status == SyncStatus.error) {
      message = tr(ChaveTexto.comumErroSincronizarServing);
      bgColor = Theme.of(context).colorScheme.error;
    } else if (failed.isNotEmpty) {
      message = tr(
        ChaveTexto.comumSincronizadoComFalhas,
        {'falhas': failed.join(', ')},
      );
      bgColor = Theme.of(context).colorScheme.error;
    } else if (status == SyncStatus.justUpdated ||
        status == SyncStatus.updated) {
      message = tr(ChaveTexto.comumCatalogoAtualizadoServing);
      bgColor = context.colors.dryMoss;
    } else {
      message = tr(ChaveTexto.comumCatalogoJaRecenteServing);
      bgColor = context.colors.ashGrey;
    }

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(message), backgroundColor: bgColor),
      );
  }
}

void showDeprecatedAppVersionSnackBar(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        tr(ChaveTexto.comumVersaoDesatualizadaToast),
      ),
      backgroundColor: Colors.red,
      duration: const Duration(seconds: 4),
    ),
  );
}

/// Remove marcações Markdown de um texto para ser exibido em subtítulos de lista.
String stripMarkdownForSubtitle(String markdown) {
  if (markdown.isEmpty) return markdown;
  // Remove imagens: ![alt](url)
  String text = markdown.replaceAll(
    RegExp(r'!\[.*?\]\(.*?\)', dotAll: true),
    '',
  );
  // Remove links: [text](url) -> text
  text = text.replaceAllMapped(
    RegExp(r'\[(.*?)\]\(.*?\)', dotAll: true),
    (match) => match.group(1) ?? '',
  );

  // Remove markdown table alignment rows (e.g. |:---:|) before removing |
  text = text.replaceAll(RegExp(r'\|[-\s:]+\|'), ' ');
  // Remove table characters and dividers
  text = text.replaceAll(RegExp(r'\|'), ' ');
  // Remove :--: or :-: or --- (leftover from tables)
  text = text.replaceAll(RegExp(r':?-{2,}:?'), ' ');
  text = text.replaceAll(RegExp(r':-+:'), ' ');

  // Remove HTML tags se houver
  text = text.replaceAll(RegExp(r'<[^>]*>'), '');
  // Remove negrito e itálico
  text = text.replaceAll(RegExp(r'\*\*|__|\*|_'), '');
  // Remove cabeçalhos
  text = text.replaceAll(RegExp(r'#+\s*'), '');
  // Remove blockquotes
  text = text.replaceAll(RegExp(r'>\s*'), '');
  // Remove marcadores de lista
  text = text.replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '');
  // Troca todos os espaços e quebras de linha por um espaço simples
  text = text.replaceAll(RegExp(r'\s+'), ' ');
  return text.trim();
}




