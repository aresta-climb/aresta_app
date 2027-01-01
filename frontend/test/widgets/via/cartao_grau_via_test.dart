// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/utils/extrator_detalhes_tecnicos_via.dart';
import 'package:frontend/widgets/via/cartao_grau_via.dart';
import 'package:frontend/widgets/via/grafico_consenso_grau_via.dart';

void main() {
  Widget envolver(Widget filho) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: Scaffold(body: SingleChildScrollView(child: filho)),
    );
  }

  testWidgets(
    'CartaoGrauVia destaca Proteções ao lado do Grau Oficial em tela padrão e empilha sem overflow em tela estreita',
    (tester) async {
      const protecoes = AtributoTecnicoVia(
        icone: TipoIconeAtributoVia.protecoes,
        rotulo: 'PROTEÇÕES',
        valor: '11+2',
      );

      await tester.pumpWidget(
        envolver(
          SizedBox(
            width: 360,
            child: CartaoGrauVia(
              rotuloGrauOficial: 'GRAU OFICIAL',
              grauOficial: '7c',
              complementoGrauOficial: 'Guia Oficial / Conquistador',
              atributoProtecoes: protecoes,
              apresentacaoConsenso: ApresentacaoConsensoGrauVia.semVotos(),
            ),
          ),
        ),
      );

      final centroGrauY = tester.getCenter(find.text('7c')).dy;
      final centroProtecoesY = tester.getCenter(find.text('11+2')).dy;
      expect((centroGrauY - centroProtecoesY).abs(), lessThanOrEqualTo(4.0));
      expect(
        tester
            .getTopLeft(find.byKey(const Key('faixa_consenso_compacta_via')))
            .dy,
        greaterThan(centroGrauY),
      );

      // Em largura < 260px empilha Grau Oficial acima de Proteções sem overflow
      await tester.pumpWidget(
        envolver(
          SizedBox(
            width: 220,
            child: CartaoGrauVia(
              rotuloGrauOficial: 'GRAU OFICIAL',
              grauOficial: null,
              complementoGrauOficial: 'Guia Oficial / Conquistador',
              atributoProtecoes: protecoes,
              apresentacaoConsenso: ApresentacaoConsensoGrauVia.semVotos(),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('—'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('11+2')).dy,
        greaterThan(tester.getTopLeft(find.text('—')).dy),
      );
    },
  );

  testWidgets(
    'CartaoGrauVia exibe consenso ativo compacto com anel e barras a partir de 3 votos e omite bloco quando consenso é nulo',
    (tester) async {
      await tester.pumpWidget(
        envolver(
          const SizedBox(
            width: 360,
            child: CartaoGrauVia(
              rotuloGrauOficial: 'GRAU OFICIAL',
              grauOficial: 'v6',
              complementoGrauOficial: 'Guia Oficial / Conquistador',
            ),
          ),
        ),
      );

      expect(find.text('v6'), findsOneWidget);
      expect(find.byKey(const Key('bloco_protecoes_destaque_via')), findsNothing);
      expect(find.byKey(const Key('faixa_consenso_compacta_via')), findsNothing);
      expect(find.byKey(const Key('bloco_consenso_ativo_via')), findsNothing);

      final consensoAtivo =
          ExtratorDetalhesTecnicosVia.construirApresentacaoConsenso(
            const ConsensoGrauVia(
              grauSugerido: '7b',
              totalVotos: 4,
              distribuicaoDeltas: {1: 3, 0: 1},
            ),
            codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
            ehBoulder: false,
          );

      await tester.pumpWidget(
        envolver(
          SizedBox(
            width: 360,
            child: CartaoGrauVia(
              rotuloGrauOficial: 'GRAU OFICIAL',
              grauOficial: '7a',
              complementoGrauOficial: 'Guia Oficial / Conquistador',
              apresentacaoConsenso: consensoAtivo,
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('bloco_consenso_ativo_via')), findsOneWidget);
      expect(find.byType(AnelConsensoGrauVia), findsOneWidget);
      expect(find.byType(BarrasDistribuicaoGrauVia), findsOneWidget);
      expect(find.text('7b'), findsOneWidget);
      expect(find.text('7b (+1)'), findsOneWidget);
    },
  );
}
