// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../theme/cores_app.dart';

class PicoMenuCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final Color titleColor;
  final Color subtitleColor;
  final VoidCallback onTap;
  final bool isCompact;

  /// Quando `true` (fora de `isCompact`), enfatiza o cartão como ação principal
  /// da tela com maior altura, ícone, tipografia e borda de destaque.
  final bool destaque;

  const PicoMenuCard({
    super.key,
    required this.title,
    this.subtitle = '',
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.onTap,
    this.isCompact = false,
    this.destaque = false,
  });

  @override
  Widget build(BuildContext context) {
    final temSubtitulo = subtitle.trim().isNotEmpty;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: isCompact ? 0 : 12),
        padding: !isCompact && destaque
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 24)
            : const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: !isCompact && destaque
                ? iconColor.withValues(alpha: 0.45)
                : context.colors.graniteEdge.withValues(alpha: 0.3),
            width: !isCompact && destaque ? 1.5 : 1,
          ),
        ),
        child: isCompact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, color: iconColor, size: 20),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: titleColor.withValues(alpha: 0.5),
                        size: 18,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (temSubtitulo) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: subtitleColor,
                            fontSize: 11,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ],
              )
            : Row(
                children: [
                  // Icon box
                  Container(
                    padding: EdgeInsets.all(destaque ? 14 : 10),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: destaque ? 0.16 : 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      color: iconColor,
                      size: destaque ? 28 : 22,
                    ),
                  ),
                  SizedBox(width: destaque ? 16 : 14),
                  // Text content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: destaque ? null : 2,
                          overflow: destaque ? null : TextOverflow.ellipsis,
                          style: TextStyle(
                            color: titleColor,
                            fontSize: destaque ? 18 : 16,
                            fontWeight: destaque
                                ? FontWeight.w800
                                : FontWeight.bold,
                          ),
                        ),
                        if (temSubtitulo) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            maxLines: destaque ? null : 2,
                            overflow: destaque ? null : TextOverflow.ellipsis,
                            style: TextStyle(
                              color: subtitleColor,
                              fontSize: destaque ? 13 : 12,
                              height: destaque ? 1.35 : 1.3,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: destaque ? 12 : 8),
                  // Chevron
                  Icon(
                    Icons.chevron_right,
                    color: titleColor.withValues(alpha: destaque ? 0.8 : 0.5),
                    size: destaque ? 22 : 20,
                  ),
                ],
              ),
      ),
    );
  }
}
