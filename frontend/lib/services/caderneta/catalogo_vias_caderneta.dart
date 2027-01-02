// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/filtro_caderneta.dart';
import '../../utils/formatador_escalada.dart' as formatador_escalada;
import '../../utils/gerador_uid.dart';
import '../comunidade/repositorio_interacoes_via.dart';
import '../firebase/app_logger.dart';
import '../repositorio_dataset.dart';
import 'repositorio_caderneta.dart';

class _DadosEscaladaCatalogo {
  final String nome;
  final String? grau;
  final String? croquiUid;
  final String? picoId;
  final String? nomePico;
  final String? nomeSetor;

  const _DadosEscaladaCatalogo({
    required this.nome,
    required this.grau,
    required this.croquiUid,
    this.picoId,
    this.nomePico,
    this.nomeSetor,
  });

  bool equivalenteA(_DadosEscaladaCatalogo outro) =>
      nome == outro.nome &&
      grau == outro.grau &&
      croquiUid == outro.croquiUid &&
      picoId == outro.picoId &&
      nomePico == outro.nomePico &&
      nomeSetor == outro.nomeSetor;
}

/// Ponte reativa entre a [RepositorioCaderneta] e o catálogo local de escaladas.
///
/// Hidrata assincronamente nomes de vias, graduações normalizadas para a pirâmide
/// esportiva e contagem de picos distintos a partir do `catalogo.db` ([RepositorioCatalogo]),
/// utilizando os croquis carregados em memória no [DatasetRepository] como fallback
/// síncrono imediato para funcionamento offline e em sessões online sob demanda.
class CatalogoViasCaderneta extends ChangeNotifier {
  final RepositorioCaderneta _repositorioCaderneta;
  final RepositorioInteracoesVia? _repositorioInteracoes;
  final DatasetRepository? _datasetRepo;
  final RepositorioCatalogo? _catalogo;

  final Map<String, _DadosEscaladaCatalogo> _cacheCatalogo = {};
  int? _versaoCatalogoHidratada;
  Future<void>? _atualizacaoEmVoo;
  bool _reexecutarAposVoo = false;
  bool _descartado = false;

  /// Cria o índice reativo de vias e inicia a escuta da caderneta, alertas e catálogo local.
  CatalogoViasCaderneta({
    required RepositorioCaderneta repositorioCaderneta,
    RepositorioInteracoesVia? repositorioInteracoes,
    RepositorioCatalogo? repositorioCatalogo,
    DatasetRepository? datasetRepo,
  }) : _repositorioCaderneta = repositorioCaderneta,
       _repositorioInteracoes = repositorioInteracoes,
       _datasetRepo = datasetRepo,
       _catalogo = repositorioCatalogo ?? datasetRepo?.repositorioCatalogo {
    _repositorioCaderneta.cadenasNotifier.addListener(_aoMudarFonteDeDados);
    _repositorioInteracoes?.alteracoesListenable.addListener(
      _aoMudarFonteDeDados,
    );
    _catalogo?.versaoNotificador.addListener(_aoMudarFonteDeDados);
    _datasetRepo?.activeDataset.addListener(_aoMudarFonteDeDados);
    AppLogger.instance.supervisionar(
      atualizar(),
      '[CatalogoViasCaderneta] Falha ao hidratar vias do catálogo',
    );
  }

  /// Normaliza strings brutas de graduação vindas do catálogo SQLite ou de Protobufs
  /// delegando ao utilitário [formatador_escalada.normalizarGrauEscalada].
  static String? normalizarGrauEscalada(
    String? grauBruto, {
    String? tipoEscalada,
  }) => formatador_escalada.normalizarGrauEscalada(
    grauBruto,
    tipoEscalada: tipoEscalada,
  );

  void _aoMudarFonteDeDados() {
    if (_descartado) return;
    notifyListeners();
    AppLogger.instance.supervisionar(
      atualizar(),
      '[CatalogoViasCaderneta] Falha ao atualizar vias do catálogo',
    );
  }

  /// Sincroniza o cache em memória com os registros do SQLite (`catalogo.db`)
  /// para todos os `escaladaUid` presentes na caderneta do usuário, coalescendo chamadas concorrentes.
  Future<void> atualizar() {
    if (_catalogo == null || _descartado) return Future<void>.value();
    if (_atualizacaoEmVoo != null) {
      _reexecutarAposVoo = true;
      return _atualizacaoEmVoo!;
    }
    return _atualizacaoEmVoo = _executarCicloAtualizacao();
  }

