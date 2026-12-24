// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/utils/calculadora_delta_grau.dart';
import 'package:uuid/uuid.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [RepositorioInteracoesVia].
///
/// Permite semear consensos de grau, comentários comunitários e alertas ativos de segurança,
/// além de exercitar edições/exclusões do autor e simular falhas determinísticas sem mocks.
class RepositorioInteracoesViaFake implements RepositorioInteracoesVia {
  final Map<String, DadosComunidadeVia> _dados = {};
  final Map<String, int> _votosUsuario = {};
  final List<AlertaContribuidoCaderneta> _meusAlertas = [];
  final ValueNotifier<int> _versao = ValueNotifier<int>(0);

  /// Lista de `escaladaUid` sincronizados via [sincronizarEscalada] ou [sincronizarEscaladasEmLote].
  final List<String> escaladasSincronizadas = [];

  /// Lista de `picoId` recebidos nas chamadas de sincronização e escrita.
  final List<String> picosRecebidos = [];

  /// Indica se o usuário simulado está autenticado para votar e interagir com alertas.
  bool autenticadoSimulado = true;

  /// Identificador NanoID 14c do perfil simulado atual.
  String autorIdSimulado = 'c3Lk9P1x4Vw8Mn';

  /// Quantidade de sincronizações de alertas da Caderneta disparadas.
  int sincronizacoesMeusAlertas = 0;

  /// Quando preenchido, faz com que operações mutáveis e de sincronização lancem este erro.
  Object? erroSimulado;

  @override
  ValueListenable<int> get alteracoesListenable => _versao;

  @override
  bool get usuarioEstaAutenticado => autenticadoSimulado;

  @override
  String get autorIdPublicoAtual => autorIdSimulado;

  @override
  int? obterDeltaVotoUsuario(String escaladaUid) => _votosUsuario[escaladaUid];

  /// Semeia de forma síncrona e determinística o estado comunitário de [escaladaUid].
  void semearDados(String escaladaUid, DadosComunidadeVia dados) {
    _dados[escaladaUid] = dados;
    _versao.value++;
  }

  /// Semeia a lista de alertas criados ou confirmados pelo usuário na Caderneta.
  void semearMeusAlertas(Iterable<AlertaContribuidoCaderneta> itens) {
    _meusAlertas
      ..clear()
      ..addAll(itens);
    _versao.value++;
  }

  @override
  List<AlertaContribuidoCaderneta> obterMeusAlertasContribuidos() =>
      List.unmodifiable(_meusAlertas);

  @override
  Future<void> sincronizarMeusAlertasContribuidos() async {
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    sincronizacoesMeusAlertas++;
  }

  @override
  DadosComunidadeVia obterDadosEscalada(String escaladaUid) {
    return _dados[escaladaUid] ?? const DadosComunidadeVia.vazio();
  }

  @override
  Future<void> sincronizarEscalada(
    String escaladaUid, {
    required String picoId,
    int? codigoGrauOficial,
    bool ehBoulder = false,
  }) async {
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    picosRecebidos.add(picoId);
    escaladasSincronizadas.add(escaladaUid);
  }

  @override
  Future<void> sincronizarEscaladasEmLote(
    Iterable<String> escaladaUids, {
    required String picoId,
  }) async {
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    picosRecebidos.add(picoId);
    escaladasSincronizadas.addAll(escaladaUids);
  }

