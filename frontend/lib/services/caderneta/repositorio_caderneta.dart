// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/modelos/cadena.dart';
import '../../data/modelos/estatisticas_caderneta.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../../utils/gerador_uid.dart';
import '../autenticacao/servico_autenticacao.dart';
import '../firebase/app_logger.dart';
import 'armazenamento_local_caderneta.dart';
import 'cliente_cadenas_supabase.dart';
import 'compilador_estatisticas.dart';

/// Contrato abstrato do repositório reativo da caderneta pessoal de cadenas e perfil.
///
/// Desenvolvido em padrão *Local-First*, provendo reatividade imediata (`0ms`) via
/// [ValueListenable] e sincronização bidirecional resiliente com `public.cadenas` via PostgREST.
abstract interface class RepositorioCaderneta {
  /// Notificador reativo contendo a lista imutável de todas as ascensões registradas.
  ValueListenable<List<Cadena>> get cadenasNotifier;

  /// Notificador reativo da identidade esportiva pública do atleta.
  ValueListenable<PerfilEscalador> get perfilNotifier;

  /// Inicializa o repositório a partir do armazenamento local permanente.
  Future<void> inicializar();

  /// Salva ou atualiza uma ascensão esportiva na caderneta local e agenda sincronização em nuvem.
  Future<void> salvarCadena(Cadena cadena);

  /// Exclui permanentemente uma ascensão esportiva pelo seu [id] UUID local e na nuvem.
  Future<void> excluirCadena(String id);

  /// Retorna as ascensões registradas para uma via específica ([escaladaUid]),
  /// ordenadas da mais recente para a mais antiga.
  List<Cadena> obterCadenasPorEscalada(String escaladaUid);

  /// Retorna a ascensão de maior destaque esportivo em uma via específica.
  ///
  /// Prioriza estilos esportivos superiores (Flash > À Vista > Trabalhado > Tentativa)
  /// e desempata pela data de realização mais recente.
  Cadena? obterMelhorAscensao(String escaladaUid);

  /// Salva ou atualiza as informações do perfil do atleta.
  Future<void> salvarPerfil(PerfilEscalador perfil);

  /// Retorna a instância síncrona atual do perfil do atleta.
  PerfilEscalador obterPerfil();

  /// Drena mutações offline pendentes (`upsert`/`delete`) e reconcilia a caderneta com `public.cadenas`.
  Future<void> sincronizarComNuvem();

  /// Apaga permanentemente cadenas, filas de sincronização e perfil local após exclusão de conta.
  Future<void> limparDadosContaExcluida();

  /// Compila as métricas analíticas e pirâmide de graduação com os dados da caderneta.
  EstatisticasCaderneta calcularEstatisticas({
    String? Function(String escaladaUid)? obterGrauDaVia,
  });
}

/// Implementação padrão local-first de [RepositorioCaderneta], integrando persistência
/// instantânea em [ArmazenamentoLocalCaderneta] e backup bidirecional via [ClienteCadenas].
class RepositorioCadernetaLocal implements RepositorioCaderneta {
  static RepositorioCadernetaLocal? _instanciaCompartilhada;

  /// Retorna a instância singleton já inicializada sem disparar criação tardia.
  static RepositorioCadernetaLocal? get instanciaOuNula =>
      _instanciaCompartilhada;

  /// Retorna ou instancia a instância singleton do repositório conectada ao [ClienteCadenasSupabase].
  static RepositorioCadernetaLocal get instancia =>
      _instanciaCompartilhada ??= RepositorioCadernetaLocal(
        clienteCadenas: ClienteCadenasSupabase(),
      );

  /// Permite sobrescrever a instância singleton para fins de teste.
  @visibleForTesting
  static set instancia(RepositorioCadernetaLocal? substituto) {
    _instanciaCompartilhada = substituto;
  }

  final ArmazenamentoLocalCaderneta _armazenamento;
  final ClienteCadenas? _clienteCadenas;
  final Future<PerfilEscalador> Function({required bool forcarRenovacaoToken})?
  _aoReconciliarSessao;

