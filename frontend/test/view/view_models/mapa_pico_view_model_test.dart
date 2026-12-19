// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/view/view_models/mapa_pico_view_model.dart';

void main() {
  group('MapaPicoViewModel', () {
    test('deMetadados projeta coordenadas, estatísticas, URL e CardCroquiViewModel a partir do Protobuf', () {
      final metadados = ResumoCroqui(
        id: 'pedra_do_bau',
        nome: 'Pedra do Baú',
        caminhoRelativo: 'brasil/sao_bento_do_sapucai/pedra_do_bau.binarypb',
        descricao: 'Clássico da Mantiqueira',
        checksumSha256Croqui: 'abc123',
        checksumSha256Thumbnail: 'thumb456',
        localizacao: Coordenada(
          latitude: -226883300,
          longitude: -456602800,
        ),
        precomputados: PrecomputadosResumoCroqui(
          totalSetores: 4,
          totalEscaladas: 32,
        ),
      );

      final vm = MapaPicoViewModel.deMetadados(
        metadados: metadados,
        estaBaixado: true,
        baseUrl: 'https://cdn.exemplo.com',
      );

      expect(vm.id, 'pedra_do_bau');
      expect(vm.nome, 'Pedra do Baú');
      expect(vm.latitude, closeTo(-22.68833, 0.0001));
      expect(vm.longitude, closeTo(-45.66028, 0.0001));
      expect(vm.temCoordenadasValidas, isTrue);
      expect(vm.estaBaixado, isTrue);
      expect(vm.totalSetores, 4);
      expect(vm.totalEscaladas, 32);
      expect(vm.caminhoMiniatura, 'thumbnails/pedra_do_bau.webp');
      expect(vm.localizacao, 'Sao Bento Do Sapucai');
      expect(vm.descricao, 'Clássico da Mantiqueira');
      expect(
        vm.urlDownload,
        'https://cdn.exemplo.com/brasil/sao_bento_do_sapucai/pedra_do_bau.binarypb?v=abc123',
      );
      expect(vm.checksumSha256, 'abc123');

      final card = vm.paraCardCroquiViewModel();
      expect(card.id, 'pedra_do_bau');
      expect(card.titulo, 'PEDRA DO BAÚ');
      expect(card.salvoOffline, isTrue);
      expect(card.checksumSha256, 'thumb456');
    });

    test('deMetadados aplica padrões seguros quando nome, localização, baseUrl e pré-computados estão ausentes', () {
      final metadados = ResumoCroqui(
        id: 'sem_coords',
        caminhoRelativo: 'sem_coords.binarypb',
      );

      final vm = MapaPicoViewModel.deMetadados(metadados: metadados);

      expect(vm.nome, 'Pico');
      expect(vm.latitude, isNull);
      expect(vm.longitude, isNull);
      expect(vm.temCoordenadasValidas, isFalse);
      expect(vm.estaBaixado, isFalse);
      expect(vm.totalSetores, 0);
      expect(vm.totalEscaladas, 0);
      expect(vm.caminhoMiniatura, isEmpty);
      expect(vm.urlDownload, 'sem_coords.binarypb');
    });

    test('deValores constrói DTO explícito e converte para CardCroquiViewModel respeitando miniatura e checksum', () {
      const vm = MapaPicoViewModel.deValores(
        id: 'cipo',
        nome: 'Serra do Cipó',
        latitude: -19.345,
        longitude: -43.621,
        estaBaixado: false,
        totalSetores: 12,
        totalEscaladas: 240,
        localizacao: 'Minas Gerais',
        descricao: 'Calcário brasileiro',
        urlDownload: 'https://cdn.exemplo.com/cipo.binarypb',
        checksumSha256: 'hash_cipo',
      );

      expect(vm.temCoordenadasValidas, isTrue);
      expect(vm.urlDownload, 'https://cdn.exemplo.com/cipo.binarypb');
      expect(vm.checksumSha256, 'hash_cipo');

      final card = vm.paraCardCroquiViewModel();
      expect(card.id, 'cipo');
      expect(card.titulo, 'SERRA DO CIPÓ');
      expect(card.localizacao, 'MINAS GERAIS');
      expect(card.descricao, 'Calcário brasileiro');
      expect(card.textoEstatisticas, '12 setores • 240 escaladas');
      expect(card.caminhoMiniatura, 'thumbnails/cipo.webp');
      expect(card.salvoOffline, isFalse);
      expect(card.checksumSha256, 'hash_cipo');

      const vmComMiniaturaCustom = MapaPicoViewModel.deValores(
        id: 'custom',
        nome: 'Custom',
        caminhoMiniatura: 'custom/thumb.webp',
      );
      final cardCustom = vmComMiniaturaCustom.paraCardCroquiViewModel();
      expect(cardCustom.caminhoMiniatura, 'custom/thumb.webp');
      expect(cardCustom.checksumSha256, isNull);
    });
  });
}
