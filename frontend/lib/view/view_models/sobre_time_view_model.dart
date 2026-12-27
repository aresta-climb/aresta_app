// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../services/firebase/remote_config.dart';
import '../../services/time/repositorio_contribuicoes_time.dart';

/// Estado da página "Sobre o Time": lista de contribuidores, créditos de croquis,
/// URL da comunidade Discord e linha do tempo aberta.
class SobreTimeViewModel extends ChangeNotifier {
  final RepositorioContribuicoesTime _repositorio;
  final RemoteConfigService? _remoteConfig;

  ConjuntoContribuicoesTime? _conjunto;
  String? _membroSelecionadoId;
  bool _descartado = false;

  SobreTimeViewModel({
    RepositorioContribuicoesTime? repositorio,
    RemoteConfigService? remoteConfig,
  })  : _repositorio = repositorio ?? RepositorioContribuicoesTime(),
        _remoteConfig = remoteConfig;

  /// URL atual da comunidade oficial no Discord configurada em [RemoteConfigService].
  String get urlComunidadeDiscord =>
      (_remoteConfig ?? RemoteConfigService.instance).discordCommunityUrl;

  /// Verdadeiro enquanto o histórico de contribuições ainda não foi carregado.
  bool get carregando => _conjunto == null;

  /// Contribuidores em ordem alfabética (vazio enquanto carrega).
  List<MembroContribuidor> get membros => _conjunto?.membros ?? const [];

  /// Créditos reais de autoria e manutenção dos croquis do `aresta_db` em ordem alfabética.
  List<CreditoCroqui> get creditosCroquis =>
      _conjunto?.creditosCroquis ?? const [];

  /// Pessoa cuja linha do tempo está aberta (`null` quando fechada).
  MembroContribuidor? get membroSelecionado {
    final id = _membroSelecionadoId;
    return id == null ? null : _conjunto!.membroPorId(id);
  }

  /// Carrega o asset de contribuições; erros de formato propagam (defeito de build).
  Future<void> carregar() async {
    final conjunto = await _repositorio.carregar();
    if (_descartado) return;
    _conjunto = conjunto;
    notifyListeners();
  }

  /// Abre a linha do tempo de [id].
  void selecionarMembro(String id) {
    _membroSelecionadoId = id;
    notifyListeners();
  }

  /// Fecha a linha do tempo aberta; retorna `true` se havia uma aberta (para o botão voltar).
  bool fecharLinhaTempo() {
    if (_membroSelecionadoId == null) return false;
    _membroSelecionadoId = null;
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
