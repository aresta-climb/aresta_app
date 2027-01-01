// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/idiomas_oficiais.dart';

import '../../../tool/release_tools/validador_lojas_e_release_notes.dart';

String _gerarFichaYamlValida(
  MetadadosIdiomaAresta idioma, {
  String? tituloPlay,
  String? descricaoCurtaPlay,
  String? descricaoCompletaPlay,
  String? nomeIos,
  String? subtituloIos,
  String? palavrasChaveIos,
  String? textoPromocionalIos,
  String? descricaoIos,
  String? urlPrivacidade,
  String? urlSuporte,
  String? urlMarketing,
  bool incluirSpdx = true,
  String? idiomaCampo,
}) {
  final prefixo = idioma.prefixoWeb;
  final cabecalho = incluirSpdx
      ? '# SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors\n'
            '# SPDX-License-Identifier: MPL-2.0\n\n'
      : '';
  return '''${cabecalho}idioma: "${idiomaCampo ?? idioma.codigoBcp47}"
google_play:
  titulo: "${tituloPlay ?? 'Aresta Climb'}"
  descricao_curta: "${descricaoCurtaPlay ?? 'Guia de escalada offline em 9 idiomas.'}"
  descricao_completa: "${descricaoCompletaPlay ?? 'Croquis colaborativos de escalada com mapas offline, clima e caderneta.'}"
app_store:
  nome: "${nomeIos ?? 'Aresta Climb'}"
  subtitulo: "${subtituloIos ?? 'Croquis de escalada offline'}"
  palavras_chave: "${palavrasChaveIos ?? 'escalada,croqui,rocha,boulder,montanha'}"
  texto_promocional: "${textoPromocionalIos ?? 'Explore setores e vias offline com mapas interativos.'}"
  descricao: "${descricaoIos ?? 'Croquis colaborativos de escalada com mapas offline, clima e caderneta.'}"
urls:
  privacidade: "${urlPrivacidade ?? 'https://arestaclimb.com$prefixo/politica-de-privacidade'}"
  suporte: "${urlSuporte ?? 'https://arestaclimb.com$prefixo/contato'}"
  marketing: "${urlMarketing ?? 'https://arestaclimb.com$prefixo/app'}"
''';
}

String _gerarRoteiroYamlValido({
  bool incluirSpdx = true,
  Set<String> omitirIdiomas = const <String>{},
  int larguraPlay = 1080,
  int alturaPlay = 1920,
}) {
  final buffer = StringBuffer();
  if (incluirSpdx) {
    buffer.writeln(
      '# SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors',
    );
    buffer.writeln('# SPDX-License-Identifier: MPL-2.0');
    buffer.writeln();
  }
  buffer.writeln('croqui_referencia: "br_mg_igarape_pedra_grande"');
  buffer.writeln('resolucoes:');
  buffer.writeln('  google_play:');
  buffer.writeln('    largura: $larguraPlay');
  buffer.writeln('    altura: $alturaPlay');
  buffer.writeln('  app_store_iphone_69:');
  buffer.writeln('    largura: 1320');
  buffer.writeln('    altura: 2868');
  buffer.writeln('telas:');

  const telas = <String>[
    'home_offline',
    'explorar_escaladas',
    'setor_detalhes',
    'croqui_interativo',
    'detalhes_via',
  ];
  for (final tela in telas) {
    buffer.writeln('  - id: "$tela"');
    buffer.writeln('    rota_chave: "/$tela"');
    buffer.writeln('    dispositivo_alvo: "pixel_6"');
    buffer.writeln('    tema: "dark"');
    buffer.writeln('    legendas:');
    for (final idioma in catalogoIdiomasOficiaisAresta) {
      if (omitirIdiomas.contains(idioma.codigoBcp47)) continue;
      buffer.writeln('      ${idioma.codigoBcp47}:');
      buffer.writeln('        titulo: "Titulo $tela (${idioma.codigoBcp47})"');
    }
  }
  return buffer.toString();
}

Directory _criarEstruturaLojasValida(Directory baseTemp) {
  final dirLojas = Directory('${baseTemp.path}/lojas');
  final dirMetadados = Directory('${dirLojas.path}/metadados');
  final dirFichas = Directory('${dirMetadados.path}/fichas')
    ..createSync(recursive: true);
  final dirScreenshots = Directory('${dirMetadados.path}/screenshots')
    ..createSync(recursive: true);

  for (final idioma in catalogoIdiomasOficiaisAresta) {
    File('${dirFichas.path}/${idioma.codigoBcp47}.yaml')
        .writeAsStringSync(_gerarFichaYamlValida(idioma));
  }
  File('${dirScreenshots.path}/roteiro.yaml')
      .writeAsStringSync(_gerarRoteiroYamlValido());
  return dirMetadados;
}

