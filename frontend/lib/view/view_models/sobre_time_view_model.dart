// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../services/time/repositorio_contribuicoes_time.dart';

/// Estado da página "Sobre o Time": lista de contribuidores ativos, outros
/// contribuidores, créditos de croquis e linha do tempo aberta.
class SobreTimeViewModel extends ChangeNotifier {
  final RepositorioContribuicoesTime _repositorio;

  ConjuntoContribuicoesTime? _conjunto;
  String? _membroSelecionadoId;
  bool _descartado = false;

  SobreTimeViewModel({RepositorioContribuicoesTime? repositorio})
      : _repositorio = repositorio ?? RepositorioContribuicoesTime();

  /// Verdadeiro enquanto o histórico de contribuições ainda não foi carregado.
  bool get carregando => _conjunto == null;

  /// Todos os contribuidores em ordem alfabética (vazio enquanto carrega).
  List<MembroContribuidor> get membros => _conjunto?.membros ?? const [];

  /// Contribuidores atualmente ativos no projeto, em ordem alfabética.
  List<MembroContribuidor> get membrosAtivos =>
      membros.where((m) => m.emAtividade).toList(growable: false);

  /// Pessoas que contribuíram em fases anteriores, em ordem alfabética.
  List<MembroContribuidor> get outrosContribuidores =>
      membros.where((m) => !m.emAtividade).toList(growable: false);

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
