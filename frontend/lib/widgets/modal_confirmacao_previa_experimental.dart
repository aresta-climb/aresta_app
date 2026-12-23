// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../aresta_api/openapi/generated/dart/previa.dart';
import '../idioma/tradutor_app.dart';
import '../theme/cores_app.dart';

/// Diálogo declarativo de confirmação explícita antes de ativar o Modo Experimental
/// (conexão com sessão de prévia `previa.arestaclimb.com` ou servidor do Editor Desktop).
///
/// Apresenta o código da sessão ou endereço do servidor identificado para que o escalador
/// autorize conscientemente a troca temporária da base oficial.
class ModalConfirmacaoPreviaExperimental extends StatelessWidget {
  static final Expando<bool> _exibindoPorNavigator = Expando<bool>(
    'ModalConfirmacaoPreviaPorNavigator',
  );
  static bool _forcarResetTestes = false;
  static final RegExp _padraoCodigo8 = RegExp(r'^[a-zA-Z0-9]{8}$');
  static final String _hostPreviaPadrao =
      Uri.parse(urlServidorPadraoPrevia).host.toLowerCase();

  /// Código de prévia formatado (`XXXX-XXXX`) ou host/autoridade do servidor experimental.
  final String identificadorAlvo;

  const ModalConfirmacaoPreviaExperimental({
    super.key,
    required this.identificadorAlvo,
  });

  /// Reinicia a trava de exibição única para isolamento entre testes de widget.
  @visibleForTesting
  static void resetarParaTestes() {
    _forcarResetTestes = true;
  }

  /// Extrai um rótulo curto e legível (código `XXXX-XXXX` ou `host:porta`) a partir de [bruto].
  static String extrairIdentificadorLegivel(String bruto) {
    final limpo = bruto.trim();
    if (limpo.isEmpty) return '';

    final candidatoCodigoDireto = limpo.replaceAll('-', '');
    if (_padraoCodigo8.hasMatch(candidatoCodigoDireto)) {
      final maiusculo = candidatoCodigoDireto.toUpperCase();
      return '${maiusculo.substring(0, 4)}-${maiusculo.substring(4)}';
    }

    final textoUri = limpo.contains('://') ? limpo : 'https://$limpo';
    final uri = Uri.tryParse(textoUri);
    if (uri != null) {
      if (uri.scheme.toLowerCase() == 'aresta' &&
          uri.host.toLowerCase() == 'previa' &&
          uri.pathSegments.isNotEmpty) {
        final seg = uri.pathSegments.first.replaceAll('-', '');
        if (_padraoCodigo8.hasMatch(seg)) {
          final m = seg.toUpperCase();
          return '${m.substring(0, 4)}-${m.substring(4)}';
        }
      }
      if (uri.host.toLowerCase() == _hostPreviaPadrao &&
          uri.pathSegments.isNotEmpty) {
        final seg = uri.pathSegments.first.replaceAll('-', '');
        if (_padraoCodigo8.hasMatch(seg)) {
          final m = seg.toUpperCase();
          return '${m.substring(0, 4)}-${m.substring(4)}';
        }
      }
      if (uri.authority.isNotEmpty) {
        return uri.authority;
      }
    }
    return limpo;
  }

  /// Exibe o modal bloqueante no `Navigator` raiz e retorna `true` somente se o escalador confirmar.
  static Future<bool> confirmar(
    BuildContext context, {
    required String identificadorAlvo,
  }) async {
    final NavigatorState? navegadorRaiz =
        (context is StatefulElement && context.state is NavigatorState)
        ? context.state as NavigatorState
        : Navigator.maybeOf(context, rootNavigator: true);
    if (navegadorRaiz == null || !navegadorRaiz.mounted) return false;
    if (_forcarResetTestes) {
      _exibindoPorNavigator[navegadorRaiz] = false;
      _forcarResetTestes = false;
    }
    if (_exibindoPorNavigator[navegadorRaiz] == true) return false;
    _exibindoPorNavigator[navegadorRaiz] = true;
    try {
      final resposta = await navegadorRaiz.push<bool>(
        RawDialogRoute<bool>(
          barrierDismissible: false,
          barrierColor: Colors.black54,
          pageBuilder: (dialogContext, _, _) =>
              ModalConfirmacaoPreviaExperimental(
                identificadorAlvo: identificadorAlvo,
              ),
        ),
      );
      return resposta == true;
    } finally {
      _exibindoPorNavigator[navegadorRaiz] = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    const corDestaque = AppColors.brandColor;

    return AlertDialog(
      backgroundColor: context.colors.caveShadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: context.colors.graniteEdge),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: corDestaque.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.science_outlined,
              color: corDestaque,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            context.tr(ChaveTexto.sistemaConfirmarPreviaTitulo),
            style: TextStyle(
              color: context.colors.chalkWhite,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      content: Text(
        context.tr(ChaveTexto.sistemaConfirmarPreviaCorpo, {
          'alvo': identificadorAlvo,
        }),
        style: TextStyle(
          color: context.colors.ashGrey,
          fontSize: 14,
          height: 1.45,
        ),
        textAlign: TextAlign.center,
      ),
      actions: [
        TextButton(
          key: const Key('btn_cancelar_previa_experimental'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            context.tr(ChaveTexto.comumCancelarCaixaAlta),
            style: TextStyle(
              color: context.colors.ashGrey,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        ElevatedButton(
          key: const Key('btn_confirmar_previa_experimental'),
          style: ElevatedButton.styleFrom(
            backgroundColor: corDestaque,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            context.tr(ChaveTexto.configConectarBtn),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ],
    );
  }
}
