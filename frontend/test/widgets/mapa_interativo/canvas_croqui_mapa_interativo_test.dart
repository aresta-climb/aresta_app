// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/utils/consulta_dataset.dart';
import 'package:frontend/view/view_models/alertas_mapa_interativo_view_model.dart';
import 'package:frontend/widgets/mapa_interativo/canvas_croqui_mapa_interativo.dart';
import '../../services/comunidade/repositorio_interacoes_via_fake.dart';

class _ProvedorImagemTesteSincrono
    extends ImageProvider<_ProvedorImagemTesteSincrono> {
  final ImageInfo info;
  const _ProvedorImagemTesteSincrono(this.info);

  @override
  Future<_ProvedorImagemTesteSincrono> obtainKey(
    ImageConfiguration configuration,
  ) {
    return SynchronousFuture<_ProvedorImagemTesteSincrono>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _ProvedorImagemTesteSincrono key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(
      SynchronousFuture<ImageInfo>(info.clone()),
    );
  }
}

void main() {
  testWidgets(
    'CanvasCroquiMapaInterativo exibe carregamento, renderiza marcadores selecionados, aciona toque e delega arrasto panorâmico',
    (tester) async {
      final imgTeste = (await tester.runAsync(
        () => createTestImage(width: 400, height: 400),
      ))!;
      addTearDown(imgTeste.dispose);
      final completer = Completer<ImageProvider?>();
      final p1 = Mapa_PontoDeInteresse(
        uid: 'p1',
        circulo: BoundingCirculo(x: 200, y: 200, raio: 50),
      );
      final p2 = Mapa_PontoDeInteresse(
        uid: 'p2',
        circulo: BoundingCirculo(x: 300, y: 300, raio: 40),
      );
      final pOrfao = Mapa_PontoDeInteresse(
        uid: 'orfao',
        circulo: BoundingCirculo(x: 50, y: 50, raio: 10),
      );
      final ref = Mapa_Referencia(alvoUid: 'via-1', pontosUids: ['p1', 'p2']);
      final mapa = Mapa(
        caminhoImagemMapa: 'mapas/teste.webp',
        larguraMapa: 400,
        alturaMapa: 400,
        pontosDeInteresse: [p1, p2, pOrfao],
        referencias: [ref],
      );
      final alertasVm = AlertasMapaInterativoViewModel(
        picoId: 'cipo',
        mapa: mapa,
        referenciasResolvidas: {
          ref: ResolvedDataset(
            tipo: TipoEntidadeResolved.escalada,
            escalada: Escalada(
              uid: 'via-1',
              viaEsportiva: ViaEsportiva(nome: 'Via 1'),
            ),
          ),
        },
        repositorioInteracoes: RepositorioInteracoesViaFake(),
      );
      final transformController = TransformationController();
      String? uidTocado;
      var renderizouQuadro = false;
      var iniciouArrasto = false;
      var atualizouArrasto = false;
      var finalizouArrasto = false;

      final delegado = DelegadoArrastoCarrossel(
        aoIniciarArrasto: (_) => iniciouArrasto = true,
        aoAtualizarArrasto: (_) => atualizouArrasto = true,
        aoFinalizarArrasto: (_) => finalizouArrasto = true,
        aoCancelarArrasto: () {},
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 400,
              child: CanvasCroquiMapaInterativo(
                mapa: mapa,
                imageProviderFuture: completer.future,
                transformationController: transformController,
                highlightAnimation: const AlwaysStoppedAnimation<double>(0.0),
                alertasViewModel: alertasVm,
                poiToRefs: {'p1': [ref], 'p2': [ref]},
                selectedId: 'p1',
                focusedItemIndex: 0,
                estaAmpliado: false,
                viewportSize: const Size(400, 400),
                delegadoArrastoCarrossel: delegado,
                aoAtualizarDimensoesImagem: (_, _) {},
                aoRenderizarPrimeiroQuadro: () => renderizouQuadro = true,
                aoTocarMarcador: (ponto, _, _) => uidTocado = ponto.uid,
                aoDetectarZoomManual: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(_ProvedorImagemTesteSincrono(ImageInfo(image: imgTeste)));
      await tester.pumpAndSettle();

      expect(renderizouQuadro, isTrue);
      expect(find.byKey(const Key('marker_p1')), findsOneWidget);
      expect(find.byKey(const Key('marker_p2')), findsOneWidget);
      expect(find.byKey(const Key('marker_orfao')), findsNothing);

      await tester.tap(find.byKey(const Key('marker_p1')));
      await tester.pump();
      expect(uidTocado, equals('p1'));

      await tester.drag(find.byType(InteractiveViewer), const Offset(-60, 0));
      await tester.pump();
      expect(iniciouArrasto, isTrue);
      expect(atualizouArrasto, isTrue);
      expect(finalizouArrasto, isTrue);

      transformController.dispose();
      alertasVm.dispose();
    },
  );
}
