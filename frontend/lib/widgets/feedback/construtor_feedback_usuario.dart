// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import '../../data/modelos/tipo_feedback.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../navigation/wrapper_navegacao_arvore.dart';
import '../../navigation/arvore/no_navegacao.dart';
import '../../navigation/arvore/nos_modais.dart';
import '../../theme/cores_app.dart';

/// Construtor de interface de feedback em texto para o usuário.
///
/// Este construtor substitui a caixa de texto padrão do pacote `feedback`,
/// integrando categorização contextual, aviso de transparência pública e
/// adequação ao design system do Aresta.
Widget construtorFeedbackUsuario(
  BuildContext context,
  OnSubmit onSubmit,
  ScrollController? scrollController, {
  String? cragId,
  String? Function()? resolverCragId,
}) {
  return CustomStringFeedback(
    onSubmit: onSubmit,
    scrollController: scrollController,
    cragId: cragId,
    resolverCragId: resolverCragId,
  );
}

/// Alias de compatibilidade retroativa para [construtorFeedbackUsuario].
const customFeedbackBuilder = construtorFeedbackUsuario;

/// Altura líquida estimada do formulário de feedback compacto quando há um croqui ativo (com seletor).
const double kAlturaAlvoComCroqui = 216.0;

/// Altura líquida estimada do formulário de feedback compacto em telas neutras (sem seletor de croqui).
const double kAlturaAlvoSemCroqui = 168.0;

/// Alias de compatibilidade retroativa para [kAlturaAlvoComCroqui].
const double kAlturaAlvoFeedbackSheet = kAlturaAlvoComCroqui;

/// Limite mínimo da fração da tela ocupada pela folha de feedback.
const double kFracaoMinimaFeedbackSheet = 0.18;

/// Limite máximo da fração da tela ocupada pela folha de feedback.
const double kFracaoMaximaFeedbackSheet = 0.45;

/// Calcula a fração adaptativa da altura do bottom sheet de feedback.
///
/// Adota [kAlturaAlvoComCroqui] (216.0 dp) quando [temCroquiAtivo] for verdadeiro
/// (incluindo o seletor `SegmentedButton` e margem inferior de 12 dp) ou
/// [kAlturaAlvoSemCroqui] (160.0 dp) em telas neutras sem seletor.
///
/// Soma a altura líquida do formulário com o [paddingInferiorSO] (barra de navegação de
/// 3 botões ou gestos do SO) e divide pela [alturaTela], limitando o resultado entre
/// [kFracaoMinimaFeedbackSheet] (0.18) e [kFracaoMaximaFeedbackSheet] (0.45).
///
/// Dispositivos sem barra do SO (modo imersivo ou gestos finos) recebem apenas
/// a altura líquida necessária, mantendo o máximo de tela livre para marcação.
/// Caso [alturaTela] seja nulo ou não-positivo, adota como padrão 800 dp.
/// Caso [paddingInferiorSO] seja nulo ou negativo, adota 0.0 dp.
double calcularFracaoAlturaFeedbackSheet([
  double? alturaTela,
  double? paddingInferiorSO,
  bool temCroquiAtivo = false,
]) {
  final altura = (alturaTela != null && alturaTela > 0) ? alturaTela : 800.0;
  final padding = (paddingInferiorSO != null && paddingInferiorSO > 0)
      ? paddingInferiorSO
      : 0.0;
  final alturaAlvo =
      temCroquiAtivo ? kAlturaAlvoComCroqui : kAlturaAlvoSemCroqui;
  final alturaTotal = alturaAlvo + padding;
  return (alturaTotal / altura).clamp(
    kFracaoMinimaFeedbackSheet,
    kFracaoMaximaFeedbackSheet,
  );
}

/// Resolve o identificador do croqui ativo estritamente a partir do nó folha atual
/// da árvore de navegação, sem atravessar nós globais neutros (`LoginNode`, `PerfilNode`, etc.).
String? resolverCragIdFolhaAtivaNaArvore([NavNode? noAtual]) {
  final atual =
      noAtual ?? TreeNavigationWrapper.currentTreeController?.currentNode;
  final bruto = atual is ControlesNode
      ? (atual.cragId ?? atual.parent?.cragIdAssociado)
      : atual?.cragIdAssociado;
  return (bruto != null && bruto.isNotEmpty) ? bruto : null;
}

/// Obtém o identificador do croqui (cragId) ativo na árvore de navegação atual, se houver.
String? obterCragIdAtivoNaArvore([
  String? Function()? resolverCragId,
]) {
  if (GerenciadorFeedbackSheet.modoNeutroForcado.value) {
    return null;
  }
  if (resolverCragId != null) {
    final resolvido = resolverCragId();
    return (resolvido != null && resolvido.isNotEmpty) ? resolvido : null;
  }
  return resolverCragIdFolhaAtivaNaArvore();
}