  Future<void> _executarCicloAtualizacao() async {
    try {
      do {
        _reexecutarAposVoo = false;
        await _atualizarUmaPassada();
      } while (_reexecutarAposVoo && !_descartado);
    } finally {
      _atualizacaoEmVoo = null;
    }
  }

  Future<void> _atualizarUmaPassada() async {
    final catalogo = _catalogo;
    if (catalogo == null || _descartado) return;

    final versaoAtual = catalogo.versaoNotificador.value;
    final invalidarCache = _versaoCatalogoHidratada != versaoAtual;
    final proximoCache = invalidarCache
        ? <String, _DadosEscaladaCatalogo>{}
        : Map<String, _DadosEscaladaCatalogo>.from(_cacheCatalogo);

    final uidsDistintos = <String>{
      for (final c in _repositorioCaderneta.cadenasNotifier.value)
        if (c.escaladaUid.isNotEmpty) c.escaladaUid,
      for (final a
          in _repositorioInteracoes?.obterMeusAlertasContribuidos() ??
              const [])
        if (a.alerta.escaladaUid.isNotEmpty) a.alerta.escaladaUid,
    };

    var alterou = false;

    final uidsFaltantes = uidsDistintos
        .where((uid) => !proximoCache.containsKey(uid))
        .toList(growable: false);
    if (uidsFaltantes.isNotEmpty) {
      final itensPorUid = await catalogo.obterItensPorUids(uidsFaltantes);
      if (_descartado) return;
      for (final uid in uidsFaltantes) {
        final item = itensPorUid[uid];
        if (item == null) continue;
        final slugDireto = item.idSlug.trim();
        final picoId = slugDireto.isNotEmpty
            ? slugDireto
            : (item.croquiUid.isNotEmpty
                  ? (await catalogo.obterIdSlugPorUid(item.croquiUid))?.trim()
                  : null);
        if (_descartado) return;
        final croquiUidLimpo = item.croquiUid.trim();
        final novo = _DadosEscaladaCatalogo(
          nome: item.nome,
          grau: normalizarGrauEscalada(
            item.escaladaGrau,
            tipoEscalada: item.escaladaTipo,
          ),
          croquiUid: validarUid(croquiUidLimpo) ? croquiUidLimpo : null,
          picoId: _textoLimpoOuNulo(picoId),
          nomePico: _textoLimpoOuNulo(item.picoNome),
          nomeSetor: _textoLimpoOuNulo(item.setorNome),
        );
        final anterior = _cacheCatalogo[uid];
        if (anterior == null || !anterior.equivalenteA(novo)) {
          alterou = true;
        }
        proximoCache[uid] = novo;
      }
    }

    if (!alterou &&
        (_cacheCatalogo.length != proximoCache.length ||
            !_cacheCatalogo.keys.every(proximoCache.containsKey))) {
      alterou = true;
    }

    _cacheCatalogo
      ..clear()
      ..addAll(proximoCache);
    _versaoCatalogoHidratada = versaoAtual;

    if (alterou) {
      notifyListeners();
    }
  }

  _DadosEscaladaCatalogo? _buscarDadosEscalada(String escaladaUid) {
    return _cacheCatalogo[escaladaUid] ??
        _buscarEmCroquisCarregados(escaladaUid);
  }

  _DadosEscaladaCatalogo? _buscarEmCroquisCarregados(String escaladaUid) {
    final repo = _datasetRepo;
    if (repo == null) return null;

    final croquis = <Croqui>[
      ...repo.gerenciadorSessaoOnline.croquisEmMemoria.values,
      ...?repo.activeDataset.value?.croquisBaixados,
    ];

    final localizacao = formatador_escalada.localizarEscaladaPorUidEmCroquis(
      escaladaUid,
      croquis,
    );
    if (localizacao == null) return null;

    // Preserva exclusivamente o id_slug canônico (`croqui.id`), jamais o croquiUid NanoID 14c.
    final possuiSlugExplicito = croquis.any(
      (c) => c.id.isNotEmpty && c.id == localizacao.idCroqui,
    );
    final croquiUidLimpo = localizacao.croquiUid.trim();
    return _DadosEscaladaCatalogo(
      nome: formatador_escalada.obterNomeEscalada(localizacao.escalada),
      grau: normalizarGrauEscalada(
        formatador_escalada.obterTextoGrauEscalada(localizacao.escalada),
      ),
      croquiUid: validarUid(croquiUidLimpo) ? croquiUidLimpo : null,
      picoId: possuiSlugExplicito ? localizacao.idCroqui : null,
      nomePico: localizacao.picoNome,
      nomeSetor: _textoLimpoOuNulo(localizacao.setorNome),
    );
  }

