// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/dataset/armazenamento/gerenciador_arquivos_locais.dart';
import 'package:frontend/services/dataset/resolvedor_hierarquico_croqui.dart';
import 'package:frontend/services/dataset/sessao_online/gerenciador_sessao_online.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/servico_croqui_online.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _PathTemp extends PathProviderPlatform with MockPlatformInterfaceMixin {
  final String path;
  _PathTemp(this.path);
  @override
  Future<String?> getApplicationDocumentsPath() async => path;
  @override
  Future<String?> getTemporaryPath() async => path;
}

void main() {
  test(
    'IndexadorSha256MidiaCroqui e ResolvedorHierarquicoCroqui indexam mídias em O(1) e resolvem croqui em memória e disco',
    () async {
      final dir = await Directory.systemTemp.createTemp('res_hier_croqui_');
      PathProviderPlatform.instance = _PathTemp(dir.path);
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final indexador = IndexadorSha256MidiaCroqui();
      final sessao = GerenciadorSessaoOnline();
      final croqui = Croqui(
        id: 'cipo',
        nome: 'Serra do Cipó',
        arquivosExternos: [
          ArquivoExterno(
            caminho: './mapas/farofa.webp',
            checksumSha256: 'abc123sha',
          ),
        ],
      );
      indexador.indexarMidiasDoCroqui('cipo', croqui);

      final indice = Indice(
        croquis: [
          ResumoCroqui(
            id: 'cipo',
            caminhoRelativo: 'croquis/cipo/compilado.binarypb',
            checksumSha256Croqui: 'sha_croqui',
            checksumSha256Thumbnail: 'sha_thumb',
          ),
        ],
      );
      indexador.indexarThumbnailsDoIndice(indice);

      expect(
        indexador.obterSha256DaMidia(
          picoId: 'cipo',
          caminho: 'farofa.webp',
          indiceAtual: indice,
          gerenciadorSessaoOnline: sessao,
          datasetAtivo: null,
        ),
        equals('abc123sha'),
      );
      expect(
        indexador.obterSha256DaMidia(
          picoId: 'cipo',
          caminho: 'thumbnails/cipo.webp',
          indiceAtual: indice,
          gerenciadorSessaoOnline: sessao,
          datasetAtivo: null,
        ),
        equals('sha_thumb'),
      );

      final resolvedor = ResolvedorHierarquicoCroqui();
      sessao.registrarCroquiOnline('cipo', croqui);
      final editor = EditorDeCroqui();
      final emMemoria = await resolvedor.obterCroqui(
        id: 'cipo',
        indiceJaSincronizado: true,
        proprietarioRepo: Object(),
        editorDeCroqui: editor,
        gerenciadorSessaoOnline: sessao,
        gerenciadorArquivosLocais: GerenciadorArquivosLocais(),
        servicoCroquiOnline: ServicoCroquiOnline(
          sessaoOnline: sessao,
          verificarPicoBaixado: (_) => false,
          verificarLiveReloadAtivo: () => false,
        ),
        indexadorMidias: indexador,
        obterIndiceAtual: () => indice,
        obterDatasetAtivo: () => null,
        aoVincularCroquiBaixadoEmMemoria: (_, _) {},
      );
      expect(emMemoria?.nome, equals('Serra do Cipó'));
      expect(resolvedor.obterUltimaOrigemResolucao('cipo'), equals('memoria'));
    },
  );
}
