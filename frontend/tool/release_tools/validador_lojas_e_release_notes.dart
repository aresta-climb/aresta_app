// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';

import 'package:frontend/aresta_api/openapi/generated/dart/idiomas_oficiais.dart';
import 'package:yaml/yaml.dart';

/// Limite máximo de caracteres (code points Unicode) para o título na Google Play.
const int limiteTituloGooglePlay = 30;

/// Limite máximo de caracteres para a descrição curta na Google Play.
const int limiteDescricaoCurtaGooglePlay = 80;

/// Limite máximo de caracteres para a descrição completa na Google Play.
const int limiteDescricaoCompletaGooglePlay = 4000;

/// Limite máximo de caracteres para o nome na App Store Connect.
const int limiteNomeAppStore = 30;

/// Limite máximo de caracteres para o subtítulo na App Store Connect.
const int limiteSubtituloAppStore = 30;

/// Limite máximo de caracteres para o campo `keywords` na App Store Connect.
const int limitePalavrasChaveAppStore = 100;

/// Limite máximo de caracteres para o texto promocional na App Store Connect.
const int limiteTextoPromocionalAppStore = 170;

/// Limite máximo de caracteres para a descrição na App Store Connect.
const int limiteDescricaoAppStore = 4000;

/// Limite máximo de caracteres para cada idioma das notas de lançamento (`release_notes`).
const int limiteNotasLancamento = 500;

/// Limite máximo de caracteres do título de legenda no roteiro de screenshots.
const int limiteTituloLegendaScreenshot = 60;

/// Limite máximo de caracteres do subtítulo de legenda no roteiro de screenshots.
const int limiteSubtituloLegendaScreenshot = 110;

/// Quantidade canônica de telas exigidas no roteiro de screenshots das lojas.
const int totalTelasObrigatoriasRoteiro = 5;

/// Resoluções oficiais exigidas para composição dos screenshots das lojas.
const int larguraGooglePlayOficial = 1080;
const int alturaGooglePlayOficial = 1920;
const int larguraAppStore69Oficial = 1320;
const int alturaAppStore69Oficial = 2868;

/// Extensões binárias de imagem proibidas sob o diretório versionado `lojas/`.
const Set<String> extensoesBinariasProibidasLojas = <String>{
  '.png',
  '.jpg',
  '.jpeg',
  '.webp',
  '.gif',
  '.bmp',
  '.ico',
  '.tif',
  '.tiff',
  '.avif',
};

/// Configuração de URLs canônicas do produto usadas para validar as fichas por idioma.
class ConfiguracaoUrlsProdutoLojas {
  final String origemSite;
  final String caminhoPrivacidade;
  final String caminhoSuporte;
  final String? caminhoMarketingLocalizado;
  final String? urlMarketingFixa;

  const ConfiguracaoUrlsProdutoLojas({
    this.origemSite = 'https://arestaclimb.com',
    this.caminhoPrivacidade = '/politica-de-privacidade',
    this.caminhoSuporte = '/contato',
    this.caminhoMarketingLocalizado = '/app',
    this.urlMarketingFixa,
  });

  String privacidadeEsperada(MetadadosIdiomaAresta idioma) =>
      '$origemSite${idioma.prefixoWeb}$caminhoPrivacidade';

  String suporteEsperada(MetadadosIdiomaAresta idioma) =>
      '$origemSite${idioma.prefixoWeb}$caminhoSuporte';

  String marketingEsperada(MetadadosIdiomaAresta idioma) =>
      urlMarketingFixa ??
      '$origemSite${idioma.prefixoWeb}${caminhoMarketingLocalizado ?? ''}';
}

/// Ficha de loja validada para um dos 9 idiomas oficiais.
class FichaLojaIdioma {
  final String tituloGooglePlay;
  final String descricaoCurtaGooglePlay;
  final String descricaoCompletaGooglePlay;
  final String nomeAppStore;
  final String subtituloAppStore;
  final String palavrasChaveAppStore;
  final String textoPromocionalAppStore;
  final String descricaoAppStore;
  final String urlPrivacidade;
  final String urlSuporte;
  final String urlMarketing;

  const FichaLojaIdioma({
    required this.tituloGooglePlay,
    required this.descricaoCurtaGooglePlay,
    required this.descricaoCompletaGooglePlay,
    required this.nomeAppStore,
    required this.subtituloAppStore,
    required this.palavrasChaveAppStore,
    required this.textoPromocionalAppStore,
    required this.descricaoAppStore,
    required this.urlPrivacidade,
    required this.urlSuporte,
    required this.urlMarketing,
  });
}

/// Legenda localizada de uma tela do roteiro de screenshots.
class LegendaScreenshotIdioma {
  final String titulo;
  final String subtitulo;

