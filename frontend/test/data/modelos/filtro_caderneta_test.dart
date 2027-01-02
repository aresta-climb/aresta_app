// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/filtro_caderneta.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';

void main() {
  group('normalizarTextoBuscaCaderneta', () {
    test('remove diacríticos latinos, converte para minúsculas e colapsa espaços', () {
      expect(
        normalizarTextoBuscaCaderneta('  Sérra   do  Cipó — Árvore & Coração  '),
        'serra do cipo — arvore & coracao',
      );
      expect(
        normalizarTextoBuscaCaderneta('ÀÁÂÃÄÅÈÉÊËÌÍÎÏÒÓÔÕÖÙÚÛÜÝŸÑÇ'),
        'aaaaaaeeeeiiiiooooouuuuyync',
      );
      expect(normalizarTextoBuscaCaderneta('   '), '');
    });
  });

  group('FiltroCaderneta', () {
    final cadenaCipo2026 = Cadena(
      id: '11111111-1111-4111-8111-111111111111',
      escaladaUid: 'viaCipoUid0001',
      dataAscensao: DateTime.utc(2026, 7, 14),
      tipoAscensao: TipoAscensao.aVista,
      tipoEscalada: TipoEscalada.guiado,
      tentativas: 1,
      notasPrivadas: 'Calcanhar esquerdo na 3ª costura',
    );

    final cadenaBoulder2025 = Cadena(
      id: '22222222-2222-4222-8222-222222222222',
      escaladaUid: 'boulderIga0002',
      dataAscensao: DateTime.utc(2025, 5, 2),
      tipoAscensao: TipoAscensao.tentativa,
      tipoEscalada: TipoEscalada.boulder,
      tentativas: 4,
      notasPrivadas: 'Bote dinâmico no lábio',
    );

    const metaCipo = MetadadosViaCaderneta(
      nomeVia: ' Fenda da Águia ',
      grauOficial: '7a',
      nomeSetor: 'Setor Grande',
      nomePico: 'Serra do Cipó',
      croquiUid: 'crqCipoUid0001',
    );

    const metaIgarape = MetadadosViaCaderneta(
      nomeVia: 'Bloco Democracia',
      grauOficial: 'V5',
      nomeSetor: 'Setor Família I',
      nomePico: 'Pedra Grande de Igarapé',
      croquiUid: 'crqIgarape0002',
    );

    test('estado inicial neutro não possui filtro ativo e aceita qualquer cadena', () {
      const filtro = FiltroCaderneta();
      expect(filtro.possuiFiltroAtivo, isFalse);
      expect(filtro.corresponde(cadenaCipo2026, meta: metaCipo), isTrue);
      expect(filtro.corresponde(cadenaBoulder2025, meta: null), isTrue);
    });

    test('possuiFiltroAtivo detecta cada uma das 5 dimensões isoladamente e limpar restaura neutro', () {
      expect(const FiltroCaderneta(termoBusca: '   ').possuiFiltroAtivo, isFalse);
      expect(const FiltroCaderneta(termoBusca: 'cipo').possuiFiltroAtivo, isTrue);
      expect(
        const FiltroCaderneta(croquiUidSelecionado: 'crqCipoUid0001').possuiFiltroAtivo,
        isTrue,
      );
      expect(
        const FiltroCaderneta(estilosSelecionados: {TipoAscensao.flash}).possuiFiltroAtivo,
        isTrue,
      );
      expect(
        const FiltroCaderneta(modalidadesSelecionadas: {TipoEscalada.boulder}).possuiFiltroAtivo,
        isTrue,
      );
      expect(const FiltroCaderneta(anoSelecionado: 2026).possuiFiltroAtivo, isTrue);

      final completo = const FiltroCaderneta().copyWith(
        termoBusca: 'aguia',
        croquiUidSelecionado: () => 'crqCipoUid0001',
        estilosSelecionados: {TipoAscensao.aVista},
        modalidadesSelecionadas: {TipoEscalada.guiado},
        anoSelecionado: () => 2026,
      );
      expect(completo.possuiFiltroAtivo, isTrue);
      expect(completo.limpar(), const FiltroCaderneta());
      expect(completo.limpar().possuiFiltroAtivo, isFalse);
    });

    test('busca textual exige todos os tokens sem acento em via, pico, setor ou notas privadas', () {
      const filtro = FiltroCaderneta(termoBusca: 'cipo aguia 3ª');
      expect(filtro.corresponde(cadenaCipo2026, meta: metaCipo), isTrue);
      expect(filtro.corresponde(cadenaBoulder2025, meta: metaIgarape), isFalse);

      const filtroSetor = FiltroCaderneta(termoBusca: 'familia dinamico');
      expect(filtroSetor.corresponde(cadenaBoulder2025, meta: metaIgarape), isTrue);

      const filtroInexistente = FiltroCaderneta(termoBusca: 'cipo inexistente');
      expect(filtroInexistente.corresponde(cadenaCipo2026, meta: metaCipo), isFalse);
    });

    test('combina AND entre dimensões e OR dentro de estilos e modalidades selecionados', () {
      final filtro = FiltroCaderneta(
        croquiUidSelecionado: 'crqCipoUid0001',
        estilosSelecionados: const {TipoAscensao.aVista, TipoAscensao.flash},
        modalidadesSelecionadas: const {TipoEscalada.guiado, TipoEscalada.topRope},
        anoSelecionado: 2026,
      );
      expect(filtro.corresponde(cadenaCipo2026, meta: metaCipo), isTrue);
      expect(filtro.corresponde(cadenaCipo2026, meta: metaIgarape), isFalse);
      expect(filtro.corresponde(cadenaCipo2026, meta: null), isFalse);

      final outroAno = FiltroCaderneta(
        croquiUidSelecionado: 'crqCipoUid0001',
        anoSelecionado: 2025,
      );
      expect(outroAno.corresponde(cadenaCipo2026, meta: metaCipo), isFalse);

      final outroEstilo = FiltroCaderneta(
        estilosSelecionados: const {TipoAscensao.trabalhado},
      );
      expect(outroEstilo.corresponde(cadenaCipo2026, meta: metaCipo), isFalse);

      final outraModalidade = FiltroCaderneta(
        modalidadesSelecionadas: const {TipoEscalada.solo},
      );
      expect(outraModalidade.corresponde(cadenaCipo2026, meta: metaCipo), isFalse);
    });

    test('igualdade por valor, hashCode e extração ordenada de picos e anos disponíveis', () {
      const a = FiltroCaderneta(
        termoBusca: 'x',
        croquiUidSelecionado: 'crq1',
        estilosSelecionados: {TipoAscensao.aVista, TipoAscensao.flash},
        modalidadesSelecionadas: {TipoEscalada.guiado},
        anoSelecionado: 2026,
      );
      const b = FiltroCaderneta(
        termoBusca: 'x',
        croquiUidSelecionado: 'crq1',
        estilosSelecionados: {TipoAscensao.flash, TipoAscensao.aVista},
        modalidadesSelecionadas: {TipoEscalada.guiado},
        anoSelecionado: 2026,
      );
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a == a.copyWith(termoBusca: 'y'), isFalse);

      final anos = extrairAnosDisponiveisCaderneta([
        cadenaBoulder2025,
        cadenaCipo2026,
        cadenaCipo2026,
      ]);
      expect(anos, [2026, 2025]);

      final picos = extrairPicosDisponiveisCaderneta(
        [cadenaCipo2026, cadenaBoulder2025],
        obterMetadados: (uid) =>
            uid == 'viaCipoUid0001' ? metaCipo : metaIgarape,
      );
      expect(
        picos,
        const [
          OpcaoPicoFiltroCaderneta(
            croquiUid: 'crqIgarape0002',
            nomePico: 'Pedra Grande de Igarapé',
          ),
          OpcaoPicoFiltroCaderneta(
            croquiUid: 'crqCipoUid0001',
            nomePico: 'Serra do Cipó',
          ),
        ],
      );
      expect(picos.first, equals(const OpcaoPicoFiltroCaderneta(
        croquiUid: 'crqIgarape0002',
        nomePico: 'Pedra Grande de Igarapé',
      )));
      expect(
        picos.first ==
            const OpcaoPicoFiltroCaderneta(
              croquiUid: 'crqIgarape0002',
              nomePico: 'Outro Nome',
            ),
        isFalse,
      );
      expect(
        picos.first ==
            const OpcaoPicoFiltroCaderneta(
              croquiUid: 'outroUid000001',
              nomePico: 'Pedra Grande de Igarapé',
            ),
        isFalse,
      );
      expect(picos.first.hashCode, isNot(equals(picos.last.hashCode)));

      final picosComSemCatalogo = extrairPicosDisponiveisCaderneta(
        [cadenaCipo2026, cadenaBoulder2025],
        obterMetadados: (uid) => uid == 'viaCipoUid0001'
            ? metaCipo
            : const MetadadosViaCaderneta(croquiUid: '  ', nomePico: ' '),
      );
      expect(picosComSemCatalogo.map((p) => p.croquiUid), ['crqCipoUid0001']);

      final limpoParcial = completoCopy(a);
      expect(limpoParcial.croquiUidSelecionado, isNull);
      expect(limpoParcial.anoSelecionado, isNull);

      final filtradasNeutro = filtrarCadenasCaderneta(
        [cadenaCipo2026, cadenaBoulder2025],
        const FiltroCaderneta(),
        obterMetadados: (_) => null,
      );
      expect(filtradasNeutro, [cadenaCipo2026, cadenaBoulder2025]);

      var consultasMeta = 0;
      final filtradas = filtrarCadenasCaderneta(
        [cadenaCipo2026, cadenaCipo2026, cadenaBoulder2025],
        const FiltroCaderneta(termoBusca: 'aguia', anoSelecionado: 2026),
        obterMetadados: (uid) {
          consultasMeta++;
          return uid == 'viaCipoUid0001' ? metaCipo : metaIgarape;
        },
      );
      expect(filtradas, [cadenaCipo2026, cadenaCipo2026]);
      expect(consultasMeta, 2);

      final filtradasSemBusca = filtrarCadenasCaderneta(
        [cadenaCipo2026, cadenaBoulder2025],
        const FiltroCaderneta(anoSelecionado: 2025),
        obterMetadados: (uid) =>
            uid == 'viaCipoUid0001' ? metaCipo : metaIgarape,
      );
      expect(filtradasSemBusca, [cadenaBoulder2025]);
    });
  });
}

FiltroCaderneta completoCopy(FiltroCaderneta base) => base.copyWith(
      croquiUidSelecionado: () => null,
      anoSelecionado: () => null,
    );
