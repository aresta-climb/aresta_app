// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/utils/extrator_detalhes_tecnicos_via.dart';
import 'package:frontend/widgets/mapa_thumbnail.dart';
import 'package:frontend/widgets/via/bolha_alerta_seguranca_via.dart';
import 'package:frontend/widgets/via/cabecalho_e_heroi_via.dart';
import 'package:frontend/widgets/via/grafico_consenso_grau_via.dart';

void main() {
  Widget envolver(Widget filho) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: Scaffold(body: SingleChildScrollView(child: filho)),
    );
  }

  testWidgets(
    'CabecalhoIdentidadeVia e CartaoGrauVia renderizam identidade, estado vazio e consenso em tela estreita',
    (tester) async {
      final escalada = Escalada(
        viaEsportiva: ViaEsportiva(nome: 'Aresta Solar', destaque: true),
      );

      await tester.pumpWidget(
        envolver(
          SizedBox(
            width: 220,
            child: Column(
              children: [
                CabecalhoIdentidadeVia(
                  nomeEscalada: 'Aresta Solar',
                  modalidade: 'Esportiva',
                  ehDestaque: true,
                  cragId: 'crag1',
                  escalada: escalada,
                  setor: Setor(nome: 'Principal'),
                  grupo: Grupo(nome: 'Norte'),
                ),
                CartaoGrauVia(
                  rotuloGrauOficial: 'GRAU OFICIAL',
                  grauOficial: null,
                  complementoGrauOficial: 'Guia Oficial / Conquistador',
                  atributoProtecoes: const AtributoTecnicoVia(
                    icone: TipoIconeAtributoVia.protecoes,
                    rotulo: 'PROTEÇÕES',
                    valor: '9+2',
                  ),
                  apresentacaoConsenso: ApresentacaoConsensoGrauVia.semVotos(),
                ),
                const CartaoGrauVia(
                  rotuloGrauOficial: 'GRAU OFICIAL',
                  grauOficial: '7c',
                  complementoGrauOficial: 'Guia Oficial / Conquistador',
                  apresentacaoConsenso: ApresentacaoConsensoGrauVia(
                    possuiVotos: true,
                    grauSugerido: '7c',
                    subtituloTendencia: '5 avaliações',
                    tituloDistribuicao: '',
                    votosSuaves: 0,
                    votosJustos: 5,
                    votosDuros: 0,
                    faixasDistribuicao: [],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Aresta Solar'), findsOneWidget);
      expect(find.text('ESPORTIVA'), findsOneWidget);
      expect(find.text('CLÁSSICA'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.text('9+2'), findsOneWidget);
      expect(find.byKey(const Key('bloco_protecoes_destaque_via')), findsOneWidget);
      expect(find.byKey(const Key('faixa_consenso_compacta_via')), findsOneWidget);
      expect(find.byKey(const Key('bloco_consenso_ativo_via')), findsOneWidget);
      expect(find.text('Sem votos'), findsOneWidget);
      expect(find.text('5 avaliações'), findsOneWidget);
    },
  );

  testWidgets(
    'AreaHeroiTopoGrauVia e SecaoMapaCroquiVia renderizam bolha flutuante, miniatura e botão de croqui',
    (tester) async {
      AlertaSegurancaVia? alertaTocado;
      var clicouCroqui = false;
      final alerta = AlertaSegurancaVia.criar(
        uid: 'alertaTopo0001',
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.fauna,
      );
      final consenso = ExtratorDetalhesTecnicosVia.construirApresentacaoConsenso(
        const ConsensoGrauVia(
          grauSugerido: '7b',
          totalVotos: 10,
          distribuicaoDeltas: {1: 8, 0: 2},
        ),
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        ehBoulder: false,
      );

      await tester.pumpWidget(
        envolver(
          AreaHeroiTopoGrauVia(
            estadoCroqui: const EstadoCroquiVia(
              itensNavegacaoCroqui: [
                CarrosselItemData(mapaCaminhoImagem: 'mapas/setor.webp'),
              ],
            ),
            cragId: 'crag1',
            nomeEscalada: 'Deslize',
            aoAbrirCroquiInterativo: () => clicouCroqui = true,
            exibirCartaoGrau: true,
            rotuloGrauOficial: 'GRAU OFICIAL',
            grauOficial: '7a',
            complementoGrauOficial: 'Guia Oficial / Conquistador',
            atributoProtecoes: const AtributoTecnicoVia(
              icone: TipoIconeAtributoVia.protecoes,
              rotulo: 'PROTEÇÕES',
              valor: '11+2',
            ),
            apresentacaoConsenso: consenso,
            alertasAtivos: [alerta],
            aoTocarAlerta: (a) => alertaTocado = a,
          ),
        ),
      );

      expect(find.text('VER NO CROQUI INTERATIVO'), findsOneWidget);
      expect(find.text('11+2'), findsOneWidget);
      expect(find.text('7b (+1)'), findsOneWidget);
      expect(find.byType(BolhaEmojiAlertaVia), findsOneWidget);
      expect(
        tester.getSize(find.byType(BolhaEmojiAlertaVia)).height,
        lessThanOrEqualTo(16.0),
      );

      await tester.tap(find.text('VER NO CROQUI INTERATIVO'));
      expect(clicouCroqui, isTrue);

      await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
      expect(alertaTocado?.uid, 'alertaTopo0001');

      // Sem cartão de grau (ex.: Highline com alerta ativo)
      await tester.pumpWidget(
        envolver(
          AreaHeroiTopoGrauVia(
            estadoCroqui: const EstadoCroquiVia(),
            cragId: 'crag1',
            nomeEscalada: 'Fita Alta',
            aoAbrirCroquiInterativo: () {},
            exibirCartaoGrau: false,
            rotuloGrauOficial: 'GRAU OFICIAL',
            grauOficial: null,
            complementoGrauOficial: '',
            apresentacaoConsenso: null,
            alertasAtivos: [alerta],
            aoTocarAlerta: (_) {},
          ),
        ),
      );
      expect(find.byType(BolhaEmojiAlertaVia), findsOneWidget);
      final tamanhoHeroiSemGrau = tester.getSize(
        find.byType(AreaHeroiTopoGrauVia),
      );
      expect(tamanhoHeroiSemGrau.height, lessThanOrEqualTo(20.0));

      // Miniatura direta com rótulo da linha e CartaoGrauVia sem consenso
      await tester.pumpWidget(
        envolver(
          Column(
            children: [
              const CartaoGrauVia(
                rotuloGrauOficial: 'GRAU OFICIAL',
                grauOficial: '7a',
                complementoGrauOficial: 'Guia Oficial / Conquistador',
              ),
              SecaoMapaCroquiVia(
                cragId: 'crag1',
                nomeEscalada: 'Via Própria',
                estadoCroqui: EstadoCroquiVia(
                  mapasMiniatura: [
                    Mapa(
                      caminhoImagemMapa: 'mapas/proprio.webp',
                      larguraMapa: 1000,
                      alturaMapa: 800,
                    ),
                  ],
                  possuiMapaExclusivoEscalada: true,
                  aspectRatioMiniatura: 1.25,
                  rotuloLinhaNoMapa: '4',
                  itensCarrosselMiniatura: const [
                    CarrosselItemData(mapaCaminhoImagem: 'mapas/proprio.webp'),
                  ],
                ),
                aoAbrirCroquiInterativo: () {},
              ),
            ],
          ),
        ),
      );
      expect(find.byType(MapaThumbnail), findsOneWidget);
      expect(find.text('Linha #4'), findsOneWidget);

      // Quando o mapa é apenas herdado do setor (sem foto exclusiva da escalada),
      // exibe botão compacto em vez do MapaThumbnail gigante
      await tester.pumpWidget(
        envolver(
          SecaoMapaCroquiVia(
            cragId: 'crag1',
            nomeEscalada: 'Via Só No Mapa Do Setor',
            estadoCroqui: EstadoCroquiVia(
              mapasMiniatura: [
                Mapa(
                  caminhoImagemMapa: 'mapas/setor.webp',
                  larguraMapa: 1000,
                  alturaMapa: 800,
                ),
              ],
              possuiMapaExclusivoEscalada: false,
              rotuloLinhaNoMapa: '18',
              itensNavegacaoCroqui: const [
                CarrosselItemData(mapaCaminhoImagem: 'mapas/setor.webp'),
              ],
            ),
            aoAbrirCroquiInterativo: () {},
          ),
        ),
      );
      expect(find.byType(MapaThumbnail), findsNothing);
      expect(find.text('VER NO CROQUI INTERATIVO'), findsOneWidget);
      expect(find.text('Linha #18'), findsOneWidget);

      // Em largura móvel padrão (360px), Grau Oficial e Proteções ficam lado a lado no topo
      // enquanto o consenso sem votos ocupa faixa compacta inferior
      await tester.pumpWidget(
        envolver(
          SizedBox(
            width: 360,
            child: CartaoGrauVia(
              rotuloGrauOficial: 'GRAU OFICIAL',
              grauOficial: '8a',
              complementoGrauOficial: 'Guia Oficial / Conquistador',
              atributoProtecoes: const AtributoTecnicoVia(
                icone: TipoIconeAtributoVia.protecoes,
                rotulo: 'PROTEÇÕES',
                valor: '12+2',
              ),
              apresentacaoConsenso: ApresentacaoConsensoGrauVia.semVotos(),
            ),
          ),
        ),
      );
      final centroGrauY = tester.getCenter(find.text('8a')).dy;
      final centroProtecoesY = tester.getCenter(find.text('12+2')).dy;
      expect((centroGrauY - centroProtecoesY).abs(), lessThanOrEqualTo(4.0));
      final topoFaixaConsensoY = tester
          .getTopLeft(find.byKey(const Key('faixa_consenso_compacta_via')))
          .dy;
      expect(topoFaixaConsensoY, greaterThan(centroGrauY));
      expect(find.text('Sem votos'), findsOneWidget);
      expect(find.text('Registre sua ascensão para avaliar'), findsOneWidget);
    },
  );

  testWidgets(
    'CartaoGrauVia permanece 100% estático sem pílulas de voto, ocultando consenso com < 3 votos e revelando anel e barras a partir de 3 votos',
    (tester) async {
      final apresentacaoDoisVotos =
          ExtratorDetalhesTecnicosVia.construirApresentacaoConsenso(
            const ConsensoGrauVia(
              grauSugerido: '7b',
              totalVotos: 2,
              distribuicaoDeltas: {1: 2},
            ),
            codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
            ehBoulder: false,
          );

      await tester.pumpWidget(
        envolver(
          SizedBox(
            width: 360,
            child: CartaoGrauVia(
              rotuloGrauOficial: 'GRAU OFICIAL',
              grauOficial: '7a',
              complementoGrauOficial: 'Guia Oficial / Conquistador',
              apresentacaoConsenso: apresentacaoDoisVotos,
            ),
          ),
        ),
      );

      expect(find.text('Em formação'), findsOneWidget);
      expect(find.text('Mínimo de 3 votos (2/3)'), findsOneWidget);
      expect(find.text('7b'), findsNothing);
      expect(find.byType(AnelConsensoGrauVia), findsNothing);
      expect(find.byType(BarrasDistribuicaoGrauVia), findsNothing);
      for (final delta in [-2, -1, 0, 1, 2]) {
        expect(find.byKey(Key('pilula_voto_grau_$delta')), findsNothing);
      }

      final apresentacaoTresVotos =
          ExtratorDetalhesTecnicosVia.construirApresentacaoConsenso(
            const ConsensoGrauVia(
              grauSugerido: '7b',
              totalVotos: 3,
              distribuicaoDeltas: {1: 2, 0: 1},
            ),
            codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
            ehBoulder: false,
          );

      await tester.pumpWidget(
        envolver(
          SizedBox(
            width: 360,
            child: CartaoGrauVia(
              rotuloGrauOficial: 'GRAU OFICIAL',
              grauOficial: '7a',
              complementoGrauOficial: 'Guia Oficial / Conquistador',
              apresentacaoConsenso: apresentacaoTresVotos,
            ),
          ),
        ),
      );

      expect(find.text('Em formação'), findsNothing);
      expect(find.text('7b'), findsOneWidget);
      expect(find.byType(AnelConsensoGrauVia), findsOneWidget);
      expect(find.byType(BarrasDistribuicaoGrauVia), findsOneWidget);
      for (final delta in [-2, -1, 0, 1, 2]) {
        expect(find.byKey(Key('pilula_voto_grau_$delta')), findsNothing);
      }
    },
  );
}
