// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../i18n/generated/strings.g.dart';
import '../idioma/controlador_idioma_app.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/view_models/excluir_conta_view_model.dart';

/// Abre a tela dedicada de exclusão de conta em modo modal de tela cheia no `Navigator` raiz.
///
/// Usar `rootNavigator: true` garante que o botão/gesto Voltar do sistema operacional feche
/// apenas este modal (ou respeite o bloqueio durante o envio) sem recuar a árvore nem
/// minimizar o aplicativo, e permite ao `PortaoContaExclusaoAgendada` descartá-lo via `popUntil`.
///
/// Retorna `true` quando o agendamento remoto e a limpeza local concluem com sucesso,
/// ou `false`/`null` quando o escalador cancela ou fecha a tela.
Future<bool?> abrirPaginaExcluirConta(
  BuildContext context, {
  required String nomePublico,
  required Future<String?> Function() aoExecutarExclusao,
  int totalCadenas = 0,
  int totalTentativas = 0,
  int totalVias = 0,
}) {
  return Navigator.of(context, rootNavigator: true).push<bool>(
    MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (_) => PaginaExcluirConta(
        nomePublico: nomePublico,
        aoExecutarExclusao: aoExecutarExclusao,
        totalCadenas: totalCadenas,
        totalTentativas: totalTentativas,
        totalVias: totalVias,
      ),
    ),
  );
}

/// Tela dedicada para solicitação de exclusão de conta com carência de 7 dias.
///
/// Organiza o conteúdo em progressão calma-para-perigo: inicia com uma introdução neutra
/// explicando a pausa reversível de 7 dias, resume de forma enxuta o que será apagado e
/// o que continua salvo, e concentra o destaque de *Zona de Perigo* exclusivamente no
/// bloco final de confirmação (trava dupla com ciência + digitação do nome ou palavra-chave).
class PaginaExcluirConta extends StatefulWidget {
  /// Nome público cadastrado no perfil do escalador (pode conter acentos ou emojis).
  final String nomePublico;

  /// Callback assíncrono que executa o agendamento remoto; retorna `null` em sucesso ou a mensagem de erro.
  final Future<String?> Function() aoExecutarExclusao;

  /// Quantidade real de cadenas registradas na caderneta do escalador.
  final int totalCadenas;

  /// Quantidade real de tentativas registradas na caderneta do escalador.
  final int totalTentativas;

  /// Quantidade real de vias distintas registradas na caderneta do escalador.
  final int totalVias;

  /// ViewModel opcional injetado externamente para cenários de teste determinísticos.
  final ExcluirContaViewModel? viewModel;

  /// Cria uma instância de [PaginaExcluirConta].
  const PaginaExcluirConta({
    super.key,
    required this.nomePublico,
    required this.aoExecutarExclusao,
    this.totalCadenas = 0,
    this.totalTentativas = 0,
    this.totalVias = 0,
    this.viewModel,
  });

  @override
  State<PaginaExcluirConta> createState() => _PaginaExcluirContaState();
}

class _PaginaExcluirContaState extends State<PaginaExcluirConta> {
  static const Color _corPerigo = Color(0xFFEF4444);
  static const Color _corPerigoEscuro = Color(0xFF2B1215);
  static const Color _corPerigoTextoClaro = Color(0xFFFCA5A5);
  static const Color _corConfirmado = Color(0xFF22C55E);

