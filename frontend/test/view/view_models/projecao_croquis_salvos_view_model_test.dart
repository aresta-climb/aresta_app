// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/projecao_croquis_salvos_view_model.dart';

void main() {
  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  group('separadorDecimalArmazenamentoAtual', () {
    test('retorna vírgula para idiomas românicos/germânicos e ponto para en, ja e ar', () {
      for (final idiomaVirgula in const <IdiomaApp>[
        IdiomaApp.portugues,
        IdiomaApp.espanhol,
        IdiomaApp.frances,
        IdiomaApp.alemao,
        IdiomaApp.italiano,
        IdiomaApp.holandes,
      ]) {
        ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(idiomaVirgula);
        expect(
          separadorDecimalArmazenamentoAtual(),
          equals(','),
          reason: 'Esperava vírgula para ${idiomaVirgula.codigoBcp47}',
        );
      }

      for (final idiomaPonto in const <IdiomaApp>[
        IdiomaApp.ingles,
        IdiomaApp.japones,
        IdiomaApp.arabe,
      ]) {
        ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(idiomaPonto);
        expect(
          separadorDecimalArmazenamentoAtual(),
          equals('.'),
          reason: 'Esperava ponto para ${idiomaPonto.codigoBcp47}',
        );
      }
    });
  });

  group('projetarCroquisSalvosOffline', () {
    test(
      'preserva a ordem de prioridade de picosBaixados e propaga tamanhoBytes também quando croquisBaixados completos estão em ordem distinta',
      () {
        final metaAntigo = ResumoCroqui(
          id: 'antigo',
          nome: 'Pico Antigo',
          precomputados: PrecomputadosResumoCroqui(
            totalSetores: 2,
            totalEscaladas: 10,
            tamanhoDownloadBytes: Int64(15 * 1024 * 1024),
          ),
        );
        final metaRecente = ResumoCroqui(
          id: 'recente',
          nome: 'Pico Recente',
          precomputados: PrecomputadosResumoCroqui(
            totalSetores: 3,
            totalEscaladas: 18,
            tamanhoDownloadBytes: Int64(4 * 1024 * 1024),
          ),
        );

        final dataset = ConjuntoDadosCroqui(
          metadadosDisponiveis: [metaAntigo, metaRecente],
          croquisBaixados: [
            Croqui(id: 'antigo', nome: 'Pico Antigo'),
            Croqui(id: 'recente', nome: 'Pico Recente'),
          ],
          picosBaixados: const [
            ResumoPico(
              id: 'recente',
              nome: 'Pico Recente',
              local: 'MG',
              isDownloaded: true,
              tamanhoBytes: 4 * 1024 * 1024,
            ),
            ResumoPico(
              id: 'antigo',
              nome: 'Pico Antigo',
              local: 'SP',
              isDownloaded: true,
              tamanhoBytes: 15 * 1024 * 1024,
            ),
          ],
        );

        final cards = projetarCroquisSalvosOffline(dataset);

        expect(cards.map((c) => c.id), equals(['recente', 'antigo']));
        expect(cards[0].tamanhoBytes, equals(4 * 1024 * 1024));
        expect(cards[0].tamanhoFormatado, equals('4,0 MB'));
        expect(cards[1].tamanhoBytes, equals(15 * 1024 * 1024));
        expect(cards[1].tamanhoFormatado, equals('15,0 MB'));
        expect(contarCroquisSalvosOffline(dataset), equals(2));
      },
    );

    test(
      'inclui croquisBaixados adicionais sem entrada em picosBaixados propagando tamanho positivo de metadadosDisponiveis',
      () {
        final dataset = ConjuntoDadosCroqui(
          metadadosDisponiveis: [
            ResumoCroqui(
              id: 'extra_offline',
              nome: 'Extra Offline',
              precomputados: PrecomputadosResumoCroqui(
                tamanhoDownloadBytes: Int64(512 * 1024),
              ),
            ),
            ResumoCroqui(
              id: 'experimental_sem_tamanho',
              nome: 'Experimental',
            ),
          ],
          croquisBaixados: [
            Croqui(id: 'extra_offline', nome: 'Extra Offline'),
            Croqui(id: 'experimental_sem_tamanho', nome: 'Experimental'),
          ],
          picosBaixados: const [],
        );

        final cards = projetarCroquisSalvosOffline(dataset);

        expect(
          cards.map((c) => c.id),
          equals(['extra_offline', 'experimental_sem_tamanho']),
        );
        expect(cards[0].tamanhoBytes, equals(512 * 1024));
        expect(cards[0].tamanhoFormatado, equals('512 KB'));
        expect(cards[1].tamanhoBytes, isNull);
        expect(cards[1].tamanhoFormatado, isNull);
      },
    );

    test(
      'propaga tamanhoBytes no ramo de picosBaixados tanto com metadadosDisponiveis quanto apenas com ResumoPico e omite quando <= 0',
      () {
        final metaComZero = ResumoCroqui(
          id: 'com_meta',
          nome: 'Com Meta',
          precomputados: PrecomputadosResumoCroqui(
            totalSetores: 1,
            totalEscaladas: 5,
            tamanhoDownloadBytes: Int64.ZERO,
          ),
        );
        final dataset = ConjuntoDadosCroqui(
          metadadosDisponiveis: [metaComZero],
          croquisBaixados: const [],
          picosBaixados: const [
            ResumoPico(
              id: 'com_meta',
              nome: 'Com Meta',
              local: 'MG',
              isDownloaded: true,
              tamanhoBytes: 2621440,
            ),
            ResumoPico(
              id: 'apenas_resumo',
              nome: 'Apenas Resumo',
              local: 'RJ',
              isDownloaded: true,
              estatisticas: EstatisticasPico(
                totalSetores: 2,
                totalVias: 9,
                tamanhoDownloadBytes: 768 * 1024,
              ),
            ),
            ResumoPico(
              id: 'sem_tamanho',
              nome: 'Sem Tamanho',
              local: 'PR',
              isDownloaded: true,
              tamanhoBytes: 0,
            ),
          ],
        );

        final cards = projetarCroquisSalvosOffline(dataset);

        expect(
          cards.map((c) => c.id),
          equals(['com_meta', 'apenas_resumo', 'sem_tamanho']),
        );
        expect(cards[0].tamanhoBytes, equals(2621440));
        expect(cards[0].tamanhoFormatado, equals('2,5 MB'));
        expect(cards[1].tamanhoBytes, equals(768 * 1024));
        expect(cards[1].tamanhoFormatado, equals('768 KB'));
        expect(cards[2].tamanhoBytes, isNull);
        expect(cards[2].tamanhoFormatado, isNull);
      },
    );
  });
}
