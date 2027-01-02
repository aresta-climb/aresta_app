// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Contrato Nativo do Canal de Avaliação nas Lojas (PMA-0056)', () {
    test(
      'Android declara com.google.android.play:review-ktx e registra MethodChannel app.escalada.croquis/avaliacao_loja com guardas de teste e Play Store',
      () {
        final gradle = File('android/app/build.gradle.kts').readAsStringSync();
        expect(
          gradle,
          contains('com.google.android.play:review-ktx:2.0.2'),
          reason:
              'build.gradle.kts deve incluir a biblioteca oficial Google Play Review KTX.',
        );

        final mainActivity = File(
          'android/app/src/main/kotlin/app/escalada/croquis/MainActivity.kt',
        ).readAsStringSync();

        expect(mainActivity, contains('app.escalada.croquis/avaliacao_loja'));
        expect(mainActivity, contains('"estaEmAmbienteTeste"'));
        expect(mainActivity, contains('"solicitarAvaliacaoNativa"'));
        expect(mainActivity, contains('BuildConfig.ARESTA_SMOKE_CI'));
        expect(mainActivity, contains('DetectorAmbienteAutomacaoLoja.ehAmbienteAutomacaoLoja'));
        expect(mainActivity, contains('GoogleApiAvailability'));
        expect(mainActivity, contains('ReviewManagerFactory.create'));
        expect(mainActivity, contains('ReviewErrorCode.PLAY_STORE_NOT_FOUND'));
        expect(mainActivity, contains('"indisponivel"'));
        expect(mainActivity, contains('"solicitado"'));
        expect(mainActivity, contains('AtomicBoolean'));
      },
    );

    test(
      'iOS importa StoreKit nativo, registra app.escalada.croquis/avaliacao_loja com guarda Smoke Simulator, AppStore.requestReview (iOS 16+) e fallback iOS 15',
      () {
        final appDelegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();

        expect(appDelegate, contains('import StoreKit'));
        expect(appDelegate, contains('app.escalada.croquis/avaliacao_loja'));
        expect(appDelegate, contains('"estaEmAmbienteTeste"'));
        expect(appDelegate, contains('"solicitarAvaliacaoNativa"'));
        expect(appDelegate, contains('obterConfiguracaoSmokeSimulator()'));
        expect(appDelegate, contains('#available(iOS 16.0'));
        expect(appDelegate, contains('AppStore.requestReview(in:'));
        expect(appDelegate, contains('SKStoreReviewController.requestReview(in:'));
        expect(appDelegate, contains('cena_indisponivel'));
        expect(appDelegate, contains('"indisponivel"'));
        expect(appDelegate, contains('"solicitado"'));
      },
    );
  });
}
