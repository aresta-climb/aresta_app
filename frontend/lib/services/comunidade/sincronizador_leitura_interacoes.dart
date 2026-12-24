// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../../data/modelos/item_fila_interacao.dart';
import '../../data/modelos/interacao_via.dart';
import '../../data/modelos/mutacao_fila_interacao.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../../utils/gerador_uid.dart';
import '../autenticacao/servico_autenticacao.dart';
import '../caderneta/repositorio_caderneta.dart';
import '../firebase/app_logger.dart';
import '../http/sync_dinamico_service.dart';
import 'armazenamento_fila_interacoes.dart';
import 'cliente_interacoes_comunidade_supabase.dart';
import 'despachante_fila_interacoes.dart';
import 'projetor_comunidade_borda.dart';

export 'projetor_comunidade_borda.dart'
    show MetadadosGrauEscalada, ResultadoSyncEscalada;

/// Coordena a leitura pública 100% em borda ([LeitorComunidadeDinamica]) e a
/// sincronização autenticada de *"Meus Alertas"* no Supabase, projetando a precedência
/// estrutural `outbox > overlayOtimista > base ComunidadePico` imune a *clock skew*.
class SincronizadorLeituraInteracoes {
  final ArmazenamentoFilaInteracoes _armazenamentoFila;
  final DespachanteFilaInteracoes _despachante;
  final RepositorioCaderneta _repositorioCaderneta;
  final ServicoAutenticacao _servicoAutenticacao;

  /// Cria uma instância de [SincronizadorLeituraInteracoes].
  SincronizadorLeituraInteracoes({
    required ArmazenamentoFilaInteracoes armazenamentoFila,
    required DespachanteFilaInteracoes despachante,
    required RepositorioCaderneta repositorioCaderneta,
    required ServicoAutenticacao servicoAutenticacao,
  }) : _armazenamentoFila = armazenamentoFila,
       _despachante = despachante,
       _repositorioCaderneta = repositorioCaderneta,
       _servicoAutenticacao = servicoAutenticacao;

  /// Sincroniza via JWT autenticado os alertas criados ou confirmados pelo titular,
  /// abortando sem rede quando desautenticado ou em carência de exclusão e hidratando
  /// alertas criados por terceiros (confirmados `+1` pelo usuário) a partir da borda R2.
  Future<bool> sincronizarMeusAlertasContribuidos({
    required ClienteInteracoesComunidade cliente,
    LeitorComunidadeDinamica? leitorComunidade,
  }) async {
    var perfil = _repositorioCaderneta.obterPerfil();
    if (!perfil.estaAutenticado || perfil.estaEmCarenciaExclusao) {
      return false;
    }

    await _despachante.drenar(cliente);
    perfil = _repositorioCaderneta.obterPerfil();
    if (!perfil.estaAutenticado || perfil.estaEmCarenciaExclusao) {
      return false;
    }

    perfil = await _garantirTokenAutenticado(perfil);
    final token = perfil.accessToken?.trim();
    if (!perfil.estaAutenticado ||
        perfil.estaEmCarenciaExclusao ||
        token == null ||
        token.isEmpty) {
      return false;
    }

    final List<ItemFilaInteracao> remotos;
    try {
      remotos = await _consultarMeusAlertasComRenovacao401(cliente, token);
    } catch (e, stackTrace) {
      DespachanteFilaInteracoes.registrarFalhaRede(
        'Falha ao sincronizar alertas contribuídos da Caderneta',
        e,
        stackTrace,
      );
      return false;
    }

    final alertasFiltrados = remotos
        .where(
          (i) =>
              i.tipo == TipoFilaInteracao.alertaSeguranca ||
              i.tipo == TipoFilaInteracao.confirmacaoAlerta,
        )
        .toList();

    final hidratadosTerceiros = await _hidratarAlertasDeTerceirosConfirmados(
      alertasFiltrados,
      leitorComunidade,
    );
    final todosAlertas = [...hidratadosTerceiros, ...alertasFiltrados];
    final consolidados = aplicarMutacoesSobreItens(
      todosAlertas,
      _despachante.mutacoesPendentes,
    );
    await _armazenamentoFila.substituirTodosEventosAlertas(consolidados);
    return true;
  }

