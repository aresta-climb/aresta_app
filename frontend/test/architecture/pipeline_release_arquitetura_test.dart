// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/release_tools/validador_lojas_e_release_notes.dart';

void main() {
  group('Arquitetura Transacional dos Workflows de Release', () {
    test(
      'release_new_app_version.yml implementa 4 estágios com publicar_nas_lojas, zero git push em prepare_release e git push --atomic em cortar_versao',
      () {
        final arq = File('../.github/workflows/release_new_app_version.yml');
        expect(arq.existsSync(), isTrue);
        final yaml = arq.readAsStringSync();

        expect(yaml, contains('publicar_nas_lojas:'));
        expect(yaml, contains('build_e_smoke_android:'));
        expect(yaml, contains('smoke_ios:'));
        expect(yaml, contains('build_ipa_ios:'));
        expect(yaml, contains('build_ipa_ios_fallback:'));
        expect(yaml, contains('vars.RUNNER_IOS_FALLBACK_PAGO'));
        expect(yaml, contains("needs.build_ipa_ios.result == 'cancelled'"));
        expect(yaml, contains('!cancelled()'));
        expect(yaml, contains('cortar_versao:'));
        expect(yaml, contains('publicar_android:'));
        expect(yaml, contains('publicar_ios:'));
        expect(yaml, contains('git push --atomic origin HEAD'));

        final blocoCortar =
            yaml.split('cortar_versao:').last.split('publicar_android:').first;
        expect(
          blocoCortar.indexOf('flutter pub get'),
          lessThan(blocoCortar.indexOf('calcular_proximo_dev.dart')),
          reason:
              'cortar_versao DEVE executar flutter pub get após aplicar o pubspec candidato e antes de capturar stdout de dart run calcular_proximo_dev.dart.',
        );

        final blocoPublicarAndroid =
            yaml.split('publicar_android:').last.split('publicar_ios:').first;
        final blocoPublicarIos =
            yaml.split('publicar_ios:').last.split('submit_ios_review:').first;
        final blocoSubmitIosReview = yaml.split('submit_ios_review:').last;

        for (final entrada in <MapEntry<String, String>>[
          MapEntry('publicar_android', blocoPublicarAndroid),
          MapEntry('publicar_ios', blocoPublicarIos),
          MapEntry('submit_ios_review', blocoSubmitIosReview),
        ]) {
          expect(
            entrada.value,
            contains('always() &&'),
            reason:
                '${entrada.key} depende transitivamente de build_ipa_ios_fallback (skipped quando xcode-27 passa) e DEVE usar always() para o GitHub Actions não pular a publicação silenciosamente.',
          );
          expect(
            entrada.value,
            contains('!cancelled() &&'),
            reason:
                '${entrada.key} com always() DEVE guardar execução com !cancelled().',
          );
          expect(
            entrada.value,
            contains("needs.cortar_versao.result == 'success'"),
            reason:
                '${entrada.key} com always() DEVE exigir explicitamente needs.cortar_versao.result == \'success\'.',
          );
        }
        expect(
          blocoPublicarAndroid,
          contains("needs.build_e_smoke_android.result == 'success'"),
        );
        expect(
          blocoSubmitIosReview,
          contains("needs.publicar_ios.result == 'success'"),
        );

        final antesDoBuild = yaml.split('build_e_smoke_android:').first;
        expect(
          antesDoBuild.contains('git push'),
          isFalse,
          reason:
              'prepare_release JAMAIS deve executar git push antes da aprovação dos smoke tests Android e iOS.',
        );
      },
    );

    test(
      'build_android.yml e build_ios.yml separam build_e_smoke e publicar reutilizando tarball aprovado sem recompilar',
      () {
        final androidYaml =
            File('../.github/workflows/build_android.yml').readAsStringSync();
        final iosYaml =
            File('../.github/workflows/build_ios.yml').readAsStringSync();

        expect(androidYaml, contains('android-staging-archive.tar.gz'));
        expect(
          androidYaml,
          contains("java-version: '21'"),
          reason:
              'O Android Lint embutido no AGP 9.3+ utiliza java.util.List.removeLast() (JDK 21+), exigindo Temurin 21 em build_android.yml.',
        );
        expect(androidYaml.contains("java-version: '17'"), isFalse);
        expect(androidYaml.contains('HABILITAR_PERFIL'), isFalse);
        expect(androidYaml, contains('smoke_test_pacote.dart'));
        expect(androidYaml, contains('ORG_GRADLE_PROJECT_arestaSmokeCi=true'));
        expect(androidYaml, contains('libpulse0'));
        expect(androidYaml, contains('ANDROID_AVD_HOME'));
        expect(androidYaml, contains('kill -0 "\$EMU_PID"'));
        expect(androidYaml.contains('wait-for-device'), isFalse);
        expect(
          androidYaml.split('publicar:').last.contains('flutter build'),
          isFalse,
          reason: 'O job publicar do Android não deve recompilar o AAB.',
        );

        final blocoCompilarIpaIos =
            iosYaml.split('smoke_simulador:').first;
        final blocoSmokeIos =
            iosYaml.split('smoke_simulador:').last.split('publicar:').first;
        final blocoPublicarIos = iosYaml.split('publicar:').last;

        expect(iosYaml, contains('ios-staging-archive.tar.gz'));
        expect(
          iosYaml,
          contains('runner_ios:'),
          reason:
              'build_ios.yml deve aceitar runner_ios (padrão xcode-27) para permitir fallback automático para runner pago em caso de timeout de fila.',
        );
        expect(
          blocoCompilarIpaIos,
          contains("default: 'xcode-27'"),
          reason:
              'Apple ITMS-90725 exige compilação com iOS 27 SDK ou superior (disponível no runner GA xcode-27 do GitHub Actions).',
        );
        expect(
          blocoCompilarIpaIos,
          contains('runs-on: \${{ inputs.runner_ios }}'),
        );
        expect(
          blocoCompilarIpaIos,
          contains('--plataforma ios-ipa'),
          reason:
              'O job compilar_ipa deve auditar pureza binária, codesign e otool do IPA antes de empacotar staging.',
        );
        expect(
          blocoCompilarIpaIos.contains('--simulator'),
          isFalse,
          reason:
              'O job compilar_ipa (xcode-27) não deve gastar tempo compilando/executando Simulator; isso pertence ao job paralelo smoke_simulador em macos-26.',
        );
        expect(
          blocoSmokeIos,
          contains('runs-on: macos-26'),
          reason:
              'O Smoke Test no iOS Simulator deve rodar em paralelo no pool amplo macos-26 sem disputar xcode-27.',
        );
        expect(blocoSmokeIos, contains('--simulator'));
        expect(blocoSmokeIos, contains('--plataforma ios-simulador'));
        expect(
          blocoPublicarIos,
          contains('runs-on: macos-26'),
          reason:
              'O job publicar do iOS apenas envia símbolos e o IPA já compilado; deve usar macos-26 para evitar dupla disputa pelo pool restrito xcode-27.',
        );
        expect(
          blocoPublicarIos.contains('runs-on: xcode-27'),
          isFalse,
          reason:
              'O job publicar do iOS não deve depender do pool xcode-27.',
        );
        expect(
          blocoPublicarIos.contains("xcode-version: '^27.0.0'"),
          isFalse,
          reason:
              'O job publicar do iOS não compila com Xcode 27 e não deve exigir setup-xcode ^27.0.0.',
        );
        expect(iosYaml.contains('runs-on: macos-latest'), isFalse);
        expect(blocoCompilarIpaIos, contains("xcode-version: '^27.0.0'"));
        expect(blocoCompilarIpaIos, contains('DTSDKName'));
        expect(iosYaml.contains('HABILITAR_PERFIL'), isFalse);
        expect(iosYaml, contains('smoke_test_pacote.dart'));
        expect(
          blocoPublicarIos.contains('flutter build'),
          isFalse,
          reason: 'O job publicar do iOS não deve recompilar o IPA.',
        );

        final settingsGradle =
            File('android/settings.gradle.kts').readAsStringSync();
        expect(
          settingsGradle.contains('version "9.0.1"') ||
              settingsGradle.contains('version "9.1.1"'),
          isFalse,
          reason:
              'Flutter 3.50.2 recomenda Android Gradle Plugin >= 9.3.1.',
        );
        expect(
          settingsGradle,
          contains('id("com.android.application") version "9.3.1"'),
        );
        expect(
          settingsGradle,
          contains('id("org.jetbrains.kotlin.android") version "2.4.20"'),
        );

        final appBuildGradle =
            File('android/app/build.gradle.kts').readAsStringSync();
        expect(
          appBuildGradle,
          contains('compileSdk = maxOf(37, flutter.compileSdkVersion)'),
          reason:
              'Dependências Android (ex.: flutter_local_notifications 23+ e androidx.core 1.19.0) exigem compileSdk >= 37.',
        );
        expect(
          appBuildGradle,
          contains('ARESTA_GIT_SHA'),
          reason:
              'build.gradle.kts deve expor BuildConfig.ARESTA_GIT_SHA para rastreabilidade automática em builds locais Android.',
        );
        expect(
          appBuildGradle,
          contains('ARESTA_GIT_DATA'),
          reason:
              'build.gradle.kts deve expor BuildConfig.ARESTA_GIT_DATA para rastreabilidade da data do commit em builds locais Android.',
        );
        expect(
          androidYaml,
          contains('--dart-define=GIT_SHA='),
          reason:
              'build_android.yml deve injetar GIT_SHA via --dart-define no build oficial de release.',
        );
        expect(
          androidYaml,
          contains('--dart-define=GIT_COMMIT_DATA='),
          reason:
              'build_android.yml deve injetar GIT_COMMIT_DATA via --dart-define no build oficial de release.',
        );
        expect(
          iosYaml,
          contains('--dart-define=GIT_SHA='),
          reason:
              'build_ios.yml deve injetar GIT_SHA via --dart-define no build oficial de release.',
        );
        expect(
          iosYaml,
          contains('--dart-define=GIT_COMMIT_DATA='),
          reason:
              'build_ios.yml deve injetar GIT_COMMIT_DATA via --dart-define no build oficial de release.',
        );
        expect(
          iosYaml.contains('firebase-ios-sdk/raw/main/Crashlytics/upload-symbols'),
          isFalse,
          reason:
              'build_ios.yml não deve baixar upload-symbols da branch mutável main; deve usar commit imutável com verificação SHA-256.',
        );
        expect(iosYaml, contains('shasum -a 256 -c -'));
        expect(androidYaml, contains('sha256sum -c -'));
        expect(androidYaml, contains('salvar_artefatos_staging:'));
        expect(iosYaml, contains('salvar_artefatos_staging:'));
      },
    );

    test(
      'workflows recorrentes de caos (15 min contínuo), smoke pós-build condicional e mutation testing incremental estão configurados corretamente',
      () {
        final caosYaml = File(
          '../.github/workflows/robo-caotico-diario.yml',
        ).readAsStringSync();
        expect(caosYaml, contains('DURACAO_CAMPANHA_CAOS_SEGUNDOS=900'));
        expect(caosYaml, contains('MODO_CAMPANHA_CONTINUA_CAOS=true'));
        expect(caosYaml, contains('REPORTAR_SENTRY_CAOS=true'));
        expect(caosYaml, contains('schedule:'));

        final caosTest = File(
          'test/caos/robo_caotico_exploratorio_test.dart',
        ).readAsStringSync();
        expect(
          caosTest,
          contains('timeout: const Timeout(Duration(minutes: 25))'),
          reason:
              'testWidgets usa defaultTestTimeout=10m que sobrescreve --timeout da CLI; campanha de 15m exige timeout explícito de 25m.',
        );

        final smokeYaml = File(
          '../.github/workflows/smoke-pos-build-recorrente.yml',
        ).readAsStringSync();
        expect(smokeYaml, contains('schedule:'));
        expect(
          smokeYaml.contains('cron: "0 '),
          isFalse,
          reason:
              'O agendamento do smoke recorrente deve evitar o minuto :00 UTC (pico global de fila em runners macOS).',
        );
        expect(smokeYaml, contains('LIMITE_7_DIAS=604800'));
        expect(smokeYaml, contains('salvar_artefatos_staging: false'));
        expect(smokeYaml, contains('./.github/workflows/build_android.yml'));
        expect(smokeYaml, contains('./.github/workflows/build_ios.yml'));
        expect(
          smokeYaml,
          contains("etapa: 'smoke_simulador'"),
          reason:
              'O smoke recorrente iOS deve rodar em etapa smoke_simulador (macos-26) sem disputar o pool xcode-27.',
        );

        final mutacaoYaml = File(
          '../.github/workflows/auditoria-mutacao-recorrente.yml',
        ).readAsStringSync();
        expect(mutacaoYaml, contains('schedule:'));
        expect(mutacaoYaml, contains('LIMITE_7_DIAS=604800'));
        expect(mutacaoYaml, contains('tool/auditor_mutacao.dart'));
        expect(mutacaoYaml, contains('--base-sha'));
        expect(mutacaoYaml, contains('--limite-mutantes 15'));
        expect(mutacaoYaml, contains('timeout-minutes: 60'));
      },
    );

    test(
      'fichas de loja em lojas/metadados (9 idiomas), pr-code-validator, release_notes JSON estrito, Fastfile, Gemfile e sincronizar_fichas_lojas.yml cumprem PMA-0055',
      () {
        // 1. Fichas reais e roteiro de screenshots (zero PNGs em lojas/)
        final validacaoFichas = validarFichasLojas(Directory('../lojas/metadados'));
        expect(
          validacaoFichas.valido,
          isTrue,
          reason: validacaoFichas.erros.join('\n'),
        );

        // 2. pr-code-validator.yml valida fichas e testa publicador Python
        final prYaml =
            File('../.github/workflows/pr-code-validator.yml').readAsStringSync();
        expect(
          prYaml,
          contains('validador_lojas_e_release_notes.dart validar-fichas'),
        );
        expect(
          prYaml,
          contains('publicar_fichas_google_play_test.py'),
        );

        // 3. release_new_app_version.yml exige JSON estrito (Step 1 Python + Dart canônico)
        final releaseYaml =
            File('../.github/workflows/release_new_app_version.yml')
                .readAsStringSync();
        expect(releaseYaml, contains('json.loads'));
        expect(
          releaseYaml,
          contains('validador_lojas_e_release_notes.dart validar-notas'),
        );
        expect(releaseYaml.contains('TAMANHO=\${#NOTAS_LANCAMENTO}'), isFalse);

        // 4. build_android.yml gera os 9 whatsnew com working-directory: ./frontend
        final androidYaml =
            File('../.github/workflows/build_android.yml').readAsStringSync();
        expect(
          androidYaml,
          contains('validador_lojas_e_release_notes.dart gerar-whatsnew'),
        );
        expect(
          androidYaml.contains('echo "\$NOTAS_LANCAMENTO" > frontend/build/whatsnew/whatsnew-pt-BR'),
          isFalse,
        );

        // 5. submit_ios_review.yml passa NOTAS_LANCAMENTO_JSON via env: (zero interpolação shell)
        final submitIosYaml =
            File('../.github/workflows/submit_ios_review.yml').readAsStringSync();
        expect(submitIosYaml, contains('NOTAS_LANCAMENTO_JSON:'));
        expect(
          submitIosYaml,
          contains('validador_lojas_e_release_notes.dart gerar-notas-ios'),
        );
        expect(submitIosYaml, contains('notas_json_path:'));
        expect(
          submitIosYaml.contains('notas:"\${{ inputs.release_notes }}"'),
          isFalse,
        );

        // 6. Fastfile e Gemfile: corte limpo + sincronizar_fichas com PREPARE_FOR_SUBMISSION e overwrite_screenshots
        final gemfile = File('ios/Gemfile').readAsStringSync();
        expect(gemfile, contains("gem 'fastlane', '>= 2.230.0'"));

        final fastfile = File('ios/fastlane/Fastfile').readAsStringSync();
        expect(fastfile, contains('notas_json_path'));
        expect(fastfile, contains('JSON.parse'));
        expect(fastfile, contains('lane :sincronizar_fichas'));
        expect(fastfile, contains('get_edit_app_store_version'));
        expect(fastfile, contains('overwrite_screenshots: true'));
        expect(fastfile, contains('submit_for_review: false'));

        // 7. sincronizar_fichas_lojas.yml: workflow_dispatch, dry_run: true, SHA-40, SPDX e compositor via flutter test
        final syncLojasFile =
            File('../.github/workflows/sincronizar_fichas_lojas.yml');
        expect(syncLojasFile.existsSync(), isTrue);
        final syncLojasYaml = syncLojasFile.readAsStringSync();
        expect(syncLojasYaml, contains('SPDX-License-Identifier: MPL-2.0'));
        expect(syncLojasYaml, contains('workflow_dispatch:'));
        expect(syncLojasYaml, contains('default: true'));
        expect(syncLojasYaml, contains('preview-fichas-lojas'));
        expect(syncLojasYaml, contains('orquestrador_captura_screenshots.dart'));
        expect(
          syncLojasYaml,
          contains('flutter test tool/release_tools/executar_compositor_screenshots_runner.dart'),
        );
        expect(syncLojasYaml, contains('sysui_demo_allowed'));
        expect(syncLojasYaml, contains('-e fully true'));
        expect(syncLojasYaml, contains('emu geo fix'));
        expect(syncLojasYaml, contains('publicar_fichas_google_play.py'));
        expect(syncLojasYaml, contains('bundle exec fastlane sincronizar_fichas'));

        // Todas as Actions usadas em sincronizar_fichas_lojas.yml devem estar pinadas por SHA-40.
        final regexUses = RegExp(r'^\s*-?\s*uses:\s*(\S+)', multiLine: true);
        final usesMatches = regexUses.allMatches(syncLojasYaml).toList();
        expect(usesMatches.isNotEmpty, isTrue);
        final regexSha40 = RegExp(r'@[0-9a-f]{40}$');
        for (final m in usesMatches) {
          final alvo = m.group(1)!;
          expect(
            regexSha40.hasMatch(alvo),
            isTrue,
            reason: 'Action sem pin SHA-40 em sincronizar_fichas_lojas.yml: $alvo',
          );
        }

        // 8. Publicador Python com SPDX
        final pubPy =
            File('tool/release_tools/publicar_fichas_google_play.py')
                .readAsStringSync();
        expect(pubPy, contains('SPDX-License-Identifier: MPL-2.0'));
      },
    );
  });
}