  final ValueNotifier<List<Cadena>> _cadenasNotifier =
      ValueNotifier<List<Cadena>>(const []);
  final ValueNotifier<PerfilEscalador> _perfilNotifier =
      ValueNotifier<PerfilEscalador>(PerfilEscalador.criarPadrao());

  final List<Cadena> _cadenas = [];
  final Set<String> _idsUpsertPendentes = <String>{};
  final Set<String> _idsExclusaoPendentes = <String>{};
  Future<void>? _sincronizacaoEmAndamento;
  bool _novaRodadaSolicitada = false;

  /// Construtor com suporte opcional a [ClienteCadenas] para sincronização PostgREST.
  RepositorioCadernetaLocal({
    SharedPreferences? preferencias,
    ArmazenamentoLocalCaderneta? armazenamento,
    ClienteCadenas? clienteCadenas,
    Future<PerfilEscalador> Function({required bool forcarRenovacaoToken})?
    aoReconciliarSessao,
  }) : _armazenamento =
           armazenamento ??
           ArmazenamentoLocalCaderneta(preferencias: preferencias),
       _clienteCadenas = clienteCadenas,
       _aoReconciliarSessao = aoReconciliarSessao;

  @override
  ValueListenable<List<Cadena>> get cadenasNotifier => _cadenasNotifier;

  @override
  ValueListenable<PerfilEscalador> get perfilNotifier => _perfilNotifier;

  @override
  Future<void> inicializar() async {
    _perfilNotifier.value = await _armazenamento.carregarOuCriarPerfil();
    _cadenas
      ..clear()
      ..addAll(await _armazenamento.carregarCadenas());
    _idsUpsertPendentes
      ..clear()
      ..addAll(await _armazenamento.carregarIdsUpsertPendentes());
    _idsExclusaoPendentes
      ..clear()
      ..addAll(await _armazenamento.carregarIdsExclusaoPendentes());
    _cadenasNotifier.value = List.unmodifiable(_cadenas);

    if (_clienteCadenas != null &&
        _perfilNotifier.value.estaAutenticado &&
        !_perfilNotifier.value.estaEmCarenciaExclusao) {
      unawaited(sincronizarComNuvem());
    }
  }

  @override
  Future<void> salvarCadena(Cadena cadena) async {
    final indiceExistente = _cadenas.indexWhere((c) => c.id == cadena.id);
    if (indiceExistente >= 0) {
      _cadenas[indiceExistente] = cadena;
    } else {
      _cadenas.insert(0, cadena);
    }

    await _armazenamento.salvarCadenas(_cadenas);
    _cadenasNotifier.value = List.unmodifiable(_cadenas);

    if (validarUid(cadena.escaladaUid)) {
      _idsUpsertPendentes.add(cadena.id);
      _idsExclusaoPendentes.remove(cadena.id);
      await _armazenamento.salvarFilaSincronizacao(
        idsUpsertPendentes: _idsUpsertPendentes,
        idsExclusaoPendentes: _idsExclusaoPendentes,
      );
      final perfilAtual = obterPerfil();
      if (_clienteCadenas != null &&
          perfilAtual.estaAutenticado &&
          !perfilAtual.estaEmCarenciaExclusao) {
        await sincronizarComNuvem();
      }
    }
  }

  @override
  Future<void> excluirCadena(String id) async {
    _cadenas.removeWhere((c) => c.id == id);
    await _armazenamento.salvarCadenas(_cadenas);
    _cadenasNotifier.value = List.unmodifiable(_cadenas);

    _idsUpsertPendentes.remove(id);
    if (obterPerfil().estaAutenticado) {
      _idsExclusaoPendentes.add(id);
    }
    await _armazenamento.salvarFilaSincronizacao(
      idsUpsertPendentes: _idsUpsertPendentes,
      idsExclusaoPendentes: _idsExclusaoPendentes,
    );
    final perfilAtual = obterPerfil();
    if (_clienteCadenas != null &&
        perfilAtual.estaAutenticado &&
        !perfilAtual.estaEmCarenciaExclusao) {
      await sincronizarComNuvem();
    }
  }

