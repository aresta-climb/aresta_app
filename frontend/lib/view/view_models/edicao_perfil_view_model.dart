// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../../i18n/generated/strings.g.dart';

/// Resultado validado e imutável devolvido pelo diálogo unificado de completar/editar perfil.
@immutable
class ResultadoEdicaoPerfil {
  /// Nome público de exibição normalizado (`1..50` caracteres).
  final String nome;

  /// URL ou Data URI da foto selecionada, ou `null` quando utilizando avatar padrão.
  final String? fotoUrl;

  /// Indica se o escalador optou explicitamente por remover a foto personalizada e voltar ao avatar padrão.
  final bool removerFoto;

  /// Clube, federação ou associação normalizada (`<= 160` caracteres), ou `null` quando não associado.
  final String? clubeAssociacao;

  /// Cria uma instância imutável de [ResultadoEdicaoPerfil].
  const ResultadoEdicaoPerfil({
    required this.nome,
    this.fotoUrl,
    this.removerFoto = false,
    this.clubeAssociacao,
  });
}

/// ViewModel (MVVM) responsável pelo estado unificado de conclusão de cadastro (1º login)
/// e edição do perfil público (`DialogoEditarPerfil`), mantendo o widget declarativo (Dumb UI).
class EdicaoPerfilViewModel extends ChangeNotifier {
  final Future<String?> Function()? _aoSelecionarNovaFoto;
  final String? _clubePreservado;

  /// Indica se o diálogo está operando no modo obrigatório de 1º login sem perfil remoto.
  final bool modoOnboardingPrimeiroLogin;

  String _nomeDigitado;
  String? _fotoUrlExibida;
  bool _removerFoto = false;
  String? _erroValidacao;
  bool _descartado = false;

  void _notificarSeAtivo() {
    if (!_descartado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }

  /// Cria uma instância de [EdicaoPerfilViewModel].
  EdicaoPerfilViewModel({
    required String nomeInicial,
    String? fotoUrlInicial,
    String? clubeInicial,
    this.modoOnboardingPrimeiroLogin = false,
    Future<String?> Function()? aoSelecionarNovaFoto,
  }) : _nomeDigitado = nomeInicial,
       _fotoUrlExibida =
           (fotoUrlInicial != null && fotoUrlInicial.trim().isNotEmpty)
           ? fotoUrlInicial.trim()
           : null,
       _clubePreservado = normalizarClubeAssociacao(clubeInicial),
       _aoSelecionarNovaFoto = aoSelecionarNovaFoto;

  /// Texto atual do nome esportivo em edição.
  String get nomeDigitado => _nomeDigitado;

  /// URL ou Data URI atualmente exibida para o avatar no diálogo (`null` para avatar padrão Aresta).
  String? get fotoUrlExibida => _fotoUrlExibida;

  /// Indica se há uma foto personalizada ativa diferente do avatar padrão Aresta.
  bool get possuiFotoPersonalizada =>
      _fotoUrlExibida != null && _fotoUrlExibida!.trim().isNotEmpty;

  /// Indica se o escalador escolheu reverter para o avatar padrão Aresta.
  bool get removerFoto => _removerFoto;

  /// Indica se a ação de trocar foto está habilitada no contexto atual.
  bool get permiteAlterarFoto => _aoSelecionarNovaFoto != null;

  /// Mensagem de erro de validação do nome público, quando presente.
  String? get erroValidacao => _erroValidacao;

  /// Atualiza o texto digitado do nome, limpando erro de validação anterior quando houver.
  void definirNome(String valor) {
    _nomeDigitado = valor;
    if (_erroValidacao != null && valor.trim().isNotEmpty) {
      _erroValidacao = null;
      _notificarSeAtivo();
    }
  }

  /// Remove a foto personalizada atual e volta para o avatar padrão do Aresta.
  void usarAvatarPadrao() {
    _fotoUrlExibida = null;
    _removerFoto = true;
    _notificarSeAtivo();
  }

  /// Aciona o seletor de foto injetado e atualiza [fotoUrlExibida] quando uma nova imagem válida retorna.
  Future<void> selecionarNovaFoto() async {
    final seletor = _aoSelecionarNovaFoto;
    if (seletor == null) return;

    final novaFoto = await seletor();
    if (_descartado) return;
    if (novaFoto != null && novaFoto.trim().isNotEmpty) {
      _fotoUrlExibida = novaFoto.trim();
      _removerFoto = false;
      _notificarSeAtivo();
    }
  }

  /// Valida os campos do formulário e constrói [ResultadoEdicaoPerfil], ou retorna `null` populando [erroValidacao].
  ResultadoEdicaoPerfil? validarEConstruirResultado() {
    final limpo = _nomeDigitado.trim();
    if (limpo.isEmpty) {
      _erroValidacao = t.perfil.nomeObrigatorioErro;
      _notificarSeAtivo();
      return null;
    }

    _erroValidacao = null;
    final nomeTruncado = limpo.length > limiteCaracteresNomePublico
        ? limpo.substring(0, limiteCaracteresNomePublico)
        : limpo;

    return ResultadoEdicaoPerfil(
      nome: nomeTruncado,
      fotoUrl: _removerFoto ? null : _fotoUrlExibida,
      removerFoto: _removerFoto,
      clubeAssociacao: _clubePreservado,
    );
  }
}
