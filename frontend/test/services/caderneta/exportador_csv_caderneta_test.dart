// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pbenum.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/filtro_caderneta.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/caderneta/exportador_csv_caderneta.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ExportadorCsvCaderneta', () {
    test(
      'gera UTF-8 BOM, CRLF RFC 4180, cabeçalho canônico fixo de 12 colunas e omite valores ausentes sem inventar zeros',
      () async {
        final cadenas = [
          Cadena(
            id: '11111111-1111-4111-8111-111111111111',
            escaladaUid: 'viaCipoUid0001',
            dataAscensao: DateTime.utc(2026, 7, 5),
            tipoAscensao: TipoAscensao.aVista,
            tipoEscalada: TipoEscalada.guiado,
            tentativas: 1,
            grauSugerido: GrauVia_GrauVia.BR_7A.value,
            notasPrivadas: 'Nota com vírgula, "aspas"\ne quebra de linha',
          ),
          Cadena(
            id: '22222222-2222-4222-8222-222222222222',
            escaladaUid: 'boulderSemMeta',
            dataAscensao: DateTime.utc(2026, 1, 9),
            tipoAscensao: TipoAscensao.flash,
            tipoEscalada: TipoEscalada.boulder,
            tentativas: 2,
            grauSugerido: GrauBoulder_GrauBoulder.V4.value,
          ),
          Cadena(
            id: '33333333-3333-4333-8333-333333333333',
            escaladaUid: 'viaGrauIndef01',
            dataAscensao: DateTime.utc(2025, 12, 31),
            tipoAscensao: TipoAscensao.tentativa,
            tipoEscalada: TipoEscalada.topRope,
            tentativas: 3,
            grauSugerido: GrauVia_GrauVia.INDEFINIDO.value,
          ),
          Cadena(
            id: '44444444-4444-4444-8444-444444444444',
            escaladaUid: 'bldGrauIndef02',
            dataAscensao: DateTime.utc(2025, 11, 10),
            tipoAscensao: TipoAscensao.trabalhado,
            tipoEscalada: TipoEscalada.boulder,
            tentativas: 5,
            grauSugerido: GrauBoulder_GrauBoulder.INDEFINIDO.value,
          ),
          Cadena(
            id: '55555555-5555-4555-8555-555555555555',
            escaladaUid: 'viaCipoUid0001',
            dataAscensao: DateTime.utc(2026, 7, 4),
            tipoAscensao: TipoAscensao.tentativa,
            tipoEscalada: TipoEscalada.guiado,
            tentativas: 2,
          ),
        ];

        final bytes = await ExportadorCsvCaderneta.gerarBytesCsv(
          cadenas,
          obterMetadados: (uid) {
            if (uid == 'viaCipoUid0001') {
              return const MetadadosViaCaderneta(
                nomeVia: 'Fenda da Águia',
                grauOficial: '6ºsup',
                nomeSetor: 'Setor Grande',
                nomePico: 'Serra do Cipó',
                croquiUid: 'crqCipoUid0001',
              );
            }
            if (uid == 'viaGrauIndef01') {
              return const MetadadosViaCaderneta(
                nomeVia: 'Via Slug Inválido',
                croquiUid: 'slug_nao_nanoid_invalido',
              );
            }
            return null;
          },
        );

        expect(bytes.sublist(0, 3), equals(const [0xEF, 0xBB, 0xBF]));
        final textoSemBom = utf8.decode(bytes.sublist(3));
        expect(textoSemBom.contains('\r\n'), isTrue);

        final linhasBrutas = textoSemBom.split('\r\n');
        expect(
          linhasBrutas.first,
          equals(
            'data_ascensao,pico,setor,via,grau_oficial,modalidade,estilo,tentativas,grau_sugerido,notas_privadas,escalada_uid,croqui_uid',
          ),
        );
        expect(linhasBrutas.last, isEmpty);

        expect(
          textoSemBom,
          contains(
            '2026-07-05,Serra do Cipó,Setor Grande,Fenda da Águia,6ºsup,Guiado,À Vista,1,7a,"Nota com vírgula, ""aspas""\ne quebra de linha",viaCipoUid0001,crqCipoUid0001\r\n',
          ),
        );
        // Boulder com grau sugerido normalizado maiúsculo ('V4') e metadados ausentes vazios
        expect(
          textoSemBom,
          contains(
            '2026-01-09,,,,,Boulder,Flash,2,V4,,boulderSemMeta,\r\n',
          ),
        );
        // Grau indefinido e croquiUid não-NanoID ficam vazios (jamais '0' ou id_slug)
        expect(
          textoSemBom,
          contains(
            '2025-12-31,,,Via Slug Inválido,,Top Rope,Tentativa,3,,,viaGrauIndef01,\r\n',
          ),
        );
        expect(
          textoSemBom,
          contains(
            '2025-11-10,,,,,Boulder,Trabalhado,5,,,bldGrauIndef02,\r\n',
          ),
        );
      },
    );

    test(
      'preserva cabeçalho fixo snake_case em outros idiomas enquanto traduz rótulos de modalidade e estilo',
      () async {
        SharedPreferences.setMockInitialValues({});
        addTearDown(ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria);
        await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.ingles);

        final bytes = await ExportadorCsvCaderneta.gerarBytesCsv(
          [
            Cadena(
              id: '11111111-1111-4111-8111-111111111111',
              escaladaUid: 'viaCipoUid0001',
              dataAscensao: DateTime.utc(2026, 7, 5),
              tipoAscensao: TipoAscensao.aVista,
              tipoEscalada: TipoEscalada.guiado,
              tentativas: 1,
            ),
          ],
          obterMetadados: (_) => null,
        );

        final linhas = utf8.decode(bytes.sublist(3)).split('\r\n');
        expect(
          linhas.first,
          equals(
            'data_ascensao,pico,setor,via,grau_oficial,modalidade,estilo,tentativas,grau_sugerido,notas_privadas,escalada_uid,croqui_uid',
          ),
        );
        expect(linhas[1], contains(',Lead,Onsight,1,,,viaCipoUid0001,'));
      },
    );

    test(
      'neutraliza prefixos OWASP de CSV Formula Injection (=, +, -, @, tab, CR e espaços antes de fórmula) sem falhar em strings só de espaços',
      () async {
        final payloads = [
          '=HYPERLINK("http://x")',
          '+SUM(A1:A2)',
          '- usar calcanhar no 3º grampo',
          '@IMPORTXML(A1)',
          '\tcomando',
          '\rcomando',
          '   =1+1',
          '   ',
        ];
        final cadenas = [
          for (var i = 0; i < payloads.length; i++)
            Cadena(
              id: '11111111-1111-4111-8111-11111111111$i',
              escaladaUid: 'viaFormula000$i',
              dataAscensao: DateTime.utc(2026, 8, i + 1),
              tipoAscensao: TipoAscensao.trabalhado,
              tipoEscalada: TipoEscalada.guiado,
              notasPrivadas: payloads[i],
            ),
        ];

        final bytes = await ExportadorCsvCaderneta.gerarBytesCsv(
          cadenas,
          obterMetadados: (_) => null,
        );
        final texto = utf8.decode(bytes.sublist(3));

        expect(texto, contains(',"\'=HYPERLINK(""http://x"")",viaFormula0000,'));
        expect(texto, contains(',"\'+SUM(A1:A2)",viaFormula0001,'));
        expect(
          texto,
          contains(',"\'- usar calcanhar no 3º grampo",viaFormula0002,'),
        );
        expect(texto, contains(',"\'@IMPORTXML(A1)",viaFormula0003,'));
        expect(texto, contains(',"\'\tcomando",viaFormula0004,'));
        expect(texto, contains(',"\'\rcomando",viaFormula0005,'));
        expect(texto, contains(',"\'   =1+1",viaFormula0006,'));
        // String apenas com espaços não é fórmula nem dispara RangeError
        expect(texto, contains(',   ,viaFormula0007,'));
      },
    );

    test(
      'delega serialização para Isolate.run quando quantidade de linhas excede limiarIsolate e formata nome padrão de arquivo',
      () async {
        expect(
          ExportadorCsvCaderneta.gerarNomeArquivoPadrao(DateTime(2027, 1, 2)),
          equals('aresta_caderneta_2027-01-02.csv'),
        );

        final lote = List<Cadena>.generate(
          6,
          (i) => Cadena(
            id: '11111111-1111-4111-8111-11111111111$i',
            escaladaUid: 'viaIsolate000$i',
            dataAscensao: DateTime.utc(2026, 9, i + 1),
            tipoAscensao: TipoAscensao.aVista,
            tipoEscalada: TipoEscalada.guiado,
            tentativas: 1,
          ),
        );

        final bytes = await ExportadorCsvCaderneta.gerarBytesCsv(
          lote,
          obterMetadados: (_) => const MetadadosViaCaderneta(
            nomeVia: 'Via Isolate',
            nomePico: 'Pico Isolate',
            croquiUid: 'crqIsolate0001',
          ),
          limiarIsolate: 3,
        );

        final linhas = utf8
            .decode(bytes.sublist(3))
            .split('\r\n')
            .where((l) => l.isNotEmpty)
            .toList();
        expect(linhas, hasLength(7));
        expect(linhas.last, contains('viaIsolate0005,crqIsolate0001'));
      },
    );
  });
}
