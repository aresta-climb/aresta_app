// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/modelos/interacao_via.dart';
import '../../data/modelos/item_fila_interacao.dart';
import '../../data/modelos/mutacao_fila_interacao.dart';
import '../../data/modelos/tipo_ascensao.dart';
import '../../utils/gerador_uid.dart';
import '../autenticacao/servico_autenticacao.dart';
import '../caderneta/repositorio_caderneta.dart';
import '../http/sync_dinamico_service.dart';
import 'armazenamento_fila_interacoes.dart';
import 'cliente_interacoes_comunidade_supabase.dart';
import 'despachante_fila_interacoes.dart';
import 'estado_local_interacoes.dart';
import 'sincronizador_leitura_interacoes.dart';

/// Contrato reativo da camada de dados comunitários e alertas de segurança estilo Waze por via.
abstract interface class RepositorioInteracoesVia {
  /// Notificador que incrementa sempre que alertas, votos ou comentários sofrem alteração.
  ValueListenable<int> get alteracoesListenable;

  /// Indica se o escalador atual possui sessão autenticada para registrar interações públicas.
  bool get usuarioEstaAutenticado;

  /// Retorna o identificador público NanoID 14c do perfil atual do escalador.
  String get autorIdPublicoAtual;

  /// Retorna o deslocamento de grau (`-2` a `+2`) votado pelo usuário atual em [escaladaUid], se houver.
  int? obterDeltaVotoUsuario(String escaladaUid);

  /// Retorna o agregado comunitário atual ([DadosComunidadeVia]) para [escaladaUid].
  DadosComunidadeVia obterDadosEscalada(String escaladaUid);

  /// Retorna todos os alertas criados (`CRIADO POR VOCÊ`) ou confirmados (`CONFIRMADO (+1)`) pelo perfil atual.
  List<AlertaContribuidoCaderneta> obterMeusAlertasContribuidos();

  /// Sincroniza com o Supabase autenticado e a borda R2 os alertas criados ou confirmados pelo perfil atual.
  Future<void> sincronizarMeusAlertasContribuidos();

  /// Drena interações offline pendentes e sincroniza o estado comunitário de [escaladaUid] via borda R2.
  Future<void> sincronizarEscalada(String escaladaUid, {required String picoId, int? codigoGrauOficial, bool ehBoulder = false});

  /// Drena a fila offline e sincroniza em lote os alertas e interações das vias de [picoId] via borda R2.
  Future<void> sincronizarEscaladasEmLote(Iterable<String> escaladaUids, {required String picoId});

  /// Registra a avaliação de grau (`-2` a `+2`, exclusiva para cadenas) e eventual dica pública submetida junto a uma ascensão.
  Future<void> registrarAvaliacaoAscensao({
    required String picoId,
    required String escaladaUid,
    int? deltaGrau,
    int? codigoGrauOficial,
    int? grauSugerido,
    bool ehBoulder = false,
    TipoAscensao? estiloAscensao,
    String? comentarioPublico,
  });

  /// Edita o texto (`1..280` caracteres) de um comentário criado pelo próprio escalador.
  Future<void> editarComentario({required String picoId, required String escaladaUid, required String comentarioUid, required String novoTexto});

  /// Exclui permanentemente um comentário criado pelo próprio escalador.
  Future<void> excluirComentario({required String picoId, required String escaladaUid, required String comentarioUid});

  /// Registra um novo alerta de segurança na via (ou reforça alerta ativo da mesma categoria).
  Future<AlertaSegurancaVia> reportarAlerta({required String picoId, required String escaladaUid, required CategoriaAlertaSeguranca categoria, String? detalhe});

  /// Edita a categoria e/ou o detalhe (`<= 100` caracteres) de um alerta do próprio escalador.
  Future<AlertaSegurancaVia> editarAlerta({required String picoId, required String escaladaUid, required String alertaUid, required CategoriaAlertaSeguranca novaCategoria, String? detalhe});

  /// Exclui permanentemente um alerta de segurança criado pelo próprio escalador.
  Future<void> excluirAlerta({required String picoId, required String escaladaUid, required String alertaUid});

  /// Registra a resposta do escalador à pergunta *"Ainda está lá?"* sobre [alertaUid].
  Future<void> confirmarAlerta({required String picoId, required String escaladaUid, required String alertaUid, required bool aindaEstaLa});

