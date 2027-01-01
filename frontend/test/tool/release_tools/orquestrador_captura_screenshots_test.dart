// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/idiomas_oficiais.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:http/http.dart' as http;

import '../../../tool/release_tools/orquestrador_captura_screenshots.dart';

/// PNG 1x1 válido com assinatura PNG e IHDR de 1x1.
final Uint8List _pngValido1x1 = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

Directory _criarFixtureCroquiRealTraduzido(
  Directory baseTemp, {
  String croquiSlug = 'br_mg_igarape_pedra_grande',
  bool omitirTraducaoAr = false,
}) {
  final dirFixture = Directory('${baseTemp.path}/fixture_croqui')
    ..createSync(recursive: true);
  final bytesCompilado = Uint8List.fromList((Croqui()..id = croquiSlug).writeToBuffer());
  final indice = Indice()
    ..croquis.add(
      ResumoCroqui()
        ..id = croquiSlug
        ..caminhoRelativo = '$croquiSlug/compilado.binarypb'
        ..checksumSha256Croqui = sha256.convert(bytesCompilado).toString(),
    );
  File('${dirFixture.path}/indice.binarypb')
      .writeAsBytesSync(indice.writeToBuffer());
  final dirCroqui = Directory('${dirFixture.path}/$croquiSlug')
    ..createSync(recursive: true);
  File('${dirCroqui.path}/compilado.binarypb')
      .writeAsBytesSync(bytesCompilado);
  final dirTrad = Directory('${dirCroqui.path}/traducoes')
    ..createSync(recursive: true);
  for (final idioma in catalogoIdiomasOficiaisAresta) {
    if (idioma.codigoBase == 'pt') continue;
    if (omitirTraducaoAr && idioma.codigoBase == 'ar') continue;
    File('${dirTrad.path}/${idioma.codigoBase}.binarypb')
        .writeAsBytesSync(<int>[0x0A, 0x01, 0x01]);
  }
  return dirFixture;
}

