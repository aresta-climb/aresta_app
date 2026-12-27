// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../services/firebase/remote_config.dart';
import '../function_library/comunidade_functions.dart';

/// Representa um canal de comunicação oficial ou link social da comunidade Aresta.
@immutable
class ItemCanalComunidade {
  /// Título em caixa alta para exibição no card de ação.
  final String titulo;

  /// Descrição detalhada da finalidade do canal.
  final String subtitulo;

  /// URL de destino para abertura externa.
  final String url;

  /// Rótulo identificador do serviço (ex: 'WhatsApp', 'Instagram', 'Discord').
  final String rotulo;

  const ItemCanalComunidade({
    required this.titulo,
    required this.subtitulo,
    required this.url,
    required this.rotulo,
  });

  /// Dispara a navegação para o link externo com rastreamento e tratamento de erros.
  Future<bool> executar() =>
      abrirLinkExterno(url, rotulo, origem: 'comunidade');
}

/// Modelo de apresentação reativo para a seção `Aplicativo e Comunidade` integrada à aba `Perfil`.
///
/// Gerencia inscrições em [RemoteConfigService] e [ControladorIdiomaApp] com descarte
/// determinístico (`dispose`) e expõe os canais sociais sem depender de `material.dart`.
class ComunidadeViewModel extends ChangeNotifier {
  final ItemCanalComunidade? _whatsappCustomizado;
  final ItemCanalComunidade? _instagramCustomizado;
  final ItemCanalComunidade? _linkedinCustomizado;
  final ItemCanalComunidade? _discordCustomizado;
  final ItemCanalComunidade? _githubCustomizado;
  final RemoteConfigService? _servico;
  bool _descartado = false;

  /// Indica se este ViewModel já teve seus recursos liberados via [dispose].
  bool get descartado => _descartado;

  /// Cria um [ComunidadeViewModel] com canais estáticos opcionais ou observando [RemoteConfigService].
  ComunidadeViewModel({
    ItemCanalComunidade? whatsapp,
    ItemCanalComunidade? instagram,
    ItemCanalComunidade? linkedin,
    ItemCanalComunidade? discord,
    ItemCanalComunidade? github,
    RemoteConfigService? servico,
  })  : _whatsappCustomizado = whatsapp,
        _instagramCustomizado = instagram,
        _linkedinCustomizado = linkedin,
        _discordCustomizado = discord,
        _githubCustomizado = github,
        _servico = servico {
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(_aoAtualizar);
    _servico?.addListener(_aoAtualizar);
  }

  /// Cria uma instância padrão reativa conectada ao [RemoteConfigService].
  factory ComunidadeViewModel.doServico({RemoteConfigService? servico}) {
    return ComunidadeViewModel(servico: servico ?? RemoteConfigService.instance);
  }

  void _aoAtualizar() {
    if (!_descartado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _descartado = true;
    ControladorIdiomaApp.instancia.notificadorIdioma
        .removeListener(_aoAtualizar);
    _servico?.removeListener(_aoAtualizar);
    super.dispose();
  }

  RemoteConfigService get _configAtiva =>
      _servico ?? RemoteConfigService.instance;

  /// Canal oficial de conversas no WhatsApp.
  ItemCanalComunidade get whatsapp =>
      _whatsappCustomizado ??
      ItemCanalComunidade(
        titulo: t.comunidade.whatsappTitulo,
        subtitulo: t.comunidade.whatsappSub,
        url: _configAtiva.whatsappCommunityUrl,
        rotulo: 'WhatsApp',
      );

  /// Perfil oficial do projeto no Instagram.
  ItemCanalComunidade get instagram =>
      _instagramCustomizado ??
      ItemCanalComunidade(
        titulo: t.comunidade.instagramTitulo,
        subtitulo: t.comunidade.instagramSub,
        url: 'https://www.instagram.com/arestaclimb/',
        rotulo: 'Instagram',
      );

  /// Perfil institucional no LinkedIn.
  ItemCanalComunidade get linkedin =>
      _linkedinCustomizado ??
      ItemCanalComunidade(
        titulo: t.comunidade.linkedinTitulo,
        subtitulo: t.comunidade.linkedinSub,
        url: 'https://www.linkedin.com/company/arestaclimb/',
        rotulo: 'LinkedIn',
      );

  /// Servidor dos desenvolvedores e comunidade no Discord.
  ItemCanalComunidade get discord =>
      _discordCustomizado ??
      ItemCanalComunidade(
        titulo: t.comunidade.discordTitulo,
        subtitulo: t.comunidade.discordSub,
        url: _configAtiva.discordCommunityUrl,
        rotulo: 'Discord',
      );

  /// Organização e repositórios de código aberto no GitHub.
  ItemCanalComunidade get github =>
      _githubCustomizado ??
      ItemCanalComunidade(
        titulo: t.comunidade.githubTitulo,
        subtitulo: t.comunidade.githubSub,
        url: 'https://github.com/aresta-climb',
        rotulo: 'GitHub',
      );
}