  Future<PerfilEscalador> _garantirTokenAutenticado(
    PerfilEscalador perfilAtual,
  ) async {
    final token = perfilAtual.accessToken?.trim();
    if (token != null && token.isNotEmpty) return perfilAtual;
    try {
      return await _servicoAutenticacao.garantirSessaoEPerfilSincronizados();
    } catch (e, stackTrace) {
      DespachanteFilaInteracoes.registrarFalhaRede(
        'Falha ao preparar token JWT para Meus Alertas',
        e,
        stackTrace,
      );
      return perfilAtual;
    }
  }

  Future<List<ItemFilaInteracao>> _consultarMeusAlertasComRenovacao401(
    ClienteInteracoesComunidade cliente,
    String tokenInicial,
  ) async {
    try {
      return await cliente.buscarInteracoesRelacionadasAoAutor(
        accessToken: tokenInicial,
      );
    } on ExcecaoComStatusHttp catch (erro) {
      if (erro.codigoStatusHttp != 401) rethrow;
      final renovado = await _servicoAutenticacao
          .garantirSessaoEPerfilSincronizados(forcarRenovacaoToken: true);
      final novoToken = renovado.accessToken?.trim();
      if (!renovado.estaAutenticado ||
          renovado.estaEmCarenciaExclusao ||
          novoToken == null ||
          novoToken.isEmpty) {
        throw const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 401,
          message:
              'Sessão indisponível ou em carência após renovação de token.',
        );
      }
      return cliente.buscarInteracoesRelacionadasAoAutor(
        accessToken: novoToken,
      );
    }
  }

  Future<List<ItemFilaInteracao>> _hidratarAlertasDeTerceirosConfirmados(
    List<ItemFilaInteracao> eventosRemotos,
    LeitorComunidadeDinamica? leitorComunidade,
  ) async {
    final alertasPresentes = eventosRemotos
        .where(
          (i) =>
              i.tipo == TipoFilaInteracao.alertaSeguranca &&
              i.alertaAlvoUid != null,
        )
        .map((i) => i.alertaAlvoUid!)
        .toSet();

    final faltantesPorPico = <String, Map<String, ItemFilaInteracao>>{};
    for (final ev in eventosRemotos) {
      if (ev.tipo == TipoFilaInteracao.confirmacaoAlerta &&
          ev.alertaAlvoUid != null &&
          !alertasPresentes.contains(ev.alertaAlvoUid!)) {
        faltantesPorPico
            .putIfAbsent(ev.picoId, () => <String, ItemFilaInteracao>{})
            .putIfAbsent(ev.alertaAlvoUid!, () => ev);
      }
    }
    if (faltantesPorPico.isEmpty) return const [];

    final sintetizados = <ItemFilaInteracao>[];
    for (final entradaPico in faltantesPorPico.entries) {
      final picoId = entradaPico.key;
      ComunidadePico? comunidade;
      if (leitorComunidade != null) {
        try {
          comunidade = await leitorComunidade.obterComunidadePico(picoId);
        } catch (e, stackTrace) {
          DespachanteFilaInteracoes.registrarFalhaRede(
            'Falha ao hidratar alertas de terceiros do pico $picoId via borda',
            e,
            stackTrace,
          );
        }
      }

      final alertasPorUid = <String, ({String escaladaUid, AlertaAtivoComunidade alerta})>{};
      if (comunidade != null) {
        for (final esc in comunidade.escaladas) {
          for (final a in esc.alertasAtivos) {
            alertasPorUid[a.uid] = (escaladaUid: esc.escaladaUid, alerta: a);
          }
        }
      }

      for (final falta in entradaPico.value.entries) {
        final alertaUid = falta.key;
        final confirmacao = falta.value;
        final encontrado = alertasPorUid[alertaUid];
        if (encontrado != null) {
          final a = encontrado.alerta;
          final criadoEm = DateTime.parse(a.criadoEm).toUtc();
          sintetizados.add(
            ItemFilaInteracao.alertaSeguranca(
              id: a.uid,
              picoId: picoId,
              autorIdPublico: a.autorIdPublico,
              autorNomePublico: a.autorNomePublico,
              escaladaUid: encontrado.escaladaUid,
              alertaAlvoUid: a.uid,
              categoriaAlerta: ProjetorComunidadeBorda.converterCategoriaProto(
                a.categoria,
              ),
              detalhe: a.detalhe.trim().isEmpty ? null : a.detalhe.trim(),
              criadoEm: criadoEm,
            ),
          );
          final confirmadoresJaPresentes = eventosRemotos
              .where(
                (r) =>
                    r.tipo == TipoFilaInteracao.confirmacaoAlerta &&
                    r.alertaAlvoUid == a.uid,
              )
              .map((r) => r.autorIdPublico)
              .toSet();
          for (final confUid in a.confirmadoresUids) {
            if (confUid != a.autorIdPublico &&
                !confirmadoresJaPresentes.contains(confUid)) {
              sintetizados.add(
                ItemFilaInteracao.confirmacaoAlerta(
                  id: '${a.uid}_$confUid',
                  picoId: picoId,
                  autorIdPublico: confUid,
                  autorNomePublico: '',
                  escaladaUid: encontrado.escaladaUid,
                  alertaAlvoUid: a.uid,
                  alertaAtivo: true,
                  criadoEm: criadoEm,
                ),
              );
            }
          }
        } else {
          // Preserva eventual metadado em cache local de alerta de terceiro já encerrado
          final anteriores =
              _armazenamentoFila.eventosAlertasPorVia[confirmacao.escaladaUid];
          if (anteriores != null) {
            for (final prev in anteriores) {
              if (prev.tipo == TipoFilaInteracao.alertaSeguranca &&
                  prev.alertaAlvoUid == alertaUid) {
                sintetizados.add(prev);
                break;
              }
            }
          }
        }
      }
    }
    return sintetizados;
  }

  /// Sincroniza uma via drenando o outbox (se houver [cliente]) e projetando o pacote
  /// comunitário da borda ([leitorComunidade]) sob precedência estrutural.
  Future<ResultadoSyncEscalada?> sincronizarEscalada({
    required ClienteInteracoesComunidade? cliente,
    required LeitorComunidadeDinamica? leitorComunidade,
    required String picoId,
    required String uidVia,
    required bool jaPossuiEstadoEmMemoria,
    required Map<String, String> avataresPorAutor,
    int? codigoGrauOficial,
    bool ehBoulder = false,
  }) async {
    if (cliente != null) {
      await _despachante.drenar(cliente);
    }
    final mapa = await reprojetarEscaladasDoPico(
      leitorComunidade: leitorComunidade,
      picoId: picoId,
      escaladaUids: [uidVia],
      metadadosPorEscalada: {
        uidVia: (codigoGrauOficial: codigoGrauOficial, ehBoulder: ehBoulder),
      },
      escaladasComEstadoEmMemoria: jaPossuiEstadoEmMemoria ? {uidVia} : const {},
      avataresPorAutor: avataresPorAutor,
    );
    return mapa?[uidVia];
  }

  /// Sincroniza em lote múltiplas vias válidas de um mesmo [picoId] em uma única consulta
  /// ao pacote de borda, drenando antes o outbox caso [cliente] esteja presente.
  Future<Map<String, ResultadoSyncEscalada>?> sincronizarEscaladasEmLote({
    required ClienteInteracoesComunidade? cliente,
    required LeitorComunidadeDinamica? leitorComunidade,
    required String picoId,
    required Iterable<String> escaladaUids,
    required Map<String, MetadadosGrauEscalada> metadadosPorEscalada,
    required Set<String> escaladasComEstadoEmMemoria,
    required Map<String, String> avataresPorAutor,
  }) async {
    final uidsValidos = escaladaUids
        .map((u) => u.trim())
        .where(validarUid)
        .toSet()
        .toList(growable: false);
    if (uidsValidos.isEmpty) return null;

    if (cliente != null) {
      await _despachante.drenar(cliente);
    }
    return reprojetarEscaladasDoPico(
      leitorComunidade: leitorComunidade,
      picoId: picoId,
      escaladaUids: uidsValidos,
      metadadosPorEscalada: metadadosPorEscalada,
      escaladasComEstadoEmMemoria: escaladasComEstadoEmMemoria,
      avataresPorAutor: avataresPorAutor,
    );
  }

  /// Re-projeta as [escaladaUids] de [picoId] a partir de [leitorComunidade] + overlay + outbox,
  /// sem disparar escrita remota (usado tanto na leitura sob demanda quanto na reação a updates da borda).
  Future<Map<String, ResultadoSyncEscalada>?> reprojetarEscaladasDoPico({
    required LeitorComunidadeDinamica? leitorComunidade,
    required String picoId,
    required Iterable<String> escaladaUids,
    required Map<String, MetadadosGrauEscalada> metadadosPorEscalada,
    required Set<String> escaladasComEstadoEmMemoria,
    required Map<String, String> avataresPorAutor,
  }) async {
    final base = await _obterBaseComunidadeDoPico(leitorComunidade, picoId);
    if (base == null) return null;

    final escaladasPorUid = <String, ComunidadeEscalada>{
      if (base.comunidade != null)
        for (final esc in base.comunidade!.escaladas) esc.escaladaUid: esc,
    };

    try {
      final resultado = <String, ResultadoSyncEscalada>{};
      for (final uidVia in escaladaUids) {
        if (!base.baseConfirmada) {
          if (escaladasComEstadoEmMemoria.contains(uidVia)) continue;
          if (!_possuiInteracaoLocalNaVia(uidVia)) continue;
        }
        final meta = metadadosPorEscalada[uidVia];
        resultado[uidVia] = _projetarEscalada(
          picoId: picoId,
          uidVia: uidVia,
          base: escaladasPorUid[uidVia],
          codigoGrauOficial: meta?.codigoGrauOficial,
          ehBoulder: meta?.ehBoulder ?? false,
          avataresPorAutor: avataresPorAutor,
        );
      }
      return resultado.isEmpty ? null : resultado;
    } catch (e, stackTrace) {
      DespachanteFilaInteracoes.registrarFalhaRede(
        'Falha ao projetar comunidade do pico $picoId',
        e,
        stackTrace,
      );
      return null;
    }
  }

  Future<({ComunidadePico? comunidade, bool baseConfirmada})?>
  _obterBaseComunidadeDoPico(
    LeitorComunidadeDinamica? leitorComunidade,
    String picoId,
  ) async {
    if (leitorComunidade == null) {
      return (comunidade: null, baseConfirmada: false);
    }
    try {
      final comunidade = await leitorComunidade.obterComunidadePico(picoId);
      if (comunidade != null) {
        final corte = DateTime.parse(comunidade.geradoEm).toUtc();
        await _despachante.expurgarOtimismoAte(picoId, corte);
        return (comunidade: comunidade, baseConfirmada: true);
      }
      final indiceAtual = leitorComunidade.indiceAtual;
      if (indiceAtual != null) {
        final corte = DateTime.parse(indiceAtual.geradoEm).toUtc();
        await _despachante.expurgarOtimismoAte(picoId, corte);
        return (comunidade: null, baseConfirmada: true);
      }
      return (comunidade: null, baseConfirmada: false);
    } catch (e, stackTrace) {
      DespachanteFilaInteracoes.registrarFalhaRede(
        'Falha ao consultar comunidade da borda para o pico $picoId',
        e,
        stackTrace,
      );
      return null;
    }
  }

  bool _possuiInteracaoLocalNaVia(String uidVia) =>
      _despachante.itensOtimistasConfirmados.any(
        (e) => e.item.escaladaUid == uidVia,
      ) ||
      _despachante.itensPendentes.any((i) => i.escaladaUid == uidVia);

  ResultadoSyncEscalada _projetarEscalada({
    required String picoId,
    required String uidVia,
    required ComunidadeEscalada? base,
    required int? codigoGrauOficial,
    required bool ehBoulder,
    required Map<String, String> avataresPorAutor,
  }) {
    return ProjetorComunidadeBorda.projetarEscalada(
      picoId: picoId,
      uidVia: uidVia,
      base: base,
      itensOverlay: _despachante.itensOtimistasConfirmados
          .map((e) => e.item)
          .where((i) => i.escaladaUid == uidVia)
          .toList(growable: false),
      mutacoesOverlay: _despachante.mutacoesOtimistasConfirmadas
          .map((m) => m.mutacao)
          .where((m) => m.escaladaUid == uidVia)
          .toList(growable: false),
      itensOutbox: _despachante.itensPendentes
          .where((i) => i.escaladaUid == uidVia)
          .toList(growable: false),
      mutacoesOutbox: _despachante.mutacoesPendentes
          .where((m) => m.escaladaUid == uidVia)
          .toList(growable: false),
      codigoGrauOficial: codigoGrauOficial,
      ehBoulder: ehBoulder,
      avataresPorAutor: avataresPorAutor,
    );
  }

  /// Consolida todos os alertas criados ou confirmados por [autorIdPublico] a partir do cache
  /// local de alertas, overlay otimista confirmado e fila pendente (*outbox*).
  List<AlertaContribuidoCaderneta> obterMeusAlertasContribuidos(
    String autorIdPublico,
  ) {
    final base = <String, ItemFilaInteracao>{
      for (final lista in _armazenamentoFila.eventosAlertasPorVia.values)
        for (final item in lista) item.id: item,
      for (final confirmado in _despachante.itensOtimistasConfirmados)
        confirmado.item.id: confirmado.item,
      for (final pendente in _despachante.itensPendentes) pendente.id: pendente,
    };
    final mutacoesOverlay = _despachante.mutacoesOtimistasConfirmadas.map(
      (m) => m.mutacao,
    );
    return consolidarAlertasContribuidosPeloAutor(
      aplicarMutacoesSobreItens(
        aplicarMutacoesSobreItens(base.values, mutacoesOverlay),
        _despachante.mutacoesPendentes,
      ),
      autorIdPublico: autorIdPublico,
    );
  }

  /// Reconstrói [DadosComunidadeVia] de uma via a partir do cache local de alertas,
  /// overlay otimista e fila pendente (usado em edição/exclusão a frio pela Caderneta).
  DadosComunidadeVia? hidratarDadosViaAPartirCacheAlertas({
    required String uidVia,
    required Map<String, String> avataresPorAutor,
  }) {
    final porId = <String, ItemFilaInteracao>{
      for (final item in _armazenamentoFila.eventosAlertasPorVia[uidVia] ?? const <ItemFilaInteracao>[])
        item.id: item,
      for (final confirmado in _despachante.itensOtimistasConfirmados)
        if (confirmado.item.escaladaUid == uidVia)
          confirmado.item.id: confirmado.item,
      for (final pendente in _despachante.itensPendentes)
        if (pendente.escaladaUid == uidVia) pendente.id: pendente,
    };
    if (porId.isEmpty) return null;
    final mutacoesOverlay = _despachante.mutacoesOtimistasConfirmadas.map(
      (m) => m.mutacao,
    );
    return consolidarItensFilaEmDadosComunidade(
      aplicarMutacoesSobreItens(
        aplicarMutacoesSobreItens(porId.values, mutacoesOverlay),
        _despachante.mutacoesPendentes,
      ),
      ehBoulder: false,
      avataresPorAutor: avataresPorAutor,
    );
  }
}