/// Verifica se há um croqui (pico/crag) ativo no contexto de navegação atual.
///
/// Consulta opcionalmente o [resolverCragId] se fornecido, ou inspeciona o
/// controlador da árvore de navegação global em busca de nós do tipo [PicoContextNode].
bool temCroquiAtivoNaArvore([
  BuildContext? context,
  String? Function()? resolverCragId,
]) {
  return obterCragIdAtivoNaArvore(resolverCragId) != null;
}

/// Gerenciador reativo da dimensão e contexto da folha de feedback.
///
/// Mantém um [ValueNotifier] com a fração calculada para a folha de feedback,
/// permitindo que o [BetterFeedback] seja atualizado dinamicamente antes da exibição,
/// garantindo ajuste preciso com ou sem croqui e com ou sem barra de navegação do SO.
class GerenciadorFeedbackSheet {
  /// Fração reativa da altura do sheet em relação à altura total da tela.
  static final ValueNotifier<double> fracaoAlturaSheet =
      ValueNotifier<double>(calcularFracaoAlturaFeedbackSheet());

  /// Quando `true`, força a folha de feedback e o coletor de metadados a operarem
  /// em modo neutro (`"app"`), ignorando qualquer croqui subjacente na árvore de navegação.
  static final ValueNotifier<bool> modoNeutroForcado =
      ValueNotifier<bool>(false);

  /// Sincroniza a fração da folha de feedback com base no contexto visual atual.
  ///
  /// Extrai altura da tela, padding inferior da janela física do SO (imune ao consumo
  /// de padding por [Scaffold] ou [BottomNavigationBar]) e presença de croqui ativo
  /// na árvore de navegação para calcular e notificar a fração ideal.
  static void sincronizarDimensoes(
    BuildContext context, {
    bool? temCroquiAtivo,
  }) {
    final view = View.maybeOf(context) ??
        (WidgetsBinding.instance.platformDispatcher.views.isNotEmpty
            ? WidgetsBinding.instance.platformDispatcher.views.first
            : null);

    double altura = 800.0;
    double paddingInferior = 0.0;

    if (view != null && view.devicePixelRatio > 0) {
      final windowData = MediaQueryData.fromView(view);
      altura = windowData.size.height;
      final viewPad = windowData.viewPadding.bottom;
      final pad = windowData.padding.bottom;
      paddingInferior = viewPad > pad ? viewPad : pad;
    }

    final mediaQuery = MediaQuery.maybeOf(context);
    if (mediaQuery != null) {
      if (mediaQuery.size.height > 0) {
        altura = mediaQuery.size.height;
      }
      if (mediaQuery.padding.bottom > paddingInferior) {
        paddingInferior = mediaQuery.padding.bottom;
      }
    }

    final croqui = temCroquiAtivo ?? temCroquiAtivoNaArvore(context);

    fracaoAlturaSheet.value = calcularFracaoAlturaFeedbackSheet(
      altura,
      paddingInferior,
      croqui,
    );
  }

  /// Permite atualizar a fração manualmente com valores explícitos (útil em testes ou arranque sem contexto).
  static void atualizarDimensoesManuais({
    double? alturaTela,
    double? paddingInferiorSO,
    bool temCroquiAtivo = false,
  }) {
    fracaoAlturaSheet.value = calcularFracaoAlturaFeedbackSheet(
      alturaTela,
      paddingInferiorSO,
      temCroquiAtivo,
    );
  }
}


/// Widget Stateful que renderiza o formulário de feedback do Aresta.
///
/// Apresenta o título "Sobre o que é a sugestão?", seleção contextual
/// via [SegmentedButton] quando um croqui está ativo, campo descritivo,
/// aviso de transparência pública em linha única e despacho com extras tipados.
class CustomStringFeedback extends StatefulWidget {
  const CustomStringFeedback({
    super.key,
    required this.onSubmit,
    required this.scrollController,
    this.cragId,
    this.resolverCragId,
  });

  /// Função executada ao clicar no botão "Enviar".
  final OnSubmit onSubmit;

  /// Controlador de rolagem integrado com a folha arrastável (bottom sheet).
  final ScrollController? scrollController;

  /// Identificador opcional do croqui ativo injetado diretamente (ex: em testes).
  final String? cragId;

  /// Função opcional para resolução dinâmica do croqui ativo.
  final String? Function()? resolverCragId;

  @override
  State<CustomStringFeedback> createState() => _CustomStringFeedbackState();
}

