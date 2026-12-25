// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../data/modelos/modelos_clima_pico.dart';
import '../../i18n/generated/strings.g.dart';
import '../../widgets/card_pico.dart';
import '../../widgets/explorar/componentes_marcador_globo.dart';
import '../view_models/card_croqui_view_model.dart';

export '../../widgets/card_pico.dart';

final RegExp _padraoUfDuasLetras = RegExp(r'^[A-Za-z]{2}$');
final RegExp _padraoSlugBrUf = RegExp(r'(?:^|/|_)br_([a-zA-Z]{2})(?:_|/)');

/// Extrai a sigla da Unidade Federativa (`UF`, ex.: `'MG'`, `'RJ'`) priorizando o campo oficial
/// [estado] do índice/catálogo e recorrendo apenas ao prefixo canônico `br_<uf>_` do slug,
/// sem aproximar estados por retângulos de latitude/longitude.
String extrairSiglaUfPico({
  required String id,
  required String caminhoRelativo,
  String estado = '',
}) {
  final estadoLimpo = estado.trim();
  if (_padraoUfDuasLetras.hasMatch(estadoLimpo)) {
    return estadoLimpo.toUpperCase();
  }

  final mId = _padraoSlugBrUf.firstMatch(id);
  if (mId != null) return mId.group(1)!.toUpperCase();

  final mCam = _padraoSlugBrUf.firstMatch(caminhoRelativo);
  if (mCam != null) return mCam.group(1)!.toUpperCase();

  return '';
}

/// Constrói um [MarcadorPicoGlobo] imutável a partir dos dados geográficos, cota DEM real (quando medida) e estado de umidade.
MarcadorPicoGlobo construirMarcadorGloboPico({
  required String id,
  required String nome,
  required String caminhoRelativo,
  String estado = '',
  required double latitude,
  required double longitude,
  required CotaAltimetricaPico? cota,
  required EstadoUmidadePico umidade,
}) {
  return MarcadorPicoGlobo(
    id: id,
    nome: nome.isEmpty ? t.comum.pico : nome,
    uf: extrairSiglaUfPico(
      id: id,
      caminhoRelativo: caminhoRelativo,
      estado: estado,
    ),
    latitude: latitude,
    longitude: longitude,
    altitudeBaseMetros: cota?.altitudeBaseMetros,
    altitudePicoMetros: cota?.altitudePicoMetros,
    dimensaoGradeDem: cota?.dimensaoGradeDem ?? 0,
    raioGradeDemGraus: cota?.raioGradeDemGraus ?? 0.024,
    gradeDemMetros: cota?.gradeDemMetros ?? const [],
    umidade: umidade,
  );
}

/// Normaliza um alvo de download (`CardCroquiViewModel`, `Map` ou identificador textual) em `(id, nome)`.
({String id, String nome}) resolverAlvoDownloadExplorar(Object? crag) {
  final padraoPico = t.comum.pico;
  if (crag is CardCroquiViewModel) {
    return (
      id: crag.id,
      nome: crag.titulo.isEmpty ? padraoPico : crag.titulo,
    );
  }
  if (crag is Map) {
    return (
      id: crag['id']?.toString() ?? '',
      nome: crag['nome']?.toString() ?? padraoPico,
    );
  }
  return (id: crag?.toString() ?? '', nome: padraoPico);
}

/// Constrói um item de cartão de pico isolado normalizando entradas de metadados ou mapas.
Widget buildCragListItem(
  dynamic crag,
  ValueListenable<Map<String, double>> downloadingCrags,
  VoidCallback onDownload, {
  VoidCallback? onOpen,
  bool isDownloaded = false,
}) {
  final CardCroquiViewModel item = crag is CardCroquiViewModel
      ? crag
      : mapearMetadadosParaCard(crag, salvoOffline: isDownloaded);
  final dados = item.salvoOffline == isDownloaded
      ? item
      : item.comSalvoOffline(isDownloaded);
  return CragCard(
    dados: dados,
    downloadingCrags: downloadingCrags,
    onDownload: onDownload,
    onOpen: onOpen,
  );
}

/// Calcula a opacidade contínua (`0.0 .. 1.0`) do fundo da barra superior conforme a gaveta sobe para modo Lista.
double calcularOpacidadeFundoBarraTopo({
  required double alturaGavetaPx,
  required double alturaTelaPx,
}) {
  return ((alturaGavetaPx / math.max(1.0, alturaTelaPx) - 0.72) / 0.16)
      .clamp(0.0, 1.0);
}

/// Calcula o nível mínimo de zoom ao centralizar na coordenada GPS do usuário.
double calcularLodFocoLocalizacaoUsuario(double lodAtual) =>
    math.max(1.58, lodAtual);

/// Calcula o centro óptico e o LOD ideal no modo dividido para enquadrar simultaneamente
/// a localização GPS do usuário e o pico selecionado na barra de busca, mantendo as rodovias visíveis.
({double destinoLat, double destinoLon, double destinoLod})
    calcularEnquadramentoRotaUsuarioPico({
  required double usuarioLat,
  required double usuarioLon,
  required double picoLat,
  required double picoLon,
}) {
  final centroLat = (usuarioLat + picoLat) * 0.5;
  final centroLon = (usuarioLon + picoLon) * 0.5;
  final cosLat = math.cos(centroLat * math.pi / 180.0);
  final spanEfetivoGraus = math.max(
    (usuarioLat - picoLat).abs() * 1.65,
    (usuarioLon - picoLon).abs() * cosLat * 1.45,
  );
  final lodCalculado =
      2.48 - 0.36 * (math.log(math.max(0.18, spanEfetivoGraus)) / math.ln2);
  return (
    destinoLat: centroLat,
    destinoLon: centroLon,
    destinoLod: lodCalculado.clamp(1.74, 2.52),
  );
}
