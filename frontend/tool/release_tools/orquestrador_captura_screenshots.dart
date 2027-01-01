// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/idiomas_oficiais.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:http/http.dart' as http;

import 'validador_lojas_e_release_notes.dart';

/// Assinatura PNG de 8 bytes exigida para validar capturas de framebuffer.
const List<int> assinaturaPngOficial = <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
];

/// Resultado binário de um comando externo (`adb`) executado pelo orquestrador.
class ResultadoComandoCaptura {
  final int exitCode;
  final Uint8List stdoutBytes;
  final String stderr;

  const ResultadoComandoCaptura({
    required this.exitCode,
    required this.stdoutBytes,
    required this.stderr,
  });
}

/// Função injetável para executar comandos `adb` no host do runner CI.
typedef ExecutorComandoCaptura = Future<ResultadoComandoCaptura> Function(
  String executavel,
  List<String> argumentos,
);

/// Resumo determinístico da sessão de captura concluída no emulador Android KVM.
class ResultadoCapturaScreenshots {
  final int totalCapturados;

  const ResultadoCapturaScreenshots({required this.totalCapturados});
}

/// Verifica se [bytes] possui cabeçalho PNG válido e dimensões IHDR positivas.
bool ehPngValido(Uint8List bytes) {
  if (bytes.length < 24) return false;
  for (var i = 0; i < assinaturaPngOficial.length; i++) {
    if (bytes[i] != assinaturaPngOficial[i]) return false;
  }
  final data = ByteData.sublistView(bytes, 16, 24);
  final largura = data.getUint32(0, Endian.big);
  final altura = data.getUint32(4, Endian.big);
  return largura > 0 && altura > 0;
}

/// Extrai o diretório base relativo do [croquiSlug] a partir de `indice.binarypb`
/// (ex.: `br_mg_igarape_pedra_grande/compilado.binarypb` -> `br_mg_igarape_pedra_grande`).
String resolverDiretorioBaseCroquiNoIndice(
  Indice indice, {
  required String croquiSlug,
}) {
  final resumo = indice.croquis.firstWhere(
    (c) => c.id == croquiSlug,
    orElse: () => throw StateError(
      'Croqui "$croquiSlug" não encontrado em indice.binarypb.',
    ),
  );
  final rel = resumo.caminhoRelativo.replaceFirst(RegExp(r'^/+'), '');
  if (rel.isEmpty) return croquiSlug;
  final idxBarra = rel.lastIndexOf('/');
  return idxBarra > 0 ? rel.substring(0, idxBarra) : croquiSlug;
}

/// Valida que [dirFixtureCroqui] contém `indice.binarypb`, o `compilado.binarypb` no caminho
/// exato declarado pelo índice e os 8 pacotes `traducoes/<codigoBase>.binarypb` de
/// [catalogoIdiomasOficiaisAresta].
void validarDiretorioFixtureCroqui(
  Directory dirFixtureCroqui, {
  required String croquiSlug,
}) {
  if (!dirFixtureCroqui.existsSync()) {
    throw StateError(
      'Diretório da fixture de croqui real não encontrado: ${dirFixtureCroqui.path}',
    );
  }
  final arqIndice = File('${dirFixtureCroqui.path}/indice.binarypb');
  if (!arqIndice.existsSync()) {
    throw StateError('indice.binarypb ausente em ${dirFixtureCroqui.path}');
  }
  final indice = Indice.fromBuffer(arqIndice.readAsBytesSync());
  final dirBaseCroqui = resolverDiretorioBaseCroquiNoIndice(
    indice,
    croquiSlug: croquiSlug,
  );
  final arqCroqui = File(
    '${dirFixtureCroqui.path}/$dirBaseCroqui/compilado.binarypb',
  );
  if (!arqCroqui.existsSync()) {
    throw StateError(
      'compilado.binarypb ausente para o croqui "$croquiSlug" em ${arqCroqui.path}',
    );
  }
  for (final idioma in catalogoIdiomasOficiaisAresta) {
    if (idioma.codigoBase == 'pt') continue;
    final arqTrad = File(
      '${dirFixtureCroqui.path}/$dirBaseCroqui/traducoes/${idioma.codigoBase}.binarypb',
    );
    if (!arqTrad.existsSync()) {
      throw StateError(
        'Pacote de tradução obrigatório ausente na fixture real: '
        '$dirBaseCroqui/traducoes/${idioma.codigoBase}.binarypb',
      );
    }
  }
}