class _CustomStringFeedbackState extends State<CustomStringFeedback>
    with WidgetsBindingObserver {
  /// Controlador do campo de texto de feedback.
  late TextEditingController controller;

  /// Categoria selecionada pelo usuário no [SegmentedButton].
  TipoFeedback? _tipoSelecionado;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  /// Descobre se há um croqui ativo na árvore de navegação atual.
  String? _obterCragIdAtivo() {
    if (GerenciadorFeedbackSheet.modoNeutroForcado.value) {
      return null;
    }
    if (widget.cragId != null && widget.resolverCragId == null) {
      return widget.cragId!.isNotEmpty ? widget.cragId : null;
    }
    return obterCragIdAtivoNaArvore(widget.resolverCragId);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ControladorIdiomaApp.instancia.notificadorIdioma,
        GerenciadorFeedbackSheet.modoNeutroForcado,
        ?TreeNavigationWrapper.currentTreeController,
      ]),
      builder: (context, _) => _construirFormulario(context),
    );
  }

  Widget _construirFormulario(BuildContext context) {
    final textColor = context.colors.chalkWhite;
    final hintColor = context.colors.ashGrey;
    final fillColor = context.colors.caveShadow;
    final borderColor = context.colors.graniteEdge;
    const buttonColor = Color(0xFFC04F34);

    final cragIdAtivo = _obterCragIdAtivo();
    final temCroquiAtivo = cragIdAtivo != null && cragIdAtivo.isNotEmpty;

    final isKeyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    final minLines = 1;
    final maxLines = isKeyboardVisible ? 1 : 2;

    return SafeArea(
      bottom: true,
      top: false,
      child: SingleChildScrollView(
        controller: widget.scrollController,
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              context.textos.feedback.perguntaTipo,
              maxLines: 1,
              style: TextStyle(
                color: textColor,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (temCroquiAtivo) ...[
              const SizedBox(height: 6),
              SegmentedButton<TipoFeedback>(
                segments: [
                  ButtonSegment<TipoFeedback>(
                    value: TipoFeedback.croqui,
                    label: Text(context.textos.feedback.sobreCroqui),
                    icon: const Icon(Icons.terrain_rounded, size: 16),
                  ),
                  ButtonSegment<TipoFeedback>(
                    value: TipoFeedback.aplicativo,
                    label: Text(context.textos.feedback.sobreApp),
                    icon: const Icon(Icons.phone_android_rounded, size: 16),
                  ),
                ],
                selected: _tipoSelecionado != null
                    ? {_tipoSelecionado!}
                    : <TipoFeedback>{},
                emptySelectionAllowed: true,
                onSelectionChanged: (Set<TipoFeedback> novaSelecao) {
                  setState(() {
                    _tipoSelecionado =
                        novaSelecao.isNotEmpty ? novaSelecao.first : null;
                  });
                },
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  backgroundColor:
                      WidgetStateProperty.resolveWith<Color>((states) {
                    if (states.contains(WidgetState.selected)) {
                      return buttonColor;
                    }
                    return fillColor;
                  }),
                  foregroundColor:
                      WidgetStateProperty.resolveWith<Color>((states) {
                    if (states.contains(WidgetState.selected)) {
                      return context.colors.chalkWhite;
                    }
                    return context.colors.ashGrey;
                  }),
                  side: WidgetStateProperty.all(
                    BorderSide(color: borderColor),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Theme(
              data: Theme.of(context).copyWith(
                textSelectionTheme: TextSelectionThemeData(
                  cursorColor: buttonColor,
                  selectionColor: buttonColor.withValues(alpha: 0.4),
                  selectionHandleColor: buttonColor,
                ),
              ),
              child: DefaultTextEditingShortcuts(
                child: TextField(
                  key: const Key('text_input_field'),
                  maxLines: maxLines,
                  minLines: minLines,
                  controller: controller,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  textInputAction: TextInputAction.done,
                  style: TextStyle(color: textColor),
                  cursorColor: buttonColor,
                  decoration: InputDecoration(
                    hintText: context.textos.feedback.hintDescricao,
                    hintStyle: TextStyle(color: hintColor),
                    filled: true,
                    fillColor: fillColor,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: buttonColor, width: 2),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Text(
                  context.textos.feedback.avisoPublico,
                  style: TextStyle(
                    color: hintColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                  maxLines: 1,
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, child) {
                final isEmpty = value.text.trim().isEmpty;
                final isValid =
                    (!temCroquiAtivo || _tipoSelecionado != null) && !isEmpty;

                return ElevatedButton(
                  key: const Key('submit_feedback_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: buttonColor,
                    foregroundColor: context.colors.chalkWhite,
                    disabledBackgroundColor: buttonColor.withValues(alpha: 0.5),
                    disabledForegroundColor:
                        context.colors.chalkWhite.withValues(alpha: 0.5),
                    minimumSize: const Size(double.infinity, 42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: isValid
                      ? () {
                          final categoriaFinal = temCroquiAtivo
                              ? _tipoSelecionado!
                              : TipoFeedback.aplicativo;
                          widget.onSubmit(
                            controller.text,
                            extras: {'tipo_feedback': categoriaFinal.valor},
                          );
                        }
                        : null,
                  child: Text(
                    context.textos.feedback.enviarBtn,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