  @override
  Future<void> sincronizarComNuvem() {
    if (_sincronizacaoEmAndamento != null) {
      _novaRodadaSolicitada = true;
      return _sincronizacaoEmAndamento!;
    }
    final futuro = _executarSincronizacaoSerializada();
    _sincronizacaoEmAndamento = futuro;
    return futuro;
  }

  Future<void> _executarSincronizacaoSerializada() async {
    try {
      do {
        _novaRodadaSolicitada = false;
        final concluiuSemErro = await _executarCicloSincronizacaoComNuvem();
        if (!concluiuSemErro) break;
      } while (_novaRodadaSolicitada &&
          (_idsUpsertPendentes.isNotEmpty || _idsExclusaoPendentes.isNotEmpty));
    } finally {
      _sincronizacaoEmAndamento = null;
    }
  }

  Future<bool> _executarCicloSincronizacaoComNuvem() async {
    final cliente = _clienteCadenas;
    final perfilInicial = obterPerfil();
    if (cliente == null ||
        !perfilInicial.estaAutenticado ||
        perfilInicial.estaEmCarenciaExclusao) {
      return false;
    }

    for (final local in _cadenas) {
      if (validarUid(local.escaladaUid) &&
          local.userId != perfilInicial.userId) {
        _idsUpsertPendentes.add(local.id);
      }
    }

    try {
      await _executarRodadaSincronizacao(cliente, perfilInicial);
      return true;
    } catch (erroInicial, stackInicial) {
      if (_ehFalhaSessaoOuRls(erroInicial)) {
        try {
          final eh401 =
              (erroInicial as ExcecaoComStatusHttp).codigoStatusHttp == 401;
          final reconciliador = _aoReconciliarSessao;
          final perfilReconciliado = reconciliador != null
              ? await reconciliador(forcarRenovacaoToken: eh401)
              : await ServicoAutenticacaoLocal.instancia
                    .garantirSessaoEPerfilSincronizados(
                      forcarRenovacaoToken: eh401,
                    );
          if (!perfilReconciliado.estaAutenticado ||
              perfilReconciliado.estaEmCarenciaExclusao) {
            AppLogger.instance.logAviso(
              'Sincronização de cadenas pausada após reconciliação '
              '(conta desautenticada ou em carência de exclusão).',
              origem: 'caderneta',
              acao: 'sincronizacao_pausada_conta',
            );
            await _armazenamento.salvarFilaSincronizacao(
              idsUpsertPendentes: _idsUpsertPendentes,
              idsExclusaoPendentes: _idsExclusaoPendentes,
            );
            return false;
          }
          await _executarRodadaSincronizacao(cliente, perfilReconciliado);
          return true;
        } catch (erroRetentativa, stackRetentativa) {
          _registrarFalhaSincronizacao(
            'Sincronização de cadenas adiada após tentativa de reconciliar sessão',
            erroRetentativa,
            stackRetentativa,
          );
          await _armazenamento.salvarFilaSincronizacao(
            idsUpsertPendentes: _idsUpsertPendentes,
            idsExclusaoPendentes: _idsExclusaoPendentes,
          );
          return false;
        }
      }

      _registrarFalhaSincronizacao(
        'Falha ao sincronizar caderneta com public.cadenas',
        erroInicial,
        stackInicial,
      );
      await _armazenamento.salvarFilaSincronizacao(
        idsUpsertPendentes: _idsUpsertPendentes,
        idsExclusaoPendentes: _idsExclusaoPendentes,
      );
      return false;
    }
  }