/// Baixa da origem [uriBaseServing] (ex.: `https://serving.arestaclimb.com/v4`) o `indice.binarypb`,
/// o `compilado.binarypb` do [croquiSlug] (no caminho relativo exato declarado no índice) e todos
/// os seus `arquivos_externos` (imagens `.webp` e pacotes `traducoes/<idioma>.binarypb`),
/// validando o SHA-256 de cada artefato em Fail-Fast.
Future<int> baixarFixtureCroquiReal({
  required Uri uriBaseServing,
  required String croquiSlug,
  required Directory dirSaida,
  http.Client? clienteHttp,
}) async {
  final cliente = clienteHttp ?? http.Client();
  final fecharCliente = clienteHttp == null;
  final baseLimpa = uriBaseServing.toString().replaceAll(RegExp(r'/+$'), '');

  Future<Uint8List> buscarBytes(String caminhoRelativo) async {
    final uri = Uri.parse('$baseLimpa/$caminhoRelativo');
    final resp = await cliente.get(uri);
    if (resp.statusCode != 200) {
      throw StateError(
        'Falha HTTP ${resp.statusCode} ao baixar artefato real "$caminhoRelativo" de $uri.',
      );
    }
    return resp.bodyBytes;
  }

  void verificarSha256(String nome, Uint8List bytes, String shaEsperado) {
    if (shaEsperado.trim().isEmpty) return;
    final calculado = sha256.convert(bytes).toString();
    if (calculado.toLowerCase() != shaEsperado.trim().toLowerCase()) {
      throw StateError(
        'Divergência SHA-256 em "$nome": esperado $shaEsperado, obtido $calculado.',
      );
    }
  }

  try {
    dirSaida.createSync(recursive: true);

    final bytesIndice = await buscarBytes('indice.binarypb');
    final indice = Indice.fromBuffer(bytesIndice);
    final resumo = indice.croquis.firstWhere(
      (c) => c.id == croquiSlug,
      orElse: () => throw StateError(
        'Croqui "$croquiSlug" não encontrado em $baseLimpa/indice.binarypb.',
      ),
    );
    final dirBaseCroqui = resolverDiretorioBaseCroquiNoIndice(
      indice,
      croquiSlug: croquiSlug,
    );
    File('${dirSaida.path}/indice.binarypb').writeAsBytesSync(bytesIndice);

    final caminhoCompilado = resumo.caminhoRelativo.isNotEmpty
        ? resumo.caminhoRelativo.replaceFirst(RegExp(r'^/+'), '')
        : '$dirBaseCroqui/compilado.binarypb';
    final bytesCompilado = await buscarBytes(caminhoCompilado);
    verificarSha256(caminhoCompilado, bytesCompilado, resumo.checksumSha256Croqui);

    final arqCompilado = File('${dirSaida.path}/$caminhoCompilado');
    arqCompilado.parent.createSync(recursive: true);
    arqCompilado.writeAsBytesSync(bytesCompilado);

    final croqui = Croqui.fromBuffer(bytesCompilado);
    var totalExternos = 0;
    for (final externo in croqui.arquivosExternos) {
      final rel = externo.caminho.replaceFirst(RegExp(r'^/+'), '');
      if (rel.isEmpty || rel.contains('..') || rel.contains('\\')) {
        throw StateError('Caminho externo inválido em arquivos_externos: "$rel".');
      }
      final caminhoRemoto = '$dirBaseCroqui/$rel';
      final bytesArq = await buscarBytes(caminhoRemoto);
      verificarSha256(caminhoRemoto, bytesArq, externo.checksumSha256);

      final destino = File('${dirSaida.path}/$caminhoRemoto');
      destino.parent.createSync(recursive: true);
      destino.writeAsBytesSync(bytesArq);
      totalExternos++;
    }

    // Baixa também as thumbnails globais de capa listadas em indice.binarypb
    // para popular os cartões de Home e Explorar 100% offline no emulador.
    for (final item in indice.croquis) {
      final shaThumb = item.checksumSha256Thumbnail.trim();
      if (shaThumb.isEmpty || item.id.isEmpty) continue;
      final caminhoThumb = 'thumbnails/${item.id}.webp';
      final bytesThumb = await buscarBytes(caminhoThumb);
      verificarSha256(caminhoThumb, bytesThumb, shaThumb);

      final destinoThumb = File('${dirSaida.path}/$caminhoThumb');
      destinoThumb.parent.createSync(recursive: true);
      destinoThumb.writeAsBytesSync(bytesThumb);
      totalExternos++;
    }

    validarDiretorioFixtureCroqui(dirSaida, croquiSlug: croquiSlug);
    return totalExternos;
  } finally {
    if (fecharCliente) {
      cliente.close();
    }
  }
}