  /// Remove integralmente a fila offline, overlay otimista, caches de alertas e votos locais da conta.
  Future<void> limparDadosContaLocal();
}

/// Implementação reativa local-first de [RepositorioInteracoesVia] com leitura pública 100% em borda
/// ([LeitorComunidadeDinamica]), overlay otimista e escrita autenticada em `interacoes_comunidade`.
class RepositorioInteracoesViaMemoria implements RepositorioInteracoesVia {
  /// Chave usada no `SharedPreferences` para persistir a fila de envio offline (*outbox*).
  static const String chaveFilaPendente =
      ArmazenamentoFilaInteracoes.chaveFilaPendente;
  static RepositorioInteracoesVia? _instanciaCompartilhada;

  /// Instância singleton padrão conectada ao [ClienteInteracoesComunidadeSupabase].
  static RepositorioInteracoesVia get instancia =>
      _instanciaCompartilhada ??= RepositorioInteracoesViaMemoria(
        clienteFila: ClienteInteracoesComunidadeSupabase(),
      );

  /// Permite injetar instância substituta em testes de integração.
  @visibleForTesting
  static set instancia(RepositorioInteracoesVia? valor) =>
      _instanciaCompartilhada = valor;

  /// Restaura a instância compartilhada para o estado inicial entre testes.
  @visibleForTesting
  static void redefinirParaTestes() {
    final anterior = _instanciaCompartilhada;
    if (anterior is RepositorioInteracoesViaMemoria) {
      anterior.configurarLeitorComunidade(null);
    }
    _instanciaCompartilhada = null;
  }

  final RepositorioCaderneta _repositorioCaderneta;
  final ServicoAutenticacao _servicoAutenticacao;
  final ClienteInteracoesComunidade? _clienteFila;
  final ArmazenamentoFilaInteracoes _armazenamentoFila;
  final DateTime Function()? _relogio;
  late final DespachanteFilaInteracoes _despachante = DespachanteFilaInteracoes(
    repositorioCaderneta: _repositorioCaderneta,
    servicoAutenticacao: _servicoAutenticacao,
    armazenamentoFila: _armazenamentoFila,
    relogio: _relogio,
  );
  late final SincronizadorLeituraInteracoes _sincronizadorLeitura =
      SincronizadorLeituraInteracoes(
        armazenamentoFila: _armazenamentoFila,
        despachante: _despachante,
        repositorioCaderneta: _repositorioCaderneta,
        servicoAutenticacao: _servicoAutenticacao,
      );
  LeitorComunidadeDinamica? _leitorComunidade;
  bool _cacheCarregado = false;
  final EstadoLocalInteracoes _estadoLocal = EstadoLocalInteracoes();

  /// Cria uma instância de [RepositorioInteracoesViaMemoria].
  RepositorioInteracoesViaMemoria({
    RepositorioCaderneta? repositorioCaderneta,
    ServicoAutenticacao? servicoAutenticacao,
    ClienteInteracoesComunidade? clienteFila,
    LeitorComunidadeDinamica? leitorComunidade,
    ArmazenamentoFilaInteracoes? armazenamentoFila,
    SharedPreferences? preferencias,
    DateTime Function()? relogio,
  }) : _repositorioCaderneta =
           repositorioCaderneta ?? RepositorioCadernetaLocal.instancia,
       _servicoAutenticacao =
           servicoAutenticacao ?? ServicoAutenticacaoLocal.instancia,
       _clienteFila = clienteFila,
       _armazenamentoFila =
           armazenamentoFila ??
           ArmazenamentoFilaInteracoes(preferencias: preferencias),
       _relogio = relogio {
    configurarLeitorComunidade(leitorComunidade);
  }

  /// Conecta ou substitui o [LeitorComunidadeDinamica] (em produção, [SyncDinamicoService]),
  /// re-projetando reativamente todas as vias consultadas sempre que a borda atualizar.
  void configurarLeitorComunidade(LeitorComunidadeDinamica? leitor) {
    _leitorComunidade?.removeListener(_aoAtualizarComunidadeDinamica);
    _leitorComunidade = leitor;
    _leitorComunidade?.addListener(_aoAtualizarComunidadeDinamica);
  }