  Future<void> _executarRodadaSincronizacao(
    ClienteCadenas cliente,
    PerfilEscalador perfil,
  ) async {
    final userId = perfil.userId!;
    final token = perfil.accessToken ?? '';

    for (final idExclusao in _idsExclusaoPendentes.toList(growable: false)) {
      await cliente.excluirCadenaRemota(
        idExclusao,
        userId: userId,
        accessToken: token,
      );
      if (!_cadenas.any((c) => c.id == idExclusao)) {
        _idsExclusaoPendentes.remove(idExclusao);
      }
    }

    final pendentesEnvio = _cadenas
        .where(
          (c) => _idsUpsertPendentes.contains(c.id) && validarUid(c.escaladaUid),
        )
        .toList(growable: false);
    if (pendentesEnvio.isNotEmpty) {
      await cliente.upsertCadenas(
        pendentesEnvio,
        userId: userId,
        accessToken: token,
      );
      for (final enviada in pendentesEnvio) {
        if (_cadenas.any((c) => c == enviada)) {
          _idsUpsertPendentes.remove(enviada.id);
        }
      }
    }

    final remotas = await cliente.listarCadenasDoUsuario(
      userId: userId,
      accessToken: token,
    );

    final mescladasPorId = <String, Cadena>{
      for (final local in _cadenas)
        if (!validarUid(local.escaladaUid)) local.id: local,
      for (final remota in remotas)
        if (!_idsExclusaoPendentes.contains(remota.id)) remota.id: remota,
      for (final local in _cadenas)
        if (_idsUpsertPendentes.contains(local.id) &&
            !_idsExclusaoPendentes.contains(local.id))
          local.id: local,
    };

    final ordenadas = mescladasPorId.values.toList()
      ..sort((a, b) => b.dataAscensao.compareTo(a.dataAscensao));

    _cadenas
      ..clear()
      ..addAll(ordenadas);
    await _armazenamento.salvarCadenas(_cadenas);
    await _armazenamento.salvarFilaSincronizacao(
      idsUpsertPendentes: _idsUpsertPendentes,
      idsExclusaoPendentes: _idsExclusaoPendentes,
    );
    _cadenasNotifier.value = List.unmodifiable(_cadenas);
  }

  static bool _ehFalhaSessaoOuRls(Object erro) =>
      erro is ExcecaoComStatusHttp &&
      (erro.codigoStatusHttp == 401 || erro.codigoStatusHttp == 403);

  static void _registrarFalhaSincronizacao(
    String contexto,
    Object erro,
    StackTrace stackTrace,
  ) {
    if (AppLogger.isFalhaConexaoOuTimeout(erro)) {
      AppLogger.instance.logAviso(
        '$contexto ($erro)',
        origem: 'caderneta',
        acao: 'falha_conexao_ou_timeout',
      );
    } else {
      AppLogger.instance.logError(
        contexto,
        error: erro,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> limparDadosContaExcluida() async {
    _cadenas.clear();
    _idsUpsertPendentes.clear();
    _idsExclusaoPendentes.clear();
    await _armazenamento.limparDadosLocais();

    final novoPerfil = PerfilEscalador.criarPadrao();
    await _armazenamento.salvarPerfil(novoPerfil);
    _perfilNotifier.value = novoPerfil;
    _cadenasNotifier.value = const [];
  }

  @override
  List<Cadena> obterCadenasPorEscalada(String escaladaUid) {
    final filtradas = _cadenas
        .where((c) => c.escaladaUid == escaladaUid)
        .toList();
    filtradas.sort((a, b) => b.dataAscensao.compareTo(a.dataAscensao));
    return List.unmodifiable(filtradas);
  }

  @override
  Cadena? obterMelhorAscensao(String escaladaUid) {
    final ascensoes = obterCadenasPorEscalada(escaladaUid);
    if (ascensoes.isEmpty) return null;

    final ordenadas = List<Cadena>.from(ascensoes)
      ..sort((a, b) {
        final prioridade = b.prioridadeVisual.compareTo(a.prioridadeVisual);
        if (prioridade != 0) return prioridade;
        return b.dataAscensao.compareTo(a.dataAscensao);
      });

    return ordenadas.first;
  }

  @override
  Future<void> salvarPerfil(PerfilEscalador perfil) async {
    _perfilNotifier.value = perfil;
    await _armazenamento.salvarPerfil(perfil);
  }

  @override
  PerfilEscalador obterPerfil() => _perfilNotifier.value;

  @override
  EstatisticasCaderneta calcularEstatisticas({
    String? Function(String escaladaUid)? obterGrauDaVia,
  }) {
    return CompiladorEstatisticasCaderneta.compilar(
      _cadenas,
      obterGrauDaVia: obterGrauDaVia,
    );
  }
}
