// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/view/view_models/subpaginas_pico_view_model.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SubpaginasPicoViewModel', () {
    late TelemetriaServiceFake mockTelemetria;
    String? textoCopiado;

    setUp(() {
      mockTelemetria = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetria;
      textoCopiado = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map<dynamic, dynamic>;
          textoCopiado = args['text'] as String?;
        }
        return null;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
      TelemetryService.resetForTesting();
    });

    test('projeta dados de Explorar Local, Comunidade e Regras e aciona abertura de links externos', () async {
      final linksAbertos = <String>[];
      final pico = Pico()
        ..nome = 'Serra do Cipó'
        ..descricao = 'Calcário clássico.'
        ..urlGoogleMaps = 'https://maps.app.goo.gl/cipo'
        ..nomeAssociacao = 'AMEC'
        ..urlFiliacaoAssociacao = ' https://amec.org.br/filiacao ';
      final croqui = Croqui(
        paginas: PaginasCroqui(
          regras: SecaoPaginas(
            conteudo: ArquivoMarkdown(conteudo: 'Regras gerais do Cipó'),
            subpaginas: [
              PaginaTexto(
                uid: 'r1',
                titulo: 'Porteiras',
                conteudo: ArquivoMarkdown(conteudo: 'Mantenha fechadas.'),
              ),
            ],
          ),
          explorar: SecaoPaginas(
            conteudo: ArquivoMarkdown(conteudo: 'Capa do Cipó'),
            subpaginas: [
              PaginaTexto(
                uid: 'e1',
                titulo: 'Como chegar',
                subtitulo: 'MG-010',
                conteudo: ArquivoMarkdown(conteudo: 'Pegue a MG-010.'),
              ),
            ],
          ),
          comunidade: SecaoPaginas(
            conteudo: ArquivoMarkdown(conteudo: 'Comunidade do Cipó'),
            subpaginas: [
              PaginaTexto(
                uid: 'c1',
                titulo: 'Pousadas',
                conteudo: ArquivoMarkdown(conteudo: 'Cardeal.'),
              ),
            ],
          ),
        ),
      );

      final vm = SubpaginasPicoViewModel(
        pico: pico,
        cragId: 'serra_cipo',
        croqui: croqui,
        aoAbrirLinkExterno: (url, servico, {required origem}) async {
          linksAbertos.add('$origem|$servico|$url');
        },
      );

      expect(vm.exibirConteudoBaseRegras, isTrue);
      expect(vm.conteudoBaseRegras, equals('Regras gerais do Cipó'));
      expect(vm.exibirConteudoBaseExplorar, isTrue);
      expect(vm.conteudoBaseExplorar, equals('Capa do Cipó'));
      expect(vm.exibirConteudoBaseComunidade, isTrue);
      expect(vm.conteudoBaseComunidade, equals('Comunidade do Cipó'));
      expect(vm.urlGoogleMaps, equals('https://maps.app.goo.gl/cipo'));
      expect(vm.paginasExplorar.single.titulo, equals('Como chegar'));
      expect(vm.paginasRegras.single.titulo, equals('Porteiras'));
      expect(vm.paginasComunidade.single.titulo, equals('Pousadas'));
      expect(vm.temDescricaoLocal, isTrue);
      expect(vm.exibirAssociacaoLocal, isTrue);

      await vm.abrirGoogleMaps();
      await vm.abrirAssociacaoLocal();

      expect(
        linksAbertos,
        equals([
          'explorar_local|Google Maps|https://maps.app.goo.gl/cipo',
          'comunidade_pico|AMEC|https://amec.org.br/filiacao',
        ]),
      );
    });

    test('ignora abertura quando Google Maps ou associação local não estão disponíveis', () async {
      final linksAbertos = <String>[];
      final vm = SubpaginasPicoViewModel(
        pico: Pico()..nome = 'Sem Links',
        cragId: 'sem_links',
        croqui: Croqui(),
        aoAbrirLinkExterno: (url, servico, {required origem}) async {
          linksAbertos.add('$origem|$servico|$url');
        },
      );

      expect(vm.exibirConteudoBaseRegras, isFalse);
      expect(vm.conteudoBaseRegras, isEmpty);
      expect(vm.exibirConteudoBaseExplorar, isFalse);
      expect(vm.conteudoBaseExplorar, isEmpty);
      expect(vm.exibirConteudoBaseComunidade, isFalse);
      expect(vm.conteudoBaseComunidade, isEmpty);
      expect(vm.urlGoogleMaps, isNull);
      expect(vm.temDescricaoLocal, isFalse);
      expect(vm.exibirAssociacaoLocal, isFalse);

      await vm.abrirGoogleMaps();
      await vm.abrirAssociacaoLocal();
      expect(linksAbertos, isEmpty);
    });

    test('executa comandos de Apoie o Pico (copiar PIX com telemetria, patrocínio e sugestão por e-mail)', () async {
      final urisAbertas = <Uri>[];
      final pico = Pico()
        ..nome = 'Falésia dos Olhos'
        ..chavePixManutencao = 'pix@falesia.org'
        ..patrocinadores.add(Patrocinador()..nome = 'Loja Local');

      final vm = SubpaginasPicoViewModel(
        pico: pico,
        cragId: 'falesia_olhos',
        aoAbrirUri: (uri) async {
          urisAbertas.add(uri);
          return true;
        },
      );

      expect(vm.temChavePix, isTrue);
      expect(vm.temPatrocinadores, isTrue);

      vm.copiarChavePix();
      await Future<void>.delayed(Duration.zero);
      expect(textoCopiado, equals('pix@falesia.org'));
      expect(mockTelemetria.recordedEvents, contains('apoio_pico'));

      await vm.abrirContatoPatrocinio();
      await vm.abrirEnvioSugestao();

      expect(urisAbertas.length, equals(2));
      expect(urisAbertas[0].scheme, equals('mailto'));
      expect(urisAbertas[0].path, equals('contato@aresta.app'));
      expect(urisAbertas[1].scheme, equals('mailto'));

      // Nome do pico com &, # e % não trunca nem lança FormatException no mailto:
      urisAbertas.clear();
      final vmEspecial = SubpaginasPicoViewModel(
        pico: Pico()..nome = 'Pedra & Fogo #1 (100%)',
        cragId: 'pedra_fogo',
        aoAbrirUri: (uri) async {
          urisAbertas.add(uri);
          return true;
        },
      );
      await vmEspecial.abrirContatoPatrocinio();
      await vmEspecial.abrirEnvioSugestao();
      expect(urisAbertas, hasLength(2));
      expect(urisAbertas[0].fragment, isEmpty);
      expect(
        urisAbertas[0].queryParameters['subject'],
        equals('Patrocinio Pedra & Fogo #1 (100%)'),
      );
      expect(urisAbertas[1].fragment, isEmpty);
      expect(
        urisAbertas[1].queryParameters['subject'],
        equals('Sugestão/Correção Pedra & Fogo #1 (100%)'),
      );
    });

    test(
      'copiarChavePix supervisiona PlatformException da área de transferência via AppLogger sem vazar erro na Zone',
      () async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;
        addTearDown(AppLogger.resetForTesting);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            throw PlatformException(
              code: 'CLIPBOARD_DENIED',
              message: 'Área de transferência bloqueada pelo SO',
            );
          }
          return null;
        });

        final vm = SubpaginasPicoViewModel(
          pico: Pico()
            ..nome = 'Pico Pix'
            ..chavePixManutencao = 'pix@aresta.app',
          cragId: 'pico_pix',
        );

        final errosZona = <Object>[];
        await runZonedGuarded(() async {
          vm.copiarChavePix();
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }, (erro, _) {
          errosZona.add(erro);
        });

        expect(errosZona, isEmpty);
        expect(mockLogger.recordedErrors, isNotEmpty);
      },
    );

    test('resolve siglaIdiomaOriginal, fallbacks de página e alternarExibirOriginal sem gerenciadorTraducao', () {
      final pagina = PaginaTexto(
        uid: 'PagSubVm000001',
        titulo: 'Acesso',
        subtitulo: 'Trilha curta',
      );
      final croqui = Croqui(
        id: 'pico_sem_ger',
        uid: 'CrqSubVm000001',
        idiomaOriginal: 'es',
      );
      final vm = SubpaginasPicoViewModel(
        pico: Pico(nome: 'Pico'),
        croqui: croqui,
        cragId: 'pico_sem_ger',
      );

      expect(vm.siglaIdiomaOriginal, 'ES');
      expect(vm.traduzirTituloPagina(pagina), 'Acesso');
      expect(vm.traduzirSubtituloPagina(pagina), 'Trilha curta');
      expect(() => vm.alternarExibirOriginal(), returnsNormally);
    });
  });
}