  @override
  Future<void> registrarAvaliacaoAscensao({
    required String picoId,
    required String escaladaUid,
    int? deltaGrau,
    int? codigoGrauOficial,
    int? grauSugerido,
    bool ehBoulder = false,
    TipoAscensao? estiloAscensao,
    String? comentarioPublico,
  }) async {
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    picosRecebidos.add(picoId);
    final atual = obterDadosEscalada(escaladaUid);
    final registrarVoto =
        deltaGrau != null && (estiloAscensao == null || estiloAscensao.isCadena);
    ConsensoGrauVia novoConsenso = atual.consensoGrau;

    if (registrarVoto) {
      final dist = Map<int, int>.from(atual.consensoGrau.distribuicaoDeltas);
      final votoAnterior = _votosUsuario[escaladaUid];
      if (votoAnterior != null && (dist[votoAnterior] ?? 0) > 0) {
        dist[votoAnterior] = dist[votoAnterior]! - 1;
      }
      dist[deltaGrau] = (dist[deltaGrau] ?? 0) + 1;
      _votosUsuario[escaladaUid] = deltaGrau;
      final total = votoAnterior != null
          ? atual.consensoGrau.totalVotos
          : atual.consensoGrau.totalVotos + 1;
      final codEfetivo =
          grauSugerido ??
          deslocarCodigoGrau(codigoGrauOficial, deltaGrau, ehBoulder: ehBoulder);
      final textoGrau =
          formatarGrauPorCodigo(codEfetivo, ehBoulder: ehBoulder) ??
          atual.consensoGrau.grauSugerido ??
          '—';
      novoConsenso = ConsensoGrauVia(
        grauSugerido: textoGrau,
        totalVotos: total,
        distribuicaoDeltas: Map.unmodifiable(dist),
      );
    }

    final comentarios = List<ComentarioComunidadeVia>.from(atual.comentarios);
    final comentarioLimpo = comentarioPublico?.trim();
    if (comentarioLimpo != null && comentarioLimpo.isNotEmpty) {
      comentarios.insert(
        0,
        ComentarioComunidadeVia(
          uid: const Uuid().v4(),
          autorIdPublico: autorIdSimulado,
          autorNomePublico: 'Escalador Teste',
          criadoEm: DateTime.now().toUtc(),
          estiloAscensao: estiloAscensao,
          texto: comentarioLimpo,
        ),
      );
    }

    if (!registrarVoto && (comentarioLimpo == null || comentarioLimpo.isEmpty)) {
      return;
    }

    _dados[escaladaUid] = atual.copyWith(
      consensoGrau: novoConsenso,
      comentarios: List.unmodifiable(comentarios),
    );
    _versao.value++;
  }

  @override
  Future<void> editarComentario({
    required String picoId,
    required String escaladaUid,
    required String comentarioUid,
    required String novoTexto,
  }) async {
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    picosRecebidos.add(picoId);
    _dados[escaladaUid] = obterDadosEscalada(escaladaUid).comComentarioEditado(
      comentarioUid: comentarioUid,
      autorIdPublico: autorIdSimulado,
      novoTexto: novoTexto,
    );
    _versao.value++;
  }

  @override
  Future<void> excluirComentario({
    required String picoId,
    required String escaladaUid,
    required String comentarioUid,
  }) async {
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    picosRecebidos.add(picoId);
    _dados[escaladaUid] = obterDadosEscalada(escaladaUid).semComentarioDoAutor(
      comentarioUid: comentarioUid,
      autorIdPublico: autorIdSimulado,
    );
    _versao.value++;
  }

  @override
  Future<AlertaSegurancaVia> reportarAlerta({
    required String picoId,
    required String escaladaUid,
    required CategoriaAlertaSeguranca categoria,
    String? detalhe,
  }) async {
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    picosRecebidos.add(picoId);
    final atual = obterDadosEscalada(escaladaUid);
    final novo = AlertaSegurancaVia.criar(
      escaladaUid: escaladaUid,
      picoId: picoId,
      categoria: categoria,
      detalhe: detalhe,
      autorIdPublico: autorIdSimulado,
      autorNomePublico: 'Escalador Teste',
    );
    _dados[escaladaUid] = atual.copyWith(
      alertasAtivos: List.unmodifiable([novo, ...atual.alertasAtivos]),
    );
    _meusAlertas.insert(
      0,
      AlertaContribuidoCaderneta(
        alerta: novo,
        papel: PapelContribuicaoAlerta.criadoPorMim,
        ativo: true,
        ultimaInteracaoEm: novo.criadoEm,
      ),
    );
    _versao.value++;
    return novo;
  }

