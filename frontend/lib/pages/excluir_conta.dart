// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../idioma/tradutor_app.dart';
import '../theme/cores_app.dart';
import '../view/view_models/excluir_conta_view_model.dart';

/// Abre a tela dedicada de exclusão permanente de conta em modo modal de tela cheia.
///
/// Retorna `true` quando a exclusão remota e a limpeza local concluem com sucesso,
/// ou `false`/`null` quando o escalador cancela a operação.
Future<bool?> abrirPaginaExcluirConta(
  BuildContext context, {
  required String nomePublico,
  required Future<String?> Function() aoExecutarExclusao,
  int totalCadenas = 0,
  int totalTentativas = 0,
  int totalVias = 0,
}) {
  return Navigator.of(context).push<bool>(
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

/// Tela dedicada de *Zona de Perigo* para confirmação reforçada da exclusão definitiva da conta.
///
/// Exibe aviso proeminente de irreversibilidade, detalha tudo o que será perdido (com contagens
/// reais da caderneta quando disponíveis) e o que permanece desidentificado/offline, exige
/// ciência explícita mais digitação do nome de perfil e bloqueia o retorno até concluir a remoção.
class PaginaExcluirConta extends StatefulWidget {
  /// Nome público cadastrado no perfil do escalador (pode conter acentos ou emojis).
  final String nomePublico;

  /// Callback assíncrono que executa a exclusão remota; retorna `null` em sucesso ou a mensagem de erro.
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
        palavraChaveFallback: tr(ChaveTexto.comumExcluirCaixaAlta),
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
                tooltip: context.tr(ChaveTexto.comumFechar),
                onPressed: excluindo
                    ? null
                    : () => Navigator.of(context).pop(false),
                icon: const Icon(Icons.close_rounded),
              ),
              title: Text(
                context.tr(ChaveTexto.perfilExcluirConta),
                style: TextStyle(
                  color: cores.chalkWhite,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _construirBannerIrreversivel(context, cores),
                    const SizedBox(height: 18),
                    _construirCartaoPerdas(
                      context,
                      cores,
                      possuiRegistrosCaderneta: possuiRegistrosCaderneta,
                    ),
                    const SizedBox(height: 14),
                    _construirCartaoPermanece(context, cores),
                    const SizedBox(height: 20),
                    _construirBlocoConfirmacao(
                      context,
                      cores,
                      excluindo: excluindo,
                      alvoTexto: alvo.textoExibicao,
                      usaFallback: alvo.usaPalavraChaveFallback,
                      corBordaCampo: corBordaCampo,
                    ),
                    if (_viewModel.mensagemErro != null) ...[
                      const SizedBox(height: 16),
                      _construirBannerErro(
                        cores,
                        _viewModel.mensagemErro!,
                      ),
                    ],
                    const SizedBox(height: 20),
                    ElevatedButton(
                      key: const Key('btn_confirmar_exclusao_conta'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _corPerigo,
                        foregroundColor: cores.chalkWhite,
                        disabledBackgroundColor: _corPerigo.withValues(
                          alpha: 0.25,
                        ),
                        disabledForegroundColor: cores.chalkWhite.withValues(
                          alpha: 0.5,
                        ),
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
                                    context.tr(
                                      ChaveTexto.perfilExcluirEmAndamento,
                                    ),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.delete_forever_rounded,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    context.tr(
                                      ChaveTexto.perfilExcluirBtnDefinitivo,
                                    ),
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
                    const SizedBox(height: 10),
                    TextButton(
                      key: const Key('btn_cancelar_exclusao_conta'),
                      onPressed: excluindo
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: Text(
                        context.tr(ChaveTexto.comumCancelar),
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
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

  Widget _construirBannerIrreversivel(BuildContext context, AppColors cores) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _corPerigoEscuro,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _corPerigo, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: _corPerigo,
                size: 26,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr(ChaveTexto.perfilPrivacidadeZonaPerigo),
                  style: const TextStyle(
                    color: _corPerigo,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            context.tr(ChaveTexto.perfilExcluirAlertaIrreversivelTitulo),
            style: TextStyle(
              color: cores.chalkWhite,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr(ChaveTexto.perfilExcluirAlertaIrreversivelCorpo),
            style: const TextStyle(
              color: _corPerigoTextoClaro,
              fontSize: 13,
              height: 1.45,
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
        ? context.tr(ChaveTexto.perfilExcluirPerdaCadernetaComDados, {
            'cadenas': widget.totalCadenas,
            'tentativas': widget.totalTentativas,
            'vias': widget.totalVias,
          })
        : context.tr(ChaveTexto.perfilExcluirPerdaCadernetaVazia);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cores.caveShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _corPerigo.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(ChaveTexto.perfilExcluirOQueSeraApagadoTitulo),
            style: const TextStyle(
              color: _corPerigoTextoClaro,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          _construirLinhaItem(
            icone: Icons.person_off_rounded,
            corIcone: _corPerigo,
            texto: context.tr(ChaveTexto.perfilExcluirPerdaEcossistema),
            corTexto: cores.chalkWhite,
          ),
          const SizedBox(height: 10),
          _construirLinhaItem(
            icone: Icons.no_photography_outlined,
            corIcone: _corPerigo,
            texto: context.tr(ChaveTexto.perfilExcluirPerdaFoto),
            corTexto: cores.chalkWhite,
          ),
          const SizedBox(height: 10),
          _construirLinhaItem(
            icone: Icons.menu_book_outlined,
            corIcone: _corPerigo,
            texto: textoCaderneta,
            corTexto: cores.chalkWhite,
          ),
        ],
      ),
    );
  }

  Widget _construirCartaoPermanece(BuildContext context, AppColors cores) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cores.caveShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(ChaveTexto.perfilExcluirOQuePermaneceTitulo),
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          _construirLinhaItem(
            icone: Icons.public_outlined,
            corIcone: const Color(0xFF94A3B8),
            texto: context.tr(ChaveTexto.perfilExcluirPermaneceContribuicoes),
            corTexto: cores.ashGrey,
          ),
          const SizedBox(height: 10),
          _construirLinhaItem(
            icone: Icons.offline_pin_outlined,
            corIcone: const Color(0xFF94A3B8),
            texto: context.tr(ChaveTexto.perfilExcluirPermaneceCroquisOffline),
            corTexto: cores.ashGrey,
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
          child: Icon(icone, color: corIcone, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            texto,
            style: TextStyle(color: corTexto, fontSize: 13, height: 1.4),
          ),
        ),
      ],
    );
  }

  Widget _construirBlocoConfirmacao(
    BuildContext context,
    AppColors cores, {
    required bool excluindo,
    required String alvoTexto,
    required bool usaFallback,
    required Color corBordaCampo,
  }) {
    final instrucao = usaFallback
        ? context.tr(ChaveTexto.perfilExcluirInstrucaoPalavraChave)
        : context.tr(ChaveTexto.perfilExcluirInstrucaoNome);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cores.caveShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            type: MaterialType.transparency,
            child: CheckboxListTile(
              key: const Key('checkbox_ciencia_exclusao_conta'),
              value: _viewModel.cienciaConfirmada,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              dense: true,
              activeColor: _corPerigo,
              checkColor: cores.chalkWhite,
              side: const BorderSide(color: Color(0xFF94A3B8), width: 1.5),
              onChanged: excluindo
                  ? null
                  : (valor) =>
                      _viewModel.definirCienciaConfirmada(valor ?? false),
              title: Text(
                context.tr(ChaveTexto.perfilExcluirCheckboxCiencia),
                style: TextStyle(
                  color: cores.chalkWhite,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            instrucao,
            style: TextStyle(color: cores.ashGrey, fontSize: 13, height: 1.35),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('campo_confirmacao_exclusao_conta'),
            controller: _controladorConfirmacao,
            enabled: !excluindo,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            style: TextStyle(color: cores.chalkWhite, fontSize: 15),
            onSubmitted: (_) => _aoConfirmarExclusao(),
            decoration: InputDecoration(
              hintText: context.tr(ChaveTexto.perfilExcluirCampoHint, {
                'alvo': alvoTexto,
              }),
              hintStyle: TextStyle(
                color: cores.ashGrey.withValues(alpha: 0.6),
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
        ],
      ),
    );
  }

  Widget _construirBannerErro(AppColors cores, String mensagem) {
    return Container(
      key: const Key('banner_erro_exclusao_conta'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _corPerigoEscuro,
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
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
