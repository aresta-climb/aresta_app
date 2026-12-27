// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/utils/consulta_dataset.dart';
import 'package:frontend/view/view_models/mapa_interativo_view_model.dart';
import 'package:frontend/widgets/mapa_interativo/cartao_flutuante_mapa_interativo.dart';

void main() {
  testWidgets(
    'CartaoFlutuanteMapaInterativo pagina por botões e arrasto horizontal, renderiza todas as modalidades e navega na árvore',
    (tester) async {
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      addTearDown(() async => repo.repositorioCatalogo.fechar());
      const vm = MapaInterativoViewModel(cragId: 'cipo');

      final refVia = Mapa_Referencia(alvoUid: 'v1', pontosUids: ['p1']);
      final refBoulder = Mapa_Referencia(alvoUid: 'v2', pontosUids: ['p1']);
      final refMovel = Mapa_Referencia(alvoUid: 'v3', pontosUids: ['p1']);
      final refMulti = Mapa_Referencia(alvoUid: 'v4', pontosUids: ['p1']);
      final refHighline = Mapa_Referencia(alvoUid: 'v5', pontosUids: ['p1']);
      final refSetor = Mapa_Referencia(alvoUid: 's1', pontosUids: ['p1']);
      final refGrupo = Mapa_Referencia(alvoUid: 'g1', pontosUids: ['p1']);

      final setorAlvo = Setor(
        nome: 'Setor Norte',
        mapas: [Mapa(caminhoImagemMapa: 'mapas/setor.webp')],
      );
      final grupoAlvo = Grupo(
        nome: 'Grupo Central',
        mapas: [Mapa(caminhoImagemMapa: 'mapas/grupo.webp')],
      )..ensurePrecomputados().totalEscaladas = 12;

      final resolvidas = <Mapa_Referencia, ResolvedDataset>{
        refVia: ResolvedDataset(
          tipo: TipoEntidadeResolved.escalada,
          escalada: Escalada(
            uid: 'v1',
            viaEsportiva: ViaEsportiva(
              nome: 'Via Solar',
              dificuldade: GrauVia_GrauVia.BR_6SUP,
              quantidadeProtecoesIntermediarias: 6,
              quantidadeProtecoesParada: 2,
              descricao: 'Descrição **ótima**',
            ),
            mapas: [Mapa(caminhoImagemMapa: 'mapas/via.webp')],
          ),
        ),
        refBoulder: ResolvedDataset(
          tipo: TipoEntidadeResolved.escalada,
          escalada: Escalada(
            uid: 'v2',
            boulder: Boulder(
              nome: 'Bloco Zen',
              dificuldade: GrauBoulder_GrauBoulder.V4,
              descricao: 'Saída sentada',
            ),
          ),
        ),
        refMovel: ResolvedDataset(
          tipo: TipoEntidadeResolved.escalada,
          escalada: Escalada(
            uid: 'v3',
            viaMovel: ViaMovel(
              nome: 'Fenda Leste',
              dificuldade: GrauVia_GrauVia.BR_5,
              quantidadeProtecoesIntermediarias: 2,
              quantidadeProtecoesParada: 2,
              descricao: 'Camalots médios',
            ),
          ),
        ),
        refMulti: ResolvedDataset(
          tipo: TipoEntidadeResolved.escalada,
          escalada: Escalada(
            uid: 'v4',
            viaMultiplasEnfiadas: ViaMultiplasEnfiadas(
              nome: 'Paredão Real',
              dificuldadeMaxima: GrauVia_GrauVia.BR_7A,
              quantidadeCosturasIntermediarias: 10,
              quantidadeEquipamentosParada: 4,
              descricao: 'Três enfiadas',
            ),
          ),
        ),
        refHighline: ResolvedDataset(
          tipo: TipoEntidadeResolved.escalada,
          escalada: Escalada(
            uid: 'v5',
            highline: Highline(
              nome: 'Linha do Céu',
              distancia: 85,
              descricao: 'Fita dupla',
            ),
          ),
        ),
        refSetor: ResolvedDataset(
          tipo: TipoEntidadeResolved.setor,
          setor: setorAlvo,
        ),
        refGrupo: ResolvedDataset(
          tipo: TipoEntidadeResolved.grupo,
          grupo: grupoAlvo,
        ),
      };

      var indice = 0;
      var fechou = false;
      final acoes = <String>[];
      final listaRefs = [
        refVia,
        refBoulder,
        refMovel,
        refMulti,
        refHighline,
        refSetor,
        refGrupo,
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: CartaoFlutuanteMapaInterativo(
                  cragId: 'cipo',
                  mapa: Mapa(caminhoImagemMapa: 'm.webp'),
                  referencias: listaRefs,
                  referenciasResolvidas: resolvidas,
                  indiceFocado: indice,
                  initialSelectedId: null,
                  popOnActionIfOriginal: true,
                  setorContext: setorAlvo,
                  grupoContext: grupoAlvo,
                  notificadorTraducao: vm.obterNotificadorTraducao(),
                  aoMudarIndiceFocado: (novo) => setState(() => indice = novo),
                  aoFechar: () => fechou = true,
                  aoRegistrarAcaoEscalada: (via, acao) =>
                      acoes.add('$via:$acao'),
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('Via Solar'), findsOneWidget);
      expect(find.text('Descrição ótima'), findsOneWidget);

      // Aciona ação secundária (Ver mapas) da escalada
      await tester.tap(find.byIcon(Icons.map));
      await tester.pump();
      expect(acoes, contains('Via Solar:abrir_mapas_escalada'));

      // Avança pelas modalidades (Boulder, Móvel, Multienfiada, Highline, Setor, Grupo)
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('Bloco Zen'), findsOneWidget);

      await tester.fling(find.text('Bloco Zen'), const Offset(250, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('Via Solar'), findsOneWidget);

      await tester.fling(find.text('Via Solar'), const Offset(-250, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('Bloco Zen'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(find.text('Via Solar'), findsOneWidget);

      for (final nomeEsperado in [
        'Bloco Zen',
        'Fenda Leste',
        'Paredão Real',
        'Linha do Céu',
        'Setor Norte',
      ]) {
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pumpAndSettle();
        expect(find.text(nomeEsperado), findsOneWidget);
      }

      // Aciona ações secundária e primária do Setor
      await tester.tap(find.byIcon(Icons.map));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.open_in_new));
      await tester.pump();

      // Avança para Grupo e aciona ações secundária e primária
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('Grupo Central'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.map));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.open_in_new));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.close));
      expect(fechou, isTrue);
    },
  );
}
