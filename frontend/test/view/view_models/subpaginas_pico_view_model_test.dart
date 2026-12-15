// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/view/view_models/subpaginas_pico_view_model.dart';
import '../../mocks/mock_telemetria.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SubpaginasPicoViewModel', () {
    late MockTelemetryService mockTelemetria;
    String? textoCopiado;

    setUp(() {
      mockTelemetria = MockTelemetryService();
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
          capa: ArquivoMarkdown(conteudo: 'Capa do Cipó'),
          regras: [
            PaginaTexto(
              uid: 'r1',
              titulo: 'Porteiras',
              conteudo: ArquivoMarkdown(conteudo: 'Mantenha fechadas.'),
            ),
          ],
          explorar: [
            PaginaTexto(
              uid: 'e1',
              titulo: 'Como chegar',
              subtitulo: 'MG-010',
              conteudo: ArquivoMarkdown(conteudo: 'Pegue a MG-010.'),
            ),
          ],
          comunidade: [
            PaginaTexto(
              uid: 'c1',
              titulo: 'Pousadas',
              conteudo: ArquivoMarkdown(conteudo: 'Cardeal.'),
            ),
          ],
        ),
      );

      final vm = SubpaginasPicoViewModel(
        pico: pico,
        cragId: 'serra_cipo',
        croqui: croqui,
        aoAbrirLinkExterno: (url, servico) async {
          linksAbertos.add('$servico|$url');
        },
      );

      expect(vm.exibirCapa, isTrue);
      expect(vm.conteudoCapa, equals('Capa do Cipó'));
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
          'Google Maps|https://maps.app.goo.gl/cipo',
          'AMEC|https://amec.org.br/filiacao',
        ]),
      );
    });

  });
}
