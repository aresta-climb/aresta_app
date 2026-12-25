// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/modelos/modelos_clima_pico.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../utils/matematica_layout_segura.dart';
import '../clima/selo_umidade_pico.dart';
import 'controlador_camera_globo.dart';
import 'malha_relevo_lod.dart';

/// Ícone vetorial oficial da marca Aresta (`logo_app_trace.svg`) usado nas bolhas de picos do mapa.
class IconeMarcaAresta extends StatelessWidget {
  final double largura;
  final Color cor;

  const IconeMarcaAresta({
    super.key,
    this.largura = 13.0,
    this.cor = PaletaUmidadePico.corPontoArestaPadrao,
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/logo_app_trace.svg',
      width: largura,
      height: largura * 0.54,
      fit: BoxFit.contain,
      colorFilter: ColorFilter.mode(cor, BlendMode.srcIn),
    );
  }
}

/// Dados visuais imutáveis de um pico projetado sobre o globo/terreno da aba `Explorar`.
class MarcadorPicoGlobo {
  final String id;
  final String nome;
  final String uf;
  final String setorPrincipal;
  final double latitude;
  final double longitude;
  final int? altitudeBaseMetros;
  final int? altitudePicoMetros;
  final int dimensaoGradeDem;
  final double raioGradeDemGraus;
  final List<int> gradeDemMetros;
  final EstadoUmidadePico umidade;

  const MarcadorPicoGlobo({
    required this.id,
    required this.nome,
    required this.uf,
    this.setorPrincipal = 'Setor Principal',
    required this.latitude,
    required this.longitude,
    required this.altitudeBaseMetros,
    required this.altitudePicoMetros,
    this.dimensaoGradeDem = 0,
    this.raioGradeDemGraus = 0.024,
    this.gradeDemMetros = const [],
    this.umidade = const EstadoUmidadePico.seco(),
  });

  /// Converte o marcador para referência numérica de amostragem topográfica contínua.
  PicoRelevoReferencia paraReferenciaRelevo() => PicoRelevoReferencia(
        id: id,
        latitude: latitude,
        longitude: longitude,
        altitudeBaseMetros: altitudeBaseMetros ?? 0,
        altitudePicoMetros: altitudePicoMetros ?? 0,
        dimensaoGradeDem: dimensaoGradeDem,
        raioGradeDemGraus: raioGradeDemGraus,
        gradeDemMetros: gradeDemMetros,
      );
}

/// Cápsula superior direita de controles rápidos do mapa (`3D/2D`, `Visão Globo` e `Minha Localização`).
class CapsulaControlesModoGlobo extends StatelessWidget {
  final bool modo3D;
  final bool temLocalizacaoUsuario;
  final bool buscandoLocalizacaoUsuario;
  final VoidCallback aoAlternarModo3D;
  final VoidCallback aoResetarGlobo;
  final VoidCallback? aoCentralizarNoUsuario;

