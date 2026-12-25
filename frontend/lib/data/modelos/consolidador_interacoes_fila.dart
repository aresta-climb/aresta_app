// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../utils/calculadora_delta_grau.dart';
import 'interacao_via.dart';
import 'item_fila_interacao.dart';

/// Redutor puro que projeta os eventos cronológicos de `interacoes_comunidade` em [DadosComunidadeVia],
/// garantindo deduplicação estrita de 1 confirmação positiva por `autorIdPublico` em cada alerta.
DadosComunidadeVia consolidarItensFilaEmDadosComunidade(
  Iterable<ItemFilaInteracao> itens, {
  int? codigoGrauOficial,
  required bool ehBoulder,
  Map<String, String> avataresPorAutor = const {},
}) {
  final ordenados = itens.toList()
    ..sort((a, b) => a.criadoEm.compareTo(b.criadoEm));

  final votosPorAutor = <String, ({int? deltaGrau, int? grauSugerido})>{};
  final comentarios = <ComentarioComunidadeVia>[];

  for (final item in ordenados) {
    switch (item.tipo) {
      case TipoFilaInteracao.votoGrau:
        if (item.tipoAscensao == null || item.tipoAscensao!.isCadena) {
          votosPorAutor[item.autorIdPublico] = (
            deltaGrau: item.deltaGrau,
            grauSugerido: item.grauSugerido,
          );
        }
      case TipoFilaInteracao.comentario:
        final texto = item.textoComentario?.trim();
        if (texto != null && texto.isNotEmpty) {
          comentarios.insert(
            0,
            ComentarioComunidadeVia(
              uid: item.id.trim(),
              autorIdPublico: item.autorIdPublico,
              autorNomePublico: item.autorNomePublico,
              autorAvatarUrl:
                  item.autorAvatarUrl ?? avataresPorAutor[item.autorIdPublico],
              criadoEm: item.criadoEm,
              estiloAscensao: item.tipoAscensao,
              texto: texto,
            ),
          );
        }
      case TipoFilaInteracao.alertaSeguranca:
      case TipoFilaInteracao.confirmacaoAlerta:
        break;
    }
  }

  final alertasAtivos = _consolidarEpisodiosDeAlerta(ordenados)
      .where((ep) => ep.ativo)
      .map((ep) => ep.alerta)
      .toList()
      .reversed
      .toList(growable: false);

  return DadosComunidadeVia(
    consensoGrau: consolidarConsensoDeVotos(
      votos: votosPorAutor.values.toList(growable: false),
      codigoGrauOficial: codigoGrauOficial,
      ehBoulder: ehBoulder,
    ),
    alertasAtivos: alertasAtivos,
    comentarios: List.unmodifiable(comentarios),
  );
}

class _EpisodioAlertaConsolidado {
  AlertaSegurancaVia alerta;
  bool ativo = true;
  DateTime ultimaInteracaoEm;

  _EpisodioAlertaConsolidado({
    required this.alerta,
    required this.ultimaInteracaoEm,
  });
}