  const LegendaScreenshotIdioma({
    required this.titulo,
    required this.subtitulo,
  });
}

/// Definição canônica de uma tela no roteiro de screenshots das lojas.
class TelaRoteiroScreenshot {
  final String id;
  final String rotaChave;
  final String dispositivoAlvo;
  final String tema;
  final Map<String, LegendaScreenshotIdioma> legendasPorBcp47;

  const TelaRoteiroScreenshot({
    required this.id,
    required this.rotaChave,
    required this.dispositivoAlvo,
    required this.tema,
    required this.legendasPorBcp47,
  });
}

/// Roteiro completo de screenshots validado.
class RoteiroScreenshotsLojas {
  final String? croquiReferencia;
  final int larguraGooglePlay;
  final int alturaGooglePlay;
  final int larguraAppStore69;
  final int alturaAppStore69;
  final List<TelaRoteiroScreenshot> telas;

  const RoteiroScreenshotsLojas({
    required this.croquiReferencia,
    required this.larguraGooglePlay,
    required this.alturaGooglePlay,
    required this.larguraAppStore69,
    required this.alturaAppStore69,
    required this.telas,
  });
}

/// Resultado da validação do diretório `lojas/metadados/`.
class ResultadoValidacaoFichasLojas {
  final Map<String, FichaLojaIdioma> fichasPorBcp47;
  final RoteiroScreenshotsLojas? roteiro;
  final List<String> erros;

  const ResultadoValidacaoFichasLojas({
    required this.fichasPorBcp47,
    required this.roteiro,
    required this.erros,
  });

  bool get valido => erros.isEmpty;
}

/// Resultado da validação do JSON estrito de `release_notes` nos 9 idiomas oficiais.
class ResultadoValidacaoNotasLancamento {
  final Map<String, String> notasPorBcp47;
  final List<String> erros;

  const ResultadoValidacaoNotasLancamento({
    required this.notasPorBcp47,
    required this.erros,
  });

  bool get valido => erros.isEmpty;
}

/// Normaliza finais de linha CRLF para LF e mede o comprimento em Unicode code points (`runes`),
/// coincidindo exatamente com `len()` em Python e com os contadores de Google Play e App Store Connect.
int contarCaracteresLoja(String texto) =>
    texto.replaceAll('\r\n', '\n').runes.length;

String _normalizarTexto(String texto) =>
    texto.replaceAll('\r\n', '\n').trim();

bool _possuiCabecalhoSpdxYaml(String conteudo) {
  final linhas = conteudo.replaceAll('\r\n', '\n').split('\n');
  if (linhas.length < 2) return false;
  final l1 = linhas[0].trim();
  final l2 = linhas[1].trim();
  return l1.contains('SPDX-FileCopyrightText:') &&
      l2 == '# SPDX-License-Identifier: MPL-2.0';
}

/// Valida o contrato JSON estrito de `release_notes` exigindo exatamente as 9 chaves BCP 47
/// declaradas em [catalogoIdiomasOficiaisAresta], com textos não vazios e <= 500 runes.
ResultadoValidacaoNotasLancamento validarNotasLancamentoJson(String jsonBruto) {
  final erros = <String>[];
  final limpo = jsonBruto.trim();
  if (limpo.isEmpty) {
    return const ResultadoValidacaoNotasLancamento(
      notasPorBcp47: <String, String>{},
      erros: <String>[
        'As notas de lançamento (release_notes) estão vazias. Informe um objeto JSON com os 9 idiomas oficiais.',
      ],
    );
  }

  Object? decodificado;
  try {
    decodificado = jsonDecode(limpo);
  } on FormatException catch (e) {
    return ResultadoValidacaoNotasLancamento(
      notasPorBcp47: const <String, String>{},
      erros: <String>[
        'release_notes não é um JSON válido (texto solto não é mais aceito): ${e.message}',
      ],
    );
  }

  if (decodificado is! Map<String, dynamic>) {
    return const ResultadoValidacaoNotasLancamento(
      notasPorBcp47: <String, String>{},
      erros: <String>[
        'release_notes deve ser um objeto JSON mapeando as 9 tags BCP 47 oficiais para strings.',
      ],
    );
  }

  final esperados = <String>{
    for (final idioma in catalogoIdiomasOficiaisAresta) idioma.codigoBcp47,
  };
  final recebidos = decodificado.keys.toSet();

  final ausentes = esperados.difference(recebidos).toList()..sort();
  final desconhecidos = recebidos.difference(esperados).toList()..sort();
  if (ausentes.isNotEmpty) {
    erros.add('Idioma(s) oficial(is) ausente(s) em release_notes: ${ausentes.join(', ')}');
  }
  if (desconhecidos.isNotEmpty) {
    erros.add('Chave(s) desconhecida(s) em release_notes: ${desconhecidos.join(', ')}');
  }

  final normalizadas = <String, String>{};
  for (final idioma in catalogoIdiomasOficiaisAresta) {
    final chave = idioma.codigoBcp47;
    if (!decodificado.containsKey(chave)) continue;
    final valor = decodificado[chave];
    if (valor is! String) {
      erros.add('O valor de release_notes["$chave"] deve ser uma string.');
      continue;
    }
    final texto = _normalizarTexto(valor);
    if (texto.isEmpty) {
      erros.add('O texto de release_notes["$chave"] não pode ficar em branco.');
      continue;
    }
    final tamanho = contarCaracteresLoja(texto);
    if (tamanho > limiteNotasLancamento) {
      erros.add(
        'release_notes["$chave"] excede o limite de $limiteNotasLancamento caracteres (atual: $tamanho).',
      );
      continue;
    }
    normalizadas[chave] = texto;
  }

  return ResultadoValidacaoNotasLancamento(
    notasPorBcp47: Map<String, String>.unmodifiable(normalizadas),
    erros: List<String>.unmodifiable(erros),
  );
}

