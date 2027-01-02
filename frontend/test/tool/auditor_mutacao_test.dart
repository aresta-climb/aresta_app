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
            'frontend/lib/services/smoke_ci/etapas_conta_e_catalogo_smoke.dart',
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

        // Fail-Fast: se o teste base já falha sem mutações, não pode mascarar como 100%
        await expectLater(
          avaliarAlvoEmDisco(
            alvo: const AlvoMutacaoDart(
              arquivoFonte: 'lib/exemplo.dart',
              arquivoTeste: 'test/exemplo_test.dart',
            ),
            raizFrontend: dirTemp.path,
            executarTeste: (_) async => true,
          ),
          throwsStateError,
        );
        expect(arqFonte.readAsStringSync(), equals(original));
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

    test(
      'ratchet positivo aprova e eleva baseline apenas para cima, reprovando qualquer regressão por módulo, críticos ou piso global',
      () {
        const baselineAtual = BaselineMutacaoDart(
          versao: 1,
          pisoMinimoGlobal: 80.0,
          scoreCriticosMinimo: 90.0,
          modulos: <String, double>{
            'lib/services/autenticacao/coordenador_exclusao_conta.dart': 93.3,
            'lib/services/comunidade/despachante_fila_interacoes.dart': 93.3,
          },
        );

        final serializado = serializarBaselineMutacaoDart(baselineAtual);
        final recarregado = carregarBaselineMutacaoDart(serializado);
        expect(recarregado.versao, 1);
        expect(recarregado.pisoMinimoGlobal, 80.0);
        expect(recarregado.scoreCriticosMinimo, 90.0);
        expect(recarregado.modulos, equals(baselineAtual.modulos));

        // 1. Subida em módulo existente + novo módulo qualificado -> aprova e sobe o ratchet
        final avaliacaoSubida = avaliarRatchetMutacaoDart(
          resultados: const <ResultadoMutacaoAlvoDart>[
            ResultadoMutacaoAlvoDart(
              arquivoFonte:
                  'lib/services/autenticacao/coordenador_exclusao_conta.dart',
              totalMutantes: 15,
              eliminados: 15,
              sobreviventes: <MutanteCodigoDart>[],
              scorePercentual: 100.0,
            ),
            ResultadoMutacaoAlvoDart(
              arquivoFonte:
                  'lib/services/comunidade/despachante_fila_interacoes.dart',
              totalMutantes: 15,
              eliminados: 14,
              sobreviventes: <MutanteCodigoDart>[],
              scorePercentual: 93.3,
            ),
            ResultadoMutacaoAlvoDart(
              arquivoFonte: 'lib/utils/novo_modulo.dart',
              totalMutantes: 10,
              eliminados: 9,
              sobreviventes: <MutanteCodigoDart>[],
              scorePercentual: 90.0,
            ),
          ],
          baseline: baselineAtual,
          minScore: 80.0,
          alvosCriticos: const <AlvoMutacaoDart>[
            AlvoMutacaoDart(
              arquivoFonte:
                  'lib/services/autenticacao/coordenador_exclusao_conta.dart',
              arquivoTeste:
                  'test/services/autenticacao/coordenador_exclusao_conta_test.dart',
            ),
            AlvoMutacaoDart(
              arquivoFonte:
                  'lib/services/comunidade/despachante_fila_interacoes.dart',
              arquivoTeste:
                  'test/services/comunidade/despachante_fila_interacoes_test.dart',
            ),
          ],
          validarCriticos: true,
        );
        expect(avaliacaoSubida.aprovado, isTrue);
        expect(avaliacaoSubida.houveAumento, isTrue);
        expect(avaliacaoSubida.violacoes, isEmpty);
        expect(avaliacaoSubida.novoBaseline.scoreCriticosMinimo, 96.7);
        expect(
          avaliacaoSubida.novoBaseline.modulos[
              'lib/services/autenticacao/coordenador_exclusao_conta.dart'],
          100.0,
        );
        expect(
          avaliacaoSubida.novoBaseline.modulos['lib/utils/novo_modulo.dart'],
          90.0,
        );

        // 2. Regressão em um módulo travado (mesmo com global >= 80%) -> reprova e NÃO rebaixa baseline
        final avaliacaoRegressao = avaliarRatchetMutacaoDart(
          resultados: const <ResultadoMutacaoAlvoDart>[
            ResultadoMutacaoAlvoDart(
              arquivoFonte:
                  'lib/services/autenticacao/coordenador_exclusao_conta.dart',
              totalMutantes: 15,
              eliminados: 15,
              sobreviventes: <MutanteCodigoDart>[],
              scorePercentual: 100.0,
            ),
            ResultadoMutacaoAlvoDart(
              arquivoFonte:
                  'lib/services/comunidade/despachante_fila_interacoes.dart',
              totalMutantes: 15,
              eliminados: 13,
              sobreviventes: <MutanteCodigoDart>[],
              scorePercentual: 86.7,
            ),
          ],
          baseline: baselineAtual,
          minScore: 80.0,
          alvosCriticos: const <AlvoMutacaoDart>[
            AlvoMutacaoDart(
              arquivoFonte:
                  'lib/services/autenticacao/coordenador_exclusao_conta.dart',
              arquivoTeste:
                  'test/services/autenticacao/coordenador_exclusao_conta_test.dart',
            ),
            AlvoMutacaoDart(
              arquivoFonte:
                  'lib/services/comunidade/despachante_fila_interacoes.dart',
              arquivoTeste:
                  'test/services/comunidade/despachante_fila_interacoes_test.dart',
            ),
          ],
          validarCriticos: true,
        );
        expect(avaliacaoRegressao.aprovado, isFalse);
        expect(
          avaliacaoRegressao.violacoes.join('\n'),
          contains('despachante_fila_interacoes.dart'),
        );
        expect(
          avaliacaoRegressao.novoBaseline.modulos[
              'lib/services/comunidade/despachante_fila_interacoes.dart'],
          93.3,
        );
      },
    );

    test(
      'validarEvolucaoBaselineDart bloqueia reduções ou remoção de módulos ativos e aceita apenas aumentos ou exclusão de arquivo removido',
      () {
        const anterior = BaselineMutacaoDart(
          versao: 1,
          pisoMinimoGlobal: 80.0,
          scoreCriticosMinimo: 92.0,
          modulos: <String, double>{
            'lib/a.dart': 90.0,
            'lib/b.dart': 95.0,
          },
        );

        const aumentoValido = BaselineMutacaoDart(
          versao: 1,
          pisoMinimoGlobal: 80.0,
          scoreCriticosMinimo: 95.0,
          modulos: <String, double>{
            'lib/a.dart': 93.3,
            'lib/c.dart': 90.0,
          },
        );
        expect(
          validarEvolucaoBaselineDart(
            anterior: anterior,
            atual: aumentoValido,
            existeArquivoFonte: (caminho) => caminho != 'lib/b.dart',
          ),
          isEmpty,
        );

        const regressaoInvalida = BaselineMutacaoDart(
          versao: 1,
          pisoMinimoGlobal: 75.0,
          scoreCriticosMinimo: 88.0,
          modulos: <String, double>{
            'lib/a.dart': 85.0,
          },
        );
        final violacoes = validarEvolucaoBaselineDart(
          anterior: anterior,
          atual: regressaoInvalida,
          existeArquivoFonte: (_) => true,
        );
        expect(violacoes, hasLength(4));
      },
    );

    test(
      'CLI suporta --somente-modificados, --baseline, --atualizar-baseline e --validar-ratchet-git sem rebaixar baseline em falha',
      () async {
        final dirTemp = Directory.systemTemp.createTempSync('aresta_ratchet_');
        addTearDown(() => dirTemp.deleteSync(recursive: true));

        final arqBaseline = File('${dirTemp.path}/tool/baseline_mutacao.json')
          ..createSync(recursive: true);
        arqBaseline.writeAsStringSync(
          serializarBaselineMutacaoDart(
            const BaselineMutacaoDart(
              versao: 1,
              pisoMinimoGlobal: 80.0,
              scoreCriticosMinimo: 90.0,
              modulos: <String, double>{
                'lib/utils/mod_a.dart': 90.0,
              },
            ),
          ),
        );

        final saidas = <String>[];
        // 1. --somente-modificados sem arquivos elegíveis retorna 0 imediatamente
        final codigoSemAlvos = await executarCliAuditorMutacaoDart(
          <String>[
            '--somente-modificados',
            '--baseline',
            'tool/baseline_mutacao.json',
            '--arquivos-modificados',
            'frontend/lib/services/smoke_ci/etapas_conta_e_catalogo_smoke.dart',
          ],
          raizFrontend: dirTemp.path,
          existeArquivo: (_) => true,
          imprimir: saidas.add,
        );
        expect(codigoSemAlvos, 0);

        // 2. Regressão em mod_a.dart falha e NÃO sobrescreve baseline mesmo com --atualizar-baseline
        final codigoRegressao = await executarCliAuditorMutacaoDart(
          <String>[
            '--somente-modificados',
            '--baseline',
            'tool/baseline_mutacao.json',
            '--atualizar-baseline',
            '--arquivos-modificados',
            'frontend/lib/utils/mod_a.dart',
          ],
          raizFrontend: dirTemp.path,
          existeArquivo: (_) => true,
          avaliarAlvo: (alvo) async => ResultadoMutacaoAlvoDart(
            arquivoFonte: alvo.arquivoFonte,
            totalMutantes: 10,
            eliminados: 8,
            sobreviventes: const <MutanteCodigoDart>[],
            scorePercentual: 80.0,
          ),
          imprimir: saidas.add,
        );
        expect(codigoRegressao, 1);
        expect(
          carregarBaselineMutacaoDart(arqBaseline.readAsStringSync())
              .modulos['lib/utils/mod_a.dart'],
          90.0,
        );

        // 3. Aumento em mod_a.dart (90% -> 100%) aprova e atualiza baseline para cima
        final codigoAumento = await executarCliAuditorMutacaoDart(
          <String>[
            '--somente-modificados',
            '--baseline',
            'tool/baseline_mutacao.json',
            '--atualizar-baseline',
            '--arquivos-modificados',
            'frontend/lib/utils/mod_a.dart',
          ],
          raizFrontend: dirTemp.path,
          existeArquivo: (_) => true,
          avaliarAlvo: (alvo) async => ResultadoMutacaoAlvoDart(
            arquivoFonte: alvo.arquivoFonte,
            totalMutantes: 10,
            eliminados: 10,
            sobreviventes: const <MutanteCodigoDart>[],
            scorePercentual: 100.0,
          ),
          imprimir: saidas.add,
        );
        expect(codigoAumento, 0);
        expect(
          carregarBaselineMutacaoDart(arqBaseline.readAsStringSync())
              .modulos['lib/utils/mod_a.dart'],
          100.0,
        );

        // 4. --validar-ratchet-git aceita evolução positiva e bloqueia redução
        final codigoRatchetOk = await executarCliAuditorMutacaoDart(
          <String>[
            '--validar-ratchet-git',
            'origin/main',
            '--baseline',
            'tool/baseline_mutacao.json',
          ],
          raizFrontend: dirTemp.path,
          existeArquivo: (_) => true,
          lerBaselineGit: (_) async => serializarBaselineMutacaoDart(
            const BaselineMutacaoDart(
              versao: 1,
              pisoMinimoGlobal: 80.0,
              scoreCriticosMinimo: 90.0,
              modulos: <String, double>{'lib/utils/mod_a.dart': 90.0},
            ),
          ),
          imprimir: saidas.add,
        );
        expect(codigoRatchetOk, 0);

        final codigoRatchetBloqueado = await executarCliAuditorMutacaoDart(
          <String>[
            '--validar-ratchet-git',
            'origin/main',
            '--baseline',
            'tool/baseline_mutacao.json',
          ],
          raizFrontend: dirTemp.path,
          existeArquivo: (_) => true,
          lerBaselineGit: (_) async => serializarBaselineMutacaoDart(
            const BaselineMutacaoDart(
              versao: 1,
              pisoMinimoGlobal: 80.0,
              scoreCriticosMinimo: 95.0,
              modulos: <String, double>{'lib/utils/mod_a.dart': 100.0},
            ),
          ),
          imprimir: saidas.add,
        );
        expect(codigoRatchetBloqueado, 1);
      },
    );

    test(
      'CLI com --orcamento-segundos avalia apenas diff, prioriza novos -> críticos -> travados, encerra sem falhar por timeout ao atingir orçamento e ainda reprova regressão detectada',
      () async {
        final dirTemp = Directory.systemTemp.createTempSync('aresta_orc_');
        addTearDown(() => dirTemp.deleteSync(recursive: true));

        final arqBaseline = File('${dirTemp.path}/tool/baseline_mutacao.json')
          ..createSync(recursive: true);
        arqBaseline.writeAsStringSync(
          serializarBaselineMutacaoDart(
            const BaselineMutacaoDart(
              versao: 1,
              pisoMinimoGlobal: 80.0,
              scoreCriticosMinimo: 100.0,
              modulos: <String, double>{
                'lib/services/clima/calculadora_umidade_pico.dart': 100.0,
                'lib/utils/travado_b.dart': 95.0,
              },
            ),
          ),
        );

        // 1. Relógio determinístico avança 350s por alvo com orçamento de 600s:
        //    avalia apenas o diff na ordem novo -> crítico -> adia travado (nunca inclui críticos não mexidos).
        var instante = DateTime.utc(2027, 1, 2, 12, 0, 0);
        final ordemAvaliada = <String>[];
        final saidas = <String>[];
        final codigoOk = await executarCliAuditorMutacaoDart(
          <String>[
            '--somente-modificados',
            '--baseline',
            'tool/baseline_mutacao.json',
            '--min-score',
            '80',
            '--orcamento-segundos',
            '600',
            '--arquivos-modificados',
            'frontend/lib/utils/travado_b.dart,'
                'frontend/lib/services/clima/calculadora_umidade_pico.dart,'
                'frontend/lib/utils/novo_z.dart',
          ],
          raizFrontend: dirTemp.path,
          existeArquivo: (_) => true,
          agora: () => instante,
          avaliarAlvo: (alvo) async {
            ordemAvaliada.add(alvo.arquivoFonte);
            instante = instante.add(const Duration(seconds: 350));
            return ResultadoMutacaoAlvoDart(
              arquivoFonte: alvo.arquivoFonte,
              totalMutantes: 10,
              eliminados: 10,
              sobreviventes: const <MutanteCodigoDart>[],
              scorePercentual: 100.0,
            );
          },
          imprimir: saidas.add,
        );

        expect(codigoOk, 0);
        expect(
          ordemAvaliada,
          equals(<String>[
            'lib/utils/novo_z.dart',
            'lib/services/clima/calculadora_umidade_pico.dart',
          ]),
        );
        expect(
          ordemAvaliada,
          isNot(
            contains(
              'lib/services/autenticacao/coordenador_exclusao_conta.dart',
            ),
          ),
        );
        final logOk = saidas.join('\n');
        expect(logOk, contains('Orçamento de tempo'));
        expect(logOk, contains('lib/utils/travado_b.dart'));

        // 2. Regressão em módulo avaliado dentro do orçamento ainda reprova (código 1)
        instante = DateTime.utc(2027, 1, 2, 13, 0, 0);
        final saidasRegressao = <String>[];
        final codigoRegressao = await executarCliAuditorMutacaoDart(
          <String>[
            '--somente-modificados',
            '--baseline',
            'tool/baseline_mutacao.json',
            '--min-score',
            '80',
            '--orcamento-segundos',
            '600',
            '--arquivos-modificados',
            'frontend/lib/utils/travado_b.dart,'
                'frontend/lib/services/clima/calculadora_umidade_pico.dart,'
                'frontend/lib/utils/novo_z.dart',
          ],
          raizFrontend: dirTemp.path,
          existeArquivo: (_) => true,
          agora: () => instante,
          avaliarAlvo: (alvo) async {
            instante = instante.add(const Duration(seconds: 350));
            final score =
                alvo.arquivoFonte ==
                    'lib/services/clima/calculadora_umidade_pico.dart'
                ? 80.0
                : 100.0;
            return ResultadoMutacaoAlvoDart(
              arquivoFonte: alvo.arquivoFonte,
              totalMutantes: 10,
              eliminados: score == 100.0 ? 10 : 8,
              sobreviventes: const <MutanteCodigoDart>[],
              scorePercentual: score,
            );
          },
          imprimir: saidasRegressao.add,
        );

        expect(codigoRegressao, 1);
        expect(
          saidasRegressao.join('\n'),
          contains(
            'Regressão de ratchet em '
            'lib/services/clima/calculadora_umidade_pico.dart',
          ),
        );

        // 3. Fail-Fast: orçamento <= 0 lança FormatException
        await expectLater(
          executarCliAuditorMutacaoDart(
            <String>['--orcamento-segundos', '0'],
            raizFrontend: dirTemp.path,
            imprimir: (_) {},
          ),
          throwsFormatException,
        );
      },
    );
  });
}