  void _aoAtualizarComunidadeDinamica() {
    unawaited(_reprojetarEscaladasConsultadas());
  }

  Future<void> _reprojetarEscaladasConsultadas() async {
    final leitor = _leitorComunidade;
    if (leitor == null || _estadoLocal.semConsultasRegistradas) return;
    await _hidratarEstadoLocalSeNecessario();

    final (:porPico, :metadadosGrau) = _estadoLocal.agruparConsultasPorPico();
    var houveAtualizacao = false;
    final avatares = _mapaAvatarPerfilLocal();
    for (final entrada in porPico.entries) {
      final atualizados = await _sincronizadorLeitura.reprojetarEscaladasDoPico(
        leitorComunidade: leitor,
        picoId: entrada.key,
        escaladaUids: entrada.value,
        metadadosPorEscalada: metadadosGrau,
        escaladasComEstadoEmMemoria: _estadoLocal.escaladasComEstadoEmMemoria,
        avataresPorAutor: avatares,
      );
      if (atualizados != null &&
          _estadoLocal.aplicarProjecoesEmLote(atualizados)) {
        houveAtualizacao = true;
      }
    }
    if (houveAtualizacao) {
      _estadoLocal.notificarAlteracao();
    }
  }

  @override
  ValueListenable<int> get alteracoesListenable =>
      _estadoLocal.alteracoesListenable;

  @override
  bool get usuarioEstaAutenticado =>
      _repositorioCaderneta.obterPerfil().estaAutenticado;

  @override
  String get autorIdPublicoAtual =>
      _repositorioCaderneta.obterPerfil().autorIdPublico;

  @override
  int? obterDeltaVotoUsuario(String escaladaUid) =>
      _estadoLocal.obterDeltaVotoUsuario(escaladaUid, autorIdPublicoAtual);

  @override
  DadosComunidadeVia obterDadosEscalada(String escaladaUid) =>
      _estadoLocal.obterDadosEscalada(escaladaUid);

  @override
  List<AlertaContribuidoCaderneta> obterMeusAlertasContribuidos() =>
      _sincronizadorLeitura.obterMeusAlertasContribuidos(autorIdPublicoAtual);

  @override
  Future<void> sincronizarMeusAlertasContribuidos() async {
    await _hidratarEstadoLocalSeNecessario();
    final cliente = _clienteFila;
    final autorId = autorIdPublicoAtual.trim();
    if (cliente == null || !validarUid(autorId)) {
      _estadoLocal.notificarAlteracao();
      return;
    }
    if (await _sincronizadorLeitura.sincronizarMeusAlertasContribuidos(
      cliente: cliente,
      leitorComunidade: _leitorComunidade,
    )) {
      _estadoLocal.notificarAlteracao();
    }
  }

  @override
  Future<void> sincronizarEscalada(
    String escaladaUid, {
    required String picoId,
    int? codigoGrauOficial,
    bool ehBoulder = false,
  }) async {
    validarPicoIdSeguro(picoId);
    final uidVia = escaladaUid.trim();
    if (!validarUid(uidVia)) return;

    await _hidratarEstadoLocalSeNecessario();
    _estadoLocal.registrarConsultaEscalada(
      uidVia: uidVia,
      picoId: picoId,
      codigoGrauOficial: codigoGrauOficial,
      ehBoulder: ehBoulder,
    );

    final resultado = await _sincronizadorLeitura.sincronizarEscalada(
      cliente: _clienteFila,
      leitorComunidade: _leitorComunidade,
      picoId: picoId,
      uidVia: uidVia,
      jaPossuiEstadoEmMemoria: _estadoLocal.possuiDadosEmMemoria(uidVia),
      avataresPorAutor: _mapaAvatarPerfilLocal(),
      codigoGrauOficial: codigoGrauOficial,
      ehBoulder: ehBoulder,
    );
    if (resultado == null) return;
    _estadoLocal.aplicarProjecaoEscalada(uidVia, resultado);
  }

