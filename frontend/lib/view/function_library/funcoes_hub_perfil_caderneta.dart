// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/material.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';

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

/// Constrói o cabeçalho centralizado de identidade do atleta no Hub de Perfil.
///
/// Renderiza o avatar circular envolvido pelo anel de acento da marca (com selo de câmera
/// para troca da foto de perfil), o nome esportivo em destaque, o rótulo de função e o botão cápsula de edição.
Widget buildCabecalhoHubPerfil({
  required String nome,
  required String funcao,
  required VoidCallback onEditarPerfil,
  VoidCallback? onAlterarFoto,
  String? avatarUrl,
}) {
  return Builder(
    builder: (context) {
      final cores = context.colors;
      final acaoFoto = onAlterarFoto ?? onEditarPerfil;

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar central com anel de acento vibrante e botão de troca de foto
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: acaoFoto,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFE05A47),
                      width: 2.5,
                    ),
                  ),
                  child: AvatarPerfilSeguro(
                    avatarUrl: avatarUrl,
                    radius: 40,
                    backgroundColor: cores.caveShadow,
                    iconeFallback: Icons.person,
                    tamanhoIconeFallback: 42,
                    corIconeFallback: cores.chalkWhite,
                  ),
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Material(
                  color: const Color(0xFFE05A47),
                  shape: CircleBorder(
                    side: BorderSide(color: cores.deepBasalt, width: 2),
                  ),
                  child: InkWell(
                    key: const Key('btn_alterar_foto_perfil_hub'),
                    customBorder: const CircleBorder(),
                    onTap: acaoFoto,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        Icons.camera_alt_rounded,
                        size: 15,
                        color: cores.chalkWhite,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Nome do atleta
          Text(
            nome,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: cores.chalkWhite,
              fontWeight: FontWeight.bold,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 4),
          // Subtítulo / Função esportiva
          Text(
            funcao,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          // Botão pílula "Editar perfil"
          InkWell(
            key: const Key('btn_editar_perfil_hub'),
            onTap: onEditarPerfil,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: cores.caveShadow,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF3F4248)),
              ),
              child: Text(
                context.textos.perfil.editarBtn,
                style: TextStyle(
                  color: cores.chalkWhite,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Constrói a barra horizontal contendo os 4 cartões de métricas rápidas.
Widget buildBarraMetricasHub({
  required int totalCadenas,
  required int totalTentativas,
  required int totalPicos,
  required int totalVias,
}) {
  return Builder(
    builder: (context) {
      // Cores vibrantes em harmonia com o design oficial
      const corCadenas = Color(0xFF22C55E); // Verde esmeralda vivo
      const corTentativas = Color(0xFFE05A47); // Coral/ferrugem vivo
      const corPicos = Color(0xFF94A3B8); // Slate/cinza límpido
      const corVias = Color(0xFFE05A47); // Coral/laranja vivo

      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: buildCardMetricaHub(
                key: const Key('card_metrica_cadenas'),
                icone: Icons.check_rounded,
                corIcone: corCadenas,
                corBorda: corCadenas.withValues(alpha: 0.28),
                valor: '$totalCadenas',
                rotulo: context.textos.perfil.metricaCadenas,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: buildCardMetricaHub(
                key: const Key('card_metrica_tentativas'),
                icone: Icons.refresh_rounded,
                corIcone: corTentativas,
                corBorda: corTentativas.withValues(alpha: 0.28),
                valor: '$totalTentativas',
                rotulo: context.textos.perfil.metricaTentativas,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: buildCardMetricaHub(
                key: const Key('card_metrica_picos'),
                icone: Icons.terrain_rounded,
                corIcone: corPicos,
                corBorda: corPicos.withValues(alpha: 0.22),
                valor: '$totalPicos',
                rotulo: context.textos.perfil.metricaPicos,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: buildCardMetricaHub(
                key: const Key('card_metrica_vias'),
                icone: Icons.alt_route_rounded,
                corIcone: corVias,
                corBorda: corVias.withValues(alpha: 0.28),
                valor: '$totalVias',
                rotulo: context.textos.perfil.metricaVias,
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Constrói um cartão individual de métrica rápida esportiva com cantos arredondados.
Widget buildCardMetricaHub({
  Key? key,
  required IconData icone,
  required Color corIcone,
  required String valor,
  required String rotulo,
  Color? corBorda,
}) {
  return Builder(
    builder: (context) {
      final cores = context.colors;
      final bordaEfetiva = corBorda ?? corIcone.withValues(alpha: 0.25);

      return Container(
        key: key,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 3),
        decoration: BoxDecoration(
          color: cores.caveShadow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: bordaEfetiva, width: 1.2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Selo circular com ícone temático
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: corIcone.withValues(alpha: 0.18),
              ),
              child: Icon(icone, color: corIcone, size: 18),
            ),
            const SizedBox(height: 10),
            // Valor numérico
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                valor,
                maxLines: 1,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: cores.chalkWhite,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(height: 4),
            // Rótulo da métrica
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                rotulo,
                maxLines: 1,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Constrói o menu de navegação e opções em lista modular vertical.
Widget buildMenuOpcoesHub({
  required VoidCallback onAbrirCaderneta,
  ({String rotulo, VoidCallback aoAbrir})? atalhoCroquisOffline,
  required VoidCallback onAbrirConfiguracoes,
  required VoidCallback onAbrirDadosPrivacidade,
  required VoidCallback onConfirmarSaida,
  VoidCallback? onEntrarNaConta,
}) {
  return Builder(
    builder: (context) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onEntrarNaConta != null) ...[
            buildItemMenuHub(
              key: const Key('item_menu_entrar_conta'),
              icone: Icons.login_rounded,
              titulo: context.textos.perfil.entrarConta,
              onTap: onEntrarNaConta,
            ),
            const SizedBox(height: 10),
          ],
          buildItemMenuHub(
            key: const Key('item_menu_minha_caderneta'),
            icone: Icons.menu_book_outlined,
            titulo: context.textos.perfil.minhaCaderneta,
            onTap: onAbrirCaderneta,
          ),
          if (atalhoCroquisOffline != null) ...[
            const SizedBox(height: 10),
            buildItemMenuHub(
              key: const Key('item_menu_meus_croquis_offline'),
              icone: Icons.bookmark_outline,
              titulo: atalhoCroquisOffline.rotulo,
              onTap: atalhoCroquisOffline.aoAbrir,
            ),
          ],
          const SizedBox(height: 10),
          buildItemMenuHub(
            key: const Key('item_menu_configuracoes'),
            icone: Icons.settings_outlined,
            titulo: context.textos.configuracoes.titulo,
            onTap: onAbrirConfiguracoes,
          ),
          const SizedBox(height: 10),
          buildItemMenuHub(
            key: const Key('item_menu_dados_privacidade'),
            icone: Icons.lock_outline_rounded,
            titulo: context.textos.perfil.dadosPrivacidade,
            onTap: onAbrirDadosPrivacidade,
          ),
          const SizedBox(height: 10),
          buildItemMenuHub(
            key: const Key('item_menu_sair'),
            icone: Icons.logout_rounded,
            titulo: context.textos.perfil.sair,
            onTap: onConfirmarSaida,
            isPerigo: true,
          ),
        ],
      );
    },
  );
}

/// Constrói um item de menu individual em estilo de cartão arredondado com chevron.
Widget buildItemMenuHub({
  Key? key,
  required IconData icone,
  required String titulo,
  required VoidCallback onTap,
  bool isPerigo = false,
}) {
  return Builder(
    builder: (context) {
      final cores = context.colors;
      const corPerigoVibrante = Color(0xFFEF4444);
      final corDestaque = isPerigo ? corPerigoVibrante : cores.chalkWhite;

      return Material(
        color: Colors.transparent,
        child: InkWell(
          key: key,
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: cores.caveShadow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isPerigo
                    ? corPerigoVibrante.withValues(alpha: 0.25)
                    : cores.graniteEdge,
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Icon(icone, color: corDestaque, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    titulo,
                    style: TextStyle(
                      color: corDestaque,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (!isPerigo)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF94A3B8),
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
