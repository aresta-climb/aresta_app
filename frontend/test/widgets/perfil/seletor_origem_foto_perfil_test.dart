// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/origem_foto_perfil.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/perfil/seletor_origem_foto_perfil.dart';

void main() {
  Widget montarHost({
    required bool exibirRemoverFoto,
    required ValueChanged<AcaoFotoPerfil?> aoResultado,
  }) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              final acao = await exibirFolhaOrigemFotoPerfil(
                context,
                exibirRemoverFoto: exibirRemoverFoto,
              );
              aoResultado(acao);
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
  }

  group('exibirFolhaOrigemFotoPerfil', () {
    testWidgets(
      'exibe opções Câmera e Galeria sem remoção quando exibirRemoverFoto é falso e retorna a ação escolhida',
      (tester) async {
        AcaoFotoPerfil? resultado;
        await tester.pumpWidget(
          montarHost(
            exibirRemoverFoto: false,
            aoResultado: (valor) => resultado = valor,
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('opcao_foto_camera')), findsOneWidget);
        expect(find.byKey(const Key('opcao_foto_galeria')), findsOneWidget);
        expect(find.byKey(const Key('opcao_remover_foto_hub')), findsNothing);

        await tester.tap(find.byKey(const Key('opcao_foto_camera')));
        await tester.pumpAndSettle();
        expect(resultado, AcaoFotoPerfil.camera);

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('opcao_foto_galeria')));
        await tester.pumpAndSettle();
        expect(resultado, AcaoFotoPerfil.galeria);
      },
    );

    testWidgets(
      'exibe opção Usar avatar padrão quando exibirRemoverFoto é verdadeiro e retorna null ao fechar sem escolher',
      (tester) async {
        AcaoFotoPerfil? resultado = AcaoFotoPerfil.camera;
        await tester.pumpWidget(
          montarHost(
            exibirRemoverFoto: true,
            aoResultado: (valor) => resultado = valor,
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('opcao_foto_camera')), findsOneWidget);
        expect(find.byKey(const Key('opcao_foto_galeria')), findsOneWidget);
        expect(find.byKey(const Key('opcao_remover_foto_hub')), findsOneWidget);

        await tester.tap(find.byKey(const Key('opcao_remover_foto_hub')));
        await tester.pumpAndSettle();
        expect(resultado, AcaoFotoPerfil.remover);

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();
        expect(resultado, isNull);
      },
    );
  });
}