/// Orquestra no host Linux a captura real dos 45 screenshots (9 idiomas x 5 telas)
/// rodando o APK descartável no Android Emulator KVM e extraindo os PNGs diretamente
/// via `adb exec-out screencap -p` (incluindo GPU/SurfaceView/GoogleMap) sem limitações da sandbox.
class OrquestradorCapturaScreenshots {
  final ExecutorComandoCaptura _executor;
  final Duration timeoutSessao;

  OrquestradorCapturaScreenshots({
    ExecutorComandoCaptura? executorComando,
    this.timeoutSessao = const Duration(minutes: 10),
  }) : _executor = executorComando ?? _executarComandoPadrao;

  static Future<ResultadoComandoCaptura> _executarComandoPadrao(
    String executavel,
    List<String> argumentos,
  ) async {
    final res = await Process.run(
      executavel,
      argumentos,
      stdoutEncoding: null,
      stderrEncoding: utf8,
    );
    final rawOut = res.stdout;
    final bytes = rawOut is Uint8List
        ? rawOut
        : (rawOut is List<int> ? Uint8List.fromList(rawOut) : Uint8List(0));
    return ResultadoComandoCaptura(
      exitCode: res.exitCode,
      stdoutBytes: bytes,
      stderr: res.stderr?.toString() ?? '',
    );
  }

  static String _gerarTokenEfemero() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<ResultadoComandoCaptura> _exigirSucesso(
    String executavel,
    List<String> argumentos,
  ) async {
    final res = await _executor(executavel, argumentos);
    if (res.exitCode != 0) {
      throw StateError(
        'Comando falhou (${res.exitCode}): $executavel ${argumentos.join(' ')}\n'
        'STDERR: ${res.stderr}',
      );
    }
    return res;
  }

