// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../idioma/controlador_idioma_app.dart';
import '../theme/cores_app.dart';
import '../utils/formatador_data_exclusao.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/view_models/conta_exclusao_agendada_view_model.dart';

/// Tela bloqueante exibida na raiz do aplicativo enquanto a conta autenticada
/// estiver na carência reversível de 7 dias para exclusão definitiva.
class PaginaContaExclusaoAgendada extends StatefulWidget {
  /// Fonte do serviço de autenticação observada pelo [ContaExclusaoAgendadaViewModel].
  final Object? servicoAutenticacao;

  /// Cria uma instância de [PaginaContaExclusaoAgendada].
  const PaginaContaExclusaoAgendada({
    super.key,
    required this.servicoAutenticacao,
  });

  @override
  State<PaginaContaExclusaoAgendada> createState() =>
      _PaginaContaExclusaoAgendadaState();
}

class _PaginaContaExclusaoAgendadaState
    extends State<PaginaContaExclusaoAgendada> {
  static const Color _corAlerta = Color(0xFFF59E0B);
  static const Color _corPerigo = Color(0xFFEF4444);
  static const Color _corPerigoEscuro = Color(0xFF2B1215);

  late final ContaExclusaoAgendadaViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = ContaExclusaoAgendadaViewModel.deFonte(
      widget.servicoAutenticacao,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final idioma = context.idiomaApp;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final dataUtc = _viewModel.exclusaoAgendadaEm;
        final dataFormatada = dataUtc != null
            ? formatarDataHoraExclusaoLocal(dataUtc, idioma: idioma)
            : '';
        final contaPurgada = _viewModel.contaJaExcluida;
        final mensagemBanner = contaPurgada
            ? context.textos.perfil.carenciaContaJaExcluida
            : _viewModel.mensagemErro;

        return Scaffold(
          key: const Key('pagina_conta_exclusao_agendada'),
          backgroundColor: cores.deepBasalt,
          appBar: AppBar(
            backgroundColor: cores.deepBasalt,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            actions: [
              buildFeedbackButton(
                context,
                color: cores.chalkWhite,
                forcarModoNeutroApp: true,
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        color: _corAlerta,
                        size: 56,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        context.textos.perfil.carenciaTitulo,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: cores.chalkWhite,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          height: 1.25,
                        ),
                      ),
                      if (dataFormatada.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cores.caveShadow,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _corAlerta.withValues(alpha: 0.5),
                              width: 1.2,
                            ),
                          ),
                          child: Text(
                            context.textos.perfil.carenciaSubtitulo(
                              data: dataFormatada,
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: cores.chalkWhite,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        context.textos.perfil.carenciaCorpo,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: cores.ashGrey,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      if (mensagemBanner != null) ...[
                        const SizedBox(height: 20),
                        Container(
                          key: const Key('banner_erro_carencia_exclusao'),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _corPerigoEscuro,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _corPerigo),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: _corPerigo,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  mensagemBanner,
                                  style: TextStyle(
                                    color: cores.chalkWhite,
                                    fontSize: 13,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 28),
                      ElevatedButton(
                        key: const Key('btn_cancelar_exclusao_agendada'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brandColor,
                          foregroundColor: cores.chalkWhite,
                          disabledBackgroundColor: cores.graniteEdge,
                          disabledForegroundColor: cores.ashGrey,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _viewModel.podeCancelarExclusao
                            ? _viewModel.cancelarExclusao
                            : null,
                        child: _viewModel.cancelando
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
                                      context.textos.perfil.carenciaCancelando,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                context.textos.perfil.carenciaCancelarBtn,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        key: const Key('btn_sair_conta_exclusao_agendada'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: cores.chalkWhite,
                          side: BorderSide(color: cores.graniteEdge),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _viewModel.podeSair
                            ? _viewModel.sairDaConta
                            : null,
                        child: Text(
                          context.textos.perfil.carenciaSairBtn,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