  @override
  Future<void> sincronizarEscaladasEmLote(
    Iterable<String> escaladaUids, {
    required String picoId,
  }) async {
    validarPicoIdSeguro(picoId);
    await _hidratarEstadoLocalSeNecessario();

    final uidsValidos = escaladaUids
        .map((u) => u.trim())
        .where(validarUid)
        .toSet();
    if (uidsValidos.isEmpty) return;

    final metadadosGrau = _estadoLocal.registrarConsultaLote(
      picoId: picoId,
      uidsValidos: uidsValidos,
    );

    final atualizados = await _sincronizadorLeitura.sincronizarEscaladasEmLote(
      cliente: _clienteFila,
      leitorComunidade: _leitorComunidade,
      picoId: picoId,
      escaladaUids: uidsValidos,
      metadadosPorEscalada: metadadosGrau,
      escaladasComEstadoEmMemoria: _estadoLocal.escaladasComEstadoEmMemoria,
      avataresPorAutor: _mapaAvatarPerfilLocal(),
    );
    if (atualizados == null) return;
    _estadoLocal.aplicarProjecoesEmLote(atualizados);
    _estadoLocal.notificarAlteracao();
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
    validarPicoIdSeguro(picoId);
    final uidVia = _exigirEscaladaUidNaoVazio(escaladaUid);
    final registrarVoto =
        deltaGrau != null &&
        (estiloAscensao == null || estiloAscensao.isCadena);
    if (registrarVoto && (deltaGrau < -2 || deltaGrau > 2)) {
      throw ArgumentError.value(deltaGrau, 'deltaGrau', 'Esperado -2..+2.');
    }

    final perfil = _repositorioCaderneta.obterPerfil();
    final local = _estadoLocal.aplicarAvaliacaoAscensaoLocal(
      uidVia: uidVia,
      perfil: perfil,
      registrarVoto: registrarVoto,
      deltaGrau: deltaGrau,
      codigoGrauOficial: codigoGrauOficial,
      grauSugerido: grauSugerido,
      ehBoulder: ehBoulder,
      estiloAscensao: estiloAscensao,
      comentarioPublico: comentarioPublico,
    );
    if (!local.houveAlteracao) return;

    final cliente = _clienteFila;
    if (cliente != null &&
        perfil.estaAutenticado &&
        validarUid(uidVia) &&
        validarUid(perfil.autorIdPublico)) {
      final novoComentario = local.novoComentario;
      await _despachante.enfileirarEDespachar(cliente, [
        if (registrarVoto)
          ItemFilaInteracao.votoGrau(
            picoId: picoId,
            autorIdPublico: perfil.autorIdPublico,
            autorNomePublico: perfil.autorNomePublico,
            escaladaUid: uidVia,
            deltaGrau: deltaGrau,
            grauSugerido: local.codigoGrauEfetivo,
            tipoAscensao: estiloAscensao,
          ),
        if (novoComentario != null)
          ItemFilaInteracao.comentario(
            id: novoComentario.uid,
            picoId: picoId,
            autorIdPublico: perfil.autorIdPublico,
            autorNomePublico: perfil.autorNomePublico,
            autorAvatarUrl: perfil.fotoUrl,
            escaladaUid: uidVia,
            textoComentario: novoComentario.texto,
            tipoAscensao: estiloAscensao,
            criadoEm: novoComentario.criadoEm,
          ),
      ]);
    }
  }

  @override
  Future<void> editarComentario({
    required String picoId,
    required String escaladaUid,
    required String comentarioUid,
    required String novoTexto,
  }) async {
    validarPicoIdSeguro(picoId);
    final uidVia = _exigirEscaladaUidNaoVazio(escaladaUid);
    final perfil = _repositorioCaderneta.obterPerfil();
    _estadoLocal.definirDadosEscalada(
      uidVia,
      obterDadosEscalada(uidVia).comComentarioEditado(
        comentarioUid: comentarioUid,
        autorIdPublico: perfil.autorIdPublico,
        novoTexto: novoTexto,
      ),
    );
    _estadoLocal.notificarAlteracao();
    if (validarUid(uidVia) && validarUid(perfil.autorIdPublico)) {
      await _despachante.registrarMutacao(
        _clienteFila,
        MutacaoFilaInteracao.editarComentario(
          alvoUid: comentarioUid,
          picoId: picoId,
          escaladaUid: uidVia,
          autorIdPublico: perfil.autorIdPublico,
          novoTexto: novoTexto,
        ),
      );
    }
  }