  static String? _textoLimpoOuNulo(String? valor) {
    final limpo = valor?.trim();
    return (limpo != null && limpo.isNotEmpty) ? limpo : null;
  }

  /// Retorna o `pico_id` canônico (`id_slug`) da via [escaladaUid] a partir do cache
  /// local ou croquis carregados em memória, jamais devolvendo `croquiUid` NanoID 14c.
  String? obterPicoIdDaVia(String escaladaUid) =>
      _buscarDadosEscalada(escaladaUid)?.picoId;

  /// Resolve sob demanda o `pico_id` canônico (`id_slug`) de [escaladaUid], consultando
  /// o SQLite (`catalogo.db`) quando a via aparece apenas em *"Meus Alertas"* sem cadena local.
  Future<String?> resolverPicoIdDaVia(String escaladaUid) async {
    final sincrono = obterPicoIdDaVia(escaladaUid);
    if (sincrono != null && sincrono.isNotEmpty) return sincrono;
    final catalogo = _catalogo;
    if (catalogo == null) return null;
    final slug = (await catalogo.obterIdSlugPorUid(escaladaUid))?.trim();
    return (slug != null && slug.isNotEmpty) ? slug : null;
  }

  /// Retorna o nome legível da via ou bloco correspondente a [escaladaUid],
  /// ou `null` caso não conste no catálogo local nem nos croquis carregados.
  String? obterNomeDaVia(String escaladaUid) =>
      _buscarDadosEscalada(escaladaUid)?.nome;

  /// Retorna a graduação normalizada da via ou bloco correspondente a [escaladaUid],
  /// ou `null` quando indisponível ou pertencente à modalidade highline.
  String? obterGrauDaVia(String escaladaUid) =>
      _buscarDadosEscalada(escaladaUid)?.grau;

  /// Retorna o identificador universal estável (`croqui_uid` NanoID 14c) do croqui
  /// da via [escaladaUid], ou `null` caso indisponível ou não seja um NanoID válido.
  String? obterCroquiUidDaVia(String escaladaUid) =>
      _buscarDadosEscalada(escaladaUid)?.croquiUid;

  /// Retorna o nome legível do pico hospedeiro de [escaladaUid], ou `null` se ausente.
  String? obterNomePicoDaVia(String escaladaUid) =>
      _buscarDadosEscalada(escaladaUid)?.nomePico;

  /// Retorna o nome legível do setor imediato de [escaladaUid], ou `null` se ausente.
  String? obterNomeSetorDaVia(String escaladaUid) =>
      _buscarDadosEscalada(escaladaUid)?.nomeSetor;

  /// Retorna o pacote completo de metadados locais de [escaladaUid] para busca,
  /// filtragem e exportação CSV em uma única consulta de cache.
  MetadadosViaCaderneta? obterMetadadosDaVia(String escaladaUid) {
    final dados = _buscarDadosEscalada(escaladaUid);
    if (dados == null) return null;
    return MetadadosViaCaderneta(
      nomeVia: dados.nome,
      grauOficial: dados.grau,
      nomeSetor: dados.nomeSetor,
      nomePico: dados.nomePico,
      croquiUid: dados.croquiUid,
    );
  }

  /// Calcula a quantidade real de picos/croquis distintos presentes nas cadenas.
  ///
  /// Retorna `0` quando a caderneta está vazia e garante o mínimo de `1` quando
  /// existem cadenas cujo croqui ainda não foi indexado localmente.
  int obterTotalPicosDistintos() {
    final cadenas = _repositorioCaderneta.cadenasNotifier.value;
    if (cadenas.isEmpty) return 0;

    final croquisDistintos = <String>{};
    for (final cadena in cadenas) {
      final dados = _buscarDadosEscalada(cadena.escaladaUid);
      final chavePico = dados?.croquiUid ?? dados?.picoId;
      if (chavePico != null && chavePico.isNotEmpty) {
        croquisDistintos.add(chavePico);
      }
    }
    return croquisDistintos.isNotEmpty ? croquisDistintos.length : 1;
  }

  @override
  void dispose() {
    _descartado = true;
    _repositorioCaderneta.cadenasNotifier.removeListener(_aoMudarFonteDeDados);
    _repositorioInteracoes?.alteracoesListenable.removeListener(
      _aoMudarFonteDeDados,
    );
    _catalogo?.versaoNotificador.removeListener(_aoMudarFonteDeDados);
    _datasetRepo?.activeDataset.removeListener(_aoMudarFonteDeDados);
    super.dispose();
  }
}
