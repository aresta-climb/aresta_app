// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/dataset/armazenamento/gerenciador_arquivos_locais.dart';
import 'package:frontend/services/dataset/normalizador_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';

import '../../../mocks/mock_app_logger.dart';

void main() {
  late Directory tempDir;
  late GerenciadorArquivosLocais gerenciador;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('arquivos_locais_test_');
    gerenciador = const GerenciadorArquivosLocais();
  });

  tearDown(() async {
    AppLogger.resetForTesting();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('GerenciadorArquivosLocais', () {
    test('carregarCroqui retorna null se o arquivo não existir', () async {
      final croqui =
          await gerenciador.carregarCroqui(tempDir.path, 'pico_inexistente');
      expect(croqui, isNull);
    });

    test(
      'carregarCroqui desserializa compilado.binarypb em Isolate.run e preserva NormalizadorCroqui.estaNormalizado no Isolate principal',
      () async {
        final picoDir = Directory('${tempDir.path}/pico_1');
        await picoDir.create(recursive: true);

        final croquiOriginal = Croqui(
          id: 'pico_1',
          nome: 'Pedra do Baú',
          picos: [
            Pico(
              nome: 'Baú',
              setoresOuGrupos: [
                SetorOuGrupo(
                  setor: ArquivoSetor(
                    conteudo: Setor(
                      nome: 'Face Norte',
                      escaladas: [
                        Escalada(viaEsportiva: ViaEsportiva(nome: 'Normal')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
        final file = File('${picoDir.path}/compilado.binarypb');
        await file.writeAsBytes(croquiOriginal.writeToBuffer());

        final carregado =
            await gerenciador.carregarCroqui(tempDir.path, 'pico_1');
        expect(carregado, isNotNull);
        expect(carregado!.nome, equals('Pedra do Baú'));
        expect(NormalizadorCroqui.estaNormalizado(carregado), isTrue);
        expect(
          NormalizadorCroqui.estaNormalizado(carregado.picos.single),
          isTrue,
        );
        expect(
          carregado.picos.single.setoresOuGrupos.single.setor.conteudo.uid,
          equals('sintetico:setor::Face Norte'),
        );
      },
    );

    test(
      'carregarCroqui migra arquivo legado pico_1.binarypb para compilado.binarypb transparentemente',
      () async {
        final picoDir = Directory('${tempDir.path}/pico_1');
        await picoDir.create(recursive: true);

        final croquiOriginal = Croqui(
          id: 'pico_1',
          nome: 'Pedra do Baú (Legado)',
        );
        final arquivoLegado = File('${picoDir.path}/pico_1.binarypb');
        await arquivoLegado.writeAsBytes(croquiOriginal.writeToBuffer());

        final arquivoNovo = File('${picoDir.path}/compilado.binarypb');
        expect(await arquivoNovo.exists(), isFalse);
        expect(await arquivoLegado.exists(), isTrue);

        final carregado =
            await gerenciador.carregarCroqui(tempDir.path, 'pico_1');
        expect(carregado, isNotNull);
        expect(carregado!.nome, equals('Pedra do Baú (Legado)'));
        expect(NormalizadorCroqui.estaNormalizado(carregado), isTrue);

        expect(await arquivoNovo.exists(), isTrue);
        expect(await arquivoLegado.exists(), isFalse);
      },
    );

    test(
      'carregarCroqui reporta erro ao AppLogger e retorna null quando compilado.binarypb está corrompido',
      () async {
        final mockLogger = MockAppLogger();
        AppLogger.instance = mockLogger;

        final picoDir = Directory('${tempDir.path}/pico_corrompido');
        await picoDir.create(recursive: true);
        await File('${picoDir.path}/compilado.binarypb')
            .writeAsBytes(const [255, 255, 255, 255, 7]);

        final carregado = await gerenciador.carregarCroqui(
          tempDir.path,
          'pico_corrompido',
        );
        expect(carregado, isNull);
        expect(mockLogger.recordedErrors, isNotEmpty);
      },
    );

    test(
      'verificarPicoBaixado identifica presença de compilado.binarypb ou arquivo legado',
      () async {
        expect(
          await gerenciador.verificarPicoBaixado(tempDir.path, 'pico_1'),
          isFalse,
        );

        final picoDir = Directory('${tempDir.path}/pico_1');
        await picoDir.create(recursive: true);

        final arquivoLegado = File('${picoDir.path}/pico_1.binarypb');
        await arquivoLegado.writeAsBytes([1, 2, 3]);
        expect(
          await gerenciador.verificarPicoBaixado(tempDir.path, 'pico_1'),
          isTrue,
        );

        await arquivoLegado.delete();
        final arquivoCanonico = File('${picoDir.path}/compilado.binarypb');
        await arquivoCanonico.writeAsBytes([1, 2, 3]);
        expect(
          await gerenciador.verificarPicoBaixado(tempDir.path, 'pico_1'),
          isTrue,
        );
      },
    );

    test('excluirPico remove a pasta do pico e retorna true', () async {
      final picoDir = Directory('${tempDir.path}/pico_1');
      await picoDir.create(recursive: true);
      final file = File('${picoDir.path}/compilado.binarypb');
      await file.writeAsBytes([1, 2, 3]);

      expect(await picoDir.exists(), isTrue);
      final sucesso = await gerenciador.excluirPico(tempDir.path, 'pico_1');
      expect(sucesso, isTrue);
      expect(await picoDir.exists(), isFalse);
    });

    test('excluirPico retorna false para pico não existente', () async {
      final sucesso =
          await gerenciador.excluirPico(tempDir.path, 'pico_fantasma');
      expect(sucesso, isFalse);
    });

    test(
      'bloqueia tentativa de path traversal (../) em carregarCroqui, verificarPicoBaixado e excluirPico sem apagar diretório vizinho',
      () async {
        final downloadsSub = Directory('${tempDir.path}/downloads')
          ..createSync(recursive: true);
        final pastaProtegida = Directory('${tempDir.path}/shared_prefs')
          ..createSync(recursive: true);
        final segredo = File('${pastaProtegida.path}/prefs.xml')
          ..writeAsStringSync('<map/>');

        expect(
          await gerenciador.carregarCroqui(
            downloadsSub.path,
            '../shared_prefs',
          ),
          isNull,
        );
        expect(
          await gerenciador.verificarPicoBaixado(
            downloadsSub.path,
            '../shared_prefs',
          ),
          isFalse,
        );
        expect(
          await gerenciador.excluirPico(downloadsSub.path, '../shared_prefs'),
          isFalse,
        );
        expect(segredo.existsSync(), isTrue);
      },
    );
  });
}