String? _exigirTextoLimitado(
  YamlMap mapa,
  String chave,
  String contexto,
  int limite,
  List<String> erros,
) {
  final valor = mapa[chave];
  if (valor is! String) {
    erros.add('$contexto.$chave ausente ou não é string.');
    return null;
  }
  final texto = _normalizarTexto(valor);
  if (texto.isEmpty) {
    erros.add('$contexto.$chave está em branco.');
    return null;
  }
  final tamanho = contarCaracteresLoja(texto);
  if (tamanho > limite) {
    erros.add('$contexto.$chave excede $limite caracteres (atual: $tamanho).');
    return null;
  }
  return texto;
}

/// Valida toda a árvore `lojas/metadados/` (9 fichas YAML, limites das lojas, URLs localizadas,
/// roteiro de screenshots com 5 telas nos 9 idiomas e ausência de binários de imagem sob `lojas/`).
ResultadoValidacaoFichasLojas validarFichasLojas(
  Directory dirMetadados, {
  ConfiguracaoUrlsProdutoLojas configUrls = const ConfiguracaoUrlsProdutoLojas(),
  bool exigirCroquiReferencia = true,
}) {
  final erros = <String>[];
  if (!dirMetadados.existsSync()) {
    return ResultadoValidacaoFichasLojas(
      fichasPorBcp47: const <String, FichaLojaIdioma>{},
      roteiro: null,
      erros: <String>[
        'Diretório de metadados das lojas não encontrado: ${dirMetadados.path}',
      ],
    );
  }

  // Verifica ausência de binários de imagem em toda a raiz `lojas/`.
  final caminhoNormalizado = dirMetadados.path.replaceAll(r'\', '/');
  final dirRaizInspecao = caminhoNormalizado.endsWith('/metadados')
      ? dirMetadados.parent
      : dirMetadados;
  for (final entidade in dirRaizInspecao.listSync(recursive: true, followLinks: false)) {
    if (entidade is! File) continue;
    final caminhoLower = entidade.path.replaceAll(r'\', '/').toLowerCase();
    for (final ext in extensoesBinariasProibidasLojas) {
      if (caminhoLower.endsWith(ext)) {
        erros.add(
          'Arquivo binário de imagem proibido sob lojas/: ${entidade.path}',
        );
        break;
      }
    }
  }

  final dirFichas = Directory('${dirMetadados.path}/fichas');
  final fichasPorBcp47 = <String, FichaLojaIdioma>{};
  if (!dirFichas.existsSync()) {
    erros.add('Diretório fichas/ ausente em ${dirMetadados.path}');
  } else {
    final arquivosEsperados = <String>{
      for (final idioma in catalogoIdiomasOficiaisAresta)
        '${idioma.codigoBcp47}.yaml',
    };
    final arquivosEncontrados = <String>{};
    for (final entidade in dirFichas.listSync(followLinks: false)) {
      if (entidade is File) {
        arquivosEncontrados.add(entidade.uri.pathSegments.last);
      }
    }
    final extras = arquivosEncontrados.difference(arquivosEsperados).toList()
      ..sort();
    for (final extra in extras) {
      erros.add('Arquivo inesperado em lojas/metadados/fichas/: $extra');
    }

    for (final idioma in catalogoIdiomasOficiaisAresta) {
      final nomeArq = '${idioma.codigoBcp47}.yaml';
      final arquivo = File('${dirFichas.path}/$nomeArq');
      if (!arquivo.existsSync()) {
        erros.add('Ficha obrigatória ausente: fichas/$nomeArq');
        continue;
      }
      final conteudo = arquivo.readAsStringSync();
      if (!_possuiCabecalhoSpdxYaml(conteudo)) {
        erros.add(
          'fichas/$nomeArq não contém cabeçalho SPDX MPL-2.0 obrigatório nas 2 primeiras linhas.',
        );
      }

      Object? doc;
      try {
        doc = loadYaml(conteudo);
      } catch (e) {
        erros.add('fichas/$nomeArq possui YAML inválido: $e');
        continue;
      }
      if (doc is! YamlMap) {
        erros.add('fichas/$nomeArq deve ter um mapa YAML na raiz.');
        continue;
      }

      final campoIdioma = doc['idioma'];
      if (campoIdioma != idioma.codigoBcp47) {
        erros.add(
          'fichas/$nomeArq: campo idioma="$campoIdioma" diverge do esperado "${idioma.codigoBcp47}".',
        );
      }

      final play = doc['google_play'];
      final ios = doc['app_store'];
      final urls = doc['urls'];
      if (play is! YamlMap) {
        erros.add('fichas/$nomeArq: seção google_play ausente ou inválida.');
      }
      if (ios is! YamlMap) {
        erros.add('fichas/$nomeArq: seção app_store ausente ou inválida.');
      }
      if (urls is! YamlMap) {
        erros.add('fichas/$nomeArq: seção urls ausente ou inválida.');
      }
      if (play is! YamlMap || ios is! YamlMap || urls is! YamlMap) {
        continue;
      }

      final ctxPlay = 'fichas/$nomeArq: google_play';
      final tituloPlay = _exigirTextoLimitado(
        play,
        'titulo',
        ctxPlay,
        limiteTituloGooglePlay,
        erros,
      );
      final curtaPlay = _exigirTextoLimitado(
        play,
        'descricao_curta',
        ctxPlay,
        limiteDescricaoCurtaGooglePlay,
        erros,
      );
      final completaPlay = _exigirTextoLimitado(
        play,
        'descricao_completa',
        ctxPlay,
        limiteDescricaoCompletaGooglePlay,
        erros,
      );

      final ctxIos = 'fichas/$nomeArq: app_store';
      final nomeIos = _exigirTextoLimitado(
        ios,
        'nome',
        ctxIos,
        limiteNomeAppStore,
        erros,
      );
      final subtituloIos = _exigirTextoLimitado(
        ios,
        'subtitulo',
        ctxIos,
        limiteSubtituloAppStore,
        erros,
      );
      final keywordsIos = _exigirTextoLimitado(
        ios,
        'palavras_chave',
        ctxIos,
        limitePalavrasChaveAppStore,
        erros,
      );
      if (keywordsIos != null) {
        final tokens = keywordsIos.split(',').map((t) => t.trim()).toList();
        if (tokens.any((t) => t.isEmpty)) {
          erros.add(
            '$ctxIos.palavras_chave contém item vazio entre vírgulas.',
          );
        }
      }
      final promoIos = _exigirTextoLimitado(
        ios,
        'texto_promocional',
        ctxIos,
        limiteTextoPromocionalAppStore,
        erros,
      );
      final descIos = _exigirTextoLimitado(
        ios,
        'descricao',
        ctxIos,
        limiteDescricaoAppStore,
        erros,
      );

      final privEsperada = configUrls.privacidadeEsperada(idioma);
      final supEsperada = configUrls.suporteEsperada(idioma);
      final mktEsperada = configUrls.marketingEsperada(idioma);

      final urlPriv = (urls['privacidade'] as String?)?.trim();
      final urlSup = (urls['suporte'] as String?)?.trim();
      final urlMkt = (urls['marketing'] as String?)?.trim();
      if (urlPriv != privEsperada) {
        erros.add(
          'fichas/$nomeArq (urls.privacidade): esperado "$privEsperada", encontrado "$urlPriv".',
        );
      }
      if (urlSup != supEsperada) {
        erros.add(
          'fichas/$nomeArq (urls.suporte): esperado "$supEsperada", encontrado "$urlSup".',
        );
      }
      if (urlMkt != mktEsperada) {
        erros.add(
          'fichas/$nomeArq (urls.marketing): esperado "$mktEsperada", encontrado "$urlMkt".',
        );
      }

      if (tituloPlay != null &&
          curtaPlay != null &&
          completaPlay != null &&
          nomeIos != null &&
          subtituloIos != null &&
          keywordsIos != null &&
          promoIos != null &&
          descIos != null &&
          urlPriv != null &&
          urlSup != null &&
          urlMkt != null) {
        fichasPorBcp47[idioma.codigoBcp47] = FichaLojaIdioma(
          tituloGooglePlay: tituloPlay,
          descricaoCurtaGooglePlay: curtaPlay,
          descricaoCompletaGooglePlay: completaPlay,
          nomeAppStore: nomeIos,
          subtituloAppStore: subtituloIos,
          palavrasChaveAppStore: keywordsIos,
          textoPromocionalAppStore: promoIos,
          descricaoAppStore: descIos,
          urlPrivacidade: urlPriv,
          urlSuporte: urlSup,
          urlMarketing: urlMkt,
        );
      }
    }
  }

  final roteiro = _validarRoteiroScreenshots(
    File('${dirMetadados.path}/screenshots/roteiro.yaml'),
    erros,
    exigirCroquiReferencia: exigirCroquiReferencia,
  );

  return ResultadoValidacaoFichasLojas(
    fichasPorBcp47: Map<String, FichaLojaIdioma>.unmodifiable(fichasPorBcp47),
    roteiro: roteiro,
    erros: List<String>.unmodifiable(erros),
  );
}

RoteiroScreenshotsLojas? _validarRoteiroScreenshots(
  File arquivoRoteiro,
  List<String> erros, {
  required bool exigirCroquiReferencia,
}) {
  if (!arquivoRoteiro.existsSync()) {
    erros.add('Roteiro obrigatório ausente: screenshots/roteiro.yaml');
    return null;
  }
  final conteudo = arquivoRoteiro.readAsStringSync();
  if (!_possuiCabecalhoSpdxYaml(conteudo)) {
    erros.add(
      'screenshots/roteiro.yaml não contém cabeçalho SPDX MPL-2.0 obrigatório.',
    );
  }
  Object? doc;
  try {
    doc = loadYaml(conteudo);
  } catch (e) {
    erros.add('screenshots/roteiro.yaml possui YAML inválido: $e');
    return null;
  }
  if (doc is! YamlMap) {
    erros.add('screenshots/roteiro.yaml deve ter um mapa YAML na raiz.');
    return null;
  }

  final croquiRef = (doc['croqui_referencia'] as String?)?.trim();
  if (exigirCroquiReferencia && (croquiRef == null || croquiRef.isEmpty)) {
    erros.add('screenshots/roteiro.yaml: croqui_referencia é obrigatório.');
  }

  final resolucoes = doc['resolucoes'];
  int larguraPlay = 0;
  int alturaPlay = 0;
  int larguraIos = 0;
  int alturaIos = 0;
  if (resolucoes is! YamlMap) {
    erros.add('screenshots/roteiro.yaml: seção resolucoes ausente.');
  } else {
    final resPlay = resolucoes['google_play'];
    final resIos = resolucoes['app_store_iphone_69'];
    if (resPlay is YamlMap) {
      larguraPlay = (resPlay['largura'] as int?) ?? 0;
      alturaPlay = (resPlay['altura'] as int?) ?? 0;
    }
    if (resIos is YamlMap) {
      larguraIos = (resIos['largura'] as int?) ?? 0;
      alturaIos = (resIos['altura'] as int?) ?? 0;
    }
    if (larguraPlay != larguraGooglePlayOficial ||
        alturaPlay != alturaGooglePlayOficial) {
      erros.add(
        'screenshots/roteiro.yaml: resolucoes.google_play deve ser ${larguraGooglePlayOficial}x$alturaGooglePlayOficial (atual: ${larguraPlay}x$alturaPlay).',
      );
    }
    if (larguraIos != larguraAppStore69Oficial ||
        alturaIos != alturaAppStore69Oficial) {
      erros.add(
        'screenshots/roteiro.yaml: resolucoes.app_store_iphone_69 deve ser ${larguraAppStore69Oficial}x$alturaAppStore69Oficial (atual: ${larguraIos}x$alturaIos).',
      );
    }
  }

  final telasYaml = doc['telas'];
  final telas = <TelaRoteiroScreenshot>[];
  if (telasYaml is! YamlList || telasYaml.length != totalTelasObrigatoriasRoteiro) {
    erros.add(
      'screenshots/roteiro.yaml: telas deve conter exatamente $totalTelasObrigatoriasRoteiro telas canônicas.',
    );
    return null;
  }

  final idsVistos = <String>{};
  final idiomasEsperados = <String>{
    for (final idioma in catalogoIdiomasOficiaisAresta) idioma.codigoBcp47,
  };

  for (var i = 0; i < telasYaml.length; i++) {
    final item = telasYaml[i];
    if (item is! YamlMap) {
      erros.add('screenshots/roteiro.yaml: telas[$i] deve ser um mapa.');
      continue;
    }
    final id = (item['id'] as String?)?.trim() ?? '';
    final rotaChave = (item['rota_chave'] as String?)?.trim() ?? '';
    final dispositivo = (item['dispositivo_alvo'] as String?)?.trim() ?? '';
    final tema = (item['tema'] as String?)?.trim() ?? '';
    if (id.isEmpty || !idsVistos.add(id)) {
      erros.add('screenshots/roteiro.yaml: telas[$i].id vazio ou duplicado ("$id").');
    }
    if (rotaChave.isEmpty || dispositivo.isEmpty) {
      erros.add('screenshots/roteiro.yaml: tela "$id" deve definir rota_chave e dispositivo_alvo.');
    }
    if (tema != 'dark' && tema != 'light') {
      erros.add('screenshots/roteiro.yaml: tela "$id" deve definir tema "dark" ou "light".');
    }

    final legendasYaml = item['legendas'];
    if (legendasYaml is! YamlMap) {
      erros.add('screenshots/roteiro.yaml: tela "$id" sem seção legendas.');
      continue;
    }
    final chavesLegenda = legendasYaml.keys.map((k) => k.toString()).toSet();
    final faltantes = idiomasEsperados.difference(chavesLegenda).toList()..sort();
    final sobras = chavesLegenda.difference(idiomasEsperados).toList()..sort();
    if (faltantes.isNotEmpty) {
      erros.add(
        'screenshots/roteiro.yaml: tela "$id" sem legendas para: ${faltantes.join(', ')}',
      );
    }
    if (sobras.isNotEmpty) {
      erros.add(
        'screenshots/roteiro.yaml: tela "$id" com idiomas desconhecidos: ${sobras.join(', ')}',
      );
    }

    final legendas = <String, LegendaScreenshotIdioma>{};
    for (final idioma in catalogoIdiomasOficiaisAresta) {
      final bcp = idioma.codigoBcp47;
      final entrada = legendasYaml[bcp];
      if (entrada is! YamlMap) continue;
      final tit = _exigirTextoLimitado(
        entrada,
        'titulo',
        'roteiro.yaml[$id].legendas[$bcp]',
        limiteTituloLegendaScreenshot,
        erros,
      );
      final sub = _exigirTextoLimitado(
        entrada,
        'subtitulo',
        'roteiro.yaml[$id].legendas[$bcp]',
        limiteSubtituloLegendaScreenshot,
        erros,
      );
      if (tit != null && sub != null) {
        legendas[bcp] = LegendaScreenshotIdioma(titulo: tit, subtitulo: sub);
      }
    }
    telas.add(
      TelaRoteiroScreenshot(
        id: id,
        rotaChave: rotaChave,
        dispositivoAlvo: dispositivo,
        tema: tema,
        legendasPorBcp47: Map<String, LegendaScreenshotIdioma>.unmodifiable(
          legendas,
        ),
      ),
    );
  }

  return RoteiroScreenshotsLojas(
    croquiReferencia: croquiRef,
    larguraGooglePlay: larguraPlay,
    alturaGooglePlay: alturaPlay,
    larguraAppStore69: larguraIos,
    alturaAppStore69: alturaIos,
    telas: List<TelaRoteiroScreenshot>.unmodifiable(telas),
  );
}

/// Gera os 9 arquivos `whatsnew-<localeGooglePlay>` e opcionalmente o JSON `androidpublisher v3`.
void gerarArquivosWhatsnew({
  required Map<String, String> notasPorBcp47,
  required Directory dirSaida,
  File? arquivoAndroidPublisherJson,
}) {
  dirSaida.createSync(recursive: true);
  final listaAndroidPublisher = <Map<String, String>>[];
  for (final idioma in catalogoIdiomasOficiaisAresta) {
    final texto = notasPorBcp47[idioma.codigoBcp47];
    if (texto == null || texto.isEmpty) {
      throw StateError('Nota ausente para o idioma oficial ${idioma.codigoBcp47}.');
    }
    File('${dirSaida.path}/whatsnew-${idioma.localeGooglePlay}')
        .writeAsStringSync('$texto\n');
    listaAndroidPublisher.add(<String, String>{
      'language': idioma.localeGooglePlay,
      'text': texto,
    });
  }
  if (arquivoAndroidPublisherJson != null) {
    arquivoAndroidPublisherJson.parent.createSync(recursive: true);
    arquivoAndroidPublisherJson.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(listaAndroidPublisher)}\n',
    );
  }
}

