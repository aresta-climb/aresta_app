// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import '../../tool/auditor_mutacao.dart';

void main() {
  group('Auditor de Mutation Testing (aresta_app)', () {
    test(
      'gera mutantes semânticos em linhas executáveis ignorando comentários, imports e debugPrint',
      () {
        const codigo = '''
// SPDX-License-Identifier: MPL-2.0
/* comentario em bloco a == b */
import 'dart:io';

bool validar(int x, bool ativo) {
  debugPrint('debug \${x == 1}');
  if (!ativo) {
    return false;
  }
  if (x >= 10 && x <= 20 && x != 15 && x == 12) {
    return true;
  }
  return false;
}
''';
        final mutantes = gerarMutantesCodigoDart(codigo);
        expect(mutantes.length, greaterThanOrEqualTo(7));
        expect(mutantes.every((m) => m.linha >= 7), isTrue);
        expect(
          mutantes.any(
            (m) => m.operador == 'igualdade' && m.codigoMutado.contains('x != 12'),
          ),
          isTrue,
        );
        expect(
          mutantes.any(
            (m) => m.operador == 'logico' && m.codigoMutado.contains('||'),
          ),
          isTrue,
        );
        expect(
          mutantes.any(
            (m) => m.operador == 'fronteira' && m.codigoMutado.contains('x > 10'),
          ),
          isTrue,
        );
        expect(
          mutantes.any(
            (m) => m.operador == 'booleano' && m.codigoMutado.contains('return true;'),
          ),
          isTrue,
        );
        expect(
          mutantes.any(
            (m) => m.operador == 'negacao' && m.codigoMutado.contains('if (ativo)'),
          ),
          isTrue,
        );
        expect(gerarMutantesCodigoDart(codigo, limiteMutantes: 2).length, 2);
      },
    );

    test(
      'resolverAlvosModificados mapeia lib/ para test/ espelhado 1:1 ignorando gerados e deduplicando críticos',
      () {
        final existentes = <String>{
          'test/services/autenticacao/coordenador_exclusao_conta_test.dart',
          'test/services/editor_croqui_test.dart',
          'test/utils/matematica_layout_segura_test.dart',
        };
        final alvos = resolverAlvosModificadosDart(
          <String>[
            'frontend/lib/services/autenticacao/coordenador_exclusao_conta.dart',
            'frontend/lib/services/editor_croqui.dart',
            'lib/utils/matematica_layout_segura.dart',
            'frontend/lib/constants/legal_version.g.dart',
            'frontend/lib/aresta_api/proto/generated/croqui.pb.dart',
            'frontend/test/services/editor_croqui_test.dart',
            'README.md',
          ],
          existeArquivo: existentes.contains,
        );

        expect(
          alvos.map((a) => a.arquivoFonte).toList(),
          equals(<String>[
            'lib/services/editor_croqui.dart',
            'lib/utils/matematica_layout_segura.dart',
          ]),
        );
        expect(
          alvos.map((a) => a.arquivoTeste).toList(),
          equals(<String>[
            'test/services/editor_croqui_test.dart',
            'test/utils/matematica_layout_segura_test.dart',
          ]),
        );
      },
    );

    test(
      'avaliarAlvoEmDisco executa mutantes em arquivo real e sempre restaura conteúdo original mesmo em erro',
      () async {
        final dirTemp = Directory.systemTemp.createTempSync('aresta_mut_dart_');
        addTearDown(() => dirTemp.deleteSync(recursive: true));

        final arqFonte = File('${dirTemp.path}/lib/exemplo.dart')
          ..createSync(recursive: true);
        const original = 'bool ativo(int x) {\n  if (x == 1) return true;\n  return false;\n}\n';
        arqFonte.writeAsStringSync(original);

        final resultado = await avaliarAlvoEmDisco(
          alvo: const AlvoMutacaoDart(
            arquivoFonte: 'lib/exemplo.dart',
            arquivoTeste: 'test/exemplo_test.dart',
          ),
          raizFrontend: dirTemp.path,
          executarTeste: (arquivoTeste) async {
            expect(arquivoTeste, 'test/exemplo_test.dart');
            final conteudoAtual = arqFonte.readAsStringSync();
            return conteudoAtual.contains('x != 1');
          },
        );

        expect(arqFonte.readAsStringSync(), equals(original));
        expect(resultado.totalMutantes, 2);
        expect(resultado.eliminados, 1);
        expect(resultado.sobreviventes.length, 1);
        expect(resultado.scorePercentual, 50.0);
      },
    );

    test(
      'CLI retorna 0 ao atingir limiar, 1 abaixo do limiar e combina críticos com --base-sha e --arquivos-modificados',
      () async {
        expect(kAlvosMutacaoCriticosApp.length, 6);
        final saidas = <String>[];
        final avaliados = <String>[];

        final codigoOk = await executarCliAuditorMutacaoDart(
          <String>[
            '--min-score',
            '80',
            '--base-sha',
            'deadbeef',
            '--arquivos-modificados',
            'frontend/lib/services/editor_croqui.dart',
          ],
          existeArquivo: (caminho) =>
              caminho == 'test/services/editor_croqui_test.dart' ||
              caminho == 'test/utils/matematica_layout_segura_test.dart',
          listarArquivosModificadosGit: (sha) async {
            expect(sha, 'deadbeef');
            return <String>['frontend/lib/utils/matematica_layout_segura.dart'];
          },
          avaliarAlvo: (alvo) async {
            avaliados.add(alvo.arquivoFonte);
            return ResultadoMutacaoAlvoDart(
              arquivoFonte: alvo.arquivoFonte,
              totalMutantes: 10,
              eliminados: 9,
              sobreviventes: const <MutanteCodigoDart>[],
              scorePercentual: 90.0,
            );
          },
          imprimir: saidas.add,
        );
        expect(codigoOk, 0);
        expect(avaliados.length, kAlvosMutacaoCriticosApp.length + 2);
        expect(saidas.join('\n'), contains('[1/${avaliados.length}]'));
        expect(saidas.join('\n'), contains('APROVADO'));

        final codigoFalha = await executarCliAuditorMutacaoDart(
          <String>['--min-score', '80', '--alvo', 'coordenador_exclusao_conta'],
          avaliarAlvo: (alvo) async => ResultadoMutacaoAlvoDart(
            arquivoFonte: alvo.arquivoFonte,
            totalMutantes: 10,
            eliminados: 6,
            sobreviventes: const <MutanteCodigoDart>[
              MutanteCodigoDart(
                id: 'L10:igualdade:1',
                linha: 10,
                operador: 'igualdade',
                original: 'a == b',
                mutado: 'a != b',
                codigoMutado: '',
              ),
            ],
            scorePercentual: 60.0,
          ),
          imprimir: saidas.add,
        );
        expect(codigoFalha, 1);
        expect(saidas.join('\n'), contains('REPROVADO'));
      },
    );

    test(
      'executarProcessoComTimeout encerra processo em loop infinito após o limite e retorna eliminado (true)',
      () async {
        final dirTemp = Directory.systemTemp.createTempSync('aresta_mut_proc_');
        addTearDown(() => dirTemp.deleteSync(recursive: true));

        final executavel = Platform.isWindows ? 'powershell' : 'sh';
        final argsLento = Platform.isWindows
            ? <String>['-NoProfile', '-Command', 'Start-Sleep -Seconds 10']
            : <String>['-c', 'sleep 10'];
        final argsRapido = Platform.isWindows
            ? <String>['-NoProfile', '-Command', 'exit 0']
            : <String>['-c', 'exit 0'];

        final eliminadoPorTimeout = await executarProcessoComTimeout(
          executavel: executavel,
          argumentos: argsLento,
          workingDirectory: dirTemp.path,
          timeout: const Duration(milliseconds: 300),
        );
        expect(eliminadoPorTimeout, isTrue);

        final sobreviveu = await executarProcessoComTimeout(
          executavel: executavel,
          argumentos: argsRapido,
          workingDirectory: dirTemp.path,
          timeout: const Duration(seconds: 10),
        );
        expect(sobreviveu, isFalse);
      },
    );
  });
}
