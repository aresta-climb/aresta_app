// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/view/view_models/meus_croquis_view_model.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _PlataformaCaminhosFake extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String caminho;
  _PlataformaCaminhosFake(this.caminho);

  @override
  Future<String?> getApplicationDocumentsPath() async => caminho;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DatasetRepository repositorio;
  late SyncService servicoSync;
  late MeusCroquisViewModel viewModel;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('aresta_meus_croquis_vm_test_');
    PathProviderPlatform.instance = _PlataformaCaminhosFake(tempDir.path);
    final editor = EditorDeCroqui();
    repositorio = DatasetRepository(editorDeCroqui: editor);
    servicoSync = SyncService(datasetRepository: repositorio);
    viewModel = MeusCroquisViewModel(
      datasetRepo: repositorio,
      syncService: servicoSync,
    );
  });

  tearDown(() {
    viewModel.dispose();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('MeusCroquisViewModel', () {
    test('inicialmente sem croquis baixados retorna lista vazia e estaVazio true', () {
      expect(viewModel.croquisSalvos, isEmpty);
      expect(viewModel.estaVazio, isTrue);
    });

    test('ao atualizar dataset notifica ouvintes e mapeia para CardCroquiViewModel', () {
      bool notificado = false;
      viewModel.addListener(() {
        notificado = true;
      });

      final croqui = Croqui(
        id: 'pico_offline_teste',
        nome: 'Falésia Paraíso',
        caminhoThumbnail: 'thumbnails/pico_offline_teste.webp',
        picos: [
          Pico(
            estado: 'Minas Gerais',
            precomputados: PrecomputadosCroqui(totalSetores: 4, totalEscaladas: 28),
          ),
        ],
      );

      repositorio.activeDataset.value = TopoDataset(
        availablePicos: [],
        croquisBaixados: [croqui],
      );

      expect(notificado, isTrue);
      expect(viewModel.estaVazio, isFalse);
      expect(viewModel.croquisSalvos.length, equals(1));

      final card = viewModel.croquisSalvos.first;
      expect(card.id, equals('pico_offline_teste'));
      expect(card.titulo, equals('FALÉSIA PARAÍSO'));
      expect(card.localizacao, equals('MINAS GERAIS'));
      expect(card.textoEstatisticas, equals('4 setores • 28 escaladas'));
      expect(card.caminhoMiniatura, equals('thumbnails/pico_offline_teste.webp'));
    });

    test('excluirCroqui remove a pasta real do guia e informa o resultado sem depender de widgets', () async {
      final pasta = Directory('${tempDir.path}/downloads/pico_para_excluir')
        ..createSync(recursive: true);
      File('${pasta.path}/compilado.binarypb').writeAsBytesSync([0]);

      expect(await viewModel.excluirCroqui('pico_para_excluir'), isTrue);
      expect(pasta.existsSync(), isFalse);

      expect(await viewModel.excluirCroqui('pico_inexistente'), isFalse);
    });
  });
}