/// Gera o arquivo JSON no formato consumido pela lane `:submeter_revisao` do `Fastfile`.
void gerarMapaNotasIos({
  required Map<String, String> notasPorBcp47,
  required File arquivoSaidaJson,
}) {
  final notaPt = notasPorBcp47['pt-BR'];
  if (notaPt == null || notaPt.isEmpty) {
    throw StateError('Nota obrigatória para pt-BR ausente.');
  }
  final mapaIos = <String, String>{'default': notaPt};
  for (final idioma in catalogoIdiomasOficiaisAresta) {
    mapaIos[idioma.localeAppStore] = notasPorBcp47[idioma.codigoBcp47]!;
  }
  arquivoSaidaJson.parent.createSync(recursive: true);
  arquivoSaidaJson.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(mapaIos)}\n',
  );
}

/// Gera os artefatos estruturados de publicação para Google Play (`listings.json`),
/// App Store Connect (árvore `deliver`) e o `manifesto_roteiro.json`.
void gerarMetadadosLojas({
  required ResultadoValidacaoFichasLojas validacao,
  required Directory dirSaida,
}) {
  if (!validacao.valido || validacao.roteiro == null) {
    throw StateError(
      'Impossível gerar metadados de lojas a partir de fichas inválidas:\n'
      '${validacao.erros.join('\n')}',
    );
  }
  final dirPlay = Directory('${dirSaida.path}/google_play')
    ..createSync(recursive: true);
  final listingsPlay = <String, Map<String, String>>{};

  for (final idioma in catalogoIdiomasOficiaisAresta) {
    final ficha = validacao.fichasPorBcp47[idioma.codigoBcp47]!;
    listingsPlay[idioma.localeGooglePlay] = <String, String>{
      'bcp47': idioma.codigoBcp47,
      'title': ficha.tituloGooglePlay,
      'shortDescription': ficha.descricaoCurtaGooglePlay,
      'fullDescription': ficha.descricaoCompletaGooglePlay,
    };

    final dirLocaleIos = Directory(
      '${dirSaida.path}/app_store/metadata/${idioma.localeAppStore}',
    )..createSync(recursive: true);
    File('${dirLocaleIos.path}/name.txt')
        .writeAsStringSync('${ficha.nomeAppStore}\n');
    File('${dirLocaleIos.path}/subtitle.txt')
        .writeAsStringSync('${ficha.subtituloAppStore}\n');
    File('${dirLocaleIos.path}/keywords.txt')
        .writeAsStringSync('${ficha.palavrasChaveAppStore}\n');
    File('${dirLocaleIos.path}/promotional_text.txt')
        .writeAsStringSync('${ficha.textoPromocionalAppStore}\n');
    File('${dirLocaleIos.path}/description.txt')
        .writeAsStringSync('${ficha.descricaoAppStore}\n');
    File('${dirLocaleIos.path}/privacy_url.txt')
        .writeAsStringSync('${ficha.urlPrivacidade}\n');
    File('${dirLocaleIos.path}/support_url.txt')
        .writeAsStringSync('${ficha.urlSuporte}\n');
    File('${dirLocaleIos.path}/marketing_url.txt')
        .writeAsStringSync('${ficha.urlMarketing}\n');
  }

  File('${dirPlay.path}/listings.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(listingsPlay)}\n',
  );

  final roteiro = validacao.roteiro!;
  final manifesto = <String, Object?>{
    'croqui_referencia': roteiro.croquiReferencia,
    'resolucoes': <String, Map<String, int>>{
      'google_play': <String, int>{
        'largura': roteiro.larguraGooglePlay,
        'altura': roteiro.alturaGooglePlay,
      },
      'app_store_iphone_69': <String, int>{
        'largura': roteiro.larguraAppStore69,
        'altura': roteiro.alturaAppStore69,
      },
    },
    'idiomas': <Map<String, Object>>[
      for (final i in catalogoIdiomasOficiaisAresta)
        <String, Object>{
          'codigo_base': i.codigoBase,
          'bcp47': i.codigoBcp47,
          'nome_autonimo': i.nomeAutonimo,
          'eh_rtl': i.ehRtl,
          'locale_google_play': i.localeGooglePlay,
          'locale_app_store': i.localeAppStore,
        },
    ],
    'telas': <Map<String, Object>>[
      for (final tela in roteiro.telas)
        <String, Object>{
          'id': tela.id,
          'rota_chave': tela.rotaChave,
          'dispositivo_alvo': tela.dispositivoAlvo,
          'tema': tela.tema,
          'legendas': <String, Map<String, String>>{
            for (final entry in tela.legendasPorBcp47.entries)
              entry.key: <String, String>{
                'titulo': entry.value.titulo,
                'subtitulo': entry.value.subtitulo,
              },
          },
        },
    ],
  };

  File('${dirSaida.path}/manifesto_roteiro.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(manifesto)}\n',
  );
}

