// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/material.dart';

/// Constrói um [ImageProvider] a partir de uma URL remota (`http`/`https`) ou Data URI (`data:image/...;base64,...`).
ImageProvider<Object>? construirProvedorAvatarPerfil(String? avatarUrl) {
  if (avatarUrl == null) return null;
  final limpo = avatarUrl.trim();
  if (limpo.isEmpty) return null;

  if (limpo.startsWith('data:image/')) {
    final indiceVirgula = limpo.indexOf(',');
    if (indiceVirgula != -1 && indiceVirgula + 1 < limpo.length) {
      try {
        final bytes = base64Decode(limpo.substring(indiceVirgula + 1));
        if (bytes.isNotEmpty) {
          return MemoryImage(bytes);
        }
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  if (limpo.startsWith('http://') || limpo.startsWith('https://')) {
    return NetworkImage(limpo);
  }

  return null;
}

/// Avatar circular declarativo com fallback automático para ícone quando a imagem
/// remota falha (ex.: sem conexão na rocha ou erro HTTP no CDN), evitando exceções não tratadas.
class AvatarPerfilSeguro extends StatefulWidget {
  /// URL pública (`http`/`https`) ou Data URI (`data:image/...`) da foto de perfil.
  final String? avatarUrl;

  /// Raio do círculo em pixels lógicos.
  final double radius;

  /// Cor de fundo exibida sob a imagem ou sob o ícone de fallback.
  final Color backgroundColor;

  /// Ícone exibido quando não há foto personalizada ou o carregamento falhou.
  final IconData iconeFallback;

  /// Tamanho do ícone de fallback em pixels lógicos.
  final double tamanhoIconeFallback;

  /// Cor do ícone de fallback.
  final Color corIconeFallback;

  /// Cria uma instância de [AvatarPerfilSeguro].
  const AvatarPerfilSeguro({
    super.key,
    required this.avatarUrl,
    required this.radius,
    required this.backgroundColor,
    required this.iconeFallback,
    required this.tamanhoIconeFallback,
    required this.corIconeFallback,
  });

  @override
  State<AvatarPerfilSeguro> createState() => _AvatarPerfilSeguroState();
}

class _AvatarPerfilSeguroState extends State<AvatarPerfilSeguro> {
  bool _falhouCarregamento = false;

  @override
  void didUpdateWidget(covariant AvatarPerfilSeguro oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.avatarUrl != widget.avatarUrl) {
      _falhouCarregamento = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provedor = _falhouCarregamento
        ? null
        : construirProvedorAvatarPerfil(widget.avatarUrl);

    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: widget.backgroundColor,
      backgroundImage: provedor,
      onBackgroundImageError: provedor != null
          ? (_, _) {
              if (mounted) {
                setState(() => _falhouCarregamento = true);
              }
            }
          : null,
      child: provedor == null
          ? Icon(
              widget.iconeFallback,
              color: widget.corIconeFallback,
              size: widget.tamanhoIconeFallback,
            )
          : null,
    );
  }
}
