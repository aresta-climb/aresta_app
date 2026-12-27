// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/utils/indexador_escaladas.dart';
import 'package:frontend/utils/filtro_grau_escalada.dart';

void main() {
  group('FiltroGrauEscalada', () {
    group('obterPesoDificuldadeUnificado e Mediana de Grau de Setor', () {
      test('obterPesoDificuldadeUnificado retorna peso da via esportiva', () {
        final via = Escalada()
          ..viaEsportiva = (ViaEsportiva()
            ..nome = 'Via Teste'
            ..dificuldade = GrauVia_GrauVia.BR_7A);
        expect(obterPesoDificuldadeUnificado(via), 810);
      });

      test('obterPesoDificuldadeUnificado normaliza boulders na mesma régua que vias', () {
        final boulderV0 = Escalada()
          ..boulder = (Boulder()
            ..nome = 'B0'
            ..dificuldade = GrauBoulder_GrauBoulder.V0);
        final boulderV3 = Escalada()
          ..boulder = (Boulder()
            ..nome = 'B3'
            ..dificuldade = GrauBoulder_GrauBoulder.V3);
        final boulderV7 = Escalada()
          ..boulder = (Boulder()
            ..nome = 'B7'
            ..dificuldade = GrauBoulder_GrauBoulder.V7);

        // V0 deve equivaler a ~4º/5º (faixa de 500-600)
        expect(obterPesoDificuldadeUnificado(boulderV0), inInclusiveRange(500, 600));
        // V3 deve equivaler a ~7a (faixa de 800-820)
        expect(obterPesoDificuldadeUnificado(boulderV3), inInclusiveRange(800, 830));
        // V7 deve equivaler a ~8b/8c (faixa de 920-940)
        expect(obterPesoDificuldadeUnificado(boulderV7), inInclusiveRange(920, 940));
      });

      test('calcularMedianaGrauSetor com quantidade ímpar de vias', () {
        final v1 = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_4); // 500
        final v2 = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_6); // 700
        final v3 = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_8A); // 910

        expect(calcularMedianaGrauSetor([v1, v2, v3]), 700.0);
      });

      test('calcularMedianaGrauSetor com quantidade par de vias calcula a média dos dois centrais', () {
        final v1 = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_5); // 600
        final v2 = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_6); // 700
        final v3 = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_7A); // 810
        final v4 = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_8A); // 910

        // Centrais são 700 e 810 => média 755.0
        expect(calcularMedianaGrauSetor([v1, v2, v3, v4]), 755.0);
      });

      test('calcularMedianaGrauSetor é resiliente a outliers (outlier não distorce a falésia)', () {
        // Falésia com 5 vias fáceis (500 e 600) e 1 projeto isolado de 11a (1210)
        final vias = [
          Escalada()..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_4),
          Escalada()..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_4),
          Escalada()..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_5),
          Escalada()..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_5),
          Escalada()..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_5),
          Escalada()..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_11A),
        ];

        // Pesos: 500, 500, 600, 600, 600, 1210
        // Centrais (índices 2 e 3): 600 e 600 => mediana 600.0 (5º grau!)
        expect(calcularMedianaGrauSetor(vias), 600.0);
      });

      test('calcularMedianaGrauSetor funciona para setor misto com vias e boulders', () {
        final via = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_5); // ~600
        final boulder = Escalada()
          ..boulder = (Boulder()..dificuldade = GrauBoulder_GrauBoulder.V1); // ~600
        final viaDificil = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_8A); // 910

        final mediana = calcularMedianaGrauSetor([via, boulder, viaDificil]);
        expect(mediana, inInclusiveRange(580.0, 650.0));
      });

      test('calcularMedianaGrauSetor para lista vazia ou indefinida retorna sentinela 9998.0', () {
        expect(calcularMedianaGrauSetor([]), 9998.0);

        final indefinida = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.INDEFINIDO);
        expect(calcularMedianaGrauSetor([indefinida]), 9998.0);
      });

      test('formatarFaixaGrausSetor retorna faixa formatada do setor', () {
        final v1 = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_5);
        final v2 = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_8A);

        expect(formatarFaixaGrausSetor([v1, v2]), '5º a 8a');
      });

      test('formatarFaixaGrausSetor com único grau ou vazio', () {
        expect(formatarFaixaGrausSetor([]), '');

        final v1 = Escalada()
          ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_7A);
        expect(formatarFaixaGrausSetor([v1]), '7a');
      });
    });

    group('EstadoFiltrosUnificado', () {
      late List<ItemIndiceEscalada> todasEscaladas;
      late List<SetorOuGrupo> todosSetores;
      late Setor setorFacil;
      late Setor setorForte;
      late Setor setorApenasBoulder;

      setUp(() {
        setorFacil = Setor()..nome = 'Setor Escola';
        setorForte = Setor()..nome = 'Setor Falésia Alta';
        setorApenasBoulder = Setor()..nome = 'Bloco Solitário';

        final via1 = Escalada()
          ..viaEsportiva = (ViaEsportiva()
            ..nome = 'Via Aprendiz'
            ..dificuldade = GrauVia_GrauVia.BR_4
            ..destaque = false
            ..conquistadores.add('Alice'));

        final via2 = Escalada()
          ..viaEsportiva = (ViaEsportiva()
            ..nome = 'Via Desafio'
            ..dificuldade = GrauVia_GrauVia.BR_8A
            ..destaque = true
            ..conquistadores.add('Bob'));

        final boulder1 = Escalada()
          ..boulder = (Boulder()
            ..nome = 'Boulder V1'
            ..dificuldade = GrauBoulder_GrauBoulder.V1
            ..destaque = false
            ..conquistadores.add('Carlos'));

        todasEscaladas = [
          ItemIndiceEscalada(escalada: via1, setor: setorFacil, cragId: 'pico_1'),
          ItemIndiceEscalada(escalada: via2, setor: setorForte, cragId: 'pico_1'),
          ItemIndiceEscalada(escalada: boulder1, setor: setorApenasBoulder, cragId: 'pico_1'),
        ];

        todosSetores = [
          SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setorFacil),
          SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setorForte),
          SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setorApenasBoulder),
        ];
      });

      test('estado inicial sem filtros reporta temFiltrosAtivos false', () {
        const estado = EstadoFiltrosUnificado();
        expect(estado.temFiltrosAtivos, isFalse);
      });

      test('filtra escaladas por modalidade específica e faixa de grau', () {
        final estado = const EstadoFiltrosUnificado(
          minGrauPorModalidade: {'Esportiva': 800},
        );
        expect(estado.temFiltrosAtivos, isTrue);

        final esportivas = estado.filtrarEscaladas(todasEscaladas, modalidadeEspecifica: 'Esportiva');
        expect(esportivas.map((e) => e.nome), ['Via Desafio']);
      });

      test('filtra setores ocultando setores sem escaladas correspondentes', () {
        final estado = const EstadoFiltrosUnificado(
          minGrauPorModalidade: {'Esportiva': 800},
          modalidadesAtivas: {'Esportiva'},
        );

        final setoresFiltrados = estado.filtrarSetores(todosSetores, todasEscaladas);
        // Apenas 'Setor Falésia Alta' possui via esportiva >= 800 (Via Desafio 8a)
        expect(setoresFiltrados.length, 1);
        expect(setoresFiltrados.first.setor.conteudo.nome, 'Setor Falésia Alta');
      });

      test('desativar modalidade oculta setores exclusivos daquela modalidade', () {
        final estado = const EstadoFiltrosUnificado(
          modalidadesAtivas: {'Esportiva'},
        );

        final setoresFiltrados = estado.filtrarSetores(todosSetores, todasEscaladas);
        // 'Bloco Solitário' possui apenas Boulder, logo é excluído quando Boulder está inativo
        expect(setoresFiltrados.map((s) => s.setor.conteudo.nome), [
          'Setor Escola',
          'Setor Falésia Alta',
        ]);
      });

      test('ordenação de setores por GRAU crescente e decrescente', () {
        final estadoCrescente = const EstadoFiltrosUnificado(
          tipoOrdenacao: TipoOrdenacaoExploracao.grau,
          direcaoCrescente: true,
        );
        final setoresCrescentes = estadoCrescente.filtrarSetores(todosSetores, todasEscaladas);
        expect(setoresCrescentes.map((s) => s.setor.conteudo.nome), [
          'Setor Escola', // 4º (peso 500)
          'Bloco Solitário', // V1 (peso 650)
          'Setor Falésia Alta', // 8a (peso 910)
        ]);

        final estadoDecrescente = const EstadoFiltrosUnificado(
          tipoOrdenacao: TipoOrdenacaoExploracao.grau,
          direcaoCrescente: false,
        );
        final setoresDecrescentes = estadoDecrescente.filtrarSetores(todosSetores, todasEscaladas);
        expect(setoresDecrescentes.map((s) => s.setor.conteudo.nome), [
          'Setor Falésia Alta',
          'Bloco Solitário',
          'Setor Escola',
        ]);
      });

      test('ordenação de setores ALFABÉTICA A-Z e Z-A', () {
        final estadoAsc = const EstadoFiltrosUnificado(
          tipoOrdenacao: TipoOrdenacaoExploracao.alfabetico,
          direcaoCrescente: true,
        );
        final setoresAsc = estadoAsc.filtrarSetores(todosSetores, todasEscaladas);
        expect(setoresAsc.map((s) => s.setor.conteudo.nome), [
          'Bloco Solitário',
          'Setor Escola',
          'Setor Falésia Alta',
        ]);

        final estadoDesc = const EstadoFiltrosUnificado(
          tipoOrdenacao: TipoOrdenacaoExploracao.alfabetico,
          direcaoCrescente: false,
        );
        final setoresDesc = estadoDesc.filtrarSetores(todosSetores, todasEscaladas);
        expect(setoresDesc.map((s) => s.setor.conteudo.nome), [
          'Setor Falésia Alta',
          'Setor Escola',
          'Bloco Solitário',
        ]);
      });

      test('formatação de contadores nas abas com e sem filtros e isolamento por modalidade', () {
        const estadoSemFiltro = EstadoFiltrosUnificado();
        expect(estadoSemFiltro.obterContadorSetores(todosSetores, todasEscaladas), '(3)');
        expect(estadoSemFiltro.obterContadorModalidade('Esportiva', todasEscaladas), '(2)');
        expect(estadoSemFiltro.obterContadorModalidade('Boulder', todasEscaladas), '(1)');

        // Quando há apenas filtro de grau de via e/ou modalidadesAtivas de via,
        // a aba 'Boulder' ignora esses filtros e mantém contador limpo '(1)'.
        final estadoComFiltroVia = const EstadoFiltrosUnificado(
          minGrauPorModalidade: {'Esportiva': 800},
          modalidadesAtivas: {'Esportiva'},
        );
        expect(estadoComFiltroVia.obterContadorSetores(todosSetores, todasEscaladas), '(1/3)');
        expect(estadoComFiltroVia.obterContadorModalidade('Esportiva', todasEscaladas), '(1/2)');
        expect(estadoComFiltroVia.obterContadorModalidade('Boulder', todasEscaladas), '(1)');

        // Quando há filtro transversal (apenasClassicas), afeta também a aba 'Boulder'
        final estadoComClassicas = const EstadoFiltrosUnificado(
          apenasClassicas: true,
        );
        expect(estadoComClassicas.obterContadorSetores(todosSetores, todasEscaladas), '(1/3)');
        expect(estadoComClassicas.obterContadorModalidade('Esportiva', todasEscaladas), '(1/2)');
        expect(estadoComClassicas.obterContadorModalidade('Boulder', todasEscaladas), '(0/1)');
      });

      test('copyWith e flags de limpeza de EstadoFiltrosUnificado', () {
        const base = EstadoFiltrosUnificado(
          modalidadesAtivas: {'Esportiva'},
          minGrauPorModalidade: {'Esportiva': 500},
          maxGrauPorModalidade: {'Esportiva': 900},
          setores: {'Setor 1'},
          grupos: {'Grupo 1'},
          conquistadores: {'Carlos'},
          apenasClassicas: true,
          termoBusca: 'via',
          tipoOrdenacao: TipoOrdenacaoExploracao.grau,
          direcaoCrescente: false,
        );

        final atualizado = base.copyWith(
          modalidadesAtivas: {'Boulder'},
          minGrauPorModalidade: {'Boulder': 600},
          maxGrauPorModalidade: {'Boulder': 1000},
          setores: {'Setor 2'},
          grupos: {'Grupo 2'},
          conquistadores: {'Daniel'},
          apenasClassicas: false,
          termoBusca: 'boulder',
          tipoOrdenacao: TipoOrdenacaoExploracao.alfabetico,
          direcaoCrescente: true,
        );

        expect(atualizado.modalidadesAtivas, {'Boulder'});
        expect(atualizado.setores, {'Setor 2'});
        expect(atualizado.grupos, {'Grupo 2'});
        expect(atualizado.conquistadores, {'Daniel'});
        expect(atualizado.apenasClassicas, isFalse);
        expect(atualizado.termoBusca, 'boulder');
        expect(atualizado.tipoOrdenacao, TipoOrdenacaoExploracao.alfabetico);
        expect(atualizado.direcaoCrescente, isTrue);

        final limpo = atualizado.copyWith(
          clearSetores: true,
          clearGrupos: true,
          clearConquistadores: true,
        );
        expect(limpo.setores, isEmpty);
        expect(limpo.grupos, isEmpty);
        expect(limpo.conquistadores, isEmpty);
      });

      test('filtragem de escaladas com conquistadores, clássicas e termo de busca', () {
        final escaladaComConquistador = Escalada(
          viaEsportiva: ViaEsportiva(
            nome: 'Via do André',
            dificuldade: GrauVia_GrauVia.BR_7A,
            conquistadores: ['André'],
            destaque: true,
          ),
        );
        final itemComConq = ItemIndiceEscalada(
          escalada: escaladaComConquistador,
          setor: Setor(nome: 'Setor Alto'),
          cragId: 'crag1',
        );

        const estadoConq = EstadoFiltrosUnificado(conquistadores: {'André'});
        expect(estadoConq.filtrarEscaladas([itemComConq]), hasLength(1));

        const estadoOutroConq = EstadoFiltrosUnificado(conquistadores: {'Outro'});
        expect(estadoOutroConq.filtrarEscaladas([itemComConq]), isEmpty);

        const estadoBusca = EstadoFiltrosUnificado(termoBusca: 'André');
        expect(estadoBusca.filtrarEscaladas([itemComConq]), hasLength(1));

        const estadoBuscaInexistente = EstadoFiltrosUnificado(termoBusca: 'xyz123');
        expect(estadoBuscaInexistente.filtrarEscaladas([itemComConq]), isEmpty);

        const estadoPadraoDesc = EstadoFiltrosUnificado(
          tipoOrdenacao: TipoOrdenacaoExploracao.padrao,
          direcaoCrescente: false,
        );
        final invertido = estadoPadraoDesc.filtrarEscaladas(todasEscaladas);
        expect(invertido.first.nome, todasEscaladas.last.nome);
      });

      test('obterNomeSetorOuGrupo e filtragem com Grupo', () {
        final grupoMsg = Grupo(
          nome: 'Complexo Central',
          setores: [
            ArquivoSetor(
              conteudo: Setor(
                nome: 'Setor Sub 1',
                escaladas: [
                  Escalada(
                    viaEsportiva: ViaEsportiva(
                      nome: 'Via Grupo',
                      dificuldade: GrauVia_GrauVia.BR_6SUP,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
        final sgGrupo = SetorOuGrupo(grupo: ArquivoGrupo(conteudo: grupoMsg));
        expect(EstadoFiltrosUnificado.obterNomeSetorOuGrupo(sgGrupo), 'Complexo Central');

        final itemGrupo = ItemIndiceEscalada(
          escalada: grupoMsg.setores.first.conteudo.escaladas.first,
          setor: grupoMsg.setores.first.conteudo,
          grupo: grupoMsg,
          cragId: 'crag1',
        );

        const estadoGrupo = EstadoFiltrosUnificado(grupos: {'Complexo Central'});
        final filtrados = estadoGrupo.filtrarSetores([sgGrupo], [itemGrupo]);
        expect(filtrados, hasLength(1));

        const estadoOutroGrupo = EstadoFiltrosUnificado(grupos: {'Outro Grupo'});
        final filtradosOutro = estadoOutroGrupo.filtrarSetores([sgGrupo], [itemGrupo]);
        expect(filtradosOutro, isEmpty);
      });

      test('filtrarEscaladas unifica filtro de localização quando setores E grupos são selecionados', () {
        final itemSetorA = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via A', dificuldade: GrauVia_GrauVia.BR_5)),
          setor: Setor(nome: 'Setor A'),
          cragId: 'crag1',
        );
        final grupoG = Grupo(nome: 'Grupo G');
        final itemGrupoG = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via G', dificuldade: GrauVia_GrauVia.BR_6SUP)),
          setor: Setor(nome: 'Setor B'),
          grupo: grupoG,
          cragId: 'crag1',
        );
        final itemOutro = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via Outra', dificuldade: GrauVia_GrauVia.BR_7A)),
          setor: Setor(nome: 'Setor C'),
          cragId: 'crag1',
        );

        // Quando o usuário seleciona Setor A e Grupo G no filtro de localização:
        const estadoLocalizacao = EstadoFiltrosUnificado(
          setores: {'Setor A'},
          grupos: {'Grupo G'},
        );

        final filtrados = estadoLocalizacao.filtrarEscaladas([itemSetorA, itemGrupoG, itemOutro]);
        // Deve retornar ambas (Via A e Via G) e excluir Via Outra
        expect(filtrados.map((i) => i.nome).toSet(), {'Via A', 'Via G'});
      });

      test('obterCategoriaGrau mapeia corretamente para Via ou Boulder', () {
        expect(EstadoFiltrosUnificado.obterCategoriaGrau('Esportiva'), 'Via');
        expect(EstadoFiltrosUnificado.obterCategoriaGrau('Esportivas'), 'Via');
        expect(EstadoFiltrosUnificado.obterCategoriaGrau('Tradicional'), 'Via');
        expect(EstadoFiltrosUnificado.obterCategoriaGrau('Top Rope'), 'Via');
        expect(EstadoFiltrosUnificado.obterCategoriaGrau('Artificial'), 'Via');
        expect(EstadoFiltrosUnificado.obterCategoriaGrau('Boulder'), 'Boulder');
        expect(EstadoFiltrosUnificado.obterCategoriaGrau('Boulders'), 'Boulder');
        expect(EstadoFiltrosUnificado.obterCategoriaGrau('boulder'), 'Boulder');
        expect(EstadoFiltrosUnificado.obterCategoriaGrau('boulders'), 'Boulder');
        expect(EstadoFiltrosUnificado.obterCategoriaGrau('BOULDER'), 'Boulder');
      });

      test('filtro de grau com chave "Via" restringe vias e oculta boulders na visão de setores, mas isola aba Boulder', () {
        final viaEspFacil = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Esp Fácil', dificuldade: GrauVia_GrauVia.BR_5)),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final viaEspDificil = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Esp Difícil', dificuldade: GrauVia_GrauVia.BR_8A)),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final viaTradFacil = ItemIndiceEscalada(
          escalada: Escalada(viaMovel: ViaMovel(nome: 'Trad Fácil', dificuldade: GrauVia_GrauVia.BR_5)),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final boulder = ItemIndiceEscalada(
          escalada: Escalada(boulder: Boulder(nome: 'Bloco', dificuldade: GrauBoulder_GrauBoulder.V2)),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );

        // Filtro de vias exigindo no mínimo 8a (valor 910)
        const estadoVias = EstadoFiltrosUnificado(
          minGrauPorModalidade: {'Via': 910},
        );

        final todosItens = [viaEspFacil, viaEspDificil, viaTradFacil, boulder];
        final filtradosSetores = estadoVias.filtrarEscaladas(todosItens);

        // Na visão de setores (modalidadeEspecifica == null), apenas Esp Difícil permanece (Boulder é ocultado)
        expect(filtradosSetores.map((e) => e.nome).toSet(), {'Esp Difícil'});

        // Na aba específica 'Boulder', o filtro de grau de 'Via' é ignorado e o boulder aparece normalmente
        final filtradosAbaBoulder = estadoVias.filtrarEscaladas(todosItens, modalidadeEspecifica: 'Boulder');
        expect(filtradosAbaBoulder.map((e) => e.nome).toSet(), {'Bloco'});
      });

      test('filtro de grau com chave "Boulder" restringe boulders e oculta vias na visão de setores, mas isola aba Esportiva', () {
        final via = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via Qualquer', dificuldade: GrauVia_GrauVia.BR_5)),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final boulderFacil = ItemIndiceEscalada(
          escalada: Escalada(boulder: Boulder(nome: 'V1', dificuldade: GrauBoulder_GrauBoulder.V1)),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final boulderDificil = ItemIndiceEscalada(
          escalada: Escalada(boulder: Boulder(nome: 'V5', dificuldade: GrauBoulder_GrauBoulder.V5)),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );

        // Filtro de boulder exigindo no mínimo V4 (valor 500)
        const estadoBoulder = EstadoFiltrosUnificado(
          minGrauPorModalidade: {'Boulder': 500},
        );

        final todosItens = [via, boulderFacil, boulderDificil];
        final filtradosSetores = estadoBoulder.filtrarEscaladas(todosItens);

        // Na visão de setores, apenas o V5 permanece (Via é ocultada)
        expect(filtradosSetores.map((e) => e.nome).toSet(), {'V5'});

        // Na aba específica 'Esportiva', o filtro de grau de 'Boulder' é ignorado e a via aparece normalmente
        final filtradosAbaEsportiva = estadoBoulder.filtrarEscaladas(todosItens, modalidadeEspecifica: 'Esportiva');
        expect(filtradosAbaEsportiva.map((e) => e.nome).toSet(), {'Via Qualquer'});
      });

      test('filtro de grau simultâneo em Via e Boulder mantém ambas as categorias filtradas na visão de setores', () {
        final viaFacil = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via 5º', dificuldade: GrauVia_GrauVia.BR_5)),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final viaDificil = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via 8a', dificuldade: GrauVia_GrauVia.BR_8A)),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final boulderFacil = ItemIndiceEscalada(
          escalada: Escalada(boulder: Boulder(nome: 'V1', dificuldade: GrauBoulder_GrauBoulder.V1)),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final boulderDificil = ItemIndiceEscalada(
          escalada: Escalada(boulder: Boulder(nome: 'V5', dificuldade: GrauBoulder_GrauBoulder.V5)),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );

        const estadoAmbos = EstadoFiltrosUnificado(
          minGrauPorModalidade: {'Via': 800, 'Boulder': 500},
        );

        final filtrados = estadoAmbos.filtrarEscaladas([viaFacil, viaDificil, boulderFacil, boulderDificil]);
        expect(filtrados.map((e) => e.nome).toSet(), {'Via 8a', 'V5'});
      });

      test('categoriasComFiltroGrau, isModalidadeAtivaNosSetores, isCategoriaAtivaNosSetores e temFiltrosAtivosParaModalidade', () {
        const estadoVazio = EstadoFiltrosUnificado();
        expect(estadoVazio.categoriasComFiltroGrau, isEmpty);
        expect(estadoVazio.isModalidadeAtivaNosSetores('Esportiva'), isTrue);
        expect(estadoVazio.isModalidadeAtivaNosSetores('Boulder'), isTrue);
        expect(estadoVazio.isCategoriaAtivaNosSetores('Via', ['Esportiva', 'Boulder']), isTrue);
        expect(estadoVazio.isCategoriaAtivaNosSetores('Boulder', ['Esportiva', 'Boulder']), isTrue);
        expect(estadoVazio.temFiltrosAtivosParaModalidade('Esportiva'), isFalse);
        expect(estadoVazio.temFiltrosAtivosParaModalidade('Boulder'), isFalse);

        const estadoFiltroGrauVia = EstadoFiltrosUnificado(
          minGrauPorModalidade: {'Via': 700},
        );
        expect(estadoFiltroGrauVia.categoriasComFiltroGrau, {'Via'});
        expect(estadoFiltroGrauVia.isModalidadeAtivaNosSetores('Esportiva'), isTrue);
        expect(estadoFiltroGrauVia.isModalidadeAtivaNosSetores('Móvel'), isTrue);
        expect(estadoFiltroGrauVia.isModalidadeAtivaNosSetores('Boulder'), isFalse);
        expect(estadoFiltroGrauVia.isCategoriaAtivaNosSetores('Via', ['Esportiva', 'Boulder']), isTrue);
        expect(estadoFiltroGrauVia.isCategoriaAtivaNosSetores('Boulder', ['Esportiva', 'Boulder']), isFalse);
        expect(estadoFiltroGrauVia.isCategoriaAtivaNosSetores('Via', const []), isTrue);
        expect(estadoFiltroGrauVia.isCategoriaAtivaNosSetores('Boulder', const []), isFalse);
        expect(estadoFiltroGrauVia.temFiltrosAtivosParaModalidade('Esportiva'), isTrue);
        expect(estadoFiltroGrauVia.temFiltrosAtivosParaModalidade('Boulder'), isFalse);

        const estadoModalidadeExplicita = EstadoFiltrosUnificado(
          modalidadesAtivas: {'Boulder'},
        );
        expect(estadoModalidadeExplicita.isModalidadeAtivaNosSetores('Esportiva'), isFalse);
        expect(estadoModalidadeExplicita.isModalidadeAtivaNosSetores('Boulder'), isTrue);
        expect(estadoModalidadeExplicita.isCategoriaAtivaNosSetores('Via', ['Esportiva', 'Boulder']), isFalse);
        expect(estadoModalidadeExplicita.isCategoriaAtivaNosSetores('Boulder', ['Esportiva', 'Boulder']), isTrue);
        // Na aba específica de modalidade, modalidadesAtivas é ignorado:
        expect(estadoModalidadeExplicita.temFiltrosAtivosParaModalidade('Esportiva'), isFalse);
        expect(estadoModalidadeExplicita.temFiltrosAtivosParaModalidade('Boulder'), isFalse);
      });
    });

    group('calcularFaixasGrauDisponiveis', () {
      test('calcula corretamente a amplitude de graus para Vias e Boulders em conjunto', () {
        final via1 = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via Fácil', dificuldade: GrauVia_GrauVia.BR_4)), // 500
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final via2 = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via Média', dificuldade: GrauVia_GrauVia.BR_7A)), // 810
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final via3 = ItemIndiceEscalada(
          escalada: Escalada(viaMovel: ViaMovel(nome: 'Via Dura', dificuldade: GrauVia_GrauVia.BR_9A)), // 1010
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final boulder1 = ItemIndiceEscalada(
          escalada: Escalada(boulder: Boulder(nome: 'V2', dificuldade: GrauBoulder_GrauBoulder.V2)), // 300
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );
        final boulder2 = ItemIndiceEscalada(
          escalada: Escalada(boulder: Boulder(nome: 'V8', dificuldade: GrauBoulder_GrauBoulder.V8)), // 900
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );

        final faixas = calcularFaixasGrauDisponiveis([via1, via2, via3, boulder1, boulder2]);

        expect(faixas.containsKey('Via'), isTrue);
        expect(faixas['Via']!.minValor, 500);
        expect(faixas['Via']!.maxValor, 1010);

        expect(faixas.containsKey('Boulder'), isTrue);
        expect(faixas['Boulder']!.minValor, 300);
        expect(faixas['Boulder']!.maxValor, 900);
      });

      test('lida com pico com apenas uma escalada ou grau único', () {
        final viaUnica = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via 6º', dificuldade: GrauVia_GrauVia.BR_6)), // 700
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );

        final faixas = calcularFaixasGrauDisponiveis([viaUnica]);

        expect(faixas.containsKey('Via'), isTrue);
        expect(faixas['Via']!.minValor, 700);
        expect(faixas['Via']!.maxValor, 700);
        expect(faixas.containsKey('Boulder'), isFalse);
      });

      test('retorna mapa vazio para lista sem escaladas ou sem graduações válidas', () {
        expect(calcularFaixasGrauDisponiveis([]), isEmpty);

        final viaSemGrau = ItemIndiceEscalada(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via Projeto')),
          setor: Setor(nome: 'Setor 1'),
          cragId: 'c1',
        );

        expect(calcularFaixasGrauDisponiveis([viaSemGrau]), isEmpty);
      });

      test('FaixaGrauDisponivel implementa igualdade e toString de forma consistente', () {
        final faixa1 = FaixaGrauDisponivel(minValor: 500, maxValor: 900);
        final faixa2 = FaixaGrauDisponivel(minValor: 500, maxValor: 900);
        final faixa3 = FaixaGrauDisponivel(minValor: 600, maxValor: 900);

        expect(faixa1, equals(faixa2));
        expect(faixa1.hashCode, equals(faixa2.hashCode));
        expect(faixa1, isNot(equals(faixa3)));
        expect(faixa1.toString(), contains('500'));
        expect(faixa1.toString(), contains('900'));
      });

      test('ordena escaladas com mesmo grau por nome, filtra setores por grupos e ordena setores por padrao decrescente e empate de grau', () {
        final grupoA = Grupo(nome: 'Grupo A');
        final grupoB = Grupo(nome: 'Grupo B');
        final setorBeta = Setor(
          nome: 'Setor Beta',
          escaladas: [
            Escalada(
              viaEsportiva: ViaEsportiva(
                nome: 'Via B',
                dificuldade: GrauVia_GrauVia.BR_7A,
              ),
            ),
          ],
        );
        final setorAlfa = Setor(
          nome: 'Setor Alfa',
          escaladas: [
            Escalada(
              viaEsportiva: ViaEsportiva(
                nome: 'Via A',
                dificuldade: GrauVia_GrauVia.BR_7A,
              ),
            ),
          ],
        );
        final setorGrupoB = Setor(
          nome: 'Setor Excluido',
          escaladas: [
            Escalada(
              viaEsportiva: ViaEsportiva(
                nome: 'Via C',
                dificuldade: GrauVia_GrauVia.BR_5,
              ),
            ),
          ],
        );
        final setorSemEscaladas = Setor(nome: 'Setor Vazio');

        final todasEscaladas = [
          ItemIndiceEscalada(
            escalada: setorBeta.escaladas.first,
            setor: setorBeta,
            grupo: grupoA,
            cragId: 'c1',
          ),
          ItemIndiceEscalada(
            escalada: setorAlfa.escaladas.first,
            setor: setorAlfa,
            grupo: grupoA,
            cragId: 'c1',
          ),
          ItemIndiceEscalada(
            escalada: setorGrupoB.escaladas.first,
            setor: setorGrupoB,
            grupo: grupoB,
            cragId: 'c1',
          ),
        ];

        // Desempate alfabético na ordenação por grau de escaladas
        const estadoGrau = EstadoFiltrosUnificado(
          tipoOrdenacao: TipoOrdenacaoExploracao.grau,
          direcaoCrescente: true,
        );
        final ordenadas = estadoGrau.filtrarEscaladas(todasEscaladas);
        expect(ordenadas.map((e) => e.nome).toList(), equals(['Via C', 'Via A', 'Via B']));

        final itensEstrutura = [
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setorBeta)),
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setorAlfa)),
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setorGrupoB)),
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setorSemEscaladas)),
        ];

        // Filtro por grupos ignora setor do grupo B e mantém setor sem escaladas (grupo == null)
        const estadoGrupo = EstadoFiltrosUnificado(
          grupos: {'Grupo A'},
          tipoOrdenacao: TipoOrdenacaoExploracao.padrao,
          direcaoCrescente: false,
        );
        final filtradosGrupo = estadoGrupo.filtrarSetores(
          itensEstrutura,
          todasEscaladas,
        );
        expect(
          filtradosGrupo.map((sg) => sg.setor.conteudo.nome).toList(),
          equals(['Setor Alfa', 'Setor Beta']),
        );

        // Desempate alfabético na ordenação por mediana de grau entre setores
        final ordenadosGrau = estadoGrau.filtrarSetores(
          [
            SetorOuGrupo(setor: ArquivoSetor(conteudo: setorBeta)),
            SetorOuGrupo(setor: ArquivoSetor(conteudo: setorAlfa)),
          ],
          todasEscaladas,
        );
        expect(
          ordenadosGrau.map((sg) => sg.setor.conteudo.nome).toList(),
          equals(['Setor Alfa', 'Setor Beta']),
        );

        // Setor sem escaladas com filtro de grupos exercita orElse quando ainda não há filtros de via ativos
        final somenteGrupo = const EstadoFiltrosUnificado(grupos: {'Grupo A'})
            .filtrarSetores(
          [SetorOuGrupo(setor: ArquivoSetor(conteudo: setorSemEscaladas))],
          todasEscaladas,
        );
        expect(somenteGrupo, isEmpty);
      });
    });
  });
}