  /// Executa o ciclo completo no Android Emulator:
  /// 1. Valida `lojas/metadados` e a fixture real traduzida do croqui;
  /// 2. Sobe servidor HTTP loopback autenticado em `127.0.0.1` (`10.0.2.2` no guest);
  /// 3. Instala e inicia o APK descartável de captura;
  /// 4. Captura cada uma das 45 telas via `adb exec-out screencap -p` no host;
  /// 5. Confirma que todos os 45 PNGs válidos existem em [dirSaidaBrutos] e desinstala o APK.
  Future<ResultadoCapturaScreenshots> executarAndroid({
    required File arquivoApkCaptura,
    required Directory dirMetadados,
    required Directory dirFixtureCroqui,
    required Directory dirSaidaBrutos,
    required String pacote,
  }) async {
    if (!arquivoApkCaptura.existsSync()) {
      throw StateError(
        'APK de captura não encontrado: ${arquivoApkCaptura.path}',
      );
    }
    final validacao = validarFichasLojas(dirMetadados);
    if (!validacao.valido || validacao.roteiro == null) {
      throw StateError(
        'Metadados inválidos antes da captura:\n${validacao.erros.join('\n')}',
      );
    }
    final roteiro = validacao.roteiro!;
    final croquiSlug = roteiro.croquiReferencia!;
    validarDiretorioFixtureCroqui(dirFixtureCroqui, croquiSlug: croquiSlug);

    final idiomasPermitidos = <String>{
      for (final i in catalogoIdiomasOficiaisAresta) i.codigoBcp47,
    };
    final telasPermitidas = <String>{
      for (final t in roteiro.telas) t.id,
    };
    final totalEsperado = idiomasPermitidos.length * telasPermitidas.length;

    dirSaidaBrutos.createSync(recursive: true);
    final token = _gerarTokenEfemero();
    final capturados = <String, String>{};
    final completerFim = Completer<Map<String, dynamic>>();

    final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final uriEmulador = Uri(
      scheme: 'http',
      host: '10.0.2.2',
      port: servidor.port,
    );

    servidor.listen((HttpRequest req) async {
      final caminho = req.uri.path;
      try {
        if (caminho.startsWith('/__captura__/')) {
          final tokenRecebido = req.headers.value('X-Captura-Token')?.trim();
          if (tokenRecebido != token) {
            await req.drain<void>();
            req.response.statusCode = HttpStatus.unauthorized;
            req.response.write('Token inválido');
            await req.response.close();
            return;
          }

          if (req.method == 'GET' && caminho == '/__captura__/roteiro.json') {
            await req.drain<void>();
            req.response.statusCode = HttpStatus.ok;
            req.response.headers.contentType = ContentType.json;
            req.response.write(
              jsonEncode(<String, Object>{
                'croqui_referencia': croquiSlug,
                'idiomas': <String>[
                  for (final i in catalogoIdiomasOficiaisAresta) i.codigoBcp47,
                ],
                'telas': <String>[for (final t in roteiro.telas) t.id],
              }),
            );
            await req.response.close();
            return;
          }

          if (req.method == 'POST' && caminho == '/__captura__/tela-pronta') {
            await req.drain<void>();
            final locale = req.uri.queryParameters['locale'] ?? '';
            final tela = req.uri.queryParameters['tela'] ?? '';
            if (!idiomasPermitidos.contains(locale) ||
                !telasPermitidas.contains(tela)) {
              req.response.statusCode = HttpStatus.badRequest;
              req.response.write('Locale ou tela inválidos: $locale / $tela');
              await req.response.close();
              return;
            }

            final captura = await _exigirSucesso('adb', const <String>[
              'exec-out',
              'screencap',
              '-p',
            ]);
            if (!ehPngValido(captura.stdoutBytes)) {
              throw StateError(
                'adb exec-out screencap -p retornou PNG inválido para $locale/$tela '
                '(${captura.stdoutBytes.length} bytes).',
              );
            }

            final dirLocale = Directory('${dirSaidaBrutos.path}/$locale')
              ..createSync(recursive: true);
            final arquivoDestino = File('${dirLocale.path}/$tela.png');
            arquivoDestino.writeAsBytesSync(captura.stdoutBytes);
            capturados['$locale/$tela'] = arquivoDestino.path;

            req.response.statusCode = HttpStatus.ok;
            req.response.headers.contentType = ContentType.json;
            req.response.write(
              jsonEncode(<String, Object>{
                'capturado': true,
                'total': capturados.length,
              }),
            );
            await req.response.close();
            return;
          }

          if (req.method == 'POST' && caminho == '/__captura__/concluido') {
            final corpoStr = await utf8.decoder.bind(req).join();
            final payload = corpoStr.trim().isEmpty
                ? <String, dynamic>{'sucesso': true}
                : (jsonDecode(corpoStr) as Map<String, dynamic>);
            req.response.statusCode = HttpStatus.ok;
            req.response.headers.contentType = ContentType.json;
            req.response.write(jsonEncode(<String, Object>{'recebido': true}));
            await req.response.close();
            if (!completerFim.isCompleted) {
              completerFim.complete(payload);
            }
            return;
          }
        }

        // Servir arquivos reais da fixture de croqui traduzido (bloqueando path traversal).
        await req.drain<void>();
        final relativo = caminho.replaceFirst(RegExp(r'^/+'), '');
        if (relativo.isEmpty ||
            relativo.contains('..') ||
            relativo.contains('\\')) {
          req.response.statusCode = HttpStatus.forbidden;
          await req.response.close();
          return;
        }
        final arqFixture = File('${dirFixtureCroqui.path}/$relativo');
        if (!arqFixture.existsSync()) {
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
          return;
        }
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.contentType = ContentType.binary;
        req.response.add(arqFixture.readAsBytesSync());
        await req.response.close();
      } catch (e) {
        if (!completerFim.isCompleted) {
          completerFim.completeError(e);
        }
        req.response.statusCode = HttpStatus.internalServerError;
        req.response.write('Erro interno na captura: $e');
        await req.response.close();
      }
    });

    try {
      await _executor('adb', <String>['uninstall', pacote]);
      await _exigirSucesso('adb', <String>[
        'install',
        '-r',
        '-g',
        arquivoApkCaptura.path,
      ]);
      await _exigirSucesso('adb', <String>[
        'shell',
        'am',
        'start',
        '-W',
        '-n',
        '$pacote/.MainActivity',
        '--es',
        'smoke_server',
        uriEmulador.toString(),
        '--es',
        'smoke_token',
        token,
      ]);

      final payloadFinal = await completerFim.future.timeout(timeoutSessao);
      if (payloadFinal['sucesso'] != true) {
        throw StateError(
          'Sessão de captura encerrada com falha no aplicativo: '
          '${payloadFinal['erro'] ?? payloadFinal}',
        );
      }
      if (capturados.length != totalEsperado) {
        throw StateError(
          'Sessão de captura incompleta: esperado $totalEsperado PNGs '
          '(9 idiomas x 5 telas), capturados ${capturados.length}.',
        );
      }

      return ResultadoCapturaScreenshots(totalCapturados: capturados.length);
    } finally {
      await _executor('adb', <String>['uninstall', pacote]);
      await servidor.close(force: true);
    }
  }
}

