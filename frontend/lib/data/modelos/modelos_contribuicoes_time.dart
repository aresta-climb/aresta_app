// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';

/// Grau de certeza de um marco mensal do período de participação no projeto.
///
/// Existe para nunca fabricar precisão (Princípio XI do `AGENTS.md`): meses lembrados
/// de forma aproximada (`≈ mar 2026`) permanecem explícitos.
enum PrecisaoDataContribuicao {
  mes('mes'),
  mesAproximado('mes_aproximado');

  final String codigo;

  const PrecisaoDataContribuicao(this.codigo);

  static PrecisaoDataContribuicao deTexto(Object? valor) =>
      PrecisaoDataContribuicao.values.firstWhere(
        (p) => p.codigo == valor,
        orElse: () => throw FormatException(
          'Precisão de data de contribuição inválida: $valor',
        ),
      );
}

/// Área de atuação em que a pessoa contribuiu, exibida como etiqueta neutra (sem cargos).
enum AreaContribuicao {
  codigo('codigo'),
  design('design'),
  marketing('marketing'),
  growth('growth');

  final String chave;

  const AreaContribuicao(this.chave);

  static AreaContribuicao deTexto(Object? valor) =>
      AreaContribuicao.values.firstWhere(
        (a) => a.chave == valor,
        orElse: () =>
            throw FormatException('Área de contribuição inválida: $valor'),
      );

  /// Rótulo localizado da área.
  String get rotulo => switch (this) {
        AreaContribuicao.codigo => t.comunidade.timeAreaCodigo,
        AreaContribuicao.design => t.comunidade.timeAreaDesign,
        AreaContribuicao.marketing => t.comunidade.timeAreaMarketing,
        AreaContribuicao.growth => t.comunidade.timeAreaGrowth,
      };
}

/// Par imutável `(data, precisao)` usado nos extremos do período no projeto.
typedef MarcoTemporalContribuicao = ({
  DateTime data,
  PrecisaoDataContribuicao precisao,
});

final RegExp _regexAnoMes = RegExp(r'^\d{4}-\d{2}$');

/// Pessoa que contribuiu com o Aresta, sem hierarquia de cargos nem contadores de commits.
class MembroContribuidor {
  final String id;
  final String nome;
  final String foto;
  final String linkedin;
  final String github;
  final List<AreaContribuicao> areas;
  final MarcoTemporalContribuicao inicioProjeto;
  final MarcoTemporalContribuicao? fimProjeto;

  const MembroContribuidor({
    required this.id,
    required this.nome,
    required this.foto,
    required this.linkedin,
    required this.github,
    required this.areas,
    required this.inicioProjeto,
    this.fimProjeto,
  });

  /// Verdadeiro quando a pessoa segue ativa no projeto até o presente (`fimProjeto == null`).
  bool get emAtividade => fimProjeto == null;

  /// Parágrafo geral sobre a participação da pessoa obtido diretamente do `slang`.
  String resumoLocalizado(Translations textos) {
    return switch (id) {
      'eduardo' => textos.comunidade.timeResumos.eduardo,
      'evandro' => textos.comunidade.timeResumos.evandro,
      'lorena' => textos.comunidade.timeResumos.lorena,
      'renato' => textos.comunidade.timeResumos.renato,
      _ => throw StateError('Resumo não cadastrado no slang para o membro $id.'),
    };
  }

  /// Parágrafo geral sobre a participação da pessoa no [idioma] informado (via `slang`).
  String resumoNoIdioma(IdiomaApp idioma) =>
      resumoLocalizado(idioma.appLocale.buildSync());

