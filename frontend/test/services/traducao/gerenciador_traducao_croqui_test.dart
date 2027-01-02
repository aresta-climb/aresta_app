// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/traducao_croqui.pb.dart';
import 'package:frontend/services/dataset/sessao_online/gerenciador_sessao_online.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/servico_croqui_online.dart';
import 'package:frontend/services/traducao/gerenciador_traducao_croqui.dart';
import '../../fakes/app_logger_fake.dart';

void main() {
  PacoteTraducaoCroqui criarPacote(String idioma, String resumo) {
    final ent = TraducaoEntidade()..campos['resumo'] = resumo;
    return PacoteTraducaoCroqui(
      croquiUid: 'CrqGer00000001',
      idioma: idioma,
      idiomaOriginal: 'pt-BR',
      precomputados: PrecomputadosTraducaoCroqui(
        origemGeral: OrigemTraducaoPacote_Enum.TOTALMENTE_IA,
        totalCamposTraduzidos: 1,
      ),
    )..entidades['CrqGer00000001'] = ent;
  }

  group('GerenciadorTraducaoCroqui (Offline, Online, Reatividade e Sentry)', () {
    test(
      'carrega pacote offline em Isolate, alterna exibirOriginal sem I/O e recarrega ao trocar idioma global',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('ger_trad_off_');
        final idiomaNotifier = ValueNotifier<String>('en');
        final loggerAnterior = AppLogger.instance;
        final loggerFake = AppLoggerFake();
        AppLogger.instance = loggerFake;

        final bytesEn = Uint8List.fromList(criarPacote('en', 'English summary').writeToBuffer());
        final hashEn = sha256.convert(bytesEn).toString();
        final bytesJa = Uint8List.fromList(criarPacote('ja', '日本語の要約').writeToBuffer());
        final hashJa = sha256.convert(bytesJa).toString();

        final pastaTrad = Directory('${tempDir.path}/pico_off/traducoes')
          ..createSync(recursive: true);
        File('${pastaTrad.path}/en.binarypb').writeAsBytesSync(bytesEn);
        File('${pastaTrad.path}/ja.binarypb').writeAsBytesSync(bytesJa);

        final croqui = Croqui(
          id: 'pico_off',
          uid: 'CrqGer00000001',
          idiomaOriginal: 'pt-BR',
          precomputados: PrecomputadosCroqui(
            idiomasTraducaoDisponiveis: ['en', 'ja'],
          ),
          arquivosExternos: [
            ArquivoExterno(caminho: 'traducoes/en.binarypb', checksumSha256: hashEn),
            ArquivoExterno(caminho: 'traducoes/ja.binarypb', checksumSha256: hashJa),
          ],
        );

        final ger = GerenciadorTraducaoCroqui(
          obterIdiomaAtivo: () => idiomaNotifier.value,
          notificadorIdioma: idiomaNotifier,
          resolverDiretorioOffline: (id) async => '${tempDir.path}/$id',
          resolverUrlDiretorioOnline: (_) => null,
        );

        try {
          final estadoEn = await ger.garantirCarregado('pico_off', croqui);
          expect(
            estadoEn.resolver('CrqGer00000001', 'resumo', 'Resumo PT').texto,
            'English summary',
          );

          // Chamada repetida atende cache em memória sem recarregar
          final estadoCache = await ger.garantirCarregado('pico_off', croqui);
          expect(identical(estadoCache, estadoEn), isTrue);

          // Toggle exibirOriginal alterna sincronamente para o original
          ger.alternarExibirOriginal('pico_off');
          expect(
            ger
                .obterEstado('pico_off', croqui: croqui)
                .resolver('CrqGer00000001', 'resumo', 'Resumo PT')
                .texto,
            'Resumo PT',
          );

          // Troca de idioma global recarrega automaticamente em ja
          idiomaNotifier.value = 'ja';
          await pumpEventQueue(times: 40);
          for (var i = 0;
              i < 30 &&
                  ger
                          .obterEstado('pico_off', croqui: croqui)
                          .resolver('CrqGer00000001', 'resumo', 'Resumo PT')
                          .texto !=
                      '日本語の要約';
              i++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          expect(
            ger
                .obterEstado('pico_off', croqui: croqui)
                .resolver('CrqGer00000001', 'resumo', 'Resumo PT')
                .texto,
            '日本語の要約',
          );

          // Voltar para idioma original (pt-BR) limpa tradução sem erro
          idiomaNotifier.value = 'pt-BR';
          await pumpEventQueue(times: 40);
          expect(
            ger
                .obterEstado('pico_off', croqui: croqui)
                .resolvedor
                .mesmoIdiomaOriginal,
            isTrue,
          );
          expect(loggerFake.recordedErrors, isEmpty);
        } finally {
          ger.dispose();
          idiomaNotifier.dispose();
          AppLogger.instance = loggerAnterior;
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        }
      },
    );

    test(
      'reporta ao Sentry via AppLogger em SHA-256 divergente ou Protobuf corrompido mantendo fallback ao original',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('ger_trad_err_');
        final loggerAnterior = AppLogger.instance;
        final loggerFake = AppLoggerFake();
        AppLogger.instance = loggerFake;

        final pastaTrad = Directory('${tempDir.path}/pico_err/traducoes')
          ..createSync(recursive: true);
        final bytesCorrompidos = Uint8List.fromList([255, 255, 255, 255]);
        final hashCorrompidos = sha256.convert(bytesCorrompidos).toString();
        File('${pastaTrad.path}/fr.binarypb').writeAsBytesSync(bytesCorrompidos);
        File('${pastaTrad.path}/de.binarypb').writeAsBytesSync([1, 2, 3]);

        final croqui = Croqui(
          id: 'pico_err',
          uid: 'CrqGer00000001',
          idiomaOriginal: 'pt-BR',
          precomputados: PrecomputadosCroqui(
            idiomasTraducaoDisponiveis: ['fr', 'de'],
          ),
          arquivosExternos: [
            ArquivoExterno(
              caminho: 'traducoes/fr.binarypb',
              checksumSha256: hashCorrompidos,
            ),
            ArquivoExterno(
              caminho: 'traducoes/de.binarypb',
              checksumSha256: 'hash_divergente_de',
            ),
          ],
        );

        var idioma = 'fr';
        final ger = GerenciadorTraducaoCroqui(
          obterIdiomaAtivo: () => idioma,
          resolverDiretorioOffline: (id) async => '${tempDir.path}/$id',
          resolverUrlDiretorioOnline: (_) => null,
        );

        try {
          // 1. Protobuf corrompido (SHA-256 válido mas bytes inválidos)
          final estFr = await ger.garantirCarregado('pico_err', croqui);
          expect(estFr.resolvedor.possuiTraducoes, isFalse);
          expect(loggerFake.recordedErrors.length, 1);

          // 2. SHA-256 divergente em disco
          idioma = 'de';
          final estDe = await ger.garantirCarregado('pico_err', croqui);
          expect(estDe.resolvedor.possuiTraducoes, isFalse);
          expect(loggerFake.recordedErrors.length, 2);

          // 3. Caminho com barra inicial e arquivo ausente retorna sem tradução graciosamente
          final croquiAusente = Croqui(
            id: 'pico_err',
            uid: 'CrqGerErr00001',
            idiomaOriginal: 'pt-BR',
            precomputados: PrecomputadosCroqui(
              idiomasTraducaoDisponiveis: ['fr', 'de', 'it'],
            ),
            arquivosExternos: [
              ...croqui.arquivosExternos,
              ArquivoExterno(
                caminho: '/traducoes/it.binarypb',
                checksumSha256: 'hash_it',
              ),
            ],
          );
          idioma = 'it';
          final estIt = await ger.garantirCarregado('pico_err', croquiAusente);
          expect(estIt.resolvedor.possuiTraducoes, isFalse);

          // 4. Recargas concorrentes descartam respostas antigas sem sobrescrever estado
          final gerCorrida = GerenciadorTraducaoCroqui(
            obterIdiomaAtivo: () => 'fr',
            resolverDiretorioOffline: (id) async {
              await Future<void>.delayed(const Duration(milliseconds: 25));
              return '${tempDir.path}/$id';
            },
            resolverUrlDiretorioOnline: (_) => null,
          );
          final primeiraChamada = gerCorrida.garantirCarregado('pico_err', croqui);
          final segundaChamada = gerCorrida.garantirCarregado(
            'pico_err',
            croqui,
            forcarRecarga: true,
          );
          await Future.wait([primeiraChamada, segundaChamada]);
          final chamadaAposDispose = gerCorrida.garantirCarregado(
            'pico_err',
            croqui,
            forcarRecarga: true,
          );
          gerCorrida.dispose();
          await chamadaAposDispose;

          // 5. Descarte durante desserialização em Isolate (pós-leitura)
          final bytesValidos = Uint8List.fromList(
            criarPacote('es', 'Resumen ES').writeToBuffer(),
          );
          final hashEs = sha256.convert(bytesValidos).toString();
          await File('${tempDir.path}/pico_err/traducoes/es.binarypb')
              .writeAsBytes(bytesValidos);
          final croquiEs = Croqui(
            id: 'pico_es',
            uid: 'CrqGer00000001',
            idiomaOriginal: 'pt-BR',
            precomputados: PrecomputadosCroqui(
              idiomasTraducaoDisponiveis: ['es'],
            ),
            arquivosExternos: [
              ArquivoExterno(
                caminho: 'traducoes/es.binarypb',
                checksumSha256: hashEs,
              ),
            ],
          );
          final gerPosLeitura = GerenciadorTraducaoCroqui(
            obterIdiomaAtivo: () => 'es',
            resolverDiretorioOffline: (_) async => '${tempDir.path}/pico_err',
            resolverUrlDiretorioOnline: (_) => null,
          );
          final futuraEs = gerPosLeitura.garantirCarregado('pico_es', croquiEs);
          await Future<void>.delayed(const Duration(milliseconds: 2));
          gerPosLeitura.limparTudo();
          await futuraEs;
          gerPosLeitura.dispose();

          // 6. invalidarPico e limparTudo funcionam sem erro
          ger.invalidarPico('pico_err');
          await Future<void>.delayed(const Duration(milliseconds: 50));
          ger.limparTudo();
          expect(ger.obterEstado('pico_err').resolvedor.possuiTraducoes, isFalse);
        } finally {
          ger.dispose();
          AppLogger.instance = loggerAnterior;
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        }
      },
    );

    test(
      'baixa tradução sob demanda via ServicoCroquiOnline quando croqui está em sessão online',
      () async {
        final httpAnterior = HttpOverrides.current;
        HttpOverrides.global = null;
        final cacheDir = await Directory.systemTemp.createTemp('ger_trad_onl_');
        final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final bytesAr = Uint8List.fromList(criarPacote('ar', 'ملخص عربي').writeToBuffer());
        final hashAr = sha256.convert(bytesAr).toString();

        servidor.listen((req) async {
          if (req.uri.path == '/picos/pico_onl/traducoes/ar.binarypb') {
            req.response.statusCode = 200;
            req.response.add(bytesAr);
          } else {
            req.response.statusCode = 404;
          }
          await req.response.close();
        });

        final httpClient = http.Client();
        final servicoOnline = ServicoCroquiOnline(
          client: ClienteHttpAresta.paraTestes(httpClient),
          sessaoOnline: GerenciadorSessaoOnline(),
          caminhoCacheVolatil: cacheDir.path,
          timeoutsTentativas: const [Duration(seconds: 2)],
          intervaloEntreTentativas: Duration.zero,
        );
        final croqui = Croqui(
          id: 'pico_onl',
          uid: 'CrqGer00000001',
          idiomaOriginal: 'pt-BR',
          precomputados: PrecomputadosCroqui(
            idiomasTraducaoDisponiveis: ['ar'],
          ),
          arquivosExternos: [
            ArquivoExterno(caminho: 'traducoes/ar.binarypb', checksumSha256: hashAr),
          ],
        );

        final ger = GerenciadorTraducaoCroqui(
          obterIdiomaAtivo: () => 'ar',
          resolverDiretorioOffline: (_) async => null,
          resolverUrlDiretorioOnline: (_) =>
              'http://${servidor.address.address}:${servidor.port}/picos/pico_onl',
          servicoCroquiOnline: servicoOnline,
        );

        try {
          final est = await ger.garantirCarregado('pico_onl', croqui);
          expect(
            est.resolver('CrqGer00000001', 'resumo', 'Resumo PT').texto,
            'ملخص عربي',
          );
        } finally {
          ger.dispose();
          servicoOnline.dispose();
          httpClient.close();
          await servidor.close(force: true);
          HttpOverrides.global = httpAnterior;
          if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
        }
      },
    );

    test(
      'removerCachePico limpa cache de forma passiva sem disparar HTTP ou Isolate e preserva ValueNotifier quando há listener ativo',
      () async {
        var chamadasOffline = 0;
        var chamadasOnline = 0;
        final idiomaNotifier = ValueNotifier<String>('en');
        addTearDown(idiomaNotifier.dispose);

        final croquiA = Croqui(
          id: 'pico_a',
          uid: 'CrqGer00000001',
          idiomaOriginal: 'pt-BR',
          precomputados: PrecomputadosCroqui(
            idiomasTraducaoDisponiveis: ['en', 'es'],
          ),
        );
        final croquiB = Croqui(
          id: 'pico_b',
          uid: 'CrqGer00000001',
          idiomaOriginal: 'pt-BR',
          precomputados: PrecomputadosCroqui(
            idiomasTraducaoDisponiveis: ['en', 'es'],
          ),
        );

        final ger = GerenciadorTraducaoCroqui(
          obterIdiomaAtivo: () => idiomaNotifier.value,
          notificadorIdioma: idiomaNotifier,
          resolverDiretorioOffline: (_) async {
            chamadasOffline++;
            return null;
          },
          resolverUrlDiretorioOnline: (_) {
            chamadasOnline++;
            return null;
          },
        );
        addTearDown(ger.dispose);

        // Registra ambos os picos; pico_a mantém um listener ativo (simulando página ancestral em cache)
        final listenableA = ger.obterNotificador('pico_a', croqui: croquiA);
        var notificacoesA = 0;
        void ouvinteA() => notificacoesA++;
        listenableA.addListener(ouvinteA);
        ger.obterNotificador('pico_b', croqui: croquiB);

        await ger.garantirCarregado('pico_a', croquiA);
        await ger.garantirCarregado('pico_b', croquiB);
        chamadasOffline = 0;
        chamadasOnline = 0;

        // Remove ambos passivamente: não deve disparar resolverDiretorioOffline nem resolverUrlDiretorioOnline
        ger.removerCachePico('pico_a');
        ger.removerCachePico('pico_b');
        ger.removerCachePico('pico_inexistente');
        await pumpEventQueue(times: 20);
        expect(chamadasOffline, equals(0));
        expect(chamadasOnline, equals(0));

        // Listener ativo em pico_a permanece seguro (não lançou ValueNotifier disposed)
        listenableA.removeListener(ouvinteA);
        expect(notificacoesA, greaterThanOrEqualTo(0));

        // Troca de idioma global subsequente não recarrega picos já removidos do cache
        idiomaNotifier.value = 'es';
        await pumpEventQueue(times: 20);
        expect(chamadasOffline, equals(0));
        expect(chamadasOnline, equals(0));
      },
    );
  });
}
