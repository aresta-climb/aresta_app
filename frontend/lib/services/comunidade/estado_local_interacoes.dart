// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../data/modelos/interacao_via.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../../data/modelos/tipo_ascensao.dart';
import '../../utils/calculadora_delta_grau.dart';
import 'projetor_comunidade_borda.dart';

/// Armazena em memória o estado projetado das vias consultadas, votos locais por autor
/// e metadados de grau retidos para re-projeção reativa quando a borda atualizar.
class EstadoLocalInteracoes {
  final Map<String, DadosComunidadeVia> _dadosPorEscalada = {};
  final Map<String, Map<String, ({int? deltaGrau, int? grauSugerido})>>
  _votosLocaisPorAutor = {};
  final Map<String, ({String picoId, int? codigoGrauOficial, bool ehBoulder})>
  _metadadosEscaladasConsultadas = {};
  final ValueNotifier<int> _versaoNotifier = ValueNotifier<int>(0);

  /// Notificador reativo incrementado a cada mutação observável do estado comunitário.
  ValueListenable<int> get alteracoesListenable => _versaoNotifier;

  /// Indica se não há nenhuma escalada registrada para re-projeção reativa.
  bool get semConsultasRegistradas => _metadadosEscaladasConsultadas.isEmpty;

  /// Conjunto das chaves de escaladas já hidratadas em memória.
  Set<String> get escaladasComEstadoEmMemoria =>
      _dadosPorEscalada.keys.toSet();

  /// Retorna `true` se [uidVia] já possui [DadosComunidadeVia] hidratados em memória.
  bool possuiDadosEmMemoria(String uidVia) =>
      _dadosPorEscalada.containsKey(uidVia);

  /// Retorna os dados comunitários em memória de [escaladaUid] ou agregado vazio.
  DadosComunidadeVia obterDadosEscalada(String escaladaUid) =>
      _dadosPorEscalada[escaladaUid] ?? const DadosComunidadeVia.vazio();

  /// Retorna o delta de voto (`-2..+2`) registrado localmente para [autorIdPublico] em [escaladaUid].
  int? obterDeltaVotoUsuario(String escaladaUid, String autorIdPublico) =>
      _votosLocaisPorAutor[escaladaUid.trim()]?[autorIdPublico]?.deltaGrau;

  /// Registra os metadados de [uidVia] consultada em [picoId] para futuras re-projeções reativas.
  void registrarConsultaEscalada({
    required String uidVia,
    required String picoId,
    required int? codigoGrauOficial,
    required bool ehBoulder,
  }) {
    _metadadosEscaladasConsultadas[uidVia] = (
      picoId: picoId,
      codigoGrauOficial: codigoGrauOficial,
      ehBoulder: ehBoulder,
    );
  }

  /// Registra um lote de escaladas de [picoId] preservando metadados de grau já conhecidos
  /// e devolve o mapa consolidado de [MetadadosGrauEscalada] para a consulta.
  Map<String, MetadadosGrauEscalada> registrarConsultaLote({
    required String picoId,
    required Set<String> uidsValidos,
  }) {
    for (final uid in uidsValidos) {
      _metadadosEscaladasConsultadas.putIfAbsent(
        uid,
        () => (picoId: picoId, codigoGrauOficial: null, ehBoulder: false),
      );
    }
    return <String, MetadadosGrauEscalada>{
      for (final uid in uidsValidos)
        uid: (
          codigoGrauOficial:
              _metadadosEscaladasConsultadas[uid]?.codigoGrauOficial,
          ehBoulder: _metadadosEscaladasConsultadas[uid]?.ehBoulder ?? false,
        ),
    };
  }

  /// Agrupa todas as escaladas já consultadas por `picoId` junto aos seus metadados de grau.
  ({
    Map<String, List<String>> porPico,
    Map<String, MetadadosGrauEscalada> metadadosGrau,
  }) agruparConsultasPorPico() {
    final porPico = <String, List<String>>{};
    final metadadosGrau = <String, MetadadosGrauEscalada>{};
    for (final entry in _metadadosEscaladasConsultadas.entries) {
      porPico
          .putIfAbsent(entry.value.picoId, () => <String>[])
          .add(entry.key);
      metadadosGrau[entry.key] = (
        codigoGrauOficial: entry.value.codigoGrauOficial,
        ehBoulder: entry.value.ehBoulder,
      );
    }
    return (porPico: porPico, metadadosGrau: metadadosGrau);
  }

