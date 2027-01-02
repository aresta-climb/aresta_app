// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/via/bolha_alerta_seguranca_via.dart';

void main() {
  Widget envolverComTema(Widget filho) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: Scaffold(body: filho),
    );
  }

  testWidgets('BolhasFlutuantesAlertaVia oculta quando lista vazia e renderiza bolha vermelha com emoji e contador', (tester) async {
    await tester.pumpWidget(
      envolverComTema(
        BolhasFlutuantesAlertaVia(
          alertas: const [],
          aoSelecionarAlerta: (_) {},
        ),
      ),
    );
    expect(find.byType(BolhaEmojiAlertaVia), findsNothing);

    AlertaSegurancaVia? selecionado;
    final alertaInicial = AlertaSegurancaVia.criar(
      uid: 'alertaAbelha01',
      escaladaUid: 'x8siJek3FiG3aB',
      categoria: CategoriaAlertaSeguranca.fauna,
      detalhe: 'Colmeia na terceira costura',
      confirmacoesAtivas: 1,
    );

    await tester.pumpWidget(
      envolverComTema(
        BolhasFlutuantesAlertaVia(
          alertas: [alertaInicial],
          aoSelecionarAlerta: (alerta) => selecionado = alerta,
        ),
      ),
    );
    expect(find.text('🐝'), findsOneWidget);
    expect(find.text('1'), findsNothing);
    final tamanhoSimples = tester.getSize(find.byType(BolhaEmojiAlertaVia));
    expect(tamanhoSimples.width, lessThanOrEqualTo(16.0));
    expect(tamanhoSimples.height, lessThanOrEqualTo(16.0));

    final alertaAbelhas = alertaInicial.copyWith(confirmacoesAtivas: 3);

    await tester.pumpWidget(
      envolverComTema(
        BolhasFlutuantesAlertaVia(
          alertas: [alertaAbelhas],
          aoSelecionarAlerta: (alerta) => selecionado = alerta,
        ),
      ),
    );

    expect(find.text('🐝'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    final tamanhoComContador = tester.getSize(find.byType(BolhaEmojiAlertaVia));
    expect(tamanhoComContador.width, lessThanOrEqualTo(23.0));
    expect(tamanhoComContador.height, lessThanOrEqualTo(16.0));

    await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
    expect(selecionado?.uid, 'alertaAbelha01');

    // Escala maior (usada no mapa interativo) amplia proporcionalmente a bolha sem quebrar a silhueta
    await tester.pumpWidget(
      envolverComTema(
        BolhaEmojiAlertaVia(
          alerta: alertaAbelhas,
          escala: 1.5,
          aoTocar: () {},
        ),
      ),
    );
    final tamanhoAmpliado = tester.getSize(find.byType(BolhaEmojiAlertaVia));
    expect(tamanhoAmpliado.height, greaterThan(tamanhoComContador.height * 1.3));
    expect(tamanhoAmpliado.width, greaterThan(tamanhoComContador.width * 1.3));

    // Valida shouldRepaint do pintor de fundo ao variar escala ou orientação da cauda
    final pintorAmpliado = tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byType(BolhaEmojiAlertaVia),
            matching: find.byType(CustomPaint),
          ),
        )
        .painter!;
    expect(pintorAmpliado.shouldRepaint(pintorAmpliado), isFalse);

    await tester.pumpWidget(
      envolverComTema(
        BolhaEmojiAlertaVia(
          alerta: alertaAbelhas,
          escala: 1.0,
          aoTocar: () {},
        ),
      ),
    );
    final pintorNormal = tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byType(BolhaEmojiAlertaVia),
            matching: find.byType(CustomPaint),
          ),
        )
        .painter!;
    expect(pintorNormal.shouldRepaint(pintorAmpliado), isTrue);

    await tester.pumpWidget(
      envolverComTema(
        BolhaEmojiAlertaVia(
          alerta: alertaAbelhas,
          escala: 1.0,
          orientacaoCauda: OrientacaoCaudaBolhaAlerta.superiorDireita,
          aoTocar: () {},
        ),
      ),
    );
    final pintorSuperiorDir = tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byType(BolhaEmojiAlertaVia),
            matching: find.byType(CustomPaint),
          ),
        )
        .painter!;
    expect(pintorSuperiorDir.shouldRepaint(pintorNormal), isTrue);

    // A silhueta compacta (~1/3 do tamanho anterior) mantém contorno único contínuo
    // com a ponta da cauda ancorada exatamente em (0.24 * largura, altura).
    const tamanhoBolha = Size(14, 14);
    final caminhoSilhueta = construirCaminhoBolhaAlerta(tamanhoBolha);
    final metricas = caminhoSilhueta.computeMetrics().toList();
    expect(metricas, hasLength(1));
    final limites = caminhoSilhueta.getBounds();
    expect(limites.bottom, closeTo(tamanhoBolha.height, 0.5));
    expect(
      caminhoSilhueta.contains(
        Offset(tamanhoBolha.width * 0.24, tamanhoBolha.height - 0.6),
      ),
      isTrue,
    );

    // As 4 orientações de cauda preservam silhueta contínua com pontas nos cantos correspondentes
    final pontasEsperadas = {
      OrientacaoCaudaBolhaAlerta.inferiorEsquerda: Offset(
        tamanhoBolha.width * 0.24,
        tamanhoBolha.height - 0.6,
      ),
      OrientacaoCaudaBolhaAlerta.inferiorDireita: Offset(
        tamanhoBolha.width * 0.76,
        tamanhoBolha.height - 0.6,
      ),
      OrientacaoCaudaBolhaAlerta.superiorEsquerda: Offset(
        tamanhoBolha.width * 0.24,
        0.6,
      ),
      OrientacaoCaudaBolhaAlerta.superiorDireita: Offset(
        tamanhoBolha.width * 0.76,
        0.6,
      ),
    };
    for (final entrada in pontasEsperadas.entries) {
      final caminho = construirCaminhoBolhaAlerta(
        tamanhoBolha,
        orientacao: entrada.key,
      );
      expect(caminho.contains(entrada.value), isTrue, reason: '${entrada.key}');
      await tester.pumpWidget(
        envolverComTema(
          BolhaEmojiAlertaVia(
            alerta: alertaInicial,
            orientacaoCauda: entrada.key,
            aoTocar: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'BolhaEmojiAlertaVia renderiza preenchimento fosco uniforme sem reflexo especular brilhante',
    (tester) async {
      final chaveCaptura = GlobalKey();
      final alerta = AlertaSegurancaVia.criar(
        uid: 'alertaFosco001',
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.fauna,
      );

      await tester.pumpWidget(
        envolverComTema(
          Center(
            child: RepaintBoundary(
              key: chaveCaptura,
              child: BolhaEmojiAlertaVia(alerta: alerta, aoTocar: () {}),
            ),
          ),
        ),
      );

      final render = chaveCaptura.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final bytesELargura = await tester.runAsync(() async {
        final imagem = await render.toImage(pixelRatio: 6.0);
        try {
          final bytes = (await imagem.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          return (
            bytes: bytes,
            largura: imagem.width,
            altura: imagem.height,
          );
        } finally {
          imagem.dispose();
        }
      });
      final bytes = bytesELargura!.bytes;
      final larguraImg = bytesELargura.largura;
      final alturaImg = bytesELargura.altura;

      int canal(int px, int py, int offset) =>
          bytes.getUint8((py * larguraImg + px) * 4 + offset);

      final xAmostra = (larguraImg * 0.14).round();
      final yTopoCorpo = (alturaImg * 0.26).round();
      final yBaseCorpo = (alturaImg * 0.58).round();

      final rTopo = canal(xAmostra, yTopoCorpo, 0);
      final gTopo = canal(xAmostra, yTopoCorpo, 1);
      final bTopo = canal(xAmostra, yTopoCorpo, 2);
      final rBase = canal(xAmostra, yBaseCorpo, 0);
      final gBase = canal(xAmostra, yBaseCorpo, 1);
      final bBase = canal(xAmostra, yBaseCorpo, 2);

      expect(rTopo, greaterThan(150));
      expect((rTopo - rBase).abs(), lessThanOrEqualTo(2));
      expect((gTopo - gBase).abs(), lessThanOrEqualTo(2));
      expect((bTopo - bBase).abs(), lessThanOrEqualTo(2));
    },
  );

  testWidgets('exibirModalConfirmacaoAlertaVia exibe detalhes e dispara confirmação positiva ou resolução', (tester) async {
    bool? respostaConfirmada;
    final alerta = AlertaSegurancaVia.criar(
      uid: 'alertaRocha001',
      escaladaUid: 'x8siJek3FiG3aB',
      categoria: CategoriaAlertaSeguranca.rochaAgarraInstavel,
      detalhe: 'Laca oca na saída do teto',
      autorNomePublico: 'Mariana Silva',
      confirmacoesAtivas: 2,
    );

    await tester.pumpWidget(
      envolverComTema(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              exibirModalConfirmacaoAlertaVia(
                context,
                alerta: alerta,
                aoResponder: (aindaEstaLa) async {
                  respostaConfirmada = aindaEstaLa;
                },
              );
            },
            child: const Text('Abrir Alerta'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir Alerta'));
    await tester.pumpAndSettle();

    expect(find.text('🪨'), findsOneWidget);
    expect(find.text('Rocha ou Agarra Instável'), findsOneWidget);
    expect(find.textContaining('Laca oca na saída do teto'), findsOneWidget);
    expect(find.textContaining('Mariana Silva'), findsOneWidget);
    expect(find.text('Ainda está lá?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_confirmar_alerta_ativo')));
    await tester.pumpAndSettle();
    expect(respostaConfirmada, isTrue);

    await tester.tap(find.text('Abrir Alerta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_confirmar_alerta_resolvido')));
    await tester.pumpAndSettle();
    expect(respostaConfirmada, isFalse);

    // Quando criado ou já confirmado pelo usuário, bloqueia novo +1 mas mantém resolução ativa
    for (final estado in [
      EstadoInteracaoAlertaUsuario.criadoPorMim,
      EstadoInteracaoAlertaUsuario.jaConfirmadoPorMim,
    ]) {
      await tester.pumpWidget(
        envolverComTema(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                exibirModalConfirmacaoAlertaVia(
                  context,
                  alerta: alerta,
                  estadoUsuario: estado,
                  aoResponder: (_) async {},
                );
              },
              child: const Text('Abrir Bloqueado'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir Bloqueado'));
      await tester.pumpAndSettle();
      final btnAtivo = tester.widget<ElevatedButton>(
        find.byKey(const Key('btn_confirmar_alerta_ativo')),
      );
      expect(btnAtivo.onPressed, isNull);
      expect(
        find.text(
          estado == EstadoInteracaoAlertaUsuario.criadoPorMim
              ? '✓ Reportado por você'
              : '✓ Confirmado por você',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('btn_confirmar_alerta_resolvido')));
      await tester.pumpAndSettle();
    }

    // Quando não autenticado, exibe orientação de login com botão direto que fecha o modal e redireciona para o login
    var solicitouLogin = false;
    await tester.pumpWidget(
      envolverComTema(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              exibirModalConfirmacaoAlertaVia(
                context,
                alerta: alerta,
                estadoUsuario: EstadoInteracaoAlertaUsuario.requerAutenticacao,
                aoResponder: (_) async {},
                aoSolicitarLogin: () => solicitouLogin = true,
              );
            },
            child: const Text('Abrir Sem Conta'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir Sem Conta'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('aviso_login_alerta_via')), findsOneWidget);
    expect(find.byKey(const Key('btn_confirmar_alerta_ativo')), findsNothing);
    expect(find.byKey(const Key('btn_entrar_alerta_via')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_entrar_alerta_via')));
    await tester.pumpAndSettle();
    expect(solicitouLogin, isTrue);
    expect(find.byKey(const Key('aviso_login_alerta_via')), findsNothing);

    // Quando criado pelo próprio autor com callbacks de edição/exclusão, exibe ações dedicadas e fecha o modal ao acioná-las
    var solicitouEdicao = false;
    var solicitouExclusao = false;
    await tester.pumpWidget(
      envolverComTema(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              exibirModalConfirmacaoAlertaVia(
                context,
                alerta: alerta,
                estadoUsuario: EstadoInteracaoAlertaUsuario.criadoPorMim,
                aoResponder: (_) async {},
                aoSolicitarEdicao: () => solicitouEdicao = true,
                aoSolicitarExclusao: () => solicitouExclusao = true,
              );
            },
            child: const Text('Abrir Meu Alerta'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir Meu Alerta'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('btn_editar_alerta_modal')), findsOneWidget);
    expect(find.byKey(const Key('btn_excluir_alerta_modal')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_editar_alerta_modal')));
    await tester.pumpAndSettle();
    expect(solicitouEdicao, isTrue);

    await tester.tap(find.text('Abrir Meu Alerta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_excluir_alerta_modal')));
    await tester.pumpAndSettle();
    expect(solicitouExclusao, isTrue);

    // Quando não criado por mim, mesmo passando callbacks de edição/exclusão, NÃO exibe os botões
    await tester.pumpWidget(
      envolverComTema(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              exibirModalConfirmacaoAlertaVia(
                context,
                alerta: alerta,
                estadoUsuario: EstadoInteracaoAlertaUsuario.podeConfirmar,
                aoResponder: (_) async {},
                aoSolicitarEdicao: () {},
                aoSolicitarExclusao: () {},
              );
            },
            child: const Text('Abrir Alerta De Outro'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir Alerta De Outro'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('btn_editar_alerta_modal')), findsNothing);
    expect(find.byKey(const Key('btn_excluir_alerta_modal')), findsNothing);
    await tester.tap(find.byKey(const Key('btn_fechar_modal_inspecao_alerta')));
    await tester.pumpAndSettle();

    // Quando criado por mim mas sem callbacks, também omite a barra de edição/exclusão;
    // quando apenas um callback é fornecido, exibe só o botão correspondente sem espaçador extra
    for (final caso in const [
      (edicao: false, exclusao: false),
      (edicao: true, exclusao: false),
      (edicao: false, exclusao: true),
    ]) {
      await tester.pumpWidget(
        envolverComTema(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                exibirModalConfirmacaoAlertaVia(
                  context,
                  alerta: alerta,
                  estadoUsuario: EstadoInteracaoAlertaUsuario.criadoPorMim,
                  aoResponder: (_) async {},
                  aoSolicitarEdicao: caso.edicao ? () {} : null,
                  aoSolicitarExclusao: caso.exclusao ? () {} : null,
                );
              },
              child: const Text('Abrir Parcial'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir Parcial'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('btn_editar_alerta_modal')),
        caso.edicao ? findsOneWidget : findsNothing,
      );
      expect(
        find.byKey(const Key('btn_excluir_alerta_modal')),
        caso.exclusao ? findsOneWidget : findsNothing,
      );
      if (caso.edicao != caso.exclusao) {
        final botaoAtivo = find.byKey(
          Key(
            caso.edicao ? 'btn_editar_alerta_modal' : 'btn_excluir_alerta_modal',
          ),
        );
        final linhaAcoes = tester.widget<Row>(
          find.ancestor(of: botaoAtivo, matching: find.byType(Row)).first,
        );
        expect(linhaAcoes.children, hasLength(1));
      }
      await tester.tap(find.byKey(const Key('btn_fechar_modal_inspecao_alerta')));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('exibirModalReportarAlertaVia permite escolher categoria emoji e enviar detalhe opcional', (tester) async {
    CategoriaAlertaSeguranca? categoriaEnviada;
    String? detalheEnviado;

    await tester.pumpWidget(
      envolverComTema(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              exibirModalReportarAlertaVia(
                context,
                aoReportar: (categoria, detalhe) async {
                  categoriaEnviada = categoria;
                  detalheEnviado = detalhe;
                },
              );
            },
            child: const Text('Novo Alerta'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Novo Alerta'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('opcao_alerta_PROTECAO_PRECARIA')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('campo_detalhe_alerta_via')),
      'Chapeleta 2 girando',
    );
    await tester.tap(find.byKey(const Key('btn_enviar_alerta_via')));
    await tester.pumpAndSettle();

    expect(categoriaEnviada, CategoriaAlertaSeguranca.protecaoPrecaria);
    expect(detalheEnviado, 'Chapeleta 2 girando');
  });

  testWidgets(
    'exibirModalConfirmacaoAlertaVia expõe botão fechar >= 48x48 fora do scroll inclusive para escalador deslogado no iOS',
    (tester) async {
      final alerta = AlertaSegurancaVia.criar(
        uid: 'alertaIos001',
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Vespas no grampo 4',
      );
      var respondeu = false;

      await tester.pumpWidget(
        envolverComTema(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => exibirModalConfirmacaoAlertaVia(
                context,
                alerta: alerta,
                estadoUsuario:
                    EstadoInteracaoAlertaUsuario.requerAutenticacao,
                aoResponder: (_) async => respondeu = true,
              ),
              child: const Text('Inspecionar Alerta Deslogado'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Inspecionar Alerta Deslogado'));
      await tester.pumpAndSettle();

      final btnFechar = find.byKey(
        const Key('btn_fechar_modal_inspecao_alerta'),
      );
      expect(btnFechar, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: btnFechar,
        ),
        findsNothing,
      );
      final tam = tester.getSize(btnFechar);
      expect(tam.width, greaterThanOrEqualTo(48.0));
      expect(tam.height, greaterThanOrEqualTo(48.0));

      await tester.tap(btnFechar);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('aviso_login_alerta_via')), findsNothing);
      expect(respondeu, isFalse);
    },
  );
}
