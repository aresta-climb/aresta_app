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

/// Par imutável `(data, precisao)` usado nos extremos do período de atividade.
typedef MarcoTemporalContribuicao = ({
  DateTime data,
  PrecisaoDataContribuicao precisao,
});

/// Contribuição individual na linha do tempo de uma pessoa.
sealed class ContribuicaoTime {
  /// Primeiro instante coberto pela contribuição (`null` quando não há data registrada).
  final DateTime? data;
  final PrecisaoDataContribuicao precisao;

  /// Instante final opcional quando a contribuição cobriu um intervalo contínuo.
  final DateTime? dataFim;
  final PrecisaoDataContribuicao? precisaoFim;
  final AreaContribuicao area;

  const ContribuicaoTime({
    required this.data,
    required this.precisao,
    this.dataFim,
    this.precisaoFim,
    required this.area,
  });

  /// Instante usado para ordenar a linha do tempo da mais recente para a mais antiga.
  DateTime? get dataOrdenacao => dataFim ?? data;

  factory ContribuicaoTime.deMapa(Map<String, dynamic> mapa) {
    final precisao = PrecisaoDataContribuicao.deTexto(mapa['precisao']);
    final data = _lerData(mapa['data'], precisao);
    final brutoFim = mapa['data_fim'];
    final brutoPrecisaoFim = mapa['precisao_fim'];
    DateTime? dataFim;
    PrecisaoDataContribuicao? precisaoFim;
    if (brutoFim != null || brutoPrecisaoFim != null) {
      if (data == null || brutoFim == null || brutoPrecisaoFim == null) {
        throw const FormatException(
          'Intervalo final incompleto em ContribuicaoTime.',
        );
      }
      precisaoFim = PrecisaoDataContribuicao.deTexto(brutoPrecisaoFim);
      dataFim = _lerData(brutoFim, precisaoFim);
      if (dataFim == null || dataFim.isBefore(data)) {
        throw const FormatException(
          'data_fim anterior à data inicial em ContribuicaoTime.',
        );
      }
    }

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
          dataFim: dataFim,
          precisaoFim: precisaoFim,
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
    super.dataFim,
    super.precisaoFim,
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
    final da = a.dataOrdenacao;
    final db = b.dataOrdenacao;
    if (da == null || db == null) {
      return (da == null ? 1 : 0) - (db == null ? 1 : 0);
    }
    final cmpFim = db.compareTo(da);
    if (cmpFim != 0) return cmpFim;
    return b.data!.compareTo(a.data!);
  }

  /// Contribuições com data registrada (mais recente primeiro).
  List<ContribuicaoTime> get contribuicoesDatadas =>
      contribuicoes.where((c) => c.data != null).toList(growable: false);

  /// Contribuições registradas sem data ("ao longo do projeto").
  List<ContribuicaoTime> get contribuicoesSemData =>
      contribuicoes.where((c) => c.data == null).toList(growable: false);

  /// Marco mais antigo de contribuição datada (`null` quando não há datas).
  MarcoTemporalContribuicao? get inicioAtividade {
    MarcoTemporalContribuicao? menor;
    for (final c in contribuicoesDatadas) {
      final d = c.data!;
      if (menor == null || d.isBefore(menor.data)) {
        menor = (data: d, precisao: c.precisao);
      }
    }
    return menor;
  }

  /// Marco mais recente de contribuição datada, considerando `dataFim` quando houver intervalo.
  MarcoTemporalContribuicao? get fimAtividade {
    MarcoTemporalContribuicao? maior;
    for (final c in contribuicoesDatadas) {
      final d = c.dataFim ?? c.data!;
      final p = c.dataFim != null ? c.precisaoFim! : c.precisao;
      if (maior == null || d.isAfter(maior.data)) {
        maior = (data: d, precisao: p);
      }
    }
    return maior;
  }

  /// Áreas em que a pessoa contribuiu, na ordem declarada em [AreaContribuicao].
  List<AreaContribuicao> get areas {
    final presentes = contribuicoes.map((c) => c.area).toSet();
    return AreaContribuicao.values.where(presentes.contains).toList();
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
