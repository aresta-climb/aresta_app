// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/modelos/cadena.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../autenticacao/armazenamento_seguro_sessao.dart';
import '../firebase/app_logger.dart';

/// Adaptador modular de persistência local em disco da Caderneta Esportiva e Perfil.
///
/// Isola os metadados públicos em [SharedPreferences] enquanto confina segredos de sessão
/// (`access_token` e `refresh_token`) exclusivamente em [ArmazenamentoSeguroSessao],
/// executando migração transparente única de registros legados e preservando chaves
/// persistidas sem sobrescrita destrutiva em caso de corrupção de JSON.
class ArmazenamentoLocalCaderneta {
  /// Chave de armazenamento persistente da lista de ascensões ([Cadena]).
  static const String chaveCadenas = 'aresta_cadenas_v1';

  /// Chave de armazenamento persistente da identidade esportiva ([PerfilEscalador]).
  static const String chavePerfil = 'aresta_perfil_escalador_v1';

  /// Chave de armazenamento dos IDs de ascensões aguardando envio (`upsert`) ao Supabase.
  static const String chaveIdsUpsertPendentes =
      'aresta_cadenas_upsert_pendentes_v1';

  /// Chave de armazenamento dos IDs de ascensões aguardando exclusão (`delete`) no Supabase.
  static const String chaveIdsExclusaoPendentes =
      'aresta_cadenas_exclusao_pendentes_v1';

  SharedPreferences? _preferencias;
  final ArmazenamentoSeguroSessao _armazenamentoSeguro;

  /// Cria o adaptador de armazenamento aceitando opcionalmente [SharedPreferences] e [ArmazenamentoSeguroSessao].
  ArmazenamentoLocalCaderneta({
    SharedPreferences? preferencias,
    ArmazenamentoSeguroSessao armazenamentoSeguro =
        const ArmazenamentoSeguroSessaoKeystore(),
  }) : _preferencias = preferencias,
       _armazenamentoSeguro = armazenamentoSeguro;

  /// Inicializa a instância subjacente de [SharedPreferences] caso não tenha sido injetada.
  Future<void> inicializar() async {
    _preferencias ??= await SharedPreferences.getInstance();
  }

  /// Carrega o [PerfilEscalador] persistido localmente hidratando tokens do cofre seguro,
  /// migra uma única vez tokens legados de [SharedPreferences] e evita sobrescrever a chave
  /// persistida caso o JSON salvo esteja corrompido.
  Future<PerfilEscalador> carregarOuCriarPerfil() async {
    await inicializar();
    final prefs = _preferencias!;
    final jsonPerfil = prefs.getString(chavePerfil);
    if (jsonPerfil != null && jsonPerfil.isNotEmpty) {
      try {
        final mapa = json.decode(jsonPerfil) as Map<String, dynamic>;
        final possuiChaveLegada =
            mapa.containsKey('access_token') ||
            mapa.containsKey('refresh_token');
        final accessLegado = (mapa['access_token'] as String?)?.trim();
        final refreshLegado = (mapa['refresh_token'] as String?)?.trim();

        var tokensCofre = await _armazenamentoSeguro.lerTokens();
        final temAccessLegado = accessLegado != null && accessLegado.isNotEmpty;
        final temRefreshLegado =
            refreshLegado != null && refreshLegado.isNotEmpty;

        if (temAccessLegado || temRefreshLegado) {
          final accessMigrado =
              tokensCofre.accessToken ?? (temAccessLegado ? accessLegado : null);
          final refreshMigrado =
              tokensCofre.refreshToken ??
              (temRefreshLegado ? refreshLegado : null);
          await _armazenamentoSeguro.salvarTokens(
            accessToken: accessMigrado,
            refreshToken: refreshMigrado,
          );
          tokensCofre = TokensSessao(
            accessToken: accessMigrado,
            refreshToken: refreshMigrado,
          );
        }

        final perfilBase = PerfilEscalador.fromMap(mapa);
        if (!perfilBase.estaAutenticado) {
          if (tokensCofre.possuiTokens) {
            await _armazenamentoSeguro.limparTokens();
          }
          if (possuiChaveLegada) {
            await prefs.setString(chavePerfil, perfilBase.toJson());
          }
          return perfilBase;
        }

        final perfilHidratado = perfilBase.copyWith(
          accessToken: tokensCofre.accessToken,
          refreshToken: tokensCofre.refreshToken,
        );

        if (possuiChaveLegada) {
          await prefs.setString(chavePerfil, perfilHidratado.toJson());
        }

        return perfilHidratado;
      } catch (erro, stackTrace) {
        AppLogger.instance.logError(
          '[ArmazenamentoLocalCaderneta] JSON local de perfil corrompido; preservando chave persistida sem sobrescrita destrutiva.',
          error: erro,
          stackTrace: stackTrace,
        );
        return PerfilEscalador.criarPadrao();
      }
    }
    final perfilPadrao = PerfilEscalador.criarPadrao();
    await salvarPerfil(perfilPadrao);
    return perfilPadrao;
  }

