// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/smoke_ci/piloto_arvore_ui_smoke.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PilotoArvoreUiSmoke', () {
    testWidgets(
      'localiza widgets fora de vista, rola até o alvo, toca via hit-test físico e digita respeitando inputFormatters',
      (WidgetTester tester) async {
        String? valorDigitadoOtp;
        var modalAberto = false;
        var confirmadoNoModal = false;

        final piloto = PilotoArvoreUiSmoke();
        final controllerOtp = TextEditingController();
        addTearDown(controllerOtp.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ListView(
                children: [
                  TextField(
                    key: const Key('campo_teste_otp_piloto'),
                    controller: controllerOtp,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    onChanged: (v) => valorDigitadoOtp = v,
                  ),
                  const SizedBox(height: 1200),
                  Builder(
                    builder: (context) {
                      return ElevatedButton(
                        key: const Key('btn_abrir_modal_piloto'),
                        onPressed: () {
                          modalAberto = true;
                          showModalBottomSheet<void>(
                            context: context,
                            builder: (modalCtx) => Padding(
                              padding: const EdgeInsets.all(24),
                              child: ElevatedButton(
                                key: const Key('btn_confirmar_modal_piloto'),
                                onPressed: () {
                                  confirmadoNoModal = true;
                                  Navigator.of(modalCtx).pop();
                                },
                                child: const Text('Confirmar'),
                              ),
                            ),
                          );
                        },
                        child: const Text('Abrir modal'),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          await piloto.digitarPorKey('campo_teste_otp_piloto', '65ab432199');
          expect(valorDigitadoOtp, equals('654321'));
          expect(controllerOtp.text, equals('654321'));

          await piloto.tocarPorKey('btn_abrir_modal_piloto');
          expect(modalAberto, isTrue);

          await piloto.aguardarElementoPorKey('btn_confirmar_modal_piloto');
          expect(
            piloto.existeElementoVisivelPorKey('btn_confirmar_modal_piloto'),
            isTrue,
          );

          await piloto.tocarPorKey('btn_confirmar_modal_piloto');
          await piloto.aguardarAusenciaPorKey('btn_confirmar_modal_piloto');
          expect(confirmadoNoModal, isTrue);
          expect(
            piloto.existeElementoVisivelPorKey('btn_confirmar_modal_piloto'),
            isFalse,
          );
        });
      },
    );

    testWidgets(
      'lança StateError descritivo quando o elemento não aparece dentro do timeout',
      (WidgetTester tester) async {
        final piloto = PilotoArvoreUiSmoke();
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: Text('Tela vazia'))),
        );
        await tester.pump();

        await tester.runAsync(() async {
          await expectLater(
            () => piloto.aguardarElementoPorKey(
              'chave_inexistente',
              timeout: const Duration(milliseconds: 90),
            ),
            throwsStateError,
          );
        });
      },
    );

    testWidgets(
      'tocarAcaoSnackBarVisivel localiza SnackBarAction ativa e aciona seu callback sem descartar a SnackBar prematuramente',
      (WidgetTester tester) async {
        var desfazerAcionado = false;
        final piloto = PilotoArvoreUiSmoke();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  key: const Key('btn_exibir_snackbar_piloto'),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: const Text('Alerta resolvido.'),
                        action: SnackBarAction(
                          label: 'Desfazer',
                          onPressed: () {
                            desfazerAcionado = true;
                          },
                        ),
                      ),
                    );
                  },
                  child: const Text('Exibir SnackBar'),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          await piloto.tocarPorKey('btn_exibir_snackbar_piloto');
          await piloto.tocarAcaoSnackBarVisivel();
          expect(desfazerAcionado, isTrue);
        });
      },
    );

    testWidgets(
      'tocarAcaoSnackBarVisivel aguarda ModalBottomSheet fechar (ModalBarrier sair do hit-test) antes de acionar Desfazer',
      (WidgetTester tester) async {
        var desfazerAcionado = false;
        final piloto = PilotoArvoreUiSmoke();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  key: const Key('btn_abrir_modal_snackbar'),
                  onPressed: () {
                    final messenger = ScaffoldMessenger.of(context);
                    showModalBottomSheet<void>(
                      context: context,
                      builder: (modalCtx) => Padding(
                        padding: const EdgeInsets.all(24),
                        child: ElevatedButton(
                          key: const Key('btn_resolver_com_snackbar'),
                          onPressed: () {
                            Navigator.of(modalCtx).pop();
                            messenger.showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: const Text('Alerta resolvido.'),
                                action: SnackBarAction(
                                  label: 'Desfazer',
                                  onPressed: () {
                                    desfazerAcionado = true;
                                  },
                                ),
                              ),
                            );
                          },
                          child: const Text('Resolvido'),
                        ),
                      ),
                    );
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          await piloto.tocarPorKey('btn_abrir_modal_snackbar');
          await piloto.tocarPorKey(
            'btn_resolver_com_snackbar',
            esperaPosToque: const Duration(milliseconds: 25),
          );
          await piloto.tocarAcaoSnackBarVisivel();
          expect(desfazerAcionado, isTrue);
        });
      },
    );

    testWidgets(
      'tocarAcaoSnackBarVisivel lança StateError quando nenhuma SnackBarAction aparece dentro do timeout',
      (WidgetTester tester) async {
        final piloto = PilotoArvoreUiSmoke();
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: Text('Sem snackbar'))),
        );
        await tester.pump();

        await tester.runAsync(() async {
          await expectLater(
            () => piloto.tocarAcaoSnackBarVisivel(
              timeout: const Duration(milliseconds: 90),
            ),
            throwsStateError,
          );
        });
      },
    );

    testWidgets(
      'tocarPorKey dispara toque curto (onTap) sem acionar onLongPress mesmo sob frame VSync lento (>500ms em SwiftShader)',
      (WidgetTester tester) async {
        var tocouCurto = false;
        var tocouLongo = false;
        final piloto = PilotoArvoreUiSmoke(
          usarVsyncNativo: true,
          timeoutVsyncNativo: const Duration(milliseconds: 540),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: InkWell(
                  onTap: () => tocouCurto = true,
                  child: GestureDetector(
                    key: const Key('btn_duplo_gesto_piloto'),
                    behavior: HitTestBehavior.opaque,
                    onLongPress: () => tocouLongo = true,
                    child: const SizedBox(width: 64, height: 64),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          await piloto.tocarPorKey(
            'btn_duplo_gesto_piloto',
            esperaPosToque: const Duration(milliseconds: 40),
          );
        });
        await tester.pump();

        expect(tocouLongo, isFalse);
        expect(tocouCurto, isTrue);
      },
    );

    testWidgets(
      'aguardarAusenciaPorKey, digitarPorKey sem campo editável e bombarDurante multi-quadro VSync cumprem contratos de erro e tempo',
      (WidgetTester tester) async {
        final piloto = PilotoArvoreUiSmoke(
          usarVsyncNativo: true,
          timeoutVsyncNativo: const Duration(milliseconds: 12),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Text('Rótulo estático', key: Key('rotulo_sem_editable')),
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          await piloto.bombarDurante(const Duration(milliseconds: 35));
          await expectLater(
            () => piloto.aguardarAusenciaPorKey(
              'rotulo_sem_editable',
              timeout: const Duration(milliseconds: 40),
            ),
            throwsStateError,
          );
          await expectLater(
            () => piloto.digitarPorKey('rotulo_sem_editable', 'abc'),
            throwsStateError,
          );
        });
      },
    );

    testWidgets(
      'tocarTextoContendo rola até o texto visível, dispara toque físico e lança StateError no timeout',
      (WidgetTester tester) async {
        var clubeSelecionado = false;
        final piloto = PilotoArvoreUiSmoke();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ListView(
                children: [
                  const Offstage(
                    offstage: true,
                    child: Text('CBME oculto'),
                  ),
                  const TickerMode(
                    enabled: false,
                    child: Text('CBME pausado'),
                  ),
                  const SizedBox(height: 1200),
                  ListTile(
                    title: const Text(
                      'CBME — Confederação Brasileira de Montanhismo e Escalada',
                    ),
                    onTap: () => clubeSelecionado = true,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.runAsync(() async {
          await piloto.tocarTextoContendo(
            'CBME',
            esperaPosToque: const Duration(milliseconds: 40),
          );
          expect(clubeSelecionado, isTrue);

          await expectLater(
            () => piloto.tocarTextoContendo(
              'CLUBE_INEXISTENTE',
              timeout: const Duration(milliseconds: 90),
            ),
            throwsStateError,
          );
        });
      },
    );
  });
}