  late final ExcluirContaViewModel _viewModel;
  late final TextEditingController _controladorConfirmacao;
  bool _gerenciaViewModel = false;

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
    } else {
      _viewModel = ExcluirContaViewModel(
        nomePublico: widget.nomePublico,
        palavraChaveFallback: t.comum.excluirCaixaAlta,
        aoExecutarExclusao: widget.aoExecutarExclusao,
      );
      _gerenciaViewModel = true;
    }
    _controladorConfirmacao = TextEditingController(
      text: _viewModel.textoDigitado,
    )..addListener(
      () => _viewModel.definirTextoDigitado(_controladorConfirmacao.text),
    );
  }

  @override
  void dispose() {
    _controladorConfirmacao.dispose();
    if (_gerenciaViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _aoConfirmarExclusao() async {
    final excluiu = await _viewModel.confirmarExclusao();
    if (excluiu && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final possuiRegistrosCaderneta =
        widget.totalCadenas > 0 ||
        widget.totalTentativas > 0 ||
        widget.totalVias > 0;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final excluindo = _viewModel.excluindo;
        final alvo = _viewModel.alvo;
        final textoVazio = _viewModel.textoDigitado.trim().isEmpty;
        final corBordaCampo = textoVazio
            ? cores.graniteEdge
            : (_viewModel.textoCorresponde ? _corConfirmado : _corPerigo);

        return PopScope(
          canPop: !excluindo,
          child: Scaffold(
            key: const Key('pagina_excluir_conta'),
            backgroundColor: cores.deepBasalt,
            appBar: AppBar(
              backgroundColor: cores.deepBasalt,
              foregroundColor: cores.chalkWhite,
              elevation: 0,
              automaticallyImplyLeading: false,
              leading: IconButton(
                key: const Key('btn_fechar_excluir_conta'),
                tooltip: context.textos.comum.fechar,
                onPressed: excluindo
                    ? null
                    : () => Navigator.of(context).pop(false),
                icon: const Icon(Icons.close_rounded),
              ),
              title: Text(
                context.textos.perfil.excluirConta,
                style: TextStyle(
                  color: cores.chalkWhite,
                  fontWeight: FontWeight.bold,
                  fontSize: 19,
                ),
              ),
              actions: [
                if (!excluindo)
                  buildFeedbackButton(
                    context,
                    color: cores.ashGrey,
                    forcarModoNeutroApp: true,
                  ),
              ],
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _construirIntroducao(context, cores),
                    const SizedBox(height: 16),
                    _construirCartaoPerdas(
                      context,
                      cores,
                      possuiRegistrosCaderneta: possuiRegistrosCaderneta,
                    ),
                    const SizedBox(height: 14),
                    _construirCartaoPermanece(context, cores),
                    const SizedBox(height: 22),
                    _construirBlocoZonaPerigo(
                      context,
                      cores,
                      excluindo: excluindo,
                      alvoTexto: alvo.textoExibicao,
                      usaFallback: alvo.usaPalavraChaveFallback,
                      corBordaCampo: corBordaCampo,
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      key: const Key('btn_cancelar_exclusao_conta'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: excluindo
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: Text(
                        context.textos.comum.cancelar,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _construirIntroducao(BuildContext context, AppColors cores) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cores.caveShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.info_outline_rounded,
                  color: cores.ashGrey,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.textos.perfil.excluirIntroducaoTitulo,
                  style: TextStyle(
                    color: cores.chalkWhite,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            context.textos.perfil.excluirIntroducaoCorpo,
            style: TextStyle(
              color: cores.chalkWhite.withValues(alpha: 0.88),
              fontSize: 15,
              height: 1.48,
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirCartaoPerdas(
    BuildContext context,
    AppColors cores, {
    required bool possuiRegistrosCaderneta,
  }) {
    final textoCaderneta = possuiRegistrosCaderneta
        ? context.textos.perfil.excluirPerdaCadernetaComDados(
            cadenas: widget.totalCadenas,
            tentativas: widget.totalTentativas,
            vias: widget.totalVias,
          )
        : context.textos.perfil.excluirPerdaCadernetaVazia;
    final corTexto = cores.chalkWhite.withValues(alpha: 0.9);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cores.caveShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.textos.perfil.excluirOQueSeraApagadoTitulo,
            style: TextStyle(
              color: cores.chalkWhite,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          _construirLinhaItem(
            icone: Icons.person_off_outlined,
            corIcone: cores.ashGrey,
            texto: context.textos.perfil.excluirPerdaEcossistema,
            corTexto: corTexto,
          ),
          const SizedBox(height: 10),
          _construirLinhaItem(
            icone: Icons.forum_outlined,
            corIcone: cores.ashGrey,
            texto: context.textos.perfil.excluirPerdaInteracoes,
            corTexto: corTexto,
          ),
          const SizedBox(height: 10),
          _construirLinhaItem(
            icone: Icons.menu_book_outlined,
            corIcone: cores.ashGrey,
            texto: textoCaderneta,
            corTexto: corTexto,
          ),
        ],
      ),
    );
  }

  Widget _construirCartaoPermanece(BuildContext context, AppColors cores) {
    final corTexto = cores.chalkWhite.withValues(alpha: 0.86);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cores.caveShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.textos.perfil.excluirOQuePermaneceTitulo,
            style: TextStyle(
              color: cores.chalkWhite,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          _construirLinhaItem(
            icone: Icons.offline_pin_outlined,
            corIcone: cores.ashGrey,
            texto: context.textos.perfil.excluirPermaneceCroquisOffline,
            corTexto: corTexto,
          ),
          const SizedBox(height: 10),
          _construirLinhaItem(
            icone: Icons.public_outlined,
            corIcone: cores.ashGrey,
            texto: context.textos.perfil.excluirPermaneceContribuicoes,
            corTexto: corTexto,
          ),
        ],
      ),
    );
  }

  Widget _construirLinhaItem({
    required IconData icone,
    required Color corIcone,
    required String texto,
    required Color corTexto,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icone, color: corIcone, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            texto,
            style: TextStyle(color: corTexto, fontSize: 15, height: 1.42),
          ),
        ),
      ],
    );
  }

  Widget _construirBlocoZonaPerigo(
    BuildContext context,
    AppColors cores, {
    required bool excluindo,
    required String alvoTexto,
    required bool usaFallback,
    required Color corBordaCampo,
  }) {
    final instrucao = usaFallback
        ? context.textos.perfil.excluirInstrucaoPalavraChave
        : context.textos.perfil.excluirInstrucaoNome;

    return Container(
      key: const Key('bloco_zona_perigo_exclusao_conta'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _corPerigoEscuro,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _corPerigo, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: _corPerigo,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.textos.perfil.privacidadeZonaPerigo,
                  style: const TextStyle(
                    color: _corPerigoTextoClaro,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Material(
            type: MaterialType.transparency,
            child: CheckboxListTile(
              key: const Key('checkbox_ciencia_exclusao_conta'),
              value: _viewModel.cienciaConfirmada,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              activeColor: _corPerigo,
              checkColor: cores.chalkWhite,
              side: const BorderSide(color: _corPerigoTextoClaro, width: 1.5),
              onChanged: excluindo
                  ? null
                  : (valor) =>
                      _viewModel.definirCienciaConfirmada(valor ?? false),
              title: Text(
                context.textos.perfil.excluirCheckboxCiencia,
                style: TextStyle(
                  color: cores.chalkWhite,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            instrucao,
            style: TextStyle(
              color: cores.chalkWhite.withValues(alpha: 0.9),
              fontSize: 14.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: cores.deepBasalt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cores.graniteEdge),
            ),
            child: Text(
              alvoTexto,
              style: TextStyle(
                color: cores.chalkWhite,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('campo_confirmacao_exclusao_conta'),
            controller: _controladorConfirmacao,
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            enabled: !excluindo,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            style: TextStyle(color: cores.chalkWhite, fontSize: 15),
            onSubmitted: (_) => _aoConfirmarExclusao(),
            decoration: InputDecoration(
              hintText: context.textos.perfil.excluirCampoHint(
                alvo: alvoTexto,
              ),
              hintStyle: TextStyle(
                color: cores.ashGrey.withValues(alpha: 0.7),
              ),
              filled: true,
              fillColor: cores.deepBasalt,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: corBordaCampo, width: 1.4),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: corBordaCampo, width: 1.8),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: cores.graniteEdge),
              ),
            ),
          ),
          if (_viewModel.mensagemErro != null) ...[
            const SizedBox(height: 14),
            _construirBannerErro(cores, _viewModel.mensagemErro!),
          ],
          const SizedBox(height: 18),
          ElevatedButton(
            key: const Key('btn_confirmar_exclusao_conta'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _corPerigo,
              foregroundColor: cores.chalkWhite,
              disabledBackgroundColor: _corPerigo.withValues(alpha: 0.25),
              disabledForegroundColor: cores.chalkWhite.withValues(alpha: 0.55),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _viewModel.podeConfirmarExclusao
                ? _aoConfirmarExclusao
                : null,
            child: excluindo
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: cores.chalkWhite,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          context.textos.perfil.excluirEmAndamento,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.delete_forever_rounded, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          context.textos.perfil.excluirBtnDefinitivo,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _construirBannerErro(AppColors cores, String mensagem) {
    return Container(
      key: const Key('banner_erro_exclusao_conta'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cores.deepBasalt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _corPerigo),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: _corPerigo, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              mensagem,
              style: TextStyle(
                color: cores.chalkWhite,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
