// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/origem_foto_perfil.dart';
import 'package:frontend/pages/recorte_foto_perfil.dart';
import 'package:frontend/theme/cores_app.dart';

/// Gera um PNG real bicolor (metade esquerda vermelha, metade direita azul) para validar
/// o recorte geométrico de ponta a ponta sem dependências de assets externos.
Future<Uint8List> _gerarPngBicolorTeste({
  int largura = 200,
  int altura = 100,
}) async {
  final gravador = ui.PictureRecorder();
  final canvas = Canvas(gravador);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, largura / 2, altura.toDouble()),
    Paint()..color = const Color(0xFFFF0000),
  );
  canvas.drawRect(
    Rect.fromLTWH(largura / 2, 0, largura / 2, altura.toDouble()),
    Paint()..color = const Color(0xFF0000FF),
  );
  final imagem = await gravador.endRecording().toImage(largura, altura);
  try {
    final dados = await imagem.toByteData(format: ui.ImageByteFormat.png);
    return dados!.buffer.asUint8List();
  } finally {
    imagem.dispose();
  }
}

/// Sincroniza operações assíncronas nativas de `dart:ui` (codec / `toByteData`) por condição
/// verificável, sem usar esperas fixas de relógio (`Future.delayed`).
Future<void> _aguardarCondicaoUi(
  WidgetTester tester,
  bool Function() condicao, {
  int maximoIteracoes = 400,
}) async {
  for (var i = 0; i < maximoIteracoes; i++) {
    await tester.pump();
    if (condicao()) {
      return;
    }
    await tester.runAsync(() => Future<void>(() {}));
  }
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Matemática pura de recorte circular', () {
    test('calcula matriz inicial centralizada e extrai o quadrado central exato para imagem paisagem e retrato', () {
      const viewport = Size(400, 600);
      const imagemPaisagem = Size(1000, 500);
      final matrizInicial = criarMatrizInicialRecorte(
        tamanhoViewport: viewport,
        tamanhoImagem: imagemPaisagem,
      );

      final rectCentral = calcularRetanguloRecorteImagem(
        tamanhoViewport: viewport,
        tamanhoImagem: imagemPaisagem,
        matrizTransformacao: matrizInicial,
      );
      expect(rectCentral.left, closeTo(250.0, 0.5));
      expect(rectCentral.top, closeTo(0.0, 0.5));
      expect(rectCentral.width, closeTo(500.0, 0.5));
      expect(rectCentral.height, closeTo(500.0, 0.5));

      const imagemRetrato = Size(500, 1000);
      final matrizRetrato = criarMatrizInicialRecorte(
        tamanhoViewport: viewport,
        tamanhoImagem: imagemRetrato,
      );
      final rectRetrato = calcularRetanguloRecorteImagem(
        tamanhoViewport: viewport,
        tamanhoImagem: imagemRetrato,
        matrizTransformacao: matrizRetrato,
      );
      expect(rectRetrato.left, closeTo(0.0, 0.5));
      expect(rectRetrato.top, closeTo(250.0, 0.5));
      expect(rectRetrato.width, closeTo(500.0, 0.5));
      expect(rectRetrato.height, closeTo(500.0, 0.5));
    });

    test('zoom 2x centralizado recorta exatamente o quadrante interno e limitarMatrizRecorte impede faixas vazias no círculo', () {
      const viewport = Size(400, 600);
      const imagem = Size(1000, 500);
      final diametro = calcularDiametroCirculoRecorte(viewport);
      final escalaBase = calcularEscalaBaseRecorte(
        tamanhoImagem: imagem,
        diametroCirculo: diametro,
      );
      final centroFilhoX = (imagem.width * escalaBase) / 2;
      final centroFilhoY = (imagem.height * escalaBase) / 2;

      final matrizZoom2x = Matrix4.identity()
        ..storage[0] = 2.0
        ..storage[5] = 2.0
        ..storage[12] = (viewport.width / 2) - 2.0 * centroFilhoX
        ..storage[13] = (viewport.height / 2) - 2.0 * centroFilhoY;

      final rectZoom = calcularRetanguloRecorteImagem(
        tamanhoViewport: viewport,
        tamanhoImagem: imagem,
        matrizTransformacao: matrizZoom2x,
      );
      expect(rectZoom.left, closeTo(375.0, 0.5));
      expect(rectZoom.top, closeTo(125.0, 0.5));
      expect(rectZoom.width, closeTo(250.0, 0.5));
      expect(rectZoom.height, closeTo(250.0, 0.5));

      final matrizForaLimite = Matrix4.translationValues(9999, 9999, 0);
      final limitada = limitarMatrizRecorte(
        matrizForaLimite,
        tamanhoViewport: viewport,
        tamanhoImagem: imagem,
      );
      final rectLimitado = calcularRetanguloRecorteImagem(
        tamanhoViewport: viewport,
        tamanhoImagem: imagem,
        matrizTransformacao: limitada,
      );
      expect(rectLimitado.left, closeTo(0.0, 0.5));
      expect(rectLimitado.top, closeTo(0.0, 0.5));
      expect(rectLimitado.width, closeTo(500.0, 0.5));
    });
  });

  group('PaginaRecorteFotoPerfil e selecionarERecortarFotoPerfil', () {
    testWidgets(
      'renderiza foto com máscara circular, permite arrastar e confirmar gerando PNG 512x512 válido',
      (tester) async {
        late Uint8List bytesOriginais;
        await tester.runAsync(() async {
          bytesOriginais = await _gerarPngBicolorTeste();
        });

        Uint8List? bytesRecortados;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    bytesRecortados = await abrirRecorteFotoPerfil(
                      context,
                      bytesImagem: bytesOriginais,
                    );
                  },
                  child: const Text('Recortar'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Recortar'));
        await _aguardarCondicaoUi(
          tester,
          () => find
              .byKey(const Key('visor_recorte_foto_perfil'))
              .evaluate()
              .isNotEmpty,
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('visor_recorte_foto_perfil')), findsOneWidget);
        expect(find.byKey(const Key('btn_confirmar_recorte_foto')), findsOneWidget);
        expect(find.byKey(const Key('btn_cancelar_recorte_foto')), findsOneWidget);

        // Arrasta a imagem para a direita para enquadrar a metade esquerda (vermelha)
        await tester.drag(
          find.byKey(const Key('visor_recorte_foto_perfil')),
          const Offset(180, 0),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_confirmar_recorte_foto')));
        await _aguardarCondicaoUi(tester, () => bytesRecortados != null);
        await tester.pumpAndSettle();

        expect(bytesRecortados, isNotNull);
        expect(bytesRecortados, isNotEmpty);

        // Valida que o PNG exportado possui 512x512 e pixel central vermelho após o arrasto
        late int larguraFinal;
        late int alturaFinal;
        late ByteData rgba;
        await tester.runAsync(() async {
          final codec = await ui.instantiateImageCodec(bytesRecortados!);
          final quadro = await codec.getNextFrame();
          final imagemFinal = quadro.image;
          larguraFinal = imagemFinal.width;
          alturaFinal = imagemFinal.height;
          rgba = (await imagemFinal.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          imagemFinal.dispose();
        });
        expect(larguraFinal, 512);
        expect(alturaFinal, 512);
        final indiceCentro = ((256 * 512) + 256) * 4;
        expect(rgba.getUint8(indiceCentro), greaterThan(200));
        expect(rgba.getUint8(indiceCentro + 2), lessThan(50));
      },
    );

    testWidgets(
      'cancelar devolve null, bytes inválidos encerram a tela sem exceção e desmontar durante decodificação descarta imagem',
      (tester) async {
        late Uint8List bytesValidos;
        await tester.runAsync(() async {
          bytesValidos = await _gerarPngBicolorTeste();
        });

        Uint8List? resultado = Uint8List.fromList(const <int>[1]);
        var concluiuInvalido = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    ElevatedButton(
                      onPressed: () async {
                        resultado = await abrirRecorteFotoPerfil(
                          context,
                          bytesImagem: bytesValidos,
                        );
                      },
                      child: const Text('Abrir Valido'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        resultado = await abrirRecorteFotoPerfil(
                          context,
                          bytesImagem: Uint8List.fromList(const <int>[1, 2, 3]),
                        );
                        concluiuInvalido = true;
                      },
                      child: const Text('Abrir Invalido'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Valido'));
        await _aguardarCondicaoUi(
          tester,
          () => find
              .byKey(const Key('visor_recorte_foto_perfil'))
              .evaluate()
              .isNotEmpty,
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_cancelar_recorte_foto')));
        await tester.pumpAndSettle();
        expect(resultado, isNull);

        resultado = Uint8List.fromList(const <int>[9]);
        await tester.tap(find.text('Abrir Invalido'));
        await _aguardarCondicaoUi(tester, () => concluiuInvalido);
        await tester.pumpAndSettle();
        expect(resultado, isNull);
        expect(tester.takeException(), isNull);

        // Desmontar a página antes de concluir a decodificação descarta ui.Image sem erro
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: PaginaRecorteFotoPerfil(bytesImagem: bytesValidos),
          ),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await Future<void>.microtask(() {});
          await Future<void>(() {});
        });
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'selecionarERecortarFotoPerfil orquestra folha de origem, origemDireta, captura, recorte e conversão',
      (tester) async {
        late Uint8List bytesValidos;
        await tester.runAsync(() async {
          bytesValidos = await _gerarPngBicolorTeste();
        });

        final origensRecebidas = <OrigemFotoPerfil>[];
        Uint8List? retornoCaptura = bytesValidos;
        String? dataUriFinal;
        var fluxoConcluido = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    ElevatedButton(
                      onPressed: () async {
                        fluxoConcluido = false;
                        dataUriFinal = await selecionarERecortarFotoPerfil(
                          context,
                          capturarImagem: (origem) async {
                            origensRecebidas.add(origem);
                            return retornoCaptura;
                          },
                          converterParaDataUri: (_) async =>
                              'data:image/webp;base64,OK',
                        );
                        fluxoConcluido = true;
                      },
                      child: const Text('Fluxo'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        fluxoConcluido = false;
                        dataUriFinal = await selecionarERecortarFotoPerfil(
                          context,
                          origemDireta: OrigemFotoPerfil.galeria,
                          capturarImagem: (origem) async {
                            origensRecebidas.add(origem);
                            return retornoCaptura;
                          },
                          converterParaDataUri: (_) async =>
                              'data:image/webp;base64,DIRETO',
                        );
                        fluxoConcluido = true;
                      },
                      child: const Text('Fluxo Direto'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        // 1. Cancelar folha de origem
        await tester.tap(find.text('Fluxo'));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();
        expect(dataUriFinal, isNull);
        expect(origensRecebidas, isEmpty);

        // 2. Escolher câmera mas cancelar captura nativa
        retornoCaptura = null;
        await tester.tap(find.text('Fluxo'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('opcao_foto_camera')));
        await tester.pumpAndSettle();
        expect(origensRecebidas, const <OrigemFotoPerfil>[
          OrigemFotoPerfil.camera,
        ]);
        expect(dataUriFinal, isNull);

        // 3. Escolher galeria e cancelar no recorte
        retornoCaptura = bytesValidos;
        await tester.tap(find.text('Fluxo'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('opcao_foto_galeria')));
        await _aguardarCondicaoUi(
          tester,
          () => find
              .byKey(const Key('visor_recorte_foto_perfil'))
              .evaluate()
              .isNotEmpty,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_cancelar_recorte_foto')));
        await tester.pumpAndSettle();
        expect(dataUriFinal, isNull);

        // 4. Usar origemDireta e confirmar recorte -> retorna Data URI convertido
        await tester.tap(find.text('Fluxo Direto'));
        await _aguardarCondicaoUi(
          tester,
          () => find
              .byKey(const Key('visor_recorte_foto_perfil'))
              .evaluate()
              .isNotEmpty,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_confirmar_recorte_foto')));
        await _aguardarCondicaoUi(tester, () => fluxoConcluido);
        await tester.pumpAndSettle();
        expect(dataUriFinal, 'data:image/webp;base64,DIRETO');
      },
    );
  });
}
