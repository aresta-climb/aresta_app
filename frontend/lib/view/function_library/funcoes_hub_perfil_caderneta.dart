// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/material.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../view_models/comunidade_view_model.dart';
import 'comunidade_functions.dart';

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

/// Constrói o rótulo tipográfico de cada uma das duas seções da central de Perfil (`PEA-0014`).
Widget buildRotuloSecaoHubPerfil(String rotulo, {Key? key}) {
  return Builder(
    builder: (context) {
      return Padding(
        key: key,
        padding: const EdgeInsetsDirectional.only(start: 4, bottom: 12),
        child: Text(
          rotulo,
          style: TextStyle(
            color: context.colors.dryMoss,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
    },
  );
}

/// Constrói o cartão de convite discreto para autenticação e sincronização na nuvem
/// exibido no topo da Seção 1 quando o escalador está desautenticado.
Widget buildCartaoConviteLoginPerfil({
  required VoidCallback onEntrarNaConta,
}) {
  return Builder(
    builder: (context) {
      final cores = context.colors;
      return Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('item_menu_entrar_conta'),
          onTap: onEntrarNaConta,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsetsDirectional.all(18),
            decoration: BoxDecoration(
              color: cores.caveShadow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.brandColor.withValues(alpha: 0.45),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.brandColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.login_rounded,
                    color: AppColors.brandColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.textos.perfil.entrarConta,
                        style: TextStyle(
                          color: cores.chalkWhite,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.textos.perfil.conviteLoginSubtitulo,
                        style: TextStyle(
                          color: cores.ashGrey,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF94A3B8),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Constrói o cabeçalho centralizado de identidade do atleta no Hub de Perfil.
///
/// Renderiza o avatar circular envolvido pelo anel de acento da marca (com selo de câmera
/// direcional para troca da foto de perfil), o nome esportivo, o rótulo de função e o botão cápsula de edição.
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
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: acaoFoto,
                child: Container(
                  padding: const EdgeInsetsDirectional.all(3),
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
              PositionedDirectional(
                end: -2,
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
                      padding: const EdgeInsetsDirectional.all(6),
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
          InkWell(
            key: const Key('btn_editar_perfil_hub'),
            onTap: onEditarPerfil,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 16,
                vertical: 7,
              ),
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
      const corCadenas = Color(0xFF22C55E);
      const corTentativas = Color(0xFFE05A47);
      const corPicos = Color(0xFF94A3B8);
      const corVias = Color(0xFFE05A47);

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
        padding: const EdgeInsetsDirectional.symmetric(
          vertical: 14,
          horizontal: 3,
        ),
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

/// Constrói os cartões de ação da Seção 1 (`Conta e Escaladas`) da central de Perfil:
/// `Minha caderneta`, `Meus croquis offline`, `Dados e privacidade` e — somente quando
/// [onConfirmarSaida] é fornecido (usuário autenticado) — `Sair`.
Widget buildSecaoContaEscaladasHub({
  required VoidCallback onAbrirCaderneta,
  ({String rotulo, VoidCallback aoAbrir})? atalhoCroquisOffline,
  required VoidCallback onAbrirDadosPrivacidade,
  VoidCallback? onConfirmarSaida,
}) {
  return Builder(
    builder: (context) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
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
            key: const Key('item_menu_dados_privacidade'),
            icone: Icons.lock_outline_rounded,
            titulo: context.textos.perfil.dadosPrivacidade,
            onTap: onAbrirDadosPrivacidade,
          ),
          if (onConfirmarSaida != null) ...[
            const SizedBox(height: 10),
            buildItemMenuHub(
              key: const Key('item_menu_sair'),
              icone: Icons.logout_rounded,
              titulo: context.textos.perfil.sair,
              onTap: onConfirmarSaida,
              isPerigo: true,
            ),
          ],
        ],
      );
    },
  );
}

/// Constrói a Seção 2 (`Aplicativo e Comunidade`) da central de Perfil (`PEA-0014`),
/// reunindo `Configurações`, `Sobre o Time`, os 5 canais externos oficiais de
/// [ComunidadeViewModel], `Termos de Uso e Privacidade` e o rodapé de versão.
Widget buildSecaoAplicativoComunidadeHub({
  required ComunidadeViewModel comunidadeViewModel,
  required VoidCallback onAbrirConfiguracoes,
  VoidCallback? onAbrirSobreTime,
}) {
  return Builder(
    builder: (context) {
      final vm = comunidadeViewModel;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          buildItemMenuHub(
            key: const Key('item_menu_configuracoes'),
            icone: Icons.settings_outlined,
            titulo: context.textos.configuracoes.titulo,
            onTap: onAbrirConfiguracoes,
          ),
          const SizedBox(height: 12),
          buildActionCard(
            context,
            key: const Key('item_comunidade_sobre_time'),
            title: context.textos.comunidade.sobreTimeTitulo,
            subtitle: context.textos.comunidade.sobreTimeSub,
            iconData: Icons.groups_outlined,
            iconBgColor: context.colors.dryMoss,
            onTap: onAbrirSobreTime ?? navegarParaSobreTime,
          ),
          const SizedBox(height: 12),
          buildActionCard(
            context,
            key: const Key('item_comunidade_whatsapp'),
            title: vm.whatsapp.titulo,
            subtitle: vm.whatsapp.subtitulo,
            iconData: Icons.chat_bubble_outline,
            iconBgColor: const Color(0xFF128C7E),
            onTap: () => acionarLinkComunidade(
              context,
              url: vm.whatsapp.url,
              nomeServico: vm.whatsapp.rotulo,
            ),
          ),
          const SizedBox(height: 12),
          buildActionCard(
            context,
            key: const Key('item_comunidade_instagram'),
            title: vm.instagram.titulo,
            subtitle: vm.instagram.subtitulo,
            iconData: Icons.camera_alt_outlined,
            iconBgColor: const Color(0xFFE1306C),
            onTap: () => acionarLinkComunidade(
              context,
              url: vm.instagram.url,
              nomeServico: vm.instagram.rotulo,
            ),
          ),
          const SizedBox(height: 12),
          buildActionCard(
            context,
            key: const Key('item_comunidade_linkedin'),
            title: vm.linkedin.titulo,
            subtitle: vm.linkedin.subtitulo,
            iconData: Icons.work_outline,
            iconBgColor: const Color(0xFF0A66C2),
            onTap: () => acionarLinkComunidade(
              context,
              url: vm.linkedin.url,
              nomeServico: vm.linkedin.rotulo,
            ),
          ),
          const SizedBox(height: 12),
          buildActionCard(
            context,
            key: const Key('item_comunidade_discord'),
            title: vm.discord.titulo,
            subtitle: vm.discord.subtitulo,
            iconData: Icons.discord,
            iconBgColor: const Color(0xFF5865F2),
            onTap: () => acionarLinkComunidade(
              context,
              url: vm.discord.url,
              nomeServico: vm.discord.rotulo,
            ),
          ),
          const SizedBox(height: 12),
          buildActionCard(
            context,
            key: const Key('item_comunidade_github'),
            title: vm.github.titulo,
            subtitle: vm.github.subtitulo,
            iconData: Icons.code,
            iconBgColor: const Color(0xFF333333),
            onTap: () => acionarLinkComunidade(
              context,
              url: vm.github.url,
              nomeServico: vm.github.rotulo,
            ),
          ),
          const SizedBox(height: 12),
          buildTermsCard(
            context,
            key: const Key('item_comunidade_termos'),
          ),
          const SizedBox(height: 28),
          buildFooter(context),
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
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 18,
              vertical: 16,
            ),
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