List<_EpisodioAlertaConsolidado> _consolidarEpisodiosDeAlerta(
  List<ItemFilaInteracao> eventosOrdenados, {
  String? autorFoco,
}) {
  final episodios = <_EpisodioAlertaConsolidado>[];
  final aliasParaPrincipal = <String, String>{};

  for (final ev in eventosOrdenados) {
    if (ev.tipo == TipoFilaInteracao.alertaSeguranca) {
      final cat = ev.categoriaAlerta;
      final uid = ev.alertaAlvoUid;
      if (cat == null || uid == null) continue;
      final idxAtivo = episodios.indexWhere(
        (ep) => ep.ativo && ep.alerta.categoria == cat,
      );
      if (idxAtivo >= 0) {
        final ep = episodios[idxAtivo];
        aliasParaPrincipal[uid] = ep.alerta.uid;
        final jaContou = ep.alerta.jaConfirmadoPor(ev.autorIdPublico);
        ep.alerta = ep.alerta.copyWith(
          confirmacoesAtivas: jaContou
              ? ep.alerta.confirmacoesAtivas
              : ep.alerta.confirmacoesAtivas + 1,
          confirmadoresUids: {...ep.alerta.confirmadoresUids, ev.autorIdPublico},
          detalhe: ev.textoComentario ?? ep.alerta.detalhe,
        );
        if (ev.autorIdPublico == autorFoco) {
          ep.ultimaInteracaoEm = ev.criadoEm;
        }
      } else {
        aliasParaPrincipal[uid] = uid;
        episodios.add(
          _EpisodioAlertaConsolidado(
            alerta: AlertaSegurancaVia.criar(
              uid: uid,
              escaladaUid: ev.escaladaUid,
              picoId: ev.picoId,
              categoria: cat,
              detalhe: ev.textoComentario,
              autorIdPublico: ev.autorIdPublico,
              autorNomePublico: ev.autorNomePublico,
              criadoEm: ev.criadoEm,
            ),
            ultimaInteracaoEm: ev.criadoEm,
          ),
        );
      }
    } else if (ev.tipo == TipoFilaInteracao.confirmacaoAlerta) {
      final alvoBruto = ev.alertaAlvoUid;
      final ativo = ev.alertaAtivo;
      if (alvoBruto == null || ativo == null) continue;
      final alvoUid = aliasParaPrincipal[alvoBruto] ?? alvoBruto;
      final idx = episodios.lastIndexWhere(
        (ep) => ep.ativo && ep.alerta.uid == alvoUid,
      );
      if (idx >= 0) {
        final ep = episodios[idx];
        if (ativo) {
          if (!ep.alerta.jaConfirmadoPor(ev.autorIdPublico)) {
            ep.alerta = ep.alerta.copyWith(
              confirmacoesAtivas: ep.alerta.confirmacoesAtivas + 1,
              confirmadoresUids: {
                ...ep.alerta.confirmadoresUids,
                ev.autorIdPublico,
              },
            );
          }
          if (ev.autorIdPublico == autorFoco) {
            ep.ultimaInteracaoEm = ev.criadoEm;
          }
        } else {
          ep.ativo = false;
          ep.ultimaInteracaoEm = ev.criadoEm;
        }
      }
    }
  }
  return episodios;
}

/// Consolida todos os alertas criados (`CRIADO POR VOCÊ`) ou confirmados (`CONFIRMADO (+1)`) por
/// [autorIdPublico] para exibição rápida na `CadernetaPage`, ordenando ativos primeiro.
List<AlertaContribuidoCaderneta> consolidarAlertasContribuidosPeloAutor(
  Iterable<ItemFilaInteracao> itens, {
  required String autorIdPublico,
}) {
  final autorLimpo = autorIdPublico.trim();
  if (autorLimpo.isEmpty) return const [];

  final porVia = <String, List<ItemFilaInteracao>>{};
  for (final item in itens) {
    if (item.tipo == TipoFilaInteracao.alertaSeguranca ||
        item.tipo == TipoFilaInteracao.confirmacaoAlerta) {
      porVia.putIfAbsent(item.escaladaUid, () => <ItemFilaInteracao>[]).add(item);
    }
  }

  final resultado = <AlertaContribuidoCaderneta>[];

  for (final eventosVia in porVia.values) {
    eventosVia.sort((a, b) => a.criadoEm.compareTo(b.criadoEm));
    final episodios = _consolidarEpisodiosDeAlerta(
      eventosVia,
      autorFoco: autorLimpo,
    );

    for (final ep in episodios) {
      if (ep.alerta.foiCriadoPor(autorLimpo)) {
        resultado.add(
          AlertaContribuidoCaderneta(
            alerta: ep.alerta,
            papel: PapelContribuicaoAlerta.criadoPorMim,
            ativo: ep.ativo,
            ultimaInteracaoEm: ep.ultimaInteracaoEm,
          ),
        );
      } else if (ep.alerta.jaConfirmadoPor(autorLimpo)) {
        resultado.add(
          AlertaContribuidoCaderneta(
            alerta: ep.alerta,
            papel: PapelContribuicaoAlerta.confirmadoPorMim,
            ativo: ep.ativo,
            ultimaInteracaoEm: ep.ultimaInteracaoEm,
          ),
        );
      }
    }
  }

  resultado.sort((a, b) {
    if (a.ativo != b.ativo) {
      return a.ativo ? -1 : 1;
    }
    return b.ultimaInteracaoEm.compareTo(a.ultimaInteracaoEm);
  });
  return List.unmodifiable(resultado);
}