  factory MembroContribuidor.deMapa(Map<String, dynamic> mapa) {
    final areasBrutas = mapa['areas'];
    if (areasBrutas is! List || areasBrutas.isEmpty) {
      throw const FormatException('MembroContribuidor exige ao menos uma área.');
    }
    final conjuntoAreas = areasBrutas.map(AreaContribuicao.deTexto).toSet();
    final areasOrdenadas =
        AreaContribuicao.values.where(conjuntoAreas.contains).toList();

    final inicio = _lerMarco(mapa['data_inicio'], mapa['precisao_inicio']);

    final brutoFim = mapa['data_fim'];
    final brutoPrecisaoFim = mapa['precisao_fim'];
    MarcoTemporalContribuicao? fim;
    if (brutoFim != null || brutoPrecisaoFim != null) {
      fim = _lerMarco(brutoFim, brutoPrecisaoFim);
      if (fim.data.isBefore(inicio.data)) {
        throw const FormatException(
          'data_fim anterior à data_inicio em MembroContribuidor.',
        );
      }
    }

    return MembroContribuidor(
      id: mapa['id'] as String,
      nome: mapa['nome'] as String,
      foto: mapa['foto'] as String,
      linkedin: mapa['linkedin'] as String,
      github: mapa['github'] as String,
      areas: List<AreaContribuicao>.unmodifiable(areasOrdenadas),
      inicioProjeto: inicio,
      fimProjeto: fim,
    );
  }

  static MarcoTemporalContribuicao _lerMarco(
    Object? brutoData,
    Object? brutoPrecisao,
  ) {
    final precisao = PrecisaoDataContribuicao.deTexto(brutoPrecisao);
    if (brutoData is! String || !_regexAnoMes.hasMatch(brutoData)) {
      throw FormatException('Data mensal inválida: $brutoData');
    }
    final partes = brutoData.split('-');
    final ano = int.parse(partes[0]);
    final mes = int.parse(partes[1]);
    return (data: DateTime.utc(ano, mes, 1), precisao: precisao);
  }
}

/// Crédito real de autoria e manutenção comunitária de um croqui em `aresta_db`.
class CreditoCroqui {
  final String id;
  final String nomeCroqui;
  final List<String> mantenedores;

  const CreditoCroqui({
    required this.id,
    required this.nomeCroqui,
    required this.mantenedores,
  });

  factory CreditoCroqui.deMapa(Map<String, dynamic> mapa) {
    final id = (mapa['id'] as String? ?? '').trim();
    final nome = (mapa['nome_croqui'] as String? ?? '').trim();
    final listaBruta = mapa['mantenedores'];
    if (id.isEmpty ||
        nome.isEmpty ||
        listaBruta is! List ||
        listaBruta.isEmpty) {
      throw const FormatException('CreditoCroqui inválido.');
    }
    return CreditoCroqui(
      id: id,
      nomeCroqui: nome,
      mantenedores: List<String>.unmodifiable(
        listaBruta.map((e) => (e as String).trim()),
      ),
    );
  }
}

/// Conjunto completo de contribuidores e créditos de croquis lido do asset embarcado.
class ConjuntoContribuicoesTime {
  final DateTime geradoEm;

  /// Pessoas em ordem alfabética, sem destaque individual.
  final List<MembroContribuidor> membros;

  /// Croquis com mantenedores/autores registrados no `aresta_db`, em ordem alfabética.
  final List<CreditoCroqui> creditosCroquis;

  const ConjuntoContribuicoesTime({
    required this.geradoEm,
    required this.membros,
    this.creditosCroquis = const [],
  });

  factory ConjuntoContribuicoesTime.deMapa(Map<String, dynamic> mapa) {
    final gerado = DateTime.tryParse(mapa['gerado_em'] as String? ?? '');
    if (gerado == null) {
      throw const FormatException('gerado_em inválido em contribuicoes_time.');
    }
    final membros = (mapa['membros'] as List)
        .map((m) => MembroContribuidor.deMapa(Map<String, dynamic>.from(m as Map)))
        .toList()
      ..sort((a, b) => a.nome.compareTo(b.nome));

    final creditosBrutos = (mapa['creditos_croquis'] as List?) ?? const [];
    final creditos = creditosBrutos
        .map((c) => CreditoCroqui.deMapa(Map<String, dynamic>.from(c as Map)))
        .toList()
      ..sort((a, b) => a.nomeCroqui.compareTo(b.nomeCroqui));

    return ConjuntoContribuicoesTime(
      geradoEm: gerado.toUtc(),
      membros: List<MembroContribuidor>.unmodifiable(membros),
      creditosCroquis: List<CreditoCroqui>.unmodifiable(creditos),
    );
  }

  /// Retorna o membro com [id] (falha explicitamente se não existir).
  MembroContribuidor membroPorId(String id) => membros.firstWhere(
        (m) => m.id == id,
        orElse: () => throw StateError('Contribuidor inexistente: $id'),
      );
}
