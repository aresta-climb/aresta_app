// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../theme/cores_app.dart';
import '../../view/function_library/funcoes_hub_perfil_caderneta.dart';

/// Ícone modular declarativo (Dumb UI) da 5ª aba (`Perfil`) na barra inferior principal.
///
/// Exibe a foto circular `24×24` do escalador quando autenticado com URL/Data URI válida
/// (fazendo fallback limpo para o ícone `person` caso não haja foto ou o codec falhe)
/// e encaminha gestos de toque longo ([aoPressionarLongo]) para acesso rápido às Configurações.
class IconeAbaPerfil extends StatefulWidget {
  /// Indica se a aba `Perfil` está atualmente selecionada na barra inferior.
  final bool ativo;

  /// Indica se o escalador possui sessão autenticada ativa.
  final bool estaAutenticado;

  /// URL pública (`http`/`https`) ou Data URI (`data:image/...`) da foto do perfil.
  final String? avatarUrl;

  /// Atalho opcional disparado em toque longo (ex.: abrir Configurações diretamente).
  final VoidCallback? aoPressionarLongo;

  /// Cria uma instância de [IconeAbaPerfil].
  const IconeAbaPerfil({
    super.key,
    required this.ativo,
    required this.estaAutenticado,
    this.avatarUrl,
    this.aoPressionarLongo,
  });

  @override
  State<IconeAbaPerfil> createState() => _IconeAbaPerfilState();
}

class _IconeAbaPerfilState extends State<IconeAbaPerfil> {
  bool _falhouCarregamento = false;

  @override
  void didUpdateWidget(covariant IconeAbaPerfil oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.avatarUrl != widget.avatarUrl) {
      _falhouCarregamento = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final provedor = (!widget.estaAutenticado || _falhouCarregamento)
        ? null
        : construirProvedorAvatarPerfil(widget.avatarUrl);

    final Widget visual;
    if (provedor != null) {
      visual = Container(
        width: 24,
        height: 24,
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: widget.ativo ? AppColors.brandColor : cores.ashGrey,
            width: 1.5,
          ),
        ),
        child: CircleAvatar(
          radius: 10,
          backgroundColor: cores.caveShadow,
          backgroundImage: provedor,
          onBackgroundImageError: (_, _) {
            if (mounted) {
              setState(() => _falhouCarregamento = true);
            }
          },
        ),
      );
    } else {
      visual = Icon(
        widget.ativo ? Icons.person_rounded : Icons.person_outline,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: widget.aoPressionarLongo,
      child: visual,
    );
  }
}