void main() {
  late Directory dirTemp;
  late Directory dirMetadadosReal;

  setUp(() {
    dirTemp = Directory.systemTemp.createTempSync('orq_captura_test_');
    dirMetadadosReal = Directory('../lojas/metadados');
  });

  tearDown(() {
    if (dirTemp.existsSync()) {
      dirTemp.deleteSync(recursive: true);
    }
  });

  group('Validação de Fixture de Croqui Real Traduzido e Orquestrador KVM', () {
    test(
      'rejeita fixture de croqui quando falta pacote de tradução para algum dos 8 idiomas estrangeiros',
      () {
        final fixtureIncompleta = _criarFixtureCroquiRealTraduzido(
          dirTemp,
          omitirTraducaoAr: true,
        );
        expect(
          () => validarDiretorioFixtureCroqui(
            fixtureIncompleta,
            croquiSlug: 'br_mg_igarape_pedra_grande',
          ),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('traducoes/ar.binarypb'),
            ),
          ),
        );
      },
    );

    test(
      'orquestra captura completa dos 45 PNGs (9 idiomas x 5 telas) via loopback autenticado e adb exec-out screencap -p',
      () async {
        final dirFixture = _criarFixtureCroquiRealTraduzido(dirTemp);
        final dirBrutos = Directory('${dirTemp.path}/brutos');
        final apkFicticio = File('${dirTemp.path}/app-captura.apk')
          ..writeAsBytesSync(<int>[0x50, 0x4B, 0x03, 0x04]);

        final comandosRecebidos = <String>[];
        late OrquestradorCapturaScreenshots orquestrador;

        orquestrador = OrquestradorCapturaScreenshots(
          executorComando: (String executavel, List<String> args) async {
            comandosRecebidos.add('$executavel ${args.join(' ')}');

            if (executavel == 'adb' &&
                args.length >= 3 &&
                args[0] == 'exec-out' &&
                args[1] == 'screencap' &&
                args[2] == '-p') {
              return ResultadoComandoCaptura(
                exitCode: 0,
                stdoutBytes: _pngValido1x1,
                stderr: '',
              );
            }

            if (executavel == 'adb' && args.contains('am') && args.contains('start')) {
              final idxServer = args.indexOf('smoke_server');
              final idxToken = args.indexOf('smoke_token');
              final uriEmulador = Uri.parse(args[idxServer + 1]);
              final token = args[idxToken + 1];
              // Simula o app no emulador comunicando com 127.0.0.1:<porta>
              final baseLocal = uriEmulador.replace(host: '127.0.0.1');

              Future<void>(() async {
                final cliente = http.Client();
                try {
                  // Requisição sem token deve receber 401
                  final naoAuth = await cliente.get(
                    baseLocal.replace(path: '/__captura__/roteiro.json'),
                  );
                  expect(naoAuth.statusCode, equals(401));

                  // Requisição de fixture real traduzida
                  final respIndice = await cliente.get(
                    baseLocal.replace(path: '/indice.binarypb'),
                  );
                  expect(respIndice.statusCode, equals(200));

                  final respTradJa = await cliente.get(
                    baseLocal.replace(
                      path: '/br_mg_igarape_pedra_grande/traducoes/ja.binarypb',
                    ),
                  );
                  expect(respTradJa.statusCode, equals(200));

                  // Obtém roteiro e sinaliza todas as 45 telas
                  final respRoteiro = await cliente.get(
                    baseLocal.replace(path: '/__captura__/roteiro.json'),
                    headers: <String, String>{'X-Captura-Token': token},
                  );
                  expect(respRoteiro.statusCode, equals(200));
                  final roteiro =
                      jsonDecode(respRoteiro.body) as Map<String, dynamic>;
                  final idiomas = (roteiro['idiomas'] as List<dynamic>).cast<String>();
                  final telas = (roteiro['telas'] as List<dynamic>).cast<String>();

                  for (final locale in idiomas) {
                    for (final tela in telas) {
                      final respTela = await cliente.post(
                        baseLocal.replace(
                          path: '/__captura__/tela-pronta',
                          queryParameters: <String, String>{
                            'locale': locale,
                            'tela': tela,
                          },
                        ),
                        headers: <String, String>{'X-Captura-Token': token},
                      );
                      expect(respTela.statusCode, equals(200));
                    }
                  }

                  final respFim = await cliente.post(
                    baseLocal.replace(path: '/__captura__/concluido'),
                    headers: <String, String>{
                      'X-Captura-Token': token,
                      'Content-Type': 'application/json',
                    },
                    body: jsonEncode(<String, Object>{'sucesso': true}),
                  );
                  expect(respFim.statusCode, equals(200));
                } finally {
                  cliente.close();
                }
              });
            }

            return ResultadoComandoCaptura(
              exitCode: 0,
              stdoutBytes: Uint8List(0),
              stderr: '',
            );
          },
          timeoutSessao: const Duration(seconds: 15),
        );

        final resultado = await orquestrador.executarAndroid(
          arquivoApkCaptura: apkFicticio,
          dirMetadados: dirMetadadosReal,
          dirFixtureCroqui: dirFixture,
          dirSaidaBrutos: dirBrutos,
          pacote: 'app.escalada.croquis',
        );

        expect(resultado.totalCapturados, equals(45));
        for (final idioma in catalogoIdiomasOficiaisAresta) {
          final dirIdioma = Directory('${dirBrutos.path}/${idioma.codigoBcp47}');
          expect(dirIdioma.existsSync(), isTrue);
          expect(dirIdioma.listSync().whereType<File>().length, equals(5));
        }
        expect(
          comandosRecebidos.where((c) => c.startsWith('adb exec-out screencap -p')).length,
          equals(45),
        );
        expect(
          comandosRecebidos.any((c) => c.contains('adb uninstall app.escalada.croquis')),
          isTrue,
        );
      },
    );

    test(
      'falha em Fail-Fast quando sessão conclui com menos de 45 capturas ou quando screencap retorna bytes inválidos',
      () async {
        final dirFixture = _criarFixtureCroquiRealTraduzido(dirTemp);
        final dirBrutos = Directory('${dirTemp.path}/brutos_incompletos');
        final apkFicticio = File('${dirTemp.path}/app-captura.apk')
          ..writeAsBytesSync(<int>[0x50, 0x4B, 0x03, 0x04]);

        final orquestrador = OrquestradorCapturaScreenshots(
          executorComando: (String executavel, List<String> args) async {
            if (executavel == 'adb' && args.contains('am') && args.contains('start')) {
              final uriEmulador = Uri.parse(args[args.indexOf('smoke_server') + 1]);
              final token = args[args.indexOf('smoke_token') + 1];
              final baseLocal = uriEmulador.replace(host: '127.0.0.1');
              Future<void>(() async {
                final cliente = http.Client();
                try {
                  await cliente.post(
                    baseLocal.replace(path: '/__captura__/concluido'),
                    headers: <String, String>{
                      'X-Captura-Token': token,
                      'Content-Type': 'application/json',
                    },
                    body: jsonEncode(<String, Object>{'sucesso': true}),
                  );
                } finally {
                  cliente.close();
                }
              });
            }
            return ResultadoComandoCaptura(
              exitCode: 0,
              stdoutBytes: Uint8List(0),
              stderr: '',
            );
          },
          timeoutSessao: const Duration(seconds: 10),
        );

        await expectLater(
          () => orquestrador.executarAndroid(
            arquivoApkCaptura: apkFicticio,
            dirMetadados: dirMetadadosReal,
            dirFixtureCroqui: dirFixture,
            dirSaidaBrutos: dirBrutos,
            pacote: 'app.escalada.croquis',
          ),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('45'),
            ),
          ),
        );
      },
    );

    test(
      'baixarFixtureCroquiReal baixa compilado, imagens .webp, 8 traduções e thumbnails globais do índice validando SHA-256 e rejeita artefato adulterado',
      () async {
        const slug = 'br_mg_igarape_pedra_grande';
        const slugVizinho = 'br_mg_pedro_leopoldo_gruta_do_bau';
        final bytesWebp = Uint8List.fromList(<int>[0x52, 0x49, 0x46, 0x46, 1, 2, 3, 4]);
        final bytesThumb1 = Uint8List.fromList(<int>[0x52, 0x49, 0x46, 0x46, 5, 6, 7, 8]);
        final bytesThumb2 = Uint8List.fromList(<int>[0x52, 0x49, 0x46, 0x46, 9, 10, 11, 12]);
        final arquivos = <String, Uint8List>{
          '$slug/imagens/parede.webp': bytesWebp,
          'thumbnails/$slug.webp': bytesThumb1,
          'thumbnails/$slugVizinho.webp': bytesThumb2,
        };
        final croqui = Croqui()
          ..id = slug
          ..nome = 'Pedra Grande'
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'imagens/parede.webp'
              ..checksumSha256 = sha256.convert(bytesWebp).toString(),
          );
        for (final idioma in catalogoIdiomasOficiaisAresta) {
          if (idioma.codigoBase == 'pt') continue;
          final bytesTrad = Uint8List.fromList(<int>[0x0A, 0x02, ...idioma.codigoBase.codeUnits]);
          final rel = 'traducoes/${idioma.codigoBase}.binarypb';
          arquivos['$slug/$rel'] = bytesTrad;
          croqui.arquivosExternos.add(
            ArquivoExterno()
              ..caminho = rel
              ..checksumSha256 = sha256.convert(bytesTrad).toString(),
          );
        }
        final bytesCompilado = Uint8List.fromList(croqui.writeToBuffer());
        final indice = Indice()
          ..croquis.addAll(<ResumoCroqui>[
            ResumoCroqui()
              ..id = slug
              ..caminhoRelativo = '$slug/compilado.binarypb'
              ..checksumSha256Croqui = sha256.convert(bytesCompilado).toString()
              ..checksumSha256Thumbnail = sha256.convert(bytesThumb1).toString(),
            ResumoCroqui()
              ..id = slugVizinho
              ..caminhoRelativo = '$slugVizinho/compilado.binarypb'
              ..checksumSha256Thumbnail = sha256.convert(bytesThumb2).toString(),
          ]);
        arquivos['indice.binarypb'] = Uint8List.fromList(indice.writeToBuffer());
        arquivos['$slug/compilado.binarypb'] = bytesCompilado;

        var adulterarImagem = false;
        var adulterarThumb = false;
        final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => servidor.close(force: true));
        servidor.listen((HttpRequest req) async {
          await req.drain<void>();
          final rel = req.uri.path.replaceFirst(RegExp(r'^/+'), '');
          final payload = arquivos[rel];
          if (payload == null) {
            req.response.statusCode = HttpStatus.notFound;
            await req.response.close();
            return;
          }
          req.response.statusCode = HttpStatus.ok;
          final adulterado = (adulterarImagem && rel.endsWith('parede.webp')) ||
              (adulterarThumb && rel == 'thumbnails/$slugVizinho.webp');
          req.response.add(
            adulterado ? Uint8List.fromList(<int>[9, 9, 9]) : payload,
          );
          await req.response.close();
        });

        final dirOk = Directory('${dirTemp.path}/fixture_baixada_ok');
        final totalExternos = await baixarFixtureCroquiReal(
          uriBaseServing: Uri.parse('http://127.0.0.1:${servidor.port}'),
          croquiSlug: slug,
          dirSaida: dirOk,
        );
        expect(totalExternos, equals(11)); // 1 .webp + 8 traducoes/*.binarypb + 2 thumbnails/*.webp
        expect(
          File('${dirOk.path}/$slug/imagens/parede.webp').existsSync(),
          isTrue,
        );
        expect(
          File('${dirOk.path}/thumbnails/$slug.webp').existsSync(),
          isTrue,
        );
        expect(
          File('${dirOk.path}/thumbnails/$slugVizinho.webp').existsSync(),
          isTrue,
        );

        // Artefato adulterado deve falhar em Fail-Fast na conferência SHA-256.
        adulterarImagem = true;
        final dirAdulterado = Directory('${dirTemp.path}/fixture_adulterada');
        await expectLater(
          () => baixarFixtureCroquiReal(
            uriBaseServing: Uri.parse('http://127.0.0.1:${servidor.port}'),
            croquiSlug: slug,
            dirSaida: dirAdulterado,
          ),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('SHA-256'),
            ),
          ),
        );

        // Thumbnail global adulterada também deve falhar em Fail-Fast na conferência SHA-256.
        adulterarImagem = false;
        adulterarThumb = true;
        await expectLater(
          () => baixarFixtureCroquiReal(
            uriBaseServing: Uri.parse('http://127.0.0.1:${servidor.port}'),
            croquiSlug: slug,
            dirSaida: Directory('${dirTemp.path}/fixture_thumb_adulterada'),
          ),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('SHA-256'),
            ),
          ),
        );
      },
    );

    test(
      'orquestrador_captura_screenshots.dart compila na Dart VM pura sem importar dart:ui ou package:flutter',
      () async {
        final saidaDill = '${dirTemp.path}/orq_captura.dill';
        final res = await Process.run(
          'dart',
          <String>[
            'compile',
            'kernel',
            'tool/release_tools/orquestrador_captura_screenshots.dart',
            '-o',
            saidaDill,
          ],
          runInShell: Platform.isWindows,
        );
        expect(
          res.exitCode,
          equals(0),
          reason: 'STDOUT:\n${res.stdout}\nSTDERR:\n${res.stderr}',
        );
      },
    );
  });
}