  /// Carrega todas as ascensões ([Cadena]) salvas localmente, registrando erro e retornando
  /// lista vazia quando o JSON armazenado estiver corrompido.
  Future<List<Cadena>> carregarCadenas() async {
    await inicializar();
    final jsonCadenas = _preferencias!.getString(chaveCadenas);
    if (jsonCadenas == null || jsonCadenas.isEmpty) {
      return const [];
    }
    try {
      final lista = json.decode(jsonCadenas) as List<dynamic>;
      return [
        for (final item in lista)
          if (item is Map<String, dynamic>) Cadena.fromMap(item),
      ];
    } catch (erro, stackTrace) {
      AppLogger.instance.logError(
        '[ArmazenamentoLocalCaderneta] JSON local de cadenas corrompido.',
        error: erro,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  /// Carrega os IDs de ascensões pendentes de envio (`upsert`) para `public.cadenas`.
  Future<Set<String>> carregarIdsUpsertPendentes() =>
      _carregarConjuntoIds(chaveIdsUpsertPendentes);

  /// Carrega os IDs de ascensões pendentes de exclusão (`delete`) em `public.cadenas`.
  Future<Set<String>> carregarIdsExclusaoPendentes() =>
      _carregarConjuntoIds(chaveIdsExclusaoPendentes);

  Future<Set<String>> _carregarConjuntoIds(String chave) async {
    await inicializar();
    final bruto = _preferencias!.getString(chave);
    if (bruto == null || bruto.isEmpty) {
      return <String>{};
    }
    try {
      final lista = json.decode(bruto) as List<dynamic>;
      return lista.whereType<String>().toSet();
    } catch (erro, stackTrace) {
      AppLogger.instance.logError(
        '[ArmazenamentoLocalCaderneta] Fila de sincronização corrompida na chave $chave.',
        error: erro,
        stackTrace: stackTrace,
      );
      return <String>{};
    }
  }

  /// Persiste atomicamente a lista completa de [cadenas] quando o armazenamento está inicializado.
  Future<void> salvarCadenas(List<Cadena> cadenas) async {
    final prefs = _preferencias;
    if (prefs == null) return;
    final listaMapas = cadenas.map((c) => c.toMap()).toList();
    await prefs.setString(chaveCadenas, json.encode(listaMapas));
  }

  /// Persiste os conjuntos de IDs de mutações pendentes para sincronização offline-first.
  Future<void> salvarFilaSincronizacao({
    required Set<String> idsUpsertPendentes,
    required Set<String> idsExclusaoPendentes,
  }) async {
    final prefs = _preferencias;
    if (prefs == null) return;

    if (idsUpsertPendentes.isEmpty) {
      await prefs.remove(chaveIdsUpsertPendentes);
    } else {
      await prefs.setString(
        chaveIdsUpsertPendentes,
        json.encode(idsUpsertPendentes.toList(growable: false)),
      );
    }

    if (idsExclusaoPendentes.isEmpty) {
      await prefs.remove(chaveIdsExclusaoPendentes);
    } else {
      await prefs.setString(
        chaveIdsExclusaoPendentes,
        json.encode(idsExclusaoPendentes.toList(growable: false)),
      );
    }
  }

  /// Persiste os metadados públicos do [perfil] em [SharedPreferences] e seus tokens no cofre seguro.
  Future<void> salvarPerfil(PerfilEscalador perfil) async {
    final prefs = _preferencias;
    if (prefs == null) return;
    await prefs.setString(chavePerfil, perfil.toJson());
    await _armazenamentoSeguro.salvarTokens(
      accessToken: perfil.accessToken,
      refreshToken: perfil.refreshToken,
    );
  }

  /// Remove todas as ascensões, filas de mutação, perfil público e tokens do cofre seguro.
  Future<void> limparDadosLocais() async {
    final prefs = _preferencias;
    if (prefs == null) return;
    await prefs.remove(chaveCadenas);
    await prefs.remove(chaveIdsUpsertPendentes);
    await prefs.remove(chaveIdsExclusaoPendentes);
    await prefs.remove(chavePerfil);
    await _armazenamentoSeguro.limparTokens();
  }
}