Map<String, String> _criarNotasValidas9Idiomas({
  Map<String, String> overrides = const <String, String>{},
}) {
  final mapa = <String, String>{
    for (final idioma in catalogoIdiomasOficiaisAresta)
      idioma.codigoBcp47:
          overrides[idioma.codigoBcp47] ??
          'Melhorias de estabilidade (${idioma.nomeAutonimo}).',
  };
  return mapa;
}

void main() {
  late Directory dirTemp;

  setUp(() {
    dirTemp = Directory.systemTemp.createTempSync('validador_lojas_test_');
  });

  tearDown(() {
    if (dirTemp.existsSync()) {
      dirTemp.deleteSync(recursive: true);
    }
  });

  group('Contagem Unicode e Validação de Notas de Lançamento (JSON estrito)', () {
    test(
      'contarCaracteresLoja normaliza CRLF para LF e mede code points Unicode incluindo emojis fora do BMP',
      () {
        expect(contarCaracteresLoja('linha1\r\nlinha2'), equals(13));
        // Emoji de escalada (U+1F9D7) ocupa 2 UTF-16 code units, mas 1 Unicode code point (rune).
        expect('🧗'.length, equals(2));
        expect(contarCaracteresLoja('🧗'), equals(1));
      },
    );

    test(
      'aprova objeto JSON estrito contendo exatamente as 9 chaves BCP 47 de catalogoIdiomasOficiaisAresta',
      () {
        final notasJson = jsonEncode(_criarNotasValidas9Idiomas());
        final resultado = validarNotasLancamentoJson(notasJson);

        expect(resultado.valido, isTrue, reason: resultado.erros.join('\n'));
        expect(resultado.notasPorBcp47.keys.toSet(), equals(
          catalogoIdiomasOficiaisAresta.map((i) => i.codigoBcp47).toSet(),
        ));
      },
    );

    test(
      'rejeita texto plano não-JSON, JSON vazio e tipos raiz que não sejam objeto',
      () {
        expect(validarNotasLancamentoJson('').valido, isFalse);
        expect(
          validarNotasLancamentoJson('Correções gerais de bugs.').valido,
          isFalse,
        );
        expect(validarNotasLancamentoJson('["pt-BR"]').valido, isFalse);
      },
    );

    test(
      'rejeita ausência de idioma oficial, chave desconhecida, texto em branco ou acima de 500 runes',
      () {
        final incompleto = _criarNotasValidas9Idiomas()..remove('ja');
        final resIncompleto = validarNotasLancamentoJson(
          jsonEncode(incompleto),
        );
        expect(resIncompleto.valido, isFalse);
        expect(resIncompleto.erros.join('\n'), contains('ja'));

        final comExtra = _criarNotasValidas9Idiomas()..['pt-PT'] = 'Extra';
        final resExtra = validarNotasLancamentoJson(jsonEncode(comExtra));
        expect(resExtra.valido, isFalse);
        expect(resExtra.erros.join('\n'), contains('pt-PT'));

        final comVazio = _criarNotasValidas9Idiomas(
          overrides: const <String, String>{'ar': '   \r\n  '},
        );
        final resVazio = validarNotasLancamentoJson(jsonEncode(comVazio));
        expect(resVazio.valido, isFalse);
        expect(resVazio.erros.join('\n'), contains('ar'));

        final estourado = _criarNotasValidas9Idiomas(
          overrides: <String, String>{'en': 'a' * 501},
        );
        final resEstourado = validarNotasLancamentoJson(jsonEncode(estourado));
        expect(resEstourado.valido, isFalse);
        expect(resEstourado.erros.join('\n'), contains('en'));
        expect(resEstourado.erros.join('\n'), contains('501'));

        // Exatamente 500 emojis fora do BMP (1000 UTF-16 code units, 500 runes) deve passar.
        final exato500Emojis = _criarNotasValidas9Idiomas(
          overrides: <String, String>{'pt-BR': '🧗' * 500},
        );
        expect(
          validarNotasLancamentoJson(jsonEncode(exato500Emojis)).valido,
          isTrue,
        );
      },
    );
  });

  group('Validação de Fichas de Loja e Roteiro de Screenshots', () {
    test(
      'aprova estrutura completa com 9 fichas válidas, URLs localizadas, roteiro completo e zero binários',
      () {
        final dirMetadados = _criarEstruturaLojasValida(dirTemp);
        final resultado = validarFichasLojas(dirMetadados);

        expect(resultado.valido, isTrue, reason: resultado.erros.join('\n'));
        expect(resultado.fichasPorBcp47.length, equals(9));
        expect(resultado.roteiro?.telas.length, equals(5));
      },
    );

    test(
      'rejeita qualquer arquivo binário de imagem sob lojas/ (ex.: PNG em screenshots)',
      () {
        final dirMetadados = _criarEstruturaLojasValida(dirTemp);
        File('${dirMetadados.path}/screenshots/tela_proibida.png')
            .writeAsBytesSync(<int>[0x89, 0x50, 0x4E, 0x47]);

        final resultado = validarFichasLojas(dirMetadados);
        expect(resultado.valido, isFalse);
        expect(resultado.erros.join('\n'), contains('tela_proibida.png'));
      },
    );

    test(
      'rejeita ficha ausente, arquivo YAML extra, falta de SPDX, limite de caracteres excedido e URL fora do padrão localizado',
      () {
        final dirMetadados = _criarEstruturaLojasValida(dirTemp);
        File('${dirMetadados.path}/fichas/ja.yaml').deleteSync();
        File('${dirMetadados.path}/fichas/ru.yaml').writeAsStringSync('idioma: ru\n');

        final idiomaEn = catalogoIdiomasOficiaisAresta.firstWhere(
          (i) => i.codigoBcp47 == 'en',
        );
        File('${dirMetadados.path}/fichas/en.yaml').writeAsStringSync(
          _gerarFichaYamlValida(
            idiomaEn,
            tituloPlay: 'T' * 31,
            descricaoCurtaPlay: 'C' * 81,
            nomeIos: 'N' * 31,
            subtituloIos: 'S' * 31,
            palavrasChaveIos: 'k' * 101,
            textoPromocionalIos: 'P' * 171,
            urlPrivacidade: 'https://arestaclimb.com/politica-de-privacidade',
            incluirSpdx: false,
          ),
        );

        final resultado = validarFichasLojas(dirMetadados);
        final msg = resultado.erros.join('\n');
        expect(resultado.valido, isFalse);
        expect(msg, contains('ja.yaml'));
        expect(msg, contains('ru.yaml'));
        expect(msg, contains('SPDX'));
        expect(msg, contains('google_play.titulo'));
        expect(msg, contains('google_play.descricao_curta'));
        expect(msg, contains('app_store.nome'));
        expect(msg, contains('app_store.subtitulo'));
        expect(msg, contains('app_store.palavras_chave'));
        expect(msg, contains('app_store.texto_promocional'));
        expect(msg, contains('urls.privacidade'));
      },
    );

    test(
      'rejeita roteiro.yaml com idioma ausente nas legendas, resolução divergente ou título acima de 45 caracteres',
      () {
        final dirMetadados = _criarEstruturaLojasValida(dirTemp);
        final roteiroInvalido = _gerarRoteiroYamlValido(
          omitirIdiomas: const <String>{'ar'},
          larguraPlay: 720,
        ).replaceFirst(
          'titulo: "Titulo home_offline (pt-BR)"',
          'titulo: "${'A' * 46}"',
        );
        File('${dirMetadados.path}/screenshots/roteiro.yaml')
            .writeAsStringSync(roteiroInvalido);

        final resultado = validarFichasLojas(dirMetadados);
        final msg = resultado.erros.join('\n');
        expect(resultado.valido, isFalse);
        expect(msg, contains('ar'));
        expect(msg, contains('1080'));
        expect(msg, contains('45'));
      },
    );
  });

  group('Geração de Artefatos (whatsnew, notas iOS e metadados de lojas) e CLI', () {
    test(
      'gerar-whatsnew grava os 9 arquivos whatsnew-<localeGooglePlay> e o JSON androidpublisher v3',
      () async {
        final saidaDir = Directory('${dirTemp.path}/whatsnew');
        final jsonPlay = File('${dirTemp.path}/androidpublisher_notes.json');
        final out = StringBuffer();
        final err = StringBuffer();

        final codigo = await executarCliValidadorLojas(
          <String>[
            'gerar-whatsnew',
            '--json-env',
            'NOTAS_LANCAMENTO',
            '--saida-dir',
            saidaDir.path,
            '--saida-androidpublisher-json',
            jsonPlay.path,
          ],
          ambiente: <String, String>{
            'NOTAS_LANCAMENTO': jsonEncode(_criarNotasValidas9Idiomas()),
          },
          saida: out,
          erro: err,
        );

        expect(codigo, equals(0), reason: err.toString());
        for (final idioma in catalogoIdiomasOficiaisAresta) {
          final arq = File(
            '${saidaDir.path}/whatsnew-${idioma.localeGooglePlay}',
          );
          expect(arq.existsSync(), isTrue, reason: arq.path);
          expect(arq.readAsStringSync().trim(), contains(idioma.nomeAutonimo));
        }

        final listaJson = jsonDecode(jsonPlay.readAsStringSync()) as List<dynamic>;
        expect(listaJson.length, equals(9));
        expect(
          listaJson.map((e) => (e as Map<String, dynamic>)['language']).toSet(),
          equals(
            catalogoIdiomasOficiaisAresta.map((i) => i.localeGooglePlay).toSet(),
          ),
        );
      },
    );

    test(
      'gerar-notas-ios gera mapa JSON contendo default (= pt-BR) e todos os 9 localeAppStore',
      () async {
        final arqSaida = File('${dirTemp.path}/notas_ios.json');
        final out = StringBuffer();
        final err = StringBuffer();

        final codigo = await executarCliValidadorLojas(
          <String>[
            'gerar-notas-ios',
            '--json-env',
            'NOTAS_LANCAMENTO_JSON',
            '--saida-json',
            arqSaida.path,
          ],
          ambiente: <String, String>{
            'NOTAS_LANCAMENTO_JSON': jsonEncode(_criarNotasValidas9Idiomas()),
          },
          saida: out,
          erro: err,
        );

        expect(codigo, equals(0), reason: err.toString());
        final mapa = jsonDecode(arqSaida.readAsStringSync()) as Map<String, dynamic>;
        expect(mapa['default'], equals(mapa['pt-BR']));
        expect(mapa['it'], isNotNull);
        expect(mapa['ja'], isNotNull);
        expect(mapa['ar-SA'], isNotNull);
        expect(mapa.length, equals(10));
      },
    );

    test(
      'gerar-metadados-lojas gera listings.json do Google Play, árvore Fastlane deliver nos 9 localeAppStore e manifesto do roteiro',
      () async {
        final dirMetadados = _criarEstruturaLojasValida(dirTemp);
        final dirSaida = Directory('${dirTemp.path}/saida_lojas');
        final out = StringBuffer();
        final err = StringBuffer();

        final codigo = await executarCliValidadorLojas(
          <String>[
            'gerar-metadados-lojas',
            '--dir-metadados',
            dirMetadados.path,
            '--saida-dir',
            dirSaida.path,
          ],
          saida: out,
          erro: err,
        );

        expect(codigo, equals(0), reason: err.toString());
        final listingsFile = File('${dirSaida.path}/google_play/listings.json');
        expect(listingsFile.existsSync(), isTrue);
        final listings =
            jsonDecode(listingsFile.readAsStringSync()) as Map<String, dynamic>;
        expect(listings.length, equals(9));
        expect(listings['en-US'], isNotNull);
        expect(listings['ja-JP'], isNotNull);
        expect(listings['ar'], isNotNull);

        for (final idioma in catalogoIdiomasOficiaisAresta) {
          final baseLocale =
              '${dirSaida.path}/app_store/metadata/${idioma.localeAppStore}';
          for (final arqNome in const <String>[
            'name.txt',
            'subtitle.txt',
            'keywords.txt',
            'promotional_text.txt',
            'description.txt',
            'privacy_url.txt',
            'support_url.txt',
            'marketing_url.txt',
          ]) {
            expect(
              File('$baseLocale/$arqNome').existsSync(),
              isTrue,
              reason: '$baseLocale/$arqNome',
            );
          }
          expect(
            File('$baseLocale/privacy_url.txt').readAsStringSync().trim(),
            equals(
              'https://arestaclimb.com${idioma.prefixoWeb}/politica-de-privacidade',
            ),
          );
        }

        final manifestoFile = File('${dirSaida.path}/manifesto_roteiro.json');
        expect(manifestoFile.existsSync(), isTrue);
        final manifesto =
            jsonDecode(manifestoFile.readAsStringSync()) as Map<String, dynamic>;
        expect(manifesto['croqui_referencia'], equals('br_mg_igarape_pedra_grande'));
        expect((manifesto['telas'] as List<dynamic>).length, equals(5));
      },
    );

    test(
      'CLI retorna exit code 2 para subcomando desconhecido e 1 para validação reprovada',
      () async {
        final err = StringBuffer();
        final rcDesconhecido = await executarCliValidadorLojas(
          const <String>['comando-inexistente'],
          erro: err,
        );
        expect(rcDesconhecido, equals(2));

        final rcInvalido = await executarCliValidadorLojas(
          const <String>['validar-notas', '--json', 'texto solto'],
          erro: err,
        );
        expect(rcInvalido, equals(1));
      },
    );

    test(
      'validador_lojas_e_release_notes.dart compila na Dart VM pura sem importar dart:ui ou package:flutter',
      () async {
        final saidaDill = '${dirTemp.path}/validador_lojas.dill';
        final res = await Process.run(
          'dart',
          <String>[
            'compile',
            'kernel',
            'tool/release_tools/validador_lojas_e_release_notes.dart',
            '-o',
            saidaDill,
          ],
          runInShell: Platform.isWindows,
        );
        expect(
          res.exitCode,
          equals(0),
          reason: 'STDOUT:\n${res.stdout}\nSTDERR:\n${res.stderr}',
        );
      },
    );
  });
}
