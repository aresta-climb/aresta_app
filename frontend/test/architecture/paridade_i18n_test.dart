// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  const idiomasSlang = <String>[
    'pt-BR',
    'en',
    'es',
    'fr',
    'de',
    'it',
    'nl',
    'ja',
    'ar',
  ];

  const idiomasOficiais = <String>[
    'pt',
    'en',
    'es',
    'fr',
    'de',
    'it',
    'nl',
    'ja',
    'ar',
  ];

  const formasPluraisArabe = <String>[
    'zero',
    'one',
    'two',
    'few',
    'many',
    'other',
  ];

  final regexPlaceholder = RegExp(r'\{([a-zA-Z0-9_]+)\}');
  final regexSetaLiteral = RegExp(r'(->|←|→)');

  Set<String> extrairPlaceholders(String texto) =>
      regexPlaceholder.allMatches(texto).map((m) => m.group(1)!).toSet();

  group('Paridade integral de i18n, documentos legais e bundles nativos (PEA-0023)', () {
    test(
      'todos os 9 idiomas possuem 100% de paridade de namespaces, chaves, placeholders, 6 formas plurais CLDR em ar e zero setas literais',
      () {
        final dirBase = Directory('lib/i18n/pt-BR');
        expect(dirBase.existsSync(), isTrue);

        final namespacesBase = dirBase
            .listSync()
            .whereType<File>()
            .map((f) => f.uri.pathSegments.last)
            .where((nome) => nome.endsWith('.i18n.yaml'))
            .toList()
          ..sort();

        expect(namespacesBase, isNotEmpty);

        final mapasBase = <String, YamlMap>{};
        for (final ns in namespacesBase) {
          final parsed = loadYaml(File('lib/i18n/pt-BR/$ns').readAsStringSync());
          expect(parsed, isA<YamlMap>(), reason: 'pt-BR/$ns deve ser YamlMap');
          mapasBase[ns] = parsed as YamlMap;
        }

        final violacoes = <String>[];

        void validarMapa(
          String idioma,
          String prefixo,
          YamlMap baseMap,
          YamlMap alvoMap,
        ) {
          final chavesBase = baseMap.keys.map((k) => k.toString()).toSet();
          final chavesAlvo = alvoMap.keys.map((k) => k.toString()).toSet();

          final faltantes = chavesBase.difference(chavesAlvo);
          final extras = chavesAlvo.difference(chavesBase);
          if (faltantes.isNotEmpty) {
            violacoes.add('$idioma/$prefixo: chaves ausentes: $faltantes');
          }
          if (extras.isNotEmpty) {
            violacoes.add('$idioma/$prefixo: chaves extras: $extras');
          }

          for (final chave in chavesBase.intersection(chavesAlvo)) {
            final valBase = baseMap[chave];
            final valAlvo = alvoMap[chave];

            if (valBase is YamlMap) {
              if (valAlvo is! YamlMap) {
                violacoes.add('$idioma/$prefixo/$chave: esperado mapa');
                continue;
              }
              if (valBase.containsKey('other')) {
                final placeholdersEsperados = extrairPlaceholders(
                  valBase['other'].toString(),
                );
                if (idioma == 'ar') {
                  for (final forma in formasPluraisArabe) {
                    if (!valAlvo.containsKey(forma)) {
                      violacoes.add(
                        'ar/$prefixo/$chave: forma plural CLDR obrigatória ausente: $forma',
                      );
                    }
                  }
                } else if (!valAlvo.containsKey('other')) {
                  violacoes.add('$idioma/$prefixo/$chave: forma "other" ausente');
                }
                for (final entry in valAlvo.entries) {
                  final texto = entry.value.toString();
                  if (texto.trim().isEmpty) {
                    violacoes.add('$idioma/$prefixo/$chave.${entry.key}: vazio');
                  }
                  if (regexSetaLiteral.hasMatch(texto)) {
                    violacoes.add(
                      '$idioma/$prefixo/$chave.${entry.key}: contém seta literal ($texto)',
                    );
                  }
                  final phAlvo = extrairPlaceholders(texto);
                  final extrasPh = phAlvo.difference(placeholdersEsperados);
                  if (extrasPh.isNotEmpty) {
                    violacoes.add(
                      '$idioma/$prefixo/$chave.${entry.key}: placeholders desconhecidos $extrasPh',
                    );
                  }
                  if (entry.key.toString() == 'other') {
                    final faltantesPh =
                        placeholdersEsperados.difference(phAlvo);
                    if (faltantesPh.isNotEmpty) {
                      violacoes.add(
                        '$idioma/$prefixo/$chave.other: placeholders faltando $faltantesPh',
                      );
                    }
                  }
                }
              } else {
                validarMapa(idioma, '$prefixo/$chave', valBase, valAlvo);
              }
            } else {
              final textoBase = valBase.toString();
              final textoAlvo = valAlvo.toString();
              if (textoAlvo.trim().isEmpty) {
                violacoes.add('$idioma/$prefixo/$chave: string vazia');
              }
              if (regexSetaLiteral.hasMatch(textoAlvo)) {
                violacoes.add(
                  '$idioma/$prefixo/$chave: contém seta literal ($textoAlvo)',
                );
              }
              final phBase = extrairPlaceholders(textoBase);
              final phAlvo = extrairPlaceholders(textoAlvo);
              if (!phBase.containsAll(phAlvo) || !phAlvo.containsAll(phBase)) {
                violacoes.add(
                  '$idioma/$prefixo/$chave: placeholders divergentes (esperado=$phBase, real=$phAlvo)',
                );
              }
            }
          }
        }

        for (final idioma in idiomasSlang) {
          final dirIdioma = Directory('lib/i18n/$idioma');
          if (!dirIdioma.existsSync()) {
            violacoes.add('Diretório ausente: lib/i18n/$idioma');
            continue;
          }

          final namespacesIdioma = dirIdioma
              .listSync()
              .whereType<File>()
              .map((f) => f.uri.pathSegments.last)
              .where((nome) => nome.endsWith('.i18n.yaml'))
              .toList()
            ..sort();

          if (namespacesIdioma.join(',') != namespacesBase.join(',')) {
            violacoes.add(
              '$idioma: divergência de namespaces (esperado=${namespacesBase.length}, real=${namespacesIdioma.length})',
            );
            continue;
          }

          for (final ns in namespacesBase) {
            final baseMap = mapasBase[ns]!;
            final alvoRaw = loadYaml(
              File('lib/i18n/$idioma/$ns').readAsStringSync(),
            );
            if (alvoRaw is! YamlMap) {
              violacoes.add('$idioma/$ns: conteúdo YAML não é mapa');
              continue;
            }
            validarMapa(idioma, ns, baseMap, alvoRaw);
          }
        }

        expect(
          violacoes,
          isEmpty,
          reason: 'Violações de paridade i18n:\n${violacoes.join('\n')}',
        );
      },
    );

    test(
      'documentos legais usam raiz como pt-BR canônico (sem pasta pt/) e os 8 idiomas traduzidos possuem âncora (#privacy-policy) e aviso de prevalência pt-BR',
      () {
        expect(
          Directory('legal/repo/public/docs/pt').existsSync(),
          isFalse,
          reason:
              'Pasta duplicada legal/repo/public/docs/pt não deve existir; a raiz é o pt-BR canônico.',
        );

        final termosRaiz = File('legal/repo/public/docs/termos-de-uso.md');
        final privacidadeRaiz = File(
          'legal/repo/public/docs/politica-de-privacidade.md',
        );
        expect(termosRaiz.existsSync(), isTrue);
        expect(privacidadeRaiz.existsSync(), isTrue);
        expect(
          termosRaiz.readAsStringSync(),
          contains('(/politica-de-privacidade)'),
        );
        expect(privacidadeRaiz.readAsStringSync().trim(), isNotEmpty);

        const avisosPrevalencia = <String, String>{
          'en': 'Brazilian Portuguese (pt-BR)',
          'es': 'portugués de Brasil (pt-BR)',
          'fr': 'portugais brésilien (pt-BR)',
          'de': 'brasilianischem Portugiesisch (pt-BR)',
          'it': 'portoghese brasiliano (pt-BR)',
          'nl': 'Braziliaans Portugees (pt-BR)',
          'ja': 'ブラジルポルトガル語（pt-BR）',
          'ar': 'البرتغالية البرازيلية (pt-BR)',
        };

        for (final idioma in idiomasOficiais.where((i) => i != 'pt')) {
          final termos = File('legal/repo/public/docs/$idioma/termos-de-uso.md');
          final privacidade = File(
            'legal/repo/public/docs/$idioma/politica-de-privacidade.md',
          );
          expect(
            termos.existsSync(),
            isTrue,
            reason: 'Ausente: ${termos.path}',
          );
          expect(
            privacidade.existsSync(),
            isTrue,
            reason: 'Ausente: ${privacidade.path}',
          );
          final conteudoTermos = termos.readAsStringSync();
          final conteudoPrivacidade = privacidade.readAsStringSync();
          final avisoEsperado = avisosPrevalencia[idioma]!;
          expect(conteudoTermos.trim(), isNotEmpty);
          expect(conteudoPrivacidade.trim(), isNotEmpty);
          expect(
            conteudoTermos,
            contains('(#privacy-policy)'),
            reason:
                '${termos.path} deve conter o link âncora canônico (#privacy-policy)',
          );
          expect(
            conteudoTermos,
            contains(avisoEsperado),
            reason:
                '${termos.path} deve conter o aviso de prevalência da versão original em pt-BR',
          );
          expect(
            conteudoPrivacidade,
            contains(avisoEsperado),
            reason:
                '${privacidade.path} deve conter o aviso de prevalência da versão original em pt-BR',
          );
        }
      },
    );

    test(
      'iOS Info.plist, 9 InfoPlist.strings (sem permissões fantasmas e com ITMS-90683) e project.pbxproj estão registrados e sincronizados',
      () {
        const chavesPermitidas = <String>{
          'NSCameraUsageDescription',
          'NSPhotoLibraryUsageDescription',
          'NSLocationWhenInUseUsageDescription',
          'NSLocationAlwaysAndWhenInUseUsageDescription',
        };
        const chavesProibidas = <String>[
          'NSMicrophoneUsageDescription',
          'NSLocationAlwaysUsageDescription',
        ];

        final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
        expect(infoPlist, contains('<key>CFBundleLocalizations</key>'));
        for (final chave in chavesPermitidas) {
          expect(
            infoPlist,
            contains('<key>$chave</key>'),
            reason: 'Info.plist deve declarar $chave',
          );
        }
        for (final idioma in idiomasOficiais) {
          expect(
            infoPlist,
            contains('<string>$idioma</string>'),
            reason: 'Info.plist deve listar $idioma em CFBundleLocalizations',
          );

          final arqStrings = File(
            'ios/Runner/$idioma.lproj/InfoPlist.strings',
          );
          expect(
            arqStrings.existsSync(),
            isTrue,
            reason: 'Ausente: ${arqStrings.path}',
          );
          final conteudo = arqStrings.readAsStringSync();
          final correspondencias = RegExp(
            r'^"([A-Za-z0-9_]+)"\s*=\s*"([^"]+)";',
            multiLine: true,
          ).allMatches(conteudo);
          final chavesEncontradas = <String>{};
          for (final m in correspondencias) {
            final chave = m.group(1)!;
            final valor = m.group(2)!.trim();
            expect(
              valor,
              isNotEmpty,
              reason: '${arqStrings.path}: valor vazio para $chave',
            );
            chavesEncontradas.add(chave);
          }
          expect(
            chavesEncontradas,
            equals(chavesPermitidas),
            reason:
                '${arqStrings.path} deve conter EXCLUSIVAMENTE as 4 permissões exigidas em produção (incluindo NSLocationAlwaysAndWhenInUseUsageDescription para ITMS-90683)',
          );
          for (final proibida in chavesProibidas) {
            expect(conteudo, isNot(contains(proibida)));
          }
        }

        final pbxproj = File(
          'ios/Runner.xcodeproj/project.pbxproj',
        ).readAsStringSync();
        expect(pbxproj, contains('PBXVariantGroup'));
        expect(pbxproj, contains('InfoPlist.strings in Resources'));
        for (final idioma in idiomasOficiais) {
          expect(
            pbxproj,
            contains('$idioma.lproj/InfoPlist.strings'),
            reason: 'project.pbxproj deve referenciar $idioma.lproj/InfoPlist.strings',
          );
        }
      },
    );
  });
}
