// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../services/dataset/modelos/metadados_indice.dart';
import '../../services/repositorio_dataset.dart';
import 'card_croqui_view_model.dart';

/// Retorna o separador decimal (`','` ou `'.'`) correspondente ao [IdiomaApp] ativo
/// para formatação localizada de armazenamento offline (PMA-0063).
String separadorDecimalArmazenamentoAtual() {
  switch (ControladorIdiomaApp.instancia.idiomaAtual) {
    case IdiomaApp.portugues:
    case IdiomaApp.espanhol:
    case IdiomaApp.frances:
    case IdiomaApp.alemao:
    case IdiomaApp.italiano:
    case IdiomaApp.holandes:
      return ',';
    case IdiomaApp.ingles:
    case IdiomaApp.japones:
    case IdiomaApp.arabe:
      return '.';
  }
}

/// Função de compatibilidade que instancia [CardCroquiViewModel] a partir de metadados flexíveis.
CardCroquiViewModel mapearMetadadosParaCard(
  dynamic metadados, {
  bool salvoOffline = false,
  String? textoDistancia,
  String? distanciaRotaKm,
  bool estatisticasDetalhadas = false,
}) {
  if (metadados is CardCroquiViewModel) return metadados;
  if (metadados is ResumoCroqui) {
    return CardCroquiViewModel.deMetadados(
      metadados,
      salvoOffline: salvoOffline,
      textoDistancia: textoDistancia,
      distanciaRotaKm: distanciaRotaKm,
      estatisticasDetalhadas: estatisticasDetalhadas,
    );
  }
  if (metadados is Croqui) {
    return CardCroquiViewModel.deCroqui(
      metadados,
      textoDistancia: textoDistancia,
      distanciaRotaKm: distanciaRotaKm,
    );
  }
  if (metadados is Map) {
    return CardCroquiViewModel.deMapa(
      Map<String, dynamic>.from(metadados),
      salvoOffline: salvoOffline,
    );
  }
  try {
    return (metadados as dynamic).paraCardCroquiViewModel()
        as CardCroquiViewModel;
  } catch (_) {}
  return CardCroquiViewModel.deValores(
    id: metadados.toString(),
    titulo: metadados.toString(),
    textoEstatisticas: '',
    caminhoMiniatura: '',
    salvoOffline: salvoOffline,
    textoDistancia: textoDistancia,
    distanciaRotaKm: distanciaRotaKm,
  );
}

/// Função de compatibilidade que instancia [CardCroquiViewModel.deCroqui].
CardCroquiViewModel mapearCroquiParaCard(
  Croqui croqui, {
  String? textoDistancia,
  String? distanciaRotaKm,
  int? tamanhoBytes,
}) {
  return CardCroquiViewModel.deCroqui(
    croqui,
    textoDistancia: textoDistancia,
    distanciaRotaKm: distanciaRotaKm,
    tamanhoBytes: tamanhoBytes,
  );
}

/// Projeta os croquis salvos offline de [dataset] como [CardCroquiViewModel].
///
/// Fonte única da regra de "o que conta como croqui salvo" compartilhada por
/// `MeusCroquisViewModel`, `HomeViewModel` e `HubPerfilCadernetaViewModel`:
/// prioriza os [Croqui] completos em disco preservando a ordem de prioridade de
/// `picosBaixados` e propagando `tamanhoBytes` positivo do índice nos dois ramos.
List<CardCroquiViewModel> projetarCroquisSalvosOffline(
  ConjuntoDadosCroqui? dataset,
) {
  if (dataset == null) return const [];
  final metadadosPorId = <String, MetadadosIndice>{
    for (final meta in dataset.metadadosDisponiveis) meta.id: meta,
  };

  int? resolverTamanhoPico(ResumoPico pico) {
    final bruto =
        pico.tamanhoBytes ??
        pico.estatisticas?.tamanhoDownloadBytes ??
        metadadosPorId[pico.id]?.tamanhoDownloadBytes;
    return (bruto != null && bruto > 0) ? bruto : null;
  }

  if (dataset.croquisBaixados.isNotEmpty &&
      dataset.croquisBaixados.length >= dataset.picosBaixados.length) {
    final croquisPorId = <String, Croqui>{
      for (final c in dataset.croquisBaixados) c.id: c,
    };
    final idsVisitados = <String>{};
    final resultado = <CardCroquiViewModel>[];

    for (final pico in dataset.picosBaixados) {
      final croqui = pico.croqui ?? croquisPorId[pico.id];
      if (croqui != null && idsVisitados.add(croqui.id)) {
        resultado.add(
          CardCroquiViewModel.deCroqui(
            croqui,
            tamanhoBytes: resolverTamanhoPico(pico),
          ),
        );
      }
    }

    for (final croqui in dataset.croquisBaixados) {
      if (idsVisitados.add(croqui.id)) {
        final brutoMeta = metadadosPorId[croqui.id]?.tamanhoDownloadBytes;
        resultado.add(
          CardCroquiViewModel.deCroqui(
            croqui,
            tamanhoBytes: (brutoMeta != null && brutoMeta > 0)
                ? brutoMeta
                : null,
          ),
        );
      }
    }
    return resultado;
  }

  return dataset.picosBaixados.map((pico) {
    final tamanhoPositivo = resolverTamanhoPico(pico);
    final meta = metadadosPorId[pico.id];
    if (meta != null) {
      return CardCroquiViewModel.deMetadados(
        meta,
        salvoOffline: true,
        tamanhoBytes: tamanhoPositivo,
      );
    }
    final stats = pico.estatisticas;
    final textoStats = stats != null
        ? '${stats.totalSetores} ${t.modalidades.setoresMinusculo} • ${stats.totalVias} ${t.modalidades.escaladasMinusculo}'
        : '';
    return CardCroquiViewModel(
      id: pico.id,
      titulo: pico.nome,
      localizacao: pico.local,
      textoEstatisticas: textoStats,
      caminhoMiniatura: pico.thumbnailUrl,
      salvoOffline: true,
      latitudePico: pico.latitude,
      longitudePico: pico.longitude,
      tamanhoBytes: tamanhoPositivo,
    );
  }).toList();
}

/// Conta os croquis salvos offline de [dataset] sem instanciar cartões,
/// seguindo exatamente a mesma regra de [projetarCroquisSalvosOffline].
int contarCroquisSalvosOffline(ConjuntoDadosCroqui? dataset) {
  if (dataset == null) return 0;
  final porCroquis = dataset.croquisBaixados.length;
  final porPicos = dataset.picosBaixados.length;
  return porCroquis >= porPicos ? porCroquis : porPicos;
}
