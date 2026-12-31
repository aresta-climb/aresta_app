// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Configuração Gradle Android para Plugins Flutter', () {
    test(
      'deve vincular o diretório do plugin externo como input das tasks KotlinCompile para invalidar cache incremental ao atualizar pubspec.lock',
      () {
        final arquivoGradle = File('android/build.gradle.kts');
        expect(
          arquivoGradle.existsSync(),
          isTrue,
          reason: 'O arquivo android/build.gradle.kts precisa existir.',
        );

        final conteudo = arquivoGradle.readAsStringSync();

        expect(
          conteudo,
          contains('org.jetbrains.kotlin.gradle.tasks.KotlinCompile'),
          reason:
              'android/build.gradle.kts deve configurar tasks KotlinCompile '
              'dos subprojetos de plugins Flutter.',
        );
        expect(
          conteudo,
          contains('tasks.withType<KotlinCompile>().configureEach'),
          reason:
              'A proteção de cache incremental deve abranger todas as variantes '
              'de KotlinCompile (debug, profile e release).',
        );
        expect(
          conteudo,
          contains('inputs.property("diretorioProjetoPlugin"'),
          reason:
              'Registrar o caminho do diretório do plugin externo como input '
              'não-incremental força o Gradle a reconstruir integralmente o '
              'módulo Kotlin quando a versão do plugin muda no Pub Cache, '
              'evitando erros de Unresolved reference por cache incremental '
              'corrompido no BuildToolsApiCompilationWork.',
        );
        expect(
          conteudo,
          contains('project.projectDir.path'),
          reason:
              'A chave de invalidação precisa refletir o caminho real do '
              'subprojeto (incluindo versão no Pub Cache ou hash Git).',
        );
      },
    );

    test(
      'deve fixar com.google.android.play:integrity:1.7.0 em android/app/build.gradle.kts para evitar regressão transitiva para 1.4.0',
      () {
        final arquivoAppGradle = File('android/app/build.gradle.kts');
        expect(
          arquivoAppGradle.existsSync(),
          isTrue,
          reason: 'O arquivo android/app/build.gradle.kts precisa existir.',
        );

        final conteudo = arquivoAppGradle.readAsStringSync();
        expect(
          conteudo,
          contains('com.google.android.play:integrity:1.7.0'),
          reason:
              'O app Android deve fixar com.google.android.play:integrity:1.7.0 '
              'para sobrescrever a dependência transitiva antiga 1.4.0 do Firebase App Check.',
        );
      },
    );

    test(
      'deve fixar com.squareup.okhttp3:okhttp:5.5.1 e instalar FabricaConexaoHttpsOkHttp em ArestaApplication.attachBaseContext',
      () {
        final conteudoGradle = File('android/app/build.gradle.kts').readAsStringSync();
        expect(
          conteudoGradle,
          contains('com.squareup.okhttp3:okhttp:5.5.1'),
          reason:
              'O app Android deve fixar OkHttp 5.5.1 para habilitar Happy Eyeballs (fastFallback) nas chamadas HTTPS nativas do Firebase e do Sentry.',
        );

        final arquivoApp = File(
          'android/app/src/main/kotlin/app/escalada/croquis/ArestaApplication.kt',
        );
        expect(
          arquivoApp.existsSync(),
          isTrue,
          reason: 'ArestaApplication.kt precisa existir para instalar a fábrica HTTPS antes dos ContentProviders.',
        );
        final conteudoApp = arquivoApp.readAsStringSync();
        expect(conteudoApp, contains('override fun attachBaseContext'));
        expect(conteudoApp, contains('FabricaConexaoHttpsOkHttp.instalarGlobalmente()'));

        final conteudoProguard = File('android/app/proguard-rules.pro').readAsStringSync();
        expect(
          conteudoProguard,
          contains('-keep interface okhttp3.Call'),
          reason:
              'proguard-rules.pro deve preservar okhttp3.Call.execute() invocado em ConexaoHttpsOkHttp para evitar NoSuchMethodException após R8.',
        );
      },
    );
  });
}