  const CapsulaControlesModoGlobo({
    super.key,
    required this.modo3D,
    required this.temLocalizacaoUsuario,
    required this.buscandoLocalizacaoUsuario,
    required this.aoAlternarModo3D,
    required this.aoResetarGlobo,
    this.aoCentralizarNoUsuario,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xCC10141A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            key: const Key('botao_alternar_3d_2d'),
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(20),
            ),
            onTap: aoAlternarModo3D,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(
                modo3D ? '3D' : '2D',
                style: const TextStyle(
                  color: Color(0xFFE27D60),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          Container(width: 1, height: 14, color: Colors.white12),
          InkWell(
            key: const Key('botao_resetar_globo'),
            borderRadius: aoCentralizarNoUsuario == null
                ? const BorderRadius.horizontal(right: Radius.circular(20))
                : BorderRadius.zero,
            onTap: aoResetarGlobo,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              child: Icon(
                Icons.public,
                size: 14,
                color: Color(0xFFD1D5DB),
              ),
            ),
          ),
          if (aoCentralizarNoUsuario != null) ...[
            Container(width: 1, height: 14, color: Colors.white12),
            InkWell(
              key: const Key('botao_minha_localizacao'),
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(20),
              ),
              onTap: aoCentralizarNoUsuario,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                child: buscandoLocalizacaoUsuario
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: Color(0xFF38BDF8),
                        ),
                      )
                    : Icon(
                        Icons.my_location_rounded,
                        size: 14,
                        color: temLocalizacaoUsuario
                            ? const Color(0xFF38BDF8)
                            : const Color(0xFFD1D5DB),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bolha circular compacta de um pico não selecionado no mapa, exibindo a marca Aresta e o halo de umidade.
class BolhaCompactaPicoGlobo extends StatelessWidget {
  final MarcadorPicoGlobo pico;
  final PontoProjetadoTela ponto;
  final VoidCallback aoTocar;

  const BolhaCompactaPicoGlobo({
    super.key,
    required this.pico,
    required this.ponto,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    final estaUmido = pico.umidade.nivel.estaUmido;
    final corUmidade = estaUmido
        ? PaletaUmidadePico.corDestaque(pico.umidade.nivel)
        : PaletaUmidadePico.corPontoArestaPadrao;

    return Positioned(
      left: ponto.x - 16,
      top: ponto.y - 16,
      child: GestureDetector(
        key: Key('ponto_aresta_${pico.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: aoTocar,
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          color: Colors.transparent,
          child: Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: estaUmido
                  ? PaletaUmidadePico.corFundo(pico.umidade.nivel)
                  : const Color(0xEB0F141B),
              shape: BoxShape.circle,
              border: Border.all(
                color: estaUmido
                    ? PaletaUmidadePico.corBorda(pico.umidade.nivel)
                    : PaletaUmidadePico.corPontoArestaPadrao,
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: corUmidade.withValues(alpha: 0.34),
                  blurRadius: 6,
                  spreadRadius: 0.6,
                ),
              ],
            ),
            child: IconeMarcaAresta(largura: 13.0, cor: corUmidade),
          ),
        ),
      ),
    );
  }
}

/// Pílula expandida exibida exclusivamente para o pico selecionado pelo usuário, com altitude sobre o nível do mar.
class PilulaExpandidaPicoGlobo extends StatelessWidget {
  final MarcadorPicoGlobo pico;
  final PontoProjetadoTela ponto;
  final Size tamanhoTela;
  final double lodAtual;
  final VoidCallback aoTocar;

  const PilulaExpandidaPicoGlobo({
    super.key,
    required this.pico,
    required this.ponto,
    required this.tamanhoTela,
    required this.lodAtual,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    final estaUmido = pico.umidade.nivel.estaUmido;
    final corUmidade = estaUmido
        ? PaletaUmidadePico.corDestaque(pico.umidade.nivel)
        : PaletaUmidadePico.corPontoArestaPadrao;
    final altitudePico = pico.altitudePicoMetros;
    final mostrarAltitudeMar =
        lodAtual >= 1.75 && altitudePico != null && altitudePico > 0;
    final corTextoPrimario = estaUmido
        ? PaletaUmidadePico.corTexto(pico.umidade.nivel)
        : const Color(0xFFF4F3ED);

    return Positioned(
      left: clampSeguro(ponto.x - 118, 6.0, tamanhoTela.width - 242.0),
      top: mostrarAltitudeMar ? ponto.y - 46 : ponto.y - 34,
      width: 236,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: GestureDetector(
          onTap: aoTocar,
          child: AnimatedContainer(
            key: Key('pilula_lupa_${pico.id}'),
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: 10.5,
              vertical: mostrarAltitudeMar ? 6.0 : 5.5,
            ),
            decoration: BoxDecoration(
              color: estaUmido
                  ? PaletaUmidadePico.corFundo(pico.umidade.nivel)
                  : const Color(0xF20F141B),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: estaUmido
                    ? PaletaUmidadePico.corBorda(pico.umidade.nivel)
                    : PaletaUmidadePico.corPontoArestaPadrao,
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x88000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconeMarcaAresta(
                  largura: 14.0,
                  cor: estaUmido
                      ? corUmidade
                      : PaletaUmidadePico.corPontoArestaPadrao,
                ),
                if (estaUmido) ...[
                  const SizedBox(width: 5),
                  Icon(
                    PaletaUmidadePico.icone(pico.umidade.nivel),
                    size: 12.5,
                    color: corUmidade,
                  ),
                ],
                const SizedBox(width: 6),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pico.nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: corTextoPrimario,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (mostrarAltitudeMar)
                        Padding(
                          padding: const EdgeInsets.only(top: 1.5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.terrain_rounded,
                                size: 10.5,
                                color: corTextoPrimario.withValues(alpha: 0.78),
                              ),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  context.textos.explorar.acimaDoMar(
                                    metros: altitudePico,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: corTextoPrimario.withValues(
                                      alpha: 0.82,
                                    ),
                                    fontSize: 9.6,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