String? _lerArg(List<String> args, String flag) {
  final idx = args.indexOf(flag);
  if (idx < 0 || idx + 1 >= args.length) return null;
  return args[idx + 1];
}

/// Ponto de entrada CLI testável do orquestrador de captura em emulador KVM.
Future<int> executarCliCapturaScreenshots(
  List<String> args, {
  ExecutorComandoCaptura? executorComando,
  StringSink? saida,
  StringSink? erro,
}) async {
  final out = saida ?? stdout;
  final err = erro ?? stderr;

  if (args.isNotEmpty && args.first == 'baixar-fixture') {
    final croqui = _lerArg(args, '--croqui');
    final urlBase =
        _lerArg(args, '--url-base') ?? 'https://serving.arestaclimb.com/v4';
    final dirSaida = _lerArg(args, '--dir-saida');
    if (croqui == null || dirSaida == null) {
      err.writeln(
        'Uso: orquestrador_captura_screenshots.dart baixar-fixture '
        '--croqui <slug> --dir-saida <dir> [--url-base <url>]',
      );
      return 2;
    }
    try {
      final total = await baixarFixtureCroquiReal(
        uriBaseServing: Uri.parse(urlBase),
        croquiSlug: croqui,
        dirSaida: Directory(dirSaida),
      );
      out.writeln(
        'Fixture real "$croqui" baixada e validada por SHA-256 ($total arquivos externos) em $dirSaida.',
      );
      return 0;
    } catch (e) {
      err.writeln('ERRO ao baixar fixture real: $e');
      return 1;
    }
  }

  final apk = _lerArg(args, '--apk-captura');
  final dirMetadados = _lerArg(args, '--dir-metadados');
  final dirFixture = _lerArg(args, '--dir-fixture-croqui');
  final dirSaida = _lerArg(args, '--dir-saida-brutos');
  final pacote = _lerArg(args, '--pacote') ?? 'app.escalada.croquis';

  if (apk == null ||
      dirMetadados == null ||
      dirFixture == null ||
      dirSaida == null) {
    err.writeln(
      'Uso: orquestrador_captura_screenshots.dart '
      '--apk-captura <apk> --dir-metadados <dir> '
      '--dir-fixture-croqui <dir> --dir-saida-brutos <dir> [--pacote <id>]',
    );
    return 2;
  }

  try {
    final orquestrador = OrquestradorCapturaScreenshots(
      executorComando: executorComando,
    );
    final res = await orquestrador.executarAndroid(
      arquivoApkCaptura: File(apk),
      dirMetadados: Directory(dirMetadados),
      dirFixtureCroqui: Directory(dirFixture),
      dirSaidaBrutos: Directory(dirSaida),
      pacote: pacote,
    );
    out.writeln(
      'Captura concluída com sucesso: ${res.totalCapturados} PNGs válidos gravados em $dirSaida.',
    );
    return 0;
  } catch (e) {
    err.writeln('ERRO na captura de screenshots: $e');
    return 1;
  }
}

Future<void> main(List<String> args) async {
  exitCode = await executarCliCapturaScreenshots(args);
}
