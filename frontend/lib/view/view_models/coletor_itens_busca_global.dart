// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../i18n/generated/strings.g.dart';
import '../../services/repositorio_dataset.dart';
import '../function_library/via_functions.dart';

/// Categorias visuais de ícone puras de domínio para itens da Busca Global.
enum TipoIconeBuscaGlobal {
  picoOffline,
  picoCatalogo,
  setorOuGrupo,
  escaladaPadrao,
  boulder,
  highline,
}

/// Representação de domínio pura (sem `material.dart` nem `BuildContext`) de um item indexado pela Busca Global.
class ItemResultadoBuscaDominio {
  final String titulo;
  final String subtitulo;
  final TipoIconeBuscaGlobal tipoIcone;
  final Object? itemOriginal;
  final bool estaBaixado;
  final bool ehPico;
  final String categoriaFiltro;
  final String? uidDestino;
  final String? idSlug;
  final bool ehEscalada;
  final String tituloNormalizado;
  final String subtituloNormalizado;

  ItemResultadoBuscaDominio({
    required this.titulo,
    required this.subtitulo,
    required this.tipoIcone,
    required this.itemOriginal,
    this.estaBaixado = true,
    this.ehPico = false,
    this.categoriaFiltro = 'Todos',
    this.uidDestino,
    this.idSlug,
    this.ehEscalada = false,
  }) : tituloNormalizado = normalizarTextoBuscaGlobal(titulo),
       subtituloNormalizado = normalizarTextoBuscaGlobal(subtitulo);
}

/// Normaliza uma string de busca convertendo para minúsculas e removendo diacríticos.
String normalizarTextoBuscaGlobal(String valor) {
  const comAcento = 'ÀÁÂÃÄÅàáâãäåÒÓÔÕÖØòóôõöøÈÉÊËèéêëÇçÌÍÎÏìíîïÙÚÛÜùúûüÑñ';
  const semAcento = 'AAAAAAaaaaaaOOOOOOooooooEEEEeeeeCcIIIIiiiiUUUUuuuuNn';
  var resultado = valor;
  for (var i = 0; i < comAcento.length; i++) {
    resultado = resultado.replaceAll(comAcento[i], semAcento[i]);
  }
  return resultado.toLowerCase();
}

