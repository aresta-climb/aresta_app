// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/dataset/modelos/conjunto_dados_croqui.dart';
import 'package:frontend/services/dataset/modelos/metadados_indice.dart';
import 'package:frontend/services/dataset/modelos/resumo_pico.dart';

void main() {
  group('ConjuntoDadosCroqui', () {
    test('instancia vazio com listas imutáveis', () {
      final dataset = ConjuntoDadosCroqui.vazio();
      expect(dataset.picosDisponiveis, isEmpty);
      expect(dataset.picosBaixados, isEmpty);
      expect(dataset.availablePicos, isEmpty);
      expect(dataset.downloadedPicos, isEmpty);
    });

    test('aceita e normaliza List<ResumoPico>', () {
      final picos = [
        const ResumoPico(id: 'p1', nome: 'Pico 1', local: 'Local 1'),
      ];

      final dataset = ConjuntoDadosCroqui(
        picosDisponiveis: picos,
        picosBaixados: picos,
      );

      expect(dataset.picosDisponiveis.first.id, equals('p1'));
      expect(dataset.picosBaixados.first.nome, equals('Pico 1'));
    });

    test('suporta construtor com aliases availablePicos e downloadedPicos', () {
      final picos = [
        const ResumoPico(id: 'pico_alias', nome: 'Pico Alias', local: 'MG'),
      ];

      final dataset = ConjuntoDadosCroqui(
        availablePicos: picos,
        downloadedPicos: picos,
      );

      expect(dataset.picosDisponiveis.first.id, equals('pico_alias'));
      expect(dataset.picosBaixados.first.nome, equals('Pico Alias'));
      expect(dataset.availablePicos.first.id, equals('pico_alias'));
      expect(dataset.downloadedPicos.first.nome, equals('Pico Alias'));
    });

    test('suporta copyWith mantendo tipagem', () {
      final dataset = ConjuntoDadosCroqui(
        picosDisponiveis: [
          const ResumoPico(id: 'p1', nome: 'Pico 1', local: 'L1'),
        ],
      );

      final atualizado = dataset.copyWith(
        picosBaixados: [
          const ResumoPico(id: 'p1', nome: 'Pico 1', local: 'L1', isDownloaded: true),
        ],
      );

      expect(atualizado.picosDisponiveis.length, equals(1));
      expect(atualizado.picosBaixados.first.isDownloaded, isTrue);
    });

    test('normaliza mapas legados para ResumoPico com segurança', () {
      final dataset = ConjuntoDadosCroqui(
        picosDisponiveis: [
          {'id': 'pico_mapa', 'nome': 'Pico do Mapa', 'local': 'MG'}
        ],
        picosBaixados: null,
      );

      expect(dataset.picosDisponiveis.first, isA<ResumoPico>());
      expect(dataset.picosDisponiveis.first.id, equals('pico_mapa'));
      expect(dataset.picosBaixados, isEmpty);
    });

    test('aceita metadadosDisponiveis e croquisBaixados nativamente com interoperabilidade', () {
      final meta = MetadadosIndice(
        id: 'cipo',
        nome: 'Serra do Cipó',
        caminhoRelativo: 'mg_cipo/compilado.binarypb',
      );
      final croqui = Croqui(
        id: 'cipo',
        nome: 'Serra do Cipó',
        picos: [Pico(nome: 'Cipó Base', estado: 'Minas Gerais')],
      );

      final dataset = ConjuntoDadosCroqui(
        metadadosDisponiveis: [meta],
        croquisBaixados: [croqui],
      );

      expect(dataset.metadadosDisponiveis.length, equals(1));
      expect(dataset.metadadosDisponiveis.first.id, equals('cipo'));
      expect(dataset.croquisBaixados.length, equals(1));
      expect(dataset.croquisBaixados.first.id, equals('cipo'));

      // Verifica interoperabilidade automática com picosDisponiveis e picosBaixados
      expect(dataset.picosDisponiveis.length, equals(1));
      expect(dataset.picosDisponiveis.first.id, equals('cipo'));
      expect(dataset.picosBaixados.length, equals(1));
      expect(dataset.picosBaixados.first.id, equals('cipo'));
      expect(dataset.picosBaixados.first.croqui, equals(croqui));
    });

    test('getters isEmpty e isNotEmpty refletem corretamente presenca de dados', () {
      final vazio = ConjuntoDadosCroqui.vazio();
      expect(vazio.isEmpty, isTrue);
      expect(vazio.isNotEmpty, isFalse);

      final comDisponivel = ConjuntoDadosCroqui(
        picosDisponiveis: [
          const ResumoPico(id: 'p1', nome: 'P1', local: 'L1'),
        ],
      );
      expect(comDisponivel.isEmpty, isFalse);
      expect(comDisponivel.isNotEmpty, isTrue);

      final comBaixado = ConjuntoDadosCroqui(
        croquisBaixados: [
          Croqui(id: 'p1', nome: 'P1'),
        ],
      );
      expect(comBaixado.isEmpty, isFalse);
      expect(comBaixado.isNotEmpty, isTrue);
    });

    test('converte Croqui e MetadadosIndice em listas legadas e preserva picosBaixados no copyWith', () {
      final croqui = Croqui(id: 'c1', nome: 'Croqui Um', picos: [Pico(nome: 'Pico Um')]);
      final meta = MetadadosIndice(id: 'm1', nome: 'Meta Um');

      final conjunto = ConjuntoDadosCroqui(
        picosBaixados: [croqui],
        picosDisponiveis: [meta],
      );
      expect(conjunto.croquisBaixados.map((c) => c.id), equals(['c1']));
      expect(conjunto.metadadosDisponiveis.map((m) => m.id), equals(['m1']));

      final copia = conjunto.copyWith(metadadosDisponiveis: [meta]);
      expect(copia.picosBaixados.length, equals(1));
      expect(copia.picosDisponiveis.length, equals(1));
    });

    test('propaga tamanhoDownloadBytes positivo ao sintetizar metadadosDisponiveis a partir de ResumoPico e Map sem inventar valor quando ausente', () {
      final conjunto = ConjuntoDadosCroqui(
        picosDisponiveis: [
          const ResumoPico(
            id: 'com_tamanho',
            nome: 'Com Tamanho',
            local: 'MG',
            tamanhoBytes: 44669337,
            latitude: -19.5,
            longitude: -43.9,
          ),
          const ResumoPico(
            id: 'so_lat',
            nome: 'Só Lat',
            local: 'MG',
            latitude: -19.5,
          ),
          const ResumoPico(
            id: 'so_lon',
            nome: 'Só Lon',
            local: 'MG',
            longitude: -43.9,
          ),
          const ResumoPico(
            id: 'sem_tamanho',
            nome: 'Sem Tamanho',
            local: 'SP',
          ),
          {
            'id': 'mapa_com_tamanho',
            'nome': 'Mapa Com Tamanho',
            'local': 'RJ',
            'tamanhoBytes': 1048576,
          },
          {
            'id': 'mapa_zero',
            'nome': 'Mapa Zero',
            'local': 'ES',
            'tamanhoBytes': 0,
          },
        ],
      );

      final porId = {
        for (final m in conjunto.metadadosDisponiveis) m.id: m,
      };
      expect(porId['com_tamanho']?.tamanhoDownloadBytes, equals(44669337));
      expect(porId['com_tamanho']!.hasLocalizacao(), isTrue);
      expect(porId['so_lat']!.hasLocalizacao(), isFalse);
      expect(porId['so_lon']!.hasLocalizacao(), isFalse);
      expect(porId['sem_tamanho']?.tamanhoDownloadBytes, isNull);
      expect(porId['sem_tamanho']!.hasPrecomputados(), isFalse);
      expect(porId['mapa_com_tamanho']?.tamanhoDownloadBytes, equals(1048576));
      expect(porId['mapa_zero']?.tamanhoDownloadBytes, isNull);
      expect(porId['mapa_zero']!.hasPrecomputados(), isFalse);
    });
  });
}