  /// Substitui os dados comunitários de [uidVia] em memória.
  void definirDadosEscalada(String uidVia, DadosComunidadeVia dados) {
    _dadosPorEscalada[uidVia] = dados;
  }

  /// Aplica uma projeção consolidada de [uidVia] e notifica os ouvintes.
  void aplicarProjecaoEscalada(String uidVia, ResultadoSyncEscalada resultado) {
    _votosLocaisPorAutor[uidVia] = resultado.votosPorAutor;
    _dadosPorEscalada[uidVia] = resultado.dados;
    notificarAlteracao();
  }

  /// Aplica múltiplas projeções em lote sem disparar notificações intermediárias.
  bool aplicarProjecoesEmLote(Map<String, ResultadoSyncEscalada> atualizados) {
    if (atualizados.isEmpty) return false;
    for (final entry in atualizados.entries) {
      _dadosPorEscalada[entry.key] = entry.value.dados;
      _votosLocaisPorAutor[entry.key] = entry.value.votosPorAutor;
    }
    return true;
  }

  /// Aplica otimistamente um voto de grau e/ou comentário público em memória para [uidVia].
  ({
    bool houveAlteracao,
    int? codigoGrauEfetivo,
    ComentarioComunidadeVia? novoComentario,
  }) aplicarAvaliacaoAscensaoLocal({
    required String uidVia,
    required PerfilEscalador perfil,
    required bool registrarVoto,
    int? deltaGrau,
    int? codigoGrauOficial,
    int? grauSugerido,
    bool ehBoulder = false,
    TipoAscensao? estiloAscensao,
    String? comentarioPublico,
  }) {
    final atual = obterDadosEscalada(uidVia);
    int? codEfetivo;
    var novoConsenso = atual.consensoGrau;
    if (registrarVoto && deltaGrau != null) {
      codEfetivo =
          grauSugerido ??
          deslocarCodigoGrau(
            codigoGrauOficial,
            deltaGrau,
            ehBoulder: ehBoulder,
          );
      final votos =
          Map<String, ({int? deltaGrau, int? grauSugerido})>.from(
              _votosLocaisPorAutor[uidVia] ?? const {},
            )
            ..[perfil.autorIdPublico] = (
              deltaGrau: deltaGrau,
              grauSugerido: codEfetivo,
            );
      _votosLocaisPorAutor[uidVia] = votos;
      novoConsenso = consolidarConsensoDeVotos(
        votos: votos.values.toList(growable: false),
        codigoGrauOficial: codigoGrauOficial,
        ehBoulder: ehBoulder,
      );
    }

    final comentarios = List<ComentarioComunidadeVia>.from(atual.comentarios);
    final textoLimpo = comentarioPublico?.trim();
    ComentarioComunidadeVia? novoComentario;
    if (textoLimpo != null && textoLimpo.isNotEmpty) {
      novoComentario = ComentarioComunidadeVia(
        uid: const Uuid().v4(),
        autorIdPublico: perfil.autorIdPublico,
        autorNomePublico: perfil.autorNomePublico,
        autorAvatarUrl: perfil.fotoUrl,
        criadoEm: DateTime.now().toUtc(),
        estiloAscensao: estiloAscensao,
        texto: textoLimpo,
      );
      comentarios.insert(0, novoComentario);
    }
    if (!registrarVoto && novoComentario == null) {
      return (
        houveAlteracao: false,
        codigoGrauEfetivo: null,
        novoComentario: null,
      );
    }

    _dadosPorEscalada[uidVia] = atual.copyWith(
      consensoGrau: novoConsenso,
      comentarios: List.unmodifiable(comentarios),
    );
    notificarAlteracao();
    return (
      houveAlteracao: true,
      codigoGrauEfetivo: codEfetivo,
      novoComentario: novoComentario,
    );
  }

  /// Incrementa o contador reativo de alterações.
  void notificarAlteracao() => _versaoNotifier.value++;

  /// Limpa integralmente todos os caches e metadados em memória da conta.
  void limpar() {
    _dadosPorEscalada.clear();
    _votosLocaisPorAutor.clear();
    _metadadosEscaladasConsultadas.clear();
  }
}
