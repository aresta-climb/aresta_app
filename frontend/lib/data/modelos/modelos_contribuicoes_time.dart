// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../idioma/tradutor_app.dart';

/// Grau de certeza da data de uma contribuição, preservado do registro original.
///
/// Existe para nunca fabricar precisão (Princípio XI do `AGENTS.md`): uma contribuição
/// lembrada como "mês passado" é exibida como aproximada, e uma sem data fica sem data.
enum PrecisaoDataContribuicao {
  dia('dia'),
  mes('mes'),
  mesAproximado('mes_aproximado'),
  semData('sem_data');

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

/// Área de atuação de uma contribuição, exibida como etiqueta neutra (sem cargos).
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
        AreaContribuicao.codigo => tr(ChaveTexto.timeAreaCodigo),
        AreaContribuicao.design => tr(ChaveTexto.timeAreaDesign),
        AreaContribuicao.marketing => tr(ChaveTexto.timeAreaMarketing),
        AreaContribuicao.growth => tr(ChaveTexto.timeAreaGrowth),
      };
}

/// Contribuição individual na linha do tempo de uma pessoa.
sealed class ContribuicaoTime {
  /// Primeiro instante coberto pela contribuição (`null` quando não há data registrada).
  final DateTime? data;
  final PrecisaoDataContribuicao precisao;
  final AreaContribuicao area;

  const ContribuicaoTime({
    required this.data,
    required this.precisao,
    required this.area,
  });

  factory ContribuicaoTime.deMapa(Map<String, dynamic> mapa) {
    final precisao = PrecisaoDataContribuicao.deTexto(mapa['precisao']);
    final data = _lerData(mapa['data'], precisao);
    return switch (mapa['fonte']) {
      'git' => ContribuicaoGit(
          data: data!,
          repositorio: mapa['repositorio'] as String,
          totalCommits: (mapa['total_commits'] as num).toInt(),
          escopos: List<String>.unmodifiable(mapa['escopos'] as List),
        ),
      'registro_equipe' => ContribuicaoRegistroEquipe(
          data: data,
          precisao: precisao,
          area: AreaContribuicao.deTexto(mapa['area']),
          textos: Map<String, String>.unmodifiable(
            Map<String, String>.from(mapa['textos'] as Map),
          ),
        ),
      final fonte =>
        throw FormatException('Fonte de contribuição inválida: $fonte'),
    };
  }

  static DateTime? _lerData(Object? bruto, PrecisaoDataContribuicao precisao) {
    if (precisao == PrecisaoDataContribuicao.semData) {
      if (bruto != null) {
        throw const FormatException('Contribuição sem data não pode ter data.');
      }
      return null;
    }
    final texto = bruto is String ? bruto : '';
    final completo =
        precisao == PrecisaoDataContribuicao.dia ? texto : '$texto-01';
    final data = DateTime.tryParse(completo);
    if (data == null) {
      throw FormatException('Data de contribuição inválida: $bruto');
    }
    return DateTime.utc(data.year, data.month, data.day);
  }
}

/// Atividade real agregada de um mês em um repositório `git` do Aresta.
final class ContribuicaoGit extends ContribuicaoTime {
  final String repositorio;
  final int totalCommits;
  final List<String> escopos;

  ContribuicaoGit({
    required DateTime super.data,
    required this.repositorio,
    required this.totalCommits,
    required this.escopos,
  }) : super(
          precisao: PrecisaoDataContribuicao.mes,
          area: AreaContribuicao.codigo,
        );
}

/// Contribuição não versionada (design, marketing, growth) registrada pela equipe.
final class ContribuicaoRegistroEquipe extends ContribuicaoTime {
  final Map<String, String> textos;

  const ContribuicaoRegistroEquipe({
    required super.data,
    required super.precisao,
    required super.area,
    required this.textos,
  });

  /// Texto da contribuição no idioma informado (todos os idiomas são obrigatórios no asset).
  String textoNoIdioma(IdiomaApp idioma) {
    final texto = textos[idioma.codigoIso];
    if (texto == null) {
      throw StateError(
        'Contribuição sem tradução para ${idioma.codigoIso}.',
      );
    }
    return texto;
  }
}

/// Pessoa que contribuiu com o Aresta, sem hierarquia de cargos.
class MembroContribuidor {
  final String id;
  final String nome;
  final String foto;
  final String linkedin;
  final String github;

  /// Contribuições datadas da mais recente para a mais antiga, seguidas das sem data.
  final List<ContribuicaoTime> contribuicoes;

  const MembroContribuidor({
    required this.id,
    required this.nome,
    required this.foto,
    required this.linkedin,
    required this.github,
    required this.contribuicoes,
  });

  factory MembroContribuidor.deMapa(Map<String, dynamic> mapa) {
    final contribuicoes = (mapa['contribuicoes'] as List)
        .map((c) => ContribuicaoTime.deMapa(Map<String, dynamic>.from(c as Map)))
        .toList()
      ..sort(_compararMaisRecentePrimeiro);
    return MembroContribuidor(
      id: mapa['id'] as String,
      nome: mapa['nome'] as String,
      foto: mapa['foto'] as String,
      linkedin: mapa['linkedin'] as String,
      github: mapa['github'] as String,
      contribuicoes: List<ContribuicaoTime>.unmodifiable(contribuicoes),
    );
  }

  static int _compararMaisRecentePrimeiro(
    ContribuicaoTime a,
    ContribuicaoTime b,
  ) {
    final da = a.data;
    final db = b.data;
    if (da == null || db == null) {
      return (da == null ? 1 : 0) - (db == null ? 1 : 0);
    }
    return db.compareTo(da);
  }

  /// Contribuições com data registrada (mais recente primeiro).
  List<ContribuicaoTime> get contribuicoesDatadas =>
      contribuicoes.where((c) => c.data != null).toList(growable: false);

  /// Contribuições registradas sem data ("ao longo do projeto").
  List<ContribuicaoTime> get contribuicoesSemData =>
      contribuicoes.where((c) => c.data == null).toList(growable: false);

  /// Primeira contribuição datada (`null` se não houver nenhuma).
  ContribuicaoTime? get primeiraContribuicaoDatada {
    final datadas = contribuicoesDatadas;
    return datadas.isEmpty ? null : datadas.last;
  }

  /// Contribuição datada mais recente (`null` se não houver nenhuma).
  ContribuicaoTime? get ultimaContribuicaoDatada {
    final datadas = contribuicoesDatadas;
    return datadas.isEmpty ? null : datadas.first;
  }

  /// Áreas em que a pessoa contribuiu, na ordem declarada em [AreaContribuicao].
  List<AreaContribuicao> get areas {
    final presentes = contribuicoes.map((c) => c.area).toSet();
    return AreaContribuicao.values.where(presentes.contains).toList();
  }
}

/// Conjunto completo de contribuidores lido de `assets/dados/contribuicoes_time.json`.
class ConjuntoContribuicoesTime {
  final DateTime geradoEm;

  /// Pessoas em ordem alfabética, sem destaque individual.
  final List<MembroContribuidor> membros;

  const ConjuntoContribuicoesTime({
    required this.geradoEm,
    required this.membros,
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
    return ConjuntoContribuicoesTime(
      geradoEm: gerado.toUtc(),
      membros: List<MembroContribuidor>.unmodifiable(membros),
    );
  }

  /// Retorna o membro com [id] (falha explicitamente se não existir).
  MembroContribuidor membroPorId(String id) =>
      membros.firstWhere(
        (m) => m.id == id,
        orElse: () => throw StateError('Contribuidor inexistente: $id'),
      );
}