/// Coletor puro de itens da Busca Global que unifica `catalogo.db`, picos baixados,
/// sessão online em memória e índice do repositório sem duplicar entidades por `idSlug`.
abstract final class ColetorItensBuscaGlobal {
  /// Coleta e projeta todas as entidades pesquisáveis do [datasetRepo] e [picosBaixados].
  static Future<List<ItemResultadoBuscaDominio>> coletar({
    required DatasetRepository datasetRepo,
    required List<ResumoPico> picosBaixados,
  }) async {
    final croquisCatalogo =
        await datasetRepo.repositorioCatalogo.listarCroquis();
    final entidadesCatalogo =
        await datasetRepo.repositorioCatalogo.listarEntidadesDetalhadas();

    final agregados = <ItemResultadoBuscaDominio>[];
    final idsProcessados = <String>{};
    final idsBaixados = picosBaixados
        .map((p) => p.id)
        .where((id) => id.isNotEmpty)
        .toSet();
    final idsIndice =
        (datasetRepo.indiceData.value?.croquis ?? const <ResumoCroqui>[])
            .map((c) => c.id)
            .where((id) => id.isNotEmpty)
            .toSet();
    final idsPermitidos = <String>{
      ...idsIndice,
      ...idsBaixados,
      ...(datasetRepo.activeDataset.value?.availablePicos ??
              const <ResumoPico>[])
          .map((p) => p.id)
          .where((id) => id.isNotEmpty),
      ...datasetRepo.gerenciadorSessaoOnline.croquisEmMemoria.keys,
    };
    final restringirAoIndice = idsIndice.isNotEmpty;

    for (final croquiCat in croquisCatalogo) {
      if (restringirAoIndice && !idsPermitidos.contains(croquiCat.idSlug)) {
        continue;
      }
      idsProcessados.add(croquiCat.idSlug);
      final baixado = idsBaixados.contains(croquiCat.idSlug);
      final partesLocal = [
        if ((croquiCat.cidade ?? '').isNotEmpty) croquiCat.cidade!,
        if ((croquiCat.estado ?? '').isNotEmpty) croquiCat.estado!,
      ];
      final localStr = partesLocal.join(', ');
      final rotuloPico = t.comum.pico;
      final rotuloOffline = t.comum.salvoOffline;
      final subtitulo = baixado
          ? (localStr.isNotEmpty
                ? '$rotuloPico • $localStr • $rotuloOffline'
                : '$rotuloPico • $rotuloOffline')
          : (localStr.isNotEmpty ? '$rotuloPico • $localStr' : rotuloPico);

      agregados.add(
        ItemResultadoBuscaDominio(
          titulo: croquiCat.nome,
          subtitulo: subtitulo,
          tipoIcone: baixado
              ? TipoIconeBuscaGlobal.picoOffline
              : TipoIconeBuscaGlobal.picoCatalogo,
          estaBaixado: baixado,
          ehPico: true,
          categoriaFiltro: 'Picos',
          itemOriginal: croquiCat,
          uidDestino: croquiCat.croquiUid,
          idSlug: croquiCat.idSlug,
        ),
      );
    }

    for (final ent in entidadesCatalogo) {
      if (restringirAoIndice && !idsPermitidos.contains(ent.idSlug)) {
        continue;
      }
      final baixado = idsBaixados.contains(ent.idSlug);
      if (ent.tipo == 'grupo') {
        agregados.add(
          ItemResultadoBuscaDominio(
            titulo: ent.nome,
            subtitulo: '${t.comum.grupo} • ${ent.picoNome}',
            tipoIcone: TipoIconeBuscaGlobal.setorOuGrupo,
            estaBaixado: baixado,
            categoriaFiltro: 'Setores',
            itemOriginal: ent,
            uidDestino: ent.uid,
            idSlug: ent.idSlug,
          ),
        );
      } else if (ent.tipo == 'setor') {
        final temGrupo =
            ent.grupoNome != null && ent.grupoNome!.trim().isNotEmpty;
        final subtitulo = temGrupo
            ? '${t.comum.setor} (${t.comum.grupo}: ${ent.grupoNome}) • ${ent.picoNome}'
            : '${t.comum.setor} • ${ent.picoNome}';
        agregados.add(
          ItemResultadoBuscaDominio(
            titulo: ent.nome,
            subtitulo: subtitulo,
            tipoIcone: TipoIconeBuscaGlobal.setorOuGrupo,
            estaBaixado: baixado,
            categoriaFiltro: 'Setores',
            itemOriginal: ent,
            uidDestino: ent.uid,
            idSlug: ent.idSlug,
          ),
        );
      } else if (ent.tipo == 'escalada') {
        _adicionarEscaladaCatalogo(agregados, ent, baixado);
      }
    }

    for (final crag in picosBaixados) {
      if (crag.id.isEmpty || idsProcessados.contains(crag.id)) continue;
      idsProcessados.add(crag.id);
      agregados.add(_criarResultadoResumoPico(crag, estaBaixado: true));
    }

    for (final entry
        in datasetRepo.gerenciadorSessaoOnline.croquisEmMemoria.entries) {
      final cragId = entry.key;
      final croqui = entry.value;
      if (idsProcessados.contains(cragId) || croqui.picos.isEmpty) continue;
      idsProcessados.add(cragId);
      _adicionarCroquiProtobuf(
        agregados,
        croqui,
        cragId,
        estaBaixado: idsBaixados.contains(cragId),
      );
    }

    final disponiveis =
        datasetRepo.activeDataset.value?.availablePicos ?? const <ResumoPico>[];
    for (final crag in disponiveis) {
      if (crag.id.isEmpty || idsProcessados.contains(crag.id)) continue;
      idsProcessados.add(crag.id);
      agregados.add(_criarResultadoResumoPico(crag, estaBaixado: false));
    }

    return agregados;
  }

  static ItemResultadoBuscaDominio _criarResultadoResumoPico(
    ResumoPico crag, {
    required bool estaBaixado,
  }) {
    final partes = [
      t.comum.pico,
      if (crag.local.isNotEmpty) crag.local,
      estaBaixado ? t.comum.salvoOffline : t.comum.catalogo,
    ];
    return ItemResultadoBuscaDominio(
      titulo: crag.nome,
      subtitulo: partes.join(' • '),
      tipoIcone: estaBaixado
          ? TipoIconeBuscaGlobal.picoOffline
          : TipoIconeBuscaGlobal.picoCatalogo,
      estaBaixado: estaBaixado,
      ehPico: true,
      categoriaFiltro: 'Picos',
      itemOriginal: crag,
    );
  }

  static void _adicionarEscaladaCatalogo(
    List<ItemResultadoBuscaDominio> lista,
    ItemCatalogoBusca ent,
    bool baixado,
  ) {
    var rotuloTipo = t.modalidades.esportiva;
    var categoriaFiltro = 'Esportivas';
    var icone = TipoIconeBuscaGlobal.escaladaPadrao;

    switch (ent.escaladaTipo) {
      case 'tradicional':
        rotuloTipo = t.modalidades.movel;
        categoriaFiltro = 'Móveis';
      case 'boulder':
        rotuloTipo = t.modalidades.boulder;
        categoriaFiltro = 'Boulders';
        icone = TipoIconeBuscaGlobal.boulder;
      case 'highline':
        rotuloTipo = t.modalidades.highline;
        categoriaFiltro = 'Highlines';
        icone = TipoIconeBuscaGlobal.highline;
      case 'multienfiada':
        rotuloTipo = t.modalidades.multienfiada;
        categoriaFiltro = 'Outros';
    }

    final grauBruto = (ent.escaladaGrau ?? '').trim();
    final grauFormatado = grauBruto.isEmpty
        ? ''
        : ((grauBruto.startsWith('V') || grauBruto.endsWith('m'))
              ? grauBruto
              : formatGradeString(grauBruto));
    final grauDisplay = grauFormatado.isNotEmpty ? ' | $grauFormatado' : '';
    final partesContexto = [
      if ((ent.setorNome ?? '').isNotEmpty) ent.setorNome!,
      ent.picoNome,
    ];

    lista.add(
      ItemResultadoBuscaDominio(
        titulo: ent.nome,
        subtitulo: '$rotuloTipo$grauDisplay • ${partesContexto.join(' • ')}',
        tipoIcone: icone,
        estaBaixado: baixado,
        categoriaFiltro: categoriaFiltro,
        itemOriginal: ent,
        uidDestino: ent.uid,
        idSlug: ent.idSlug,
        ehEscalada: true,
      ),
    );
  }

