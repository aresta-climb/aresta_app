// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';

/// Tipos de entidades suportadas pelo fluxo unificado de compartilhamento.
enum TipoEntidadeCompartilhavel {
  pico('pico'),
  grupo('grupo'),
  setor('setor'),
  via('via');

  /// Código canônico enviado na telemetria e na geração de nomes de arquivo.
  final String codigoTelemetria;

  const TipoEntidadeCompartilhavel(this.codigoTelemetria);
}

/// Selo esportivo pessoal opcional exibido no cartão de uma escalada compartilhada.
///
/// Por design, não armazena notas privadas da caderneta para impedir qualquer
/// exposição acidental de anotações pessoais nos Stories.
@immutable
class SeloPessoalCompartilhamento {
  /// Indica se a melhor ascensão registrada é uma cadena completa (`true`) ou tentativa (`false`).
  final bool ehCadena;

  /// Texto resumido pré-formatado (ex.: `'Encadenada em 14/09 (Flash)'`).
  final String textoResumo;

  /// Cria uma instância imutável de [SeloPessoalCompartilhamento].
  const SeloPessoalCompartilhamento({
    required this.ehCadena,
    required this.textoResumo,
  });
}

/// Modelo de domínio/apresentação puro, imutável e unificado que alimenta o cartão visual
/// editorial e o compartilhamento de link rápido para Pico, Grupo, Setor ou Escalada.
@immutable
class DadosCartaoCompartilhamento {
  /// Tipo semântico da entidade compartilhada.
  final TipoEntidadeCompartilhavel tipoEntidade;

  /// Identificador do croqui (`id_slug`).
  final String idCroqui;

  /// Identificador universal (NanoID 14c) usado na URL curta `aresta.cc/s/<uid>`.
  final String uid;

  /// Título principal exibido no cartão.
  final String titulo;

  /// Subtítulo contextual de localização (ex.: `'Pedra Grande • Setor Principal'`).
  final String subtituloLocalizacao;

  /// Etiqueta de categoria em caixa alta exibida no topo do cartão.
  final String etiquetaCategoria;

  /// Graduação em destaque à direita do título (apenas para escaladas com grau definido).
  final String? grauDestaque;

  /// Indica se a via compartilhada é clássica/destaque do setor.
  final bool ehClassica;

  /// Lista compacta de chips de resumo técnico ou estatístico.
  final List<String> chipsResumo;

  /// Selo pessoal de cadena ou tentativa, quando aplicável.
  final SeloPessoalCompartilhamento? seloPessoal;

  /// Caminho relativo ou URL da imagem heroica resolvida em cascata.
  final String? caminhoImagemHeroi;

  /// Rótulo identificador da linha no croqui (ex.: `'4'`), quando disponível.
  final String? rotuloLinhaNoMapa;

  /// Nome legível do pico associado, usado na formatação da mensagem de link.
  final String nomePico;

  /// Nome do grupo associado, quando aplicável.
  final String? nomeGrupo;

  /// Nome do setor associado, quando aplicável.
  final String? nomeSetor;

  /// Localização textual do pico (ex.: `'Igarapé - MG'`), quando aplicável.
  final String? localizacaoPico;

  /// Cria uma instância imutável de [DadosCartaoCompartilhamento].
  const DadosCartaoCompartilhamento({
    required this.tipoEntidade,
    required this.idCroqui,
    required this.uid,
    required this.titulo,
    required this.subtituloLocalizacao,
    required this.etiquetaCategoria,
    required this.nomePico,
    this.grauDestaque,
    this.ehClassica = false,
    this.chipsResumo = const [],
    this.seloPessoal,
    this.caminhoImagemHeroi,
    this.rotuloLinhaNoMapa,
    this.nomeGrupo,
    this.nomeSetor,
    this.localizacaoPico,
  });
}