  @override
  Future<void> excluirComentario({
    required String picoId,
    required String escaladaUid,
    required String comentarioUid,
  }) async {
    validarPicoIdSeguro(picoId);
    final uidVia = _exigirEscaladaUidNaoVazio(escaladaUid);
    final perfil = _repositorioCaderneta.obterPerfil();
    _estadoLocal.definirDadosEscalada(
      uidVia,
      obterDadosEscalada(uidVia).semComentarioDoAutor(
        comentarioUid: comentarioUid,
        autorIdPublico: perfil.autorIdPublico,
      ),
    );
    _estadoLocal.notificarAlteracao();
    if (validarUid(uidVia) && validarUid(perfil.autorIdPublico)) {
      await _despachante.registrarMutacao(
        _clienteFila,
        MutacaoFilaInteracao.excluirComentario(
          alvoUid: comentarioUid,
          picoId: picoId,
          escaladaUid: uidVia,
          autorIdPublico: perfil.autorIdPublico,
        ),
      );
    }
  }

  @override
  Future<AlertaSegurancaVia> reportarAlerta({
    required String picoId,
    required String escaladaUid,
    required CategoriaAlertaSeguranca categoria,
    String? detalhe,
  }) async {
    validarPicoIdSeguro(picoId);
    final uidVia = _exigirEscaladaUidNaoVazio(escaladaUid);
    final perfil = _repositorioCaderneta.obterPerfil();
    final (atualizado, resultado, jaContribuira) = obterDadosEscalada(uidVia)
        .comAlertaReportado(
          escaladaUid: uidVia,
          picoId: picoId,
          categoria: categoria,
          autorIdPublico: perfil.autorIdPublico,
          autorNomePublico: perfil.autorNomePublico,
          detalhe: detalhe,
        );
    _estadoLocal.definirDadosEscalada(uidVia, atualizado);
    if (!jaContribuira &&
        validarUid(uidVia) &&
        validarUid(perfil.autorIdPublico) &&
        validarUid(resultado.uid)) {
      await _persistirEDespacharEventoAlerta(
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoId,
          autorIdPublico: perfil.autorIdPublico,
          autorNomePublico: perfil.autorNomePublico,
          escaladaUid: uidVia,
          alertaAlvoUid: resultado.uid,
          categoriaAlerta: categoria,
          detalhe: detalhe,
        ),
      );
    }
    _estadoLocal.notificarAlteracao();
    return resultado;
  }

  @override
  Future<AlertaSegurancaVia> editarAlerta({
    required String picoId,
    required String escaladaUid,
    required String alertaUid,
    required CategoriaAlertaSeguranca novaCategoria,
    String? detalhe,
  }) async {
    validarPicoIdSeguro(picoId);
    final uidVia = _exigirEscaladaUidNaoVazio(escaladaUid);
    await _hidratarDadosViaAPartirCacheAlertas(uidVia);
    final perfil = _repositorioCaderneta.obterPerfil();
    final (dadosAtualizados, alertaAtualizado) = obterDadosEscalada(uidVia)
        .comAlertaEditado(
          alertaUid: alertaUid,
          autorIdPublico: perfil.autorIdPublico,
          novaCategoria: novaCategoria,
          detalhe: detalhe,
        );
    _estadoLocal.definirDadosEscalada(uidVia, dadosAtualizados);

    if (validarUid(uidVia) &&
        validarUid(perfil.autorIdPublico) &&
        validarUid(alertaAtualizado.uid)) {
      await _persistirEDespacharMutacaoAlerta(
        uidVia,
        MutacaoFilaInteracao.editarAlerta(
          alvoUid: alertaAtualizado.uid,
          picoId: picoId,
          escaladaUid: uidVia,
          autorIdPublico: perfil.autorIdPublico,
          novaCategoria: novaCategoria,
          detalhe: detalhe,
        ),
      );
    }
    _estadoLocal.notificarAlteracao();
    return alertaAtualizado;
  }

  @override
  Future<void> excluirAlerta({
    required String picoId,
    required String escaladaUid,
    required String alertaUid,
  }) async {
    validarPicoIdSeguro(picoId);
    final uidVia = _exigirEscaladaUidNaoVazio(escaladaUid);
    await _hidratarDadosViaAPartirCacheAlertas(uidVia);
    final perfil = _repositorioCaderneta.obterPerfil();
    _estadoLocal.definirDadosEscalada(
      uidVia,
      obterDadosEscalada(uidVia).semAlertaDoAutor(
        alertaUid: alertaUid,
        autorIdPublico: perfil.autorIdPublico,
      ),
    );

    if (validarUid(uidVia) &&
        validarUid(perfil.autorIdPublico) &&
        validarUid(alertaUid)) {
      await _persistirEDespacharMutacaoAlerta(
        uidVia,
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: alertaUid,
          picoId: picoId,
          escaladaUid: uidVia,
          autorIdPublico: perfil.autorIdPublico,
        ),
      );
    }
    _estadoLocal.notificarAlteracao();
  }

  @override
  Future<void> confirmarAlerta({
    required String picoId,
    required String escaladaUid,
    required String alertaUid,
    required bool aindaEstaLa,
  }) async {
    validarPicoIdSeguro(picoId);
    final uidVia = escaladaUid.trim();
    final perfil = _repositorioCaderneta.obterPerfil();
    final atualizado = obterDadosEscalada(uidVia).comConfirmacaoAlerta(
      alertaUid: alertaUid,
      autorIdPublico: perfil.autorIdPublico,
      aindaEstaLa: aindaEstaLa,
    );
    if (atualizado == null) return;
    _estadoLocal.definirDadosEscalada(uidVia, atualizado);
    if (validarUid(uidVia) &&
        validarUid(perfil.autorIdPublico) &&
        validarUid(alertaUid)) {
      await _persistirEDespacharEventoAlerta(
        ItemFilaInteracao.confirmacaoAlerta(
          picoId: picoId,
          autorIdPublico: perfil.autorIdPublico,
          autorNomePublico: perfil.autorNomePublico,
          escaladaUid: uidVia,
          alertaAlvoUid: alertaUid,
          alertaAtivo: aindaEstaLa,
        ),
      );
    }
    _estadoLocal.notificarAlteracao();
  }

  Future<void> _persistirEDespacharEventoAlerta(
    ItemFilaInteracao evento,
  ) async {
    await _hidratarEstadoLocalSeNecessario();
    await _armazenamentoFila.adicionarEventoAlerta(evento);
    if (_clienteFila != null) {
      await _despachante.enfileirarEDespachar(_clienteFila, [evento]);
    }
  }

  Future<void> _persistirEDespacharMutacaoAlerta(
    String uidVia,
    MutacaoFilaInteracao mutacao,
  ) async {
    await _armazenamentoFila.aplicarMutacaoAlertaNaVia(uidVia, mutacao);
    await _despachante.registrarMutacao(_clienteFila, mutacao);
  }

  Future<void> _hidratarDadosViaAPartirCacheAlertas(String uidVia) async {
    await _hidratarEstadoLocalSeNecessario();
    if (_estadoLocal.possuiDadosEmMemoria(uidVia)) return;
    final hidratado = _sincronizadorLeitura.hidratarDadosViaAPartirCacheAlertas(
      uidVia: uidVia,
      avataresPorAutor: _mapaAvatarPerfilLocal(),
    );
    if (hidratado != null) {
      _estadoLocal.definirDadosEscalada(uidVia, hidratado);
    }
  }

  @override
  Future<void> limparDadosContaLocal() async {
    _estadoLocal.limpar();
    _cacheCarregado = false;
    await _despachante.limparDadosContaLocal();
    _estadoLocal.notificarAlteracao();
  }

  static String _exigirEscaladaUidNaoVazio(String escaladaUid) {
    final limpo = escaladaUid.trim();
    if (limpo.isEmpty) {
      throw ArgumentError.value(escaladaUid, 'escaladaUid', 'UID vazio.');
    }
    return limpo;
  }

  Map<String, String> _mapaAvatarPerfilLocal() {
    final p = _repositorioCaderneta.obterPerfil();
    final f = p.fotoUrl?.trim();
    return (f != null && f.isNotEmpty && p.autorIdPublico.isNotEmpty)
        ? {p.autorIdPublico: f}
        : const {};
  }

  Future<void> _hidratarEstadoLocalSeNecessario() async {
    if (_cacheCarregado) return;
    _cacheCarregado = true;
    await _despachante.garantirCarregada();
    await _armazenamentoFila.hidratarMemoriaAlertas();
  }
}