  static void _adicionarCroquiProtobuf(
    List<ItemResultadoBuscaDominio> agregados,
    Croqui croqui,
    String cragId, {
    required bool estaBaixado,
  }) {
    final pico = croqui.picos.first;
    final picoSub = pico.estado.isNotEmpty
        ? '${t.comum.pico} • ${pico.estado}'
        : t.comum.pico;
    agregados.add(
      ItemResultadoBuscaDominio(
        titulo: pico.nome,
        subtitulo: picoSub,
        tipoIcone: TipoIconeBuscaGlobal.picoOffline,
        estaBaixado: estaBaixado,
        ehPico: true,
        categoriaFiltro: 'Picos',
        itemOriginal: pico,
        uidDestino: croqui.uid,
        idSlug: cragId,
      ),
    );

    for (final sg in pico.setoresOuGrupos) {
      if (sg.whichTipo() == SetorOuGrupo_Tipo.setor && sg.setor.hasConteudo()) {
        _adicionarSetorProtobuf(
          agregados,
          sg.setor.conteudo,
          cragId: cragId,
          picoNome: pico.nome,
          grupoNome: null,
          estaBaixado: estaBaixado,
        );
      } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
          sg.grupo.hasConteudo()) {
        final grupo = sg.grupo.conteudo;
        for (final arqSetor in grupo.setores) {
          if (arqSetor.hasConteudo()) {
            _adicionarSetorProtobuf(
              agregados,
              arqSetor.conteudo,
              cragId: cragId,
              picoNome: pico.nome,
              grupoNome: grupo.nome,
              estaBaixado: estaBaixado,
            );
          }
        }
      }
    }
  }

  static void _adicionarSetorProtobuf(
    List<ItemResultadoBuscaDominio> agregados,
    Setor setor, {
    required String cragId,
    required String picoNome,
    required String? grupoNome,
    required bool estaBaixado,
  }) {
    final subtitulo = (grupoNome != null && grupoNome.isNotEmpty)
        ? '${t.comum.setor} (${t.comum.grupo}: $grupoNome) • $picoNome'
        : '${t.comum.setor} • $picoNome';
    agregados.add(
      ItemResultadoBuscaDominio(
        titulo: setor.nome,
        subtitulo: subtitulo,
        tipoIcone: TipoIconeBuscaGlobal.setorOuGrupo,
        estaBaixado: estaBaixado,
        categoriaFiltro: 'Setores',
        itemOriginal: setor,
        uidDestino: setor.uid,
        idSlug: cragId,
      ),
    );

    for (final escalada in setor.escaladas) {
      var tipoStr = getModalidadeEscalada(escalada);
      var categoriaFiltro = 'Esportivas';
      var icone = TipoIconeBuscaGlobal.escaladaPadrao;
      switch (escalada.whichTipo()) {
        case Escalada_Tipo.viaMovel:
          categoriaFiltro = 'Móveis';
        case Escalada_Tipo.boulder:
          icone = TipoIconeBuscaGlobal.boulder;
          categoriaFiltro = 'Boulders';
        case Escalada_Tipo.highline:
          icone = TipoIconeBuscaGlobal.highline;
          categoriaFiltro = 'Highlines';
        case Escalada_Tipo.notSet:
          tipoStr = t.modalidades.outro;
          categoriaFiltro = 'Outros';
        default:
          break;
      }
      final grauStr = getGrauString(escalada);
      final grauDisplay = grauStr.isNotEmpty ? ' | $grauStr' : '';
      agregados.add(
        ItemResultadoBuscaDominio(
          titulo: getEscaladaNome(escalada),
          subtitulo: '$tipoStr$grauDisplay • ${setor.nome} • $picoNome',
          tipoIcone: icone,
          estaBaixado: estaBaixado,
          categoriaFiltro: categoriaFiltro,
          itemOriginal: escalada,
          uidDestino: escalada.uid,
          idSlug: cragId,
          ehEscalada: true,
        ),
      );
    }
  }
}