  @override
  Future<AlertaSegurancaVia> editarAlerta({
    required String picoId,
    required String escaladaUid,
    required String alertaUid,
    required CategoriaAlertaSeguranca novaCategoria,
    String? detalhe,
  }) async {
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    picosRecebidos.add(picoId);
    if (!_dados.containsKey(escaladaUid)) {
      final idxMeu = _meusAlertas.indexWhere((m) => m.alerta.uid == alertaUid);
      if (idxMeu >= 0) {
        _dados[escaladaUid] = DadosComunidadeVia(
          alertasAtivos: [_meusAlertas[idxMeu].alerta],
        );
      }
    }
    final (atualizados, alertaEditado) = obterDadosEscalada(escaladaUid)
        .comAlertaEditado(
          alertaUid: alertaUid,
          autorIdPublico: autorIdSimulado,
          novaCategoria: novaCategoria,
          detalhe: detalhe,
        );
    _dados[escaladaUid] = atualizados;
    final idxMeu = _meusAlertas.indexWhere((m) => m.alerta.uid == alertaUid);
    if (idxMeu >= 0) {
      _meusAlertas[idxMeu] = AlertaContribuidoCaderneta(
        alerta: alertaEditado,
        papel: _meusAlertas[idxMeu].papel,
        ativo: _meusAlertas[idxMeu].ativo,
        ultimaInteracaoEm: DateTime.now().toUtc(),
      );
    }
    _versao.value++;
    return alertaEditado;
  }

  @override
  Future<void> excluirAlerta({
    required String picoId,
    required String escaladaUid,
    required String alertaUid,
  }) async {
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    picosRecebidos.add(picoId);
    if (!_dados.containsKey(escaladaUid)) {
      final idxMeu = _meusAlertas.indexWhere((m) => m.alerta.uid == alertaUid);
      if (idxMeu >= 0) {
        _dados[escaladaUid] = DadosComunidadeVia(
          alertasAtivos: [_meusAlertas[idxMeu].alerta],
        );
      }
    }
    _dados[escaladaUid] = obterDadosEscalada(escaladaUid).semAlertaDoAutor(
      alertaUid: alertaUid,
      autorIdPublico: autorIdSimulado,
    );
    _meusAlertas.removeWhere((m) => m.alerta.uid == alertaUid);
    _versao.value++;
  }

  @override
  Future<void> confirmarAlerta({
    required String picoId,
    required String escaladaUid,
    required String alertaUid,
    required bool aindaEstaLa,
  }) async {
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    picosRecebidos.add(picoId);
    final atual = obterDadosEscalada(escaladaUid);
    final lista = List<AlertaSegurancaVia>.from(atual.alertasAtivos);
    final idx = lista.indexWhere((a) => a.uid == alertaUid);
    if (idx >= 0) {
      if (aindaEstaLa) {
        final existente = lista[idx];
        if (existente.jaConfirmadoPor(autorIdSimulado)) return;
        final atualizado = existente.copyWith(
          confirmacoesAtivas: existente.confirmacoesAtivas + 1,
          confirmadoresUids: {...existente.confirmadoresUids, autorIdSimulado},
        );
        lista[idx] = atualizado;
        _meusAlertas.insert(
          0,
          AlertaContribuidoCaderneta(
            alerta: atualizado,
            papel: PapelContribuicaoAlerta.confirmadoPorMim,
            ativo: true,
            ultimaInteracaoEm: DateTime.now().toUtc(),
          ),
        );
      } else {
        final removido = lista.removeAt(idx);
        final idxMeu = _meusAlertas.indexWhere(
          (m) => m.alerta.uid == removido.uid,
        );
        if (idxMeu >= 0) {
          _meusAlertas[idxMeu] = AlertaContribuidoCaderneta(
            alerta: removido,
            papel: _meusAlertas[idxMeu].papel,
            ativo: false,
            ultimaInteracaoEm: DateTime.now().toUtc(),
          );
        }
      }
      _dados[escaladaUid] = atual.copyWith(
        alertasAtivos: List.unmodifiable(lista),
      );
      _versao.value++;
    }
  }

  @override
  Future<void> limparDadosContaLocal() async {
    _dados.clear();
    _votosUsuario.clear();
    _meusAlertas.clear();
    _versao.value++;
  }
}
