// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../i18n/generated/strings.g.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../theme/cores_app.dart';
import 'package:feedback/feedback.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:frontend/application_managers/feedback/caso_uso_enviar_feedback.dart';
import '../view_models/orquestrador_sincronizacao_abertura_view_model.dart';
import '../view_models/telemetria_ui_view_model.dart';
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

Widget buildFeedbackButton(
  BuildContext context, {
  Color? color,
  bool forcarModoNeutroApp = false,
}) {
  return IconButton(
    icon: Icon(Icons.warning_amber_rounded, color: color ?? Colors.black),
    tooltip: context.textos.comum.enviarFeedbackTooltip,
    onPressed: () {
      if (!FeedbackOrchestrator.isConfigured) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t.comum.feedbackIndisponivelDev,
            ),
            backgroundColor: Colors.red.shade800,
          ),
        );
        return;
      }

      GerenciadorFeedbackSheet.modoNeutroForcado.value = forcarModoNeutroApp;
      final temCroqui = temCroquiAtivoNaArvore(context);
      final cragId = obterCragIdAtivoNaArvore();
      TelemetriaUiViewModel.registrarAberturaFeedback(
        origem: 'app_bar',
        temCroqui: temCroqui,
        idCroqui: cragId,
      );

      GerenciadorFeedbackSheet.sincronizarDimensoes(
        context,
        temCroquiAtivo: temCroqui,
      );

      BetterFeedback.of(context).show((UserFeedback feedback) async {
        await processFeedbackSubmission(context, feedback);
      });
    },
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
          label: context.textos.navegacao.inicio,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.explore_outlined),
          activeIcon: const Icon(Icons.explore_rounded),
          label: context.textos.navegacao.explorar,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.people_outline),
          activeIcon: const Icon(Icons.people_alt_rounded),
          label: context.textos.navegacao.comunidade,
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
          label: context.textos.navegacao.perfil,
        ),
      ],
      currentIndex: selectedIndex,
      selectedItemColor: AppColors.brandColor,
      unselectedItemColor: context.colors.ashGrey,
      backgroundColor: context.colors.deepBasalt,
      onTap: (index) {
        TelemetriaUiViewModel.registrarNavegacaoAbaPorIndice(index);
        onItemTapped(index);
      },
      type: BottomNavigationBarType.fixed,
      selectedLabelStyle: const TextStyle(
        fontWeight: FontWeight.w900,
        fontSize: 10,
      ),
      unselectedLabelStyle: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 10,
      ),
    ),
  );
}

/// Executa uma função de sincronização manual do ViewModel e apresenta os `SnackBar`s
/// correspondentes na camada de View.
Future<void> executarSincronizacaoManualNaView(
  BuildContext context,
  Future<ResultadoSincronizacaoManual> Function({
    VoidCallback? aoIniciarVerificacao,
  })
      acaoSincronizar, {
  String? mensagemInicio,
}) async {
  final resultado = await acaoSincronizar(
    aoIniciarVerificacao: () {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(mensagemInicio ?? t.comum.verificandoAtualizacoes),
            ),
          );
      }
    },
  );

  if (!context.mounted) return;
  if (resultado.ehVersaoDesatualizada) {
    showDeprecatedAppVersionSnackBar(context);
    return;
  }
  if (resultado.silenciosoPosEncerramento) {
    ScaffoldMessenger.of(context).clearSnackBars();
    return;
  }

  final Color corFundo;
  if (resultado.ehErro) {
    corFundo = Theme.of(context).colorScheme.error;
  } else if (resultado.ehNeutro) {
    corFundo = context.colors.ashGrey;
  } else {
    corFundo = context.colors.dryMoss;
  }

  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(content: Text(resultado.mensagem), backgroundColor: corFundo),
    );
}

Future<void> handleManualSync(
  BuildContext context,
  Object datasetRepo,
  Object syncService, {
  Object? syncDinamicoService,
}) =>
    executarSincronizacaoManualNaView(
      context,
      ({aoIniciarVerificacao}) => executarSincronizacaoManualPorFonte(
        datasetRepo,
        syncService,
        syncDinamicoService: syncDinamicoService,
        aoIniciarVerificacao: aoIniciarVerificacao,
      ),
    );

/// Sincroniza o catálogo do aplicativo diretamente com o serving conectado (servidor CDN oficial ou local),
/// garantindo que a lista de croquis disponíveis esteja na versão mais recente do serving.
Future<void> handleSyncServing(
  BuildContext context,
  Object datasetRepo,
  Object syncService, {
  Object? syncDinamicoService,
}) =>
    executarSincronizacaoManualNaView(
      context,
      ({aoIniciarVerificacao}) => executarSincronizacaoServingPorFonte(
        datasetRepo,
        syncService,
        syncDinamicoService: syncDinamicoService,
        aoIniciarVerificacao: aoIniciarVerificacao,
      ),
      mensagemInicio: t.comum.sincronizandoServing,
    );

void showDeprecatedAppVersionSnackBar(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        t.comum.versaoDesatualizadaToast,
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




