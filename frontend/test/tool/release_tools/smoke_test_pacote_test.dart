// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../../tool/release_tools/smoke_test_pacote.dart';

void main() {
  HttpOverrides.global = null;
  late Directory tempDir;

  setUp(() {
    HttpOverrides.global = null;
    tempDir = Directory.systemTemp.createTempSync('orquestrador_smoke_aresta_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  File criarZip(String nome, Map<String, List<int>> entradas) {
    final archive = Archive();
    entradas.forEach((k, v) => archive.addFile(ArchiveFile(k, v.length, v)));
    final f = File('${tempDir.path}/$nome');
    f.writeAsBytesSync(ZipEncoder().encode(archive));
    return f;
  }

  group('OrquestradorSmokePacote', () {
    test('executarAndroid valida AAB, Cold Start do universal.apk e jornada ponta a ponta', () async {
      expect(OrquestradorSmokePacote().timeoutJornada, const Duration(seconds: 210));
      final aab = criarZip('app-release.aab', <String, List<int>>{
        'base/dex/classes.dex': utf8.encode('dex_limpo'),
        'base/lib/arm64-v8a/libapp.so': utf8.encode('so_app'),
        'base/lib/arm64-v8a/libflutter.so': utf8.encode('so_flutter'),
      });
      final apkSmoke = File('${tempDir.path}/smoke.apk')..writeAsStringSync('apk');
      final bundletool = File('${tempDir.path}/bundletool.jar')..writeAsStringSync('jar');
      final evidencia = File('${tempDir.path}/evidencia-android.json');

      final comandos = <String>[];
      final orq = OrquestradorSmokePacote(
        tempoEsperaColdStart: const Duration(milliseconds: 10),
        executorProcesso: (exec, args, {ambiente}) async {
          comandos.add('$exec ${args.join(' ')}');
          if (exec == 'java' && args.contains('build-apks')) {
            final outArg = args.firstWhere((a) => a.startsWith('--output='));
            final outPath = outArg.substring('--output='.length);
            final apksArchive = Archive()
              ..addFile(ArchiveFile('universal.apk', 3, utf8.encode('apk')));
            File(outPath).writeAsBytesSync(ZipEncoder().encode(apksArchive));
            return const ResultadoProcessoCli(0, 'ok', '');
          }
          if (exec == 'adb' && args.length >= 2 && args[1] == 'pidof') {
            return const ResultadoProcessoCli(0, '4242\n', '');
          }
          if (exec == 'adb' && args.contains('--es')) {
            final idxSrv = args.indexOf('smoke_server');
            final idxTok = args.indexOf('smoke_token');
            final urlEmulador = args[idxSrv + 1];
            final token = args[idxTok + 1];
            final urlLocal = urlEmulador.replaceFirst('10.0.2.2', '127.0.0.1');

            final client = HttpClient();
            final req = await client.postUrl(Uri.parse('$urlLocal/__smoke__/relatorio'));
            req.headers.contentType = ContentType.json;
            req.write(jsonEncode(<String, dynamic>{
              'token': token,
              'sucesso': true,
              'etapas': <String>['login_oidc', 'croqui_aberto', 'cadena_salva'],
            }));
            final resp = await req.close();
            await resp.drain<void>();
            client.close(force: true);
            return const ResultadoProcessoCli(0, 'Starting', '');
          }
          return const ResultadoProcessoCli(0, '', '');
        },
      );

      await orq.executarAndroid(
        arquivoAab: aab,
        arquivoApkSmoke: apkSmoke,
        bundletoolJar: bundletool,
        pacote: 'app.escalada.croquis',
        arquivoSaidaEvidencia: evidencia,
      );

      expect(evidencia.existsSync(), isTrue);
      final jsonEvidencia = jsonDecode(evidencia.readAsStringSync()) as Map<String, dynamic>;
      expect(jsonEvidencia['auditoriaAabAprovada'], isTrue);
      expect(jsonEvidencia['coldStartLojaAprovado'], isTrue);
      expect(comandos.any((c) => c.contains('--ks=')), isTrue);
      expect(comandos.any((c) => c.contains('pidof app.escalada.croquis')), isTrue);
      final idxAtivarTestLab = comandos.indexOf(
        'adb shell settings put system firebase.test.lab true',
      );
      final idxPrimeiroAmStart = comandos.indexWhere(
        (c) => c.startsWith('adb shell am start'),
      );
      final idxLimparTestLab = comandos.indexOf(
        'adb shell settings delete system firebase.test.lab',
      );
      final idxInstalarSmoke = comandos.indexWhere(
        (c) => c.startsWith('adb install -r -g ${apkSmoke.path}'),
      );
      expect(
        idxAtivarTestLab,
        isNonNegative,
        reason:
            'Cold Start do universal.apk re-assinado deve ativar firebase.test.lab=true para evitar falso positivo de App Check no Sentry.',
      );
      expect(idxAtivarTestLab, lessThan(idxPrimeiroAmStart));
      expect(idxLimparTestLab, greaterThan(idxPrimeiroAmStart));
      expect(idxLimparTestLab, lessThan(idxInstalarSmoke));
      expect(
        comandos.any((c) => c.startsWith('adb install -r -g ${apkSmoke.path}')),
        isTrue,
        reason:
            'APK descartável de smoke deve ser instalado com -g para evitar modais de permissão do SO sobre o emulador.',
      );
      final comandosAmStart = comandos
          .where((c) => c.startsWith('adb shell am start'))
          .toList();
      expect(comandosAmStart, hasLength(2));
      for (final cmd in comandosAmStart) {
        expect(cmd, contains('app.escalada.croquis/.MainActivity'));
        expect(cmd, isNot(contains('com.example.frontend')));
      }
    });

    test('executarAndroid grava evidência e anexa logcat quando relatório de jornada retorna sucesso=false', () async {
      final aab = criarZip('app-release.aab', <String, List<int>>{
        'base/dex/classes.dex': utf8.encode('dex_limpo'),
        'base/lib/arm64-v8a/libapp.so': utf8.encode('so_app'),
        'base/lib/arm64-v8a/libflutter.so': utf8.encode('so_flutter'),
      });
      final apkSmoke = File('${tempDir.path}/smoke.apk')..writeAsStringSync('apk');
      final bundletool = File('${tempDir.path}/bundletool.jar')..writeAsStringSync('jar');
      final evidencia = File('${tempDir.path}/evidencia-android-falha.json');

      final orq = OrquestradorSmokePacote(
        tempoEsperaColdStart: const Duration(milliseconds: 10),
        executorProcesso: (exec, args, {ambiente}) async {
          if (exec == 'java' && args.contains('build-apks')) {
            final outArg = args.firstWhere((a) => a.startsWith('--output='));
            final outPath = outArg.substring('--output='.length);
            final apksArchive = Archive()
              ..addFile(ArchiveFile('universal.apk', 3, utf8.encode('apk')));
            File(outPath).writeAsBytesSync(ZipEncoder().encode(apksArchive));
            return const ResultadoProcessoCli(0, 'ok', '');
          }
          if (exec == 'adb' && args.length >= 2 && args[1] == 'pidof') {
            return const ResultadoProcessoCli(0, '4242\n', '');
          }
          if (exec == 'adb' && args.contains('--es')) {
            final idxSrv = args.indexOf('smoke_server');
            final idxTok = args.indexOf('smoke_token');
            final urlLocal = args[idxSrv + 1].replaceFirst('10.0.2.2', '127.0.0.1');
            final token = args[idxTok + 1];

            final client = HttpClient();
            final req = await client.postUrl(Uri.parse('$urlLocal/__smoke__/relatorio'));
            req.headers.contentType = ContentType.json;
            req.write(jsonEncode(<String, dynamic>{
              'token': token,
              'sucesso': false,
              'etapas': <String>['termos_legais_aceitos_ui'],
              'erros': <String>['Bad state: Erro simulado na etapa 3'],
            }));
            final resp = await req.close();
            await resp.drain<void>();
            client.close(force: true);
            return const ResultadoProcessoCli(0, 'Starting', '');
          }
          if (exec == 'adb' &&
              args.length >= 4 &&
              args[0] == 'logcat' &&
              args[1] == '-d' &&
              args[2] == '-s' &&
              args.contains('flutter:V') &&
              args.contains('ArestaSmokeCI:V') &&
              args.contains('ActivityTaskManager:I') &&
              args.contains('AndroidRuntime:E')) {
            return const ResultadoProcessoCli(
              0,
              'I/flutter: [SmokeCI] Log de diagnóstico capturado no logcat\n',
              '',
            );
          }
          return const ResultadoProcessoCli(0, '', '');
        },
      );

      await expectLater(
        orq.executarAndroid(
          arquivoAab: aab,
          arquivoApkSmoke: apkSmoke,
          bundletoolJar: bundletool,
          pacote: 'app.escalada.croquis',
          arquivoSaidaEvidencia: evidencia,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('Erro simulado na etapa 3'),
              contains('Log de diagnóstico capturado no logcat'),
            ),
          ),
        ),
      );
      expect(evidencia.existsSync(), isTrue);
      final jsonEvidencia = jsonDecode(evidencia.readAsStringSync()) as Map<String, dynamic>;
      expect((jsonEvidencia['jornadaSmoke'] as Map<String, dynamic>)['sucesso'], isFalse);
    });

    test('executarAndroid falha imediatamente quando adb shell am start retorna Error mesmo com exitCode 0', () async {
      final aab = criarZip('app-release.aab', <String, List<int>>{
        'base/dex/classes.dex': utf8.encode('dex_limpo'),
        'base/lib/arm64-v8a/libapp.so': utf8.encode('so_app'),
        'base/lib/arm64-v8a/libflutter.so': utf8.encode('so_flutter'),
      });
      final apkSmoke = File('${tempDir.path}/smoke.apk')..writeAsStringSync('apk');
      final bundletool = File('${tempDir.path}/bundletool.jar')..writeAsStringSync('jar');

      final comandos = <String>[];
      final orq = OrquestradorSmokePacote(
        tempoEsperaColdStart: const Duration(milliseconds: 10),
        executorProcesso: (exec, args, {ambiente}) async {
          comandos.add('$exec ${args.join(' ')}');
          if (exec == 'java' && args.contains('build-apks')) {
            final outArg = args.firstWhere((a) => a.startsWith('--output='));
            final outPath = outArg.substring('--output='.length);
            final apksArchive = Archive()
              ..addFile(ArchiveFile('universal.apk', 3, utf8.encode('apk')));
            File(outPath).writeAsBytesSync(ZipEncoder().encode(apksArchive));
            return const ResultadoProcessoCli(0, 'ok', '');
          }
          if (exec == 'adb' && args.contains('start')) {
            return const ResultadoProcessoCli(
              0,
              'Starting: Intent { cmp=app.escalada.croquis/.MainActivity }\n'
                  'Error type 3\n'
                  'Error: Activity class {app.escalada.croquis/.MainActivity} does not exist.',
              '',
            );
          }
          return const ResultadoProcessoCli(0, '', '');
        },
      );

      await expectLater(
        orq.executarAndroid(
          arquivoAab: aab,
          arquivoApkSmoke: apkSmoke,
          bundletoolJar: bundletool,
          pacote: 'app.escalada.croquis',
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Error type 3'),
          ),
        ),
      );
      expect(
        comandos,
        contains('adb shell settings put system firebase.test.lab true'),
      );
      expect(
        comandos,
        contains('adb shell settings delete system firebase.test.lab'),
        reason:
            'Mesmo quando o Cold Start falha, o orquestrador deve limpar firebase.test.lab no finally.',
      );
    });

    test('executarIos valida IPA, codesign/otool e jornada Simulator', () async {
      final ipa = criarZip('Runner.ipa', <String, List<int>>{
        'Payload/Runner.app/Runner': utf8.encode('macho'),
        'Payload/Runner.app/Frameworks/App.framework/App': utf8.encode('app'),
        'Payload/Runner.app/Frameworks/Flutter.framework/Flutter': utf8.encode('fl'),
        'Payload/Runner.app/Info.plist':
            utf8.encode('<key>ITSAppUsesNonExemptEncryption</key><false/>'),
      });
      final simApp = Directory('${tempDir.path}/Runner.app')..createSync();
      final evidencia = File('${tempDir.path}/evidencia-ios.json');

      final orq = OrquestradorSmokePacote(
        executorProcesso: (exec, args, {ambiente}) async {
          if (exec == 'xcrun' && args.contains('launch')) {
            final srv = ambiente!['SIMCTL_CHILD_ARESTA_SMOKE_SERVER']!;
            final tok = ambiente['SIMCTL_CHILD_ARESTA_SMOKE_TOKEN']!;
            final client = HttpClient();
            final req = await client.postUrl(Uri.parse('$srv/__smoke__/relatorio'));
            req.headers.contentType = ContentType.json;
            req.write(jsonEncode(<String, dynamic>{
              'token': tok,
              'sucesso': true,
              'etapas': <String>['login_oidc_ios', 'croqui_aberto', 'cadena_salva'],
            }));
            final resp = await req.close();
            await resp.drain<void>();
            client.close(force: true);
          }
          return const ResultadoProcessoCli(0, 'ok', '');
        },
      );

      await orq.executarIos(
        arquivoIpa: ipa,
        diretorioAppSimulador: simApp,
        pacote: 'app.escalada.croquis',
        arquivoSaidaEvidencia: evidencia,
      );

      expect(evidencia.existsSync(), isTrue);
      final jsonEvidencia = jsonDecode(evidencia.readAsStringSync()) as Map<String, dynamic>;
      expect(jsonEvidencia['auditoriaIpaAprovada'], isTrue);
    });

    test('auditarIpaOficial valida pureza binária, codesign e otool isoladamente sem subir Simulator', () async {
      final ipa = criarZip('RunnerIsolado.ipa', <String, List<int>>{
        'Payload/Runner.app/Runner': utf8.encode('macho'),
        'Payload/Runner.app/Frameworks/App.framework/App': utf8.encode('app'),
        'Payload/Runner.app/Frameworks/Flutter.framework/Flutter': utf8.encode('fl'),
        'Payload/Runner.app/Info.plist':
            utf8.encode('<key>ITSAppUsesNonExemptEncryption</key><false/>'),
      });
      final comandos = <String>[];
      final orq = OrquestradorSmokePacote(
        executorProcesso: (exec, args, {ambiente}) async {
          comandos.add('$exec ${args.join(' ')}');
          return const ResultadoProcessoCli(0, 'ok', '');
        },
      );

      await orq.auditarIpaOficial(arquivoIpa: ipa);

      expect(comandos.any((c) => c.startsWith('unzip ')), isTrue);
      expect(comandos.any((c) => c.startsWith('codesign --verify')), isTrue);
      expect(comandos.any((c) => c.startsWith('otool -L')), isTrue);
      expect(comandos.any((c) => c.startsWith('xcrun simctl')), isFalse);
    });

    test('executarSimuladorIos executa jornada no iOS Simulator isoladamente sem exigir arquivo IPA', () async {
      final simApp = Directory('${tempDir.path}/RunnerSim.app')..createSync();
      final evidencia = File('${tempDir.path}/evidencia-ios-sim.json');
      final comandos = <String>[];

      final orq = OrquestradorSmokePacote(
        executorProcesso: (exec, args, {ambiente}) async {
          comandos.add('$exec ${args.join(' ')}');
          if (exec == 'xcrun' && args.contains('launch')) {
            final srv = ambiente!['SIMCTL_CHILD_ARESTA_SMOKE_SERVER']!;
            final tok = ambiente['SIMCTL_CHILD_ARESTA_SMOKE_TOKEN']!;
            final client = HttpClient();
            final req = await client.postUrl(Uri.parse('$srv/__smoke__/relatorio'));
            req.headers.contentType = ContentType.json;
            req.write(jsonEncode(<String, dynamic>{
              'token': tok,
              'sucesso': true,
              'etapas': <String>['login_oidc_ios', 'croqui_aberto'],
            }));
            final resp = await req.close();
            await resp.drain<void>();
            client.close(force: true);
          }
          return const ResultadoProcessoCli(0, 'ok', '');
        },
      );

      await orq.executarSimuladorIos(
        diretorioAppSimulador: simApp,
        pacote: 'app.escalada.croquis',
        arquivoSaidaEvidencia: evidencia,
      );

      expect(evidencia.existsSync(), isTrue);
      final jsonEvidencia = jsonDecode(evidencia.readAsStringSync()) as Map<String, dynamic>;
      expect(jsonEvidencia['plataforma'], 'ios');
      expect((jsonEvidencia['jornadaSmoke'] as Map<String, dynamic>)['sucesso'], isTrue);
      expect(comandos.any((c) => c.startsWith('codesign ')), isFalse);
    });
  });
}
