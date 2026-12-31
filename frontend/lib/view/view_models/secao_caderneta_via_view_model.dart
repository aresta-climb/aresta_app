// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/cadena.dart';
import '../../data/modelos/tipo_escalada.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../services/caderneta/repositorio_caderneta.dart';
import '../../services/comunidade/repositorio_interacoes_via.dart';
import '../../utils/formatador_escalada.dart';
import 'registro_cadena_view_model.dart';

/// Modelo de apresentação (MVVM) do bloco de Caderneta Esportiva exibido na tela de detalhes da Via.
///
/// Isola completamente a camada de UI ([SecaoCadernetaVia] e [ViaPage]) do acesso direto a
/// singletons de serviço, consultas de melhor ascensão, extração de graus Protobuf e
/// formatação de rótulos esportivos.
class SecaoCadernetaViaViewModel extends ChangeNotifier {
  /// Escalada Protobuf atualmente exibida na tela de detalhes.
  final Escalada escalada;

  /// Identificador canônico (`id_slug`) do pico pai encaminhado às interações comunitárias.
  final String cragId;

  /// Repositório local-first da caderneta esportiva.
  final RepositorioCaderneta repositorio;

  /// Repositório comunitário encaminhado ao modal de registro de ascensão.
  final RepositorioInteracoesVia repositorioInteracoes;

  /// Inicializa o ViewModel conectando ouvintes reativos à caderneta e ao idioma.
  SecaoCadernetaViaViewModel({
    required this.escalada,
    required this.cragId,
    RepositorioCaderneta? repositorio,
    RepositorioInteracoesVia? repositorioInteracoes,
  }) : repositorio = repositorio ?? RepositorioCadernetaLocal.instancia,
       repositorioInteracoes =
           repositorioInteracoes ?? RepositorioInteracoesViaMemoria.instancia {
    this.repositorio.cadenasNotifier.addListener(_aoAtualizar);
    this.repositorio.perfilNotifier.addListener(_aoAtualizar);
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(_aoAtualizar);
  }

  void _aoAtualizar() => notifyListeners();

  @override
  void dispose() {
    repositorio.cadenasNotifier.removeListener(_aoAtualizar);
    repositorio.perfilNotifier.removeListener(_aoAtualizar);
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _aoAtualizar,
    );
    super.dispose();
  }

  /// Indica se existe uma sessão autenticada ativa para registrar ascensões na caderneta.
  bool get usuarioEstaAutenticado =>
      repositorio.perfilNotifier.value.estaAutenticado;

  /// Melhor ascensão ou tentativa já registrada para esta escalada, se houver.
  Cadena? get melhorAscensao =>
      escalada.hasUid() && escalada.uid.isNotEmpty
          ? repositorio.obterMelhorAscensao(escalada.uid)
          : null;

  /// Indica se existe ao menos um registro (cadena ou tentativa) para a escalada.
  bool get possuiAscensao => melhorAscensao != null;

  /// Indica se a melhor ascensão registrada corresponde a um encadenamento completo.
  bool get isCadena => melhorAscensao?.isCadena ?? false;

  /// Texto resumido do selo esportivo (ex.: `'Encadenada em 14/09 (Flash)'` ou `'Tentativa em 03/05'`).
  String? get resumoAscensao {
    final ascensao = melhorAscensao;
    if (ascensao == null) return null;

    final dia = ascensao.dataAscensao.day.toString().padLeft(2, '0');
    final mes = ascensao.dataAscensao.month.toString().padLeft(2, '0');
    if (ascensao.isCadena) {
      return t.caderneta.encadenadaEm(data: '$dia/$mes', estilo: ascensao.tipoAscensao.rotulo);
    }
    return t.caderneta.tentativaEm(data: '$dia/$mes');
  }

  /// Notas privadas formatadas entre aspas tipográficas, ou `null` quando vazias.
  String? get citacaoNotasPrivadas {
    final notas = melhorAscensao?.notasPrivadas ?? '';
    if (notas.isEmpty) return null;
    return '“$notas”';
  }

  /// Rótulo contextual do botão de ação principal.
  String get rotuloBotao => possuiAscensao
      ? t.caderneta.novaAscensaoBtn
      : t.caderneta.registrarCadenaBtn;

  /// Constrói um [RegistroCadenaViewModel] pré-configurado com os metadados da [escalada].
  RegistroCadenaViewModel criarViewModelRegistro() {
    final ehBoulder = escalada.whichTipo() == Escalada_Tipo.boulder;
    final ehHighline = escalada.whichTipo() == Escalada_Tipo.highline;
    final tipoEscalada = ehBoulder ? TipoEscalada.boulder : TipoEscalada.guiado;
    final codigoOficial = obterCodigoGrauOficial(escalada);
    final deltaExistente = escalada.hasUid() && escalada.uid.isNotEmpty
        ? (repositorioInteracoes.obterDeltaVotoUsuario(escalada.uid) ?? 0)
        : 0;

    return RegistroCadenaViewModel(
      picoId: cragId,
      escaladaUid: escalada.uid,
      nomeEscalada: obterNomeEscalada(escalada),
      tipoEscaladaPadrao: tipoEscalada,
      grauSugerido: codigoOficial,
      codigoGrauOficial: codigoOficial,
      deltaGrauInicial: deltaExistente,
      ehBoulder: ehBoulder,
      exibirContribuicaoPublica:
          !ehHighline && escalada.hasUid() && escalada.uid.trim().isNotEmpty,
      repositorio: repositorio,
      repositorioInteracoes: repositorioInteracoes,
    );
  }
}