String? _lerOpcao(List<String> args, String flag) {
  final idx = args.indexOf(flag);
  if (idx < 0 || idx + 1 >= args.length) return null;
  return args[idx + 1];
}

String? _resolverJsonNotas(List<String> args, Map<String, String> ambiente) {
  final envNome = _lerOpcao(args, '--json-env');
  if (envNome != null) {
    return ambiente[envNome] ?? '';
  }
  return _lerOpcao(args, '--json');
}

/// Ponto de entrada testável da CLI de validação e geração de metadados/notas das lojas.
Future<int> executarCliValidadorLojas(
  List<String> args, {
  Map<String, String>? ambiente,
  StringSink? saida,
  StringSink? erro,
  ConfiguracaoUrlsProdutoLojas configUrls = const ConfiguracaoUrlsProdutoLojas(),
  bool exigirCroquiReferencia = true,
}) async {
  final env = ambiente ?? Platform.environment;
  final out = saida ?? stdout;
  final err = erro ?? stderr;

  if (args.isEmpty) {
    err.writeln(
      'Uso: validador_lojas_e_release_notes.dart '
      '<validar-fichas|validar-notas|gerar-whatsnew|gerar-notas-ios|gerar-metadados-lojas> [opções]',
    );
    return 2;
  }

  final subcomando = args.first;
  switch (subcomando) {
    case 'validar-fichas':
      final dir = _lerOpcao(args, '--dir-metadados');
      if (dir == null || dir.isEmpty) {
        err.writeln('Parâmetro obrigatório ausente: --dir-metadados');
        return 2;
      }
      final res = validarFichasLojas(
        Directory(dir),
        configUrls: configUrls,
        exigirCroquiReferencia: exigirCroquiReferencia,
      );
      if (!res.valido) {
        for (final e in res.erros) {
          err.writeln('ERRO: $e');
        }
        return 1;
      }
      out.writeln(
        'Fichas de loja validadas com sucesso (${res.fichasPorBcp47.length} idiomas, '
        '${res.roteiro!.telas.length} telas no roteiro, 0 binários sob lojas/).',
      );
      return 0;

    case 'validar-notas':
      final jsonBruto = _resolverJsonNotas(args, env);
      if (jsonBruto == null) {
        err.writeln('Informe --json-env <VAR> ou --json <STRING>.');
        return 2;
      }
      final res = validarNotasLancamentoJson(jsonBruto);
      if (!res.valido) {
        for (final e in res.erros) {
          err.writeln('ERRO: $e');
        }
        return 1;
      }
      out.writeln(
        'Notas de lançamento validadas nos ${res.notasPorBcp47.length} idiomas oficiais.',
      );
      return 0;

    case 'gerar-whatsnew':
      final jsonBruto = _resolverJsonNotas(args, env);
      final dirSaida = _lerOpcao(args, '--saida-dir');
      final jsonPlay = _lerOpcao(args, '--saida-androidpublisher-json');
      if (jsonBruto == null || dirSaida == null || dirSaida.isEmpty) {
        err.writeln('Parâmetros obrigatórios: (--json-env|--json) e --saida-dir.');
        return 2;
      }
      final res = validarNotasLancamentoJson(jsonBruto);
      if (!res.valido) {
        for (final e in res.erros) {
          err.writeln('ERRO: $e');
        }
        return 1;
      }
      gerarArquivosWhatsnew(
        notasPorBcp47: res.notasPorBcp47,
        dirSaida: Directory(dirSaida),
        arquivoAndroidPublisherJson: jsonPlay != null ? File(jsonPlay) : null,
      );
      out.writeln('9 arquivos whatsnew gerados em $dirSaida.');
      return 0;

    case 'gerar-notas-ios':
      final jsonBruto = _resolverJsonNotas(args, env);
      final saidaJson = _lerOpcao(args, '--saida-json');
      if (jsonBruto == null || saidaJson == null || saidaJson.isEmpty) {
        err.writeln('Parâmetros obrigatórios: (--json-env|--json) e --saida-json.');
        return 2;
      }
      final res = validarNotasLancamentoJson(jsonBruto);
      if (!res.valido) {
        for (final e in res.erros) {
          err.writeln('ERRO: $e');
        }
        return 1;
      }
      gerarMapaNotasIos(
        notasPorBcp47: res.notasPorBcp47,
        arquivoSaidaJson: File(saidaJson),
      );
      out.writeln('Mapa de notas iOS (9 idiomas + default) gerado em $saidaJson.');
      return 0;

    case 'gerar-metadados-lojas':
      final dirMetadados = _lerOpcao(args, '--dir-metadados');
      final dirSaida = _lerOpcao(args, '--saida-dir');
      if (dirMetadados == null || dirSaida == null) {
        err.writeln('Parâmetros obrigatórios: --dir-metadados e --saida-dir.');
        return 2;
      }
      final res = validarFichasLojas(
        Directory(dirMetadados),
        configUrls: configUrls,
        exigirCroquiReferencia: exigirCroquiReferencia,
      );
      if (!res.valido) {
        for (final e in res.erros) {
          err.writeln('ERRO: $e');
        }
        return 1;
      }
      gerarMetadadosLojas(validacao: res, dirSaida: Directory(dirSaida));
      out.writeln('Metadados das lojas gerados com sucesso em $dirSaida.');
      return 0;

    default:
      err.writeln('Subcomando desconhecido: $subcomando');
      return 2;
  }
}

Future<void> main(List<String> args) async {
  exitCode = await executarCliValidadorLojas(args);
}
