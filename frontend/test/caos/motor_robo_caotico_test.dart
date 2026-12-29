// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import '../fakes/app_logger_fake.dart';
import 'motor_robo_caotico.dart';
import 'receita_crash_robo.dart';

/// Aplicativo de bancada controlado para validar determinismo, ações e shrinking do MotorRoboCaotico.
class _AppBancadaTesteCaos extends StatefulWidget {
  final bool habilitarArmadilhaCrash;

  const _AppBancadaTesteCaos({this.habilitarArmadilhaCrash = false});

  @override
  State<_AppBancadaTesteCaos> createState() => _AppBancadaTesteCaosState();
}

class _AppBancadaTesteCaosState extends State<_AppBancadaTesteCaos> {
  int _contadorPassosArmadilha = 0;
  String _ultimoTexto = '';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Bancada Caos'),
          leading: BackButton(
            onPressed: () {
              // Botão voltar visível
            },
          ),
        ),
        body: ListView(
          children: [
            TextField(
              key: const ValueKey<String>('campo_busca_caos'),
              onChanged: (v) => setState(() => _ultimoTexto = v),
            ),
            Text('Texto atual: $_ultimoTexto'),
            FilledButton(
              key: const ValueKey<String>('botao_armar'),
              onPressed: () {
                setState(() {
                  _contadorPassosArmadilha = 1;
                });
              },
              child: const Text('Armar Armadilha'),
            ),
            TextButton(
              onPressed: () {
                if (widget.habilitarArmadilhaCrash &&
                    _contadorPassosArmadilha == 1) {
                  throw StateError('Crash determinístico na armadilha!');
                }
              },
              child: const Text('Disparar Armadilha'),
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('motor_robo_test_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('MotorRoboCaotico', () {
    test(
      'resolverSeedInicialCampanha gera sementes distintas via CSPRNG do SO (Random.secure) e preserva semente explícita',
      () {
        final amostras =
            List<int>.generate(32, (_) => resolverSeedInicialCampanha())
              ..add(resolverSeedInicialCampanha(0))
              ..add(resolverSeedInicialCampanha(-10));

        for (final s in amostras) {
          expect(s, inInclusiveRange(1, 0x7FFFFFFE));
        }
        expect(amostras.toSet().length, greaterThanOrEqualTo(33));
        expect(resolverSeedInicialCampanha(4242), equals(4242));
      },
    );

    testWidgets(
      'Produz caminhada 100% determinística para a mesma seed e executa replay fiel de passos',
      (tester) async {
        final motor = MotorRoboCaotico(
          tester: tester,
          montarCenario: (_) async {
            await tester.pumpWidget(const _AppBancadaTesteCaos());
            await tester.pump();
          },
        );

        final resultado1 = await motor.executarSessao(
          seed: 42,
          dataset: TipoDatasetCaos.normal,
          maxPassos: 12,
        );
        final resultado2 = await motor.executarSessao(
          seed: 42,
          dataset: TipoDatasetCaos.normal,
          maxPassos: 12,
        );

        expect(resultado1.teveFalha, isFalse);
        expect(resultado1.passosExecutados.length, 12);
        expect(
          resultado1.passosExecutados,
          equals(resultado2.passosExecutados),
        );

        // Executa replay explícito dos passos gravados
        final falhaReplay = await motor.reproduzirCaminho(
          dataset: TipoDatasetCaos.normal,
          passos: resultado1.passosExecutados,
        );
        expect(falhaReplay, isNull);
      },
    );

    testWidgets(
      'Captura crash, encolhe caminho por busca binária (shrinking), salva receita JSON e reporta ao AppLogger.logCrash',
      (tester) async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        final motor = MotorRoboCaotico(
          tester: tester,
          diretorioSaidaReceitas: tempDir,
          reportarAoSentry: true,
          montarCenario: (_) async {
            await tester.pumpWidget(
              const _AppBancadaTesteCaos(habilitarArmadilhaCrash: true),
            );
            await tester.pump();
          },
        );

        // Caminho com ruído antes dos 2 passos que causam o crash
        const caminhoComRuido = <PassoRobo>[
          PassoRobo(acao: TipoAcaoRobo.alternarConectividade),
          PassoRobo(acao: TipoAcaoRobo.dispararEventoSync),
          PassoRobo(
            acao: TipoAcaoRobo.digitarTexto,
            alvo: SeletorAlvoRobo.porKey('campo_busca_caos'),
            textoDigitado: 'ruído inicial',
          ),
          PassoRobo(
            acao: TipoAcaoRobo.tap,
            alvo: SeletorAlvoRobo.porKey('botao_armar'),
          ),
          PassoRobo(
            acao: TipoAcaoRobo.tap,
            alvo: SeletorAlvoRobo.porTipoEIcone(
              tipoWidget: 'IconButton',
              iconeCodePoint: 0xe872,
            ),
          ),
          PassoRobo(
            acao: TipoAcaoRobo.tap,
            alvo: SeletorAlvoRobo.porTipoETexto(
              tipoWidget: 'TextButton',
              texto: 'Disparar Armadilha',
            ),
          ),
        ];

        final receita = await motor.processarFalhaComShrinking(
          seed: 777,
          dataset: TipoDatasetCaos.toxico,
          passosAteFalha: caminhoComRuido,
          excecao: StateError('Crash determinístico na armadilha!'),
          stackTrace: StackTrace.current,
        );

        // O shrinking deve ter podado os 4 passos de ruído e deixado apenas os 2 passos essenciais!
        expect(receita.passosOriginais.length, 6);
        expect(receita.passosMinimos.length, 2);
        expect(
          receita.passosMinimos.first.alvo,
          const SeletorAlvoRobo.porKey('botao_armar'),
        );

        // Deve ter salvo o arquivo JSON no diretório de receitas
        final arquivos = tempDir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.json'))
            .toList();
        expect(arquivos, isNotEmpty);

        // Deve ter reportado ao AppLogger.logCrash com receita_robo_caotico
        expect(mockLogger.recordedErrors, isNotEmpty);
        expect(mockLogger.recordedErrors.last['fatal'], isTrue);
        expect(
          mockLogger.recordedErrors.last['contextosExtras'],
          contains('receita_robo_caotico'),
        );
      },
    );

    testWidgets(
      'executarCampanhaPorTempo roda até esgotar o orçamento de tempo, deduplica falhas repetidas e consolida relatório final',
      (tester) async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        int sessoesIniciadas = 0;
        final motor = MotorRoboCaotico(
          tester: tester,
          diretorioSaidaReceitas: tempDir,
          reportarAoSentry: true,
          montarCenario: (_) async {
            sessoesIniciadas++;
            await tester.pumpWidget(
              const _AppBancadaTesteCaos(habilitarArmadilhaCrash: true),
            );
            await tester.pump();
          },
        );

        final relatorio = await motor.executarCampanhaPorTempo(
          duracaoMaxima: const Duration(milliseconds: 150),
          maxPassosPorSessao: 15,
          seedInicial: 100,
        );

        expect(sessoesIniciadas, greaterThanOrEqualTo(2));
        expect(relatorio.totalSessoesExecutadas, greaterThanOrEqualTo(2));
        // Mesmo que múltiplas seeds encontrem a mesma armadilha, deve deduplicar por assinatura!
        if (relatorio.falhasUnicas.isNotEmpty) {
          expect(relatorio.falhasUnicas.length, 1);
          expect(relatorio.formatarResumoConsolidado(), contains('StateError'));
        }
      },
    );

    testWidgets(
      'Detecta erros tratados registrados via AppLogger.logError (mesmo dentro de try/catch), encolhe receita e envia ao Sentry',
      (tester) async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        final motor = MotorRoboCaotico(
          tester: tester,
          diretorioSaidaReceitas: tempDir,
          reportarAoSentry: true,
          montarCenario: (_) async {
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: FilledButton(
                    key: const ValueKey<String>('botao_erro_tratado'),
                    onPressed: () {
                      try {
                        throw const FormatException(
                          'Erro silencioso tratado em try/catch',
                        );
                      } catch (e, st) {
                        AppLogger.instance.logError(
                          'Falha tratada no botão',
                          error: e,
                          stackTrace: st,
                        );
                      }
                    },
                    child: const Text('Disparar Erro Tratado'),
                  ),
                ),
              ),
            );
            await tester.pump();
          },
        );

        final resultado = await motor.executarSessao(
          seed: 7,
          dataset: TipoDatasetCaos.normal,
          maxPassos: 15,
        );

        expect(resultado.teveFalha, isTrue);
        expect(resultado.excecao, isA<FormatException>());
        expect(resultado.receitaGerada, isNotNull);
        expect(
          mockLogger.recordedErrors.last['contextosExtras'],
          contains('receita_robo_caotico'),
        );
      },
    );

    testWidgets(
      'Descobre controles GestureDetector com ValueKey e onTap ativo e utiliza entradas de fuzz compatíveis com OTP',
      (tester) async {
        var tocouControleCustom = false;
        var recebeuEmailValido = false;
        var recebeuOtpValido = false;

        final motor = MotorRoboCaotico(
          tester: tester,
          montarCenarioComSeed: (_, seed) async {
            expect(seed, equals(55));
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: Column(
                    children: [
                      GestureDetector(
                        key: const ValueKey<String>('bolha_custom_caos'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => tocouControleCustom = true,
                        child: const ColoredBox(
                          color: Colors.red,
                          child: SizedBox(width: 80, height: 40),
                        ),
                      ),
                      TextField(
                        key: const ValueKey<String>('campo_otp_fuzz'),
                        onChanged: (v) {
                          if (v.contains('@') && v.contains('.')) {
                            recebeuEmailValido = true;
                          }
                          if (v == '123456') {
                            recebeuOtpValido = true;
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pump();
          },
        );

        final resultado = await motor.executarSessao(
          seed: 55,
          dataset: TipoDatasetCaos.normal,
          maxPassos: 220,
        );

        expect(resultado.teveFalha, isFalse);
        expect(tocouControleCustom, isTrue);
        expect(recebeuEmailValido, isTrue);
        expect(recebeuOtpValido, isTrue);
      },
    );

    testWidgets(
      'Descobre SnackBarAction (Desfazer), PopupMenuButton genérico e executa arrasto 2D em InteractiveViewer',
      (tester) async {
        var acionouDesfazer = false;
        var abriuMenuPopup = false;
        var arrastouMapa2d = false;
        final transformController = TransformationController();
        addTearDown(transformController.dispose);

        transformController.addListener(() {
          final m = transformController.value.storage;
          if (m[12].abs() > 0.5 && m[13].abs() > 0.5) {
            arrastouMapa2d = true;
          }
        });

        final motor = MotorRoboCaotico(
          tester: tester,
          montarCenario: (_) async {
            transformController.value = Matrix4.identity();
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  appBar: AppBar(
                    actions: [
                      PopupMenuButton<String>(
                        onOpened: () => abriuMenuPopup = true,
                        itemBuilder: (_) => const [
                          PopupMenuItem<String>(
                            value: 'editar',
                            child: Text('Editar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  body: Column(
                    children: [
                      Builder(
                        builder: (ctx) => FilledButton(
                          key: const ValueKey<String>('btn_mostrar_snack'),
                          onPressed: () {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: const Text('Alerta resolvido'),
                                action: SnackBarAction(
                                  label: 'Desfazer',
                                  onPressed: () => acionouDesfazer = true,
                                ),
                              ),
                            );
                          },
                          child: const Text('Resolver'),
                        ),
                      ),
                      Expanded(
                        child: InteractiveViewer(
                          transformationController: transformController,
                          constrained: false,
                          boundaryMargin: const EdgeInsets.all(400),
                          child: const SizedBox(width: 1200, height: 1200),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pump();
          },
        );

        final resultado = await motor.executarSessao(
          seed: 91,
          dataset: TipoDatasetCaos.normal,
          maxPassos: 80,
        );

        expect(resultado.teveFalha, isFalse);
        expect(acionouDesfazer, isTrue);
        expect(abriuMenuPopup, isTrue);
        expect(arrastouMapa2d, isTrue);
      },
    );

    testWidgets(
      'Emite sequência elementar coordenada de Magic Code OTP concluindo autenticação em poucos passos mantendo shrinking compatível',
      (tester) async {
        var enviouEmailValido = false;
        var autenticouOtp = false;

        final motor = MotorRoboCaotico(
          tester: tester,
          montarCenario: (_) async {
            var etapaCodigo = false;
            var emailAtual = '';
            var codigoAtual = '';
            await tester.pumpWidget(
              MaterialApp(
                home: StatefulBuilder(
                  builder: (ctx, setModalState) => Scaffold(
                    body: !etapaCodigo
                        ? Column(
                            children: [
                              TextField(
                                key: const ValueKey<String>(
                                  'campo_login_email',
                                ),
                                onChanged: (v) => emailAtual = v,
                              ),
                              ElevatedButton(
                                key: const ValueKey<String>(
                                  'btn_enviar_codigo_otp',
                                ),
                                onPressed: () {
                                  if (emailAtual.contains('@')) {
                                    enviouEmailValido = true;
                                    setModalState(() => etapaCodigo = true);
                                  }
                                },
                                child: const Text('Enviar código'),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              TextField(
                                key: const ValueKey<String>(
                                  'campo_login_codigo_otp',
                                ),
                                onChanged: (v) => codigoAtual = v,
                              ),
                              ElevatedButton(
                                key: const ValueKey<String>(
                                  'btn_confirmar_codigo_otp',
                                ),
                                onPressed: () {
                                  if (codigoAtual == '123456') {
                                    autenticouOtp = true;
                                  }
                                },
                                child: const Text('Confirmar'),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            );
            await tester.pump();
          },
        );

        for (var seed = 1; seed <= 12 && !autenticouOtp; seed++) {
          final res = await motor.executarSessao(
            seed: seed,
            dataset: TipoDatasetCaos.normal,
            maxPassos: 12,
          );
          expect(res.teveFalha, isFalse);
        }

        expect(enviouEmailValido, isTrue);
        expect(autenticouOtp, isTrue);
      },
    );

    testWidgets(
      'RelatorioCampanhaRobo contabiliza marcos funcionais e sinaliza inconformidade quando metas mínimas são exigidas e não cumpridas',
      (tester) async {
        final motor = MotorRoboCaotico(
          tester: tester,
          montarCenario: (_) async {
            await tester.pumpWidget(const _AppBancadaTesteCaos());
            await tester.pump();
          },
        );

        final relatorioIncompleto = await motor.executarCampanhaPorTempo(
          duracaoMaxima: const Duration(milliseconds: 40),
          maxPassosPorSessao: 4,
          seedInicial: 10,
          exigirMetasCobertura: true,
        );

        expect(relatorioIncompleto.falhasUnicas, isEmpty);
        expect(relatorioIncompleto.exigiuMetasCobertura, isTrue);
        expect(relatorioIncompleto.cobertura.marcosPendentes, isNotEmpty);
        expect(
          relatorioIncompleto.cobertura.marcosPendentes,
          containsAll(<String>['portaoCarenciaVisitado', 'termosAceitos']),
        );
        expect(relatorioIncompleto.teveInconformidade, isTrue);
        expect(
          relatorioIncompleto.formatarResumoConsolidado(),
          contains('Marcos pendentes'),
        );
      },
    );

    testWidgets(
      'Emite sequências elementares coordenadas para aceitar Termos de Uso e confirmar exclusão de conta mantendo compatibilidade com shrinking',
      (tester) async {
        var aceitouTermos = false;
        var confirmouExclusao = false;

        final motorTermos = MotorRoboCaotico(
          tester: tester,
          montarCenario: (_) async {
            var marcado = false;
            await tester.pumpWidget(
              MaterialApp(
                home: StatefulBuilder(
                  builder: (ctx, setStateLocal) => Scaffold(
                    body: Column(
                      children: [
                        CheckboxListTile(
                          key: const ValueKey<String>('checkbox_aceite_termos'),
                          title: const Text('Concordo'),
                          value: marcado,
                          onChanged: (v) =>
                              setStateLocal(() => marcado = v ?? false),
                        ),
                        FilledButton(
                          key: const ValueKey<String>('btn_aceitar_termos'),
                          onPressed: marcado
                              ? () => aceitouTermos = true
                              : null,
                          child: const Text('Aceitar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();
          },
        );

        for (var seed = 1; seed <= 8 && !aceitouTermos; seed++) {
          final res = await motorTermos.executarSessao(
            seed: seed,
            dataset: TipoDatasetCaos.normal,
            maxPassos: 8,
          );
          expect(res.teveFalha, isFalse);
        }
        expect(aceitouTermos, isTrue);

        final motorExclusao = MotorRoboCaotico(
          tester: tester,
          montarCenario: (_) async {
            var ciente = false;
            var texto = '';
            await tester.pumpWidget(
              MaterialApp(
                home: StatefulBuilder(
                  builder: (ctx, setStateLocal) => Scaffold(
                    key: const ValueKey<String>('pagina_excluir_conta'),
                    body: Column(
                      children: [
                        CheckboxListTile(
                          key: const ValueKey<String>(
                            'checkbox_ciencia_exclusao_conta',
                          ),
                          title: const Text('Ciente'),
                          value: ciente,
                          onChanged: (v) =>
                              setStateLocal(() => ciente = v ?? false),
                        ),
                        TextField(
                          key: const ValueKey<String>(
                            'campo_confirmacao_exclusao_conta',
                          ),
                          onChanged: (v) => setStateLocal(() => texto = v),
                        ),
                        FilledButton(
                          key: const ValueKey<String>(
                            'btn_confirmar_exclusao_conta',
                          ),
                          onPressed: (ciente && texto == 'Escalador Caos')
                              ? () => confirmouExclusao = true
                              : null,
                          child: const Text('Confirmar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();
          },
        );

        for (var seed = 1; seed <= 12 && !confirmouExclusao; seed++) {
          final res = await motorExclusao.executarSessao(
            seed: seed,
            dataset: TipoDatasetCaos.normal,
            maxPassos: 12,
          );
          expect(res.teveFalha, isFalse);
        }
        expect(confirmouExclusao, isTrue);
      },
    );

    testWidgets(
      'aciona convite item_menu_entrar_conta no Perfil desautenticado para alcançar a tela de Login OTP',
      (tester) async {
        var abriuLogin = false;
        final motorPerfil = MotorRoboCaotico(
          tester: tester,
          montarCenario: (_) async {
            abriuLogin = false;
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: ListView(
                    children: [
                      ListTile(
                        key: const ValueKey<String>('item_menu_entrar_conta'),
                        title: const Text('Entrar na conta'),
                        onTap: () => abriuLogin = true,
                      ),
                      for (var i = 0; i < 12; i++)
                        ListTile(
                          key: ValueKey<String>('item_distrator_$i'),
                          title: Text('Item $i'),
                          onTap: () {},
                        ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pump();
          },
        );

        for (var seed = 1; seed <= 12 && !abriuLogin; seed++) {
          final res = await motorPerfil.executarSessao(
            seed: seed,
            dataset: TipoDatasetCaos.normal,
            maxPassos: 4,
          );
          expect(res.teveFalha, isFalse);
        }
        expect(abriuLogin, isTrue);
      },
    );

    test(
      'RelatorioCampanhaRobo separa crash reportado no modo contínuo de falha de cobertura funcional ou bloqueio de release',
      () {
        const coberturaCompleta = MetricasCoberturaCampanha(
          loginOtpConcluido: 1,
          viaVisitada: 1,
          mapaInterativoVisitado: 1,
          cadernetaVisitada: 1,
          interacoesMutadas: 1,
          portaoCarenciaVisitado: 1,
          termosAceitos: 1,
        );
        final receitaExemplo = ReceitaCrashRobo.criar(
          seed: 42,
          dataset: TipoDatasetCaos.normal,
          excecao: StateError('crash simulado'),
          passosMinimos: const <PassoRobo>[],
          passosOriginais: const <PassoRobo>[],
        );

        final relatorioCrashComCobertura = RelatorioCampanhaRobo(
          totalSessoesExecutadas: 10,
          duracaoTotal: const Duration(seconds: 900),
          falhasUnicas: <ReceitaCrashRobo>[receitaExemplo],
          contagemPorAssinatura: <String, int>{
            receitaExemplo.assinaturaFalha: 1,
          },
          cobertura: coberturaCompleta,
          exigiuMetasCobertura: true,
        );

        expect(
          relatorioCrashComCobertura.deveFalharCi(modoCampanhaContinua: false),
          isTrue,
        );
        expect(
          relatorioCrashComCobertura.deveFalharCi(modoCampanhaContinua: true),
          isFalse,
        );

        final relatorioSemCobertura = RelatorioCampanhaRobo(
          totalSessoesExecutadas: 10,
          duracaoTotal: const Duration(seconds: 900),
          falhasUnicas: const <ReceitaCrashRobo>[],
          contagemPorAssinatura: const <String, int>{},
          cobertura: const MetricasCoberturaCampanha(),
          exigiuMetasCobertura: true,
        );

        expect(
          relatorioSemCobertura.deveFalharCi(modoCampanhaContinua: true),
          isTrue,
        );
      },
    );
  });
}
