// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/filtro_caderneta.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/caderneta/barra_filtros_busca_caderneta.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'BarraFiltrosBuscaCaderneta gerencia busca textual, expansão inline das 4 categorias, truncamento de pico tóxico e limpeza externa',
    (tester) async {
      var filtroAtual = const FiltroCaderneta();
      const nomeToxico =
          'PicoComNomeExtremamenteLongoSemEspacosParaValidarTruncamentoSeguroEmTelasDe320Px_'
          'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';

      late StateSetter atualizarHost;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                atualizarHost = setState;
                return SingleChildScrollView(
                  child: BarraFiltrosBuscaCaderneta(
                    filtro: filtroAtual,
                    picosDisponiveis: const [
                      OpcaoPicoFiltroCaderneta(
                        croquiUid: 'crqCipoUid0001',
                        nomePico: 'Serra do Cipó',
                      ),
                      OpcaoPicoFiltroCaderneta(
                        croquiUid: 'crqToxico00002',
                        nomePico: nomeToxico,
                      ),
                    ],
                    anosDisponiveis: const [2026, 2025],
                    textoBannerFiltroAtivo: 'Mostrando 1 de 4 registros',
                    aoAlterarBusca: (termo) {
                      setState(() {
                        filtroAtual = filtroAtual.copyWith(termoBusca: termo);
                      });
                    },
                    aoAlternarPico: (uid) {
                      setState(() {
                        final proximo =
                            filtroAtual.croquiUidSelecionado == uid ? null : uid;
                        filtroAtual = filtroAtual.copyWith(
                          croquiUidSelecionado: () => proximo,
                        );
                      });
                    },
                    aoAlternarEstilo: (estilo) {
                      setState(() {
                        final conj =
                            Set<TipoAscensao>.from(filtroAtual.estilosSelecionados);
                        if (!conj.remove(estilo)) conj.add(estilo);
                        filtroAtual =
                            filtroAtual.copyWith(estilosSelecionados: conj);
                      });
                    },
                    aoAlternarModalidade: (mod) {
                      setState(() {
                        final conj = Set<TipoEscalada>.from(
                          filtroAtual.modalidadesSelecionadas,
                        );
                        if (!conj.remove(mod)) conj.add(mod);
                        filtroAtual =
                            filtroAtual.copyWith(modalidadesSelecionadas: conj);
                      });
                    },
                    aoAlternarAno: (ano) {
                      setState(() {
                        final proximo =
                            filtroAtual.anoSelecionado == ano ? null : ano;
                        filtroAtual =
                            filtroAtual.copyWith(anoSelecionado: () => proximo);
                      });
                    },
                    aoLimparFiltros: () {
                      setState(() {
                        filtroAtual = filtroAtual.limpar();
                      });
                    },
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sem filtro ativo, banner não aparece, rótulos exibem estado neutro e ícones iniciam recolhidos
      expect(find.byKey(const Key('banner_filtro_ativo_caderneta')), findsNothing);
      expect(find.byKey(const Key('chip_filtro_ano_2026')), findsNothing);
      expect(find.text('Pico'), findsOneWidget);
      expect(find.text('Estilo'), findsOneWidget);
      expect(find.text('Modalidade'), findsOneWidget);
      expect(find.text('Ano'), findsOneWidget);

      bool pilulaTemIcone(String chave, IconData icone) => find
          .descendant(
            of: find.byKey(Key(chave)),
            matching: find.byIcon(icone),
          )
          .evaluate()
          .isNotEmpty;
      FontWeight? pesoTextoPilula(String chave) => tester
          .widget<Text>(
            find.descendant(
              of: find.byKey(Key(chave)),
              matching: find.byType(Text),
            ),
          )
          .style
          ?.fontWeight;

      for (final chave in const [
        'btn_secao_filtro_pico',
        'btn_secao_filtro_estilo',
        'btn_secao_filtro_modalidade',
        'btn_secao_filtro_ano',
      ]) {
        expect(pilulaTemIcone(chave, Icons.expand_more), isTrue);
        expect(pilulaTemIcone(chave, Icons.expand_less), isFalse);
        expect(pesoTextoPilula(chave), equals(FontWeight.w500));
      }

      // Digita busca e desfoca ao tocar fora (onTapOutside iOS)
      await tester.enterText(
        find.byKey(const Key('campo_busca_caderneta')),
        'cipo',
      );
      await tester.pump();
      expect(filtroAtual.termoBusca, equals('cipo'));
      expect(find.byKey(const Key('banner_filtro_ativo_caderneta')), findsOneWidget);
      expect(find.text('Mostrando 1 de 4 registros'), findsOneWidget);

      await tester.tapAt(const Offset(2, 2));
      await tester.pump();

      // Botão limpar busca no sufixo limpa apenas o texto
      await tester.tap(find.byKey(const Key('btn_limpar_busca_caderneta')));
      await tester.pump();
      expect(filtroAtual.termoBusca, isEmpty);

      // Expande e seleciona Pico (incluindo pico tóxico sem overflow em 320px)
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.tap(find.byKey(const Key('btn_secao_filtro_pico')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(pilulaTemIcone('btn_secao_filtro_pico', Icons.expand_less), isTrue);
      expect(pilulaTemIcone('btn_secao_filtro_estilo', Icons.expand_more), isTrue);
      expect(
        tester
            .widget<FilterChip>(
              find.byKey(const Key('chip_filtro_pico_crqCipoUid0001')),
            )
            .selected,
        isFalse,
      );

      final chipToxico = find.byKey(
        const Key('chip_filtro_pico_crqToxico00002'),
      );
      await tester.ensureVisible(chipToxico);
      await tester.pumpAndSettle();
      await tester.tap(chipToxico);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(filtroAtual.croquiUidSelecionado, equals('crqToxico00002'));
      expect(find.text('Pico: $nomeToxico'), findsOneWidget);
      expect(
        tester.widget<FilterChip>(chipToxico).selected,
        isTrue,
      );
      expect(
        tester
            .widget<FilterChip>(
              find.byKey(const Key('chip_filtro_pico_crqCipoUid0001')),
            )
            .selected,
        isFalse,
      );

      // Tocar novamente no botão da seção recolhe a gaveta inline preservando destaque ativo
      final btnPico = find.byKey(const Key('btn_secao_filtro_pico'));
      await tester.ensureVisible(btnPico);
      await tester.pumpAndSettle();
      await tester.tap(btnPico);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chip_filtro_pico_crqToxico00002')), findsNothing);
      expect(pilulaTemIcone('btn_secao_filtro_pico', Icons.expand_more), isTrue);
      expect(pesoTextoPilula('btn_secao_filtro_pico'), equals(FontWeight.bold));

      // Expande e seleciona Estilo, Modalidade e Ano validando ícones expandidos e estado selected dos FilterChips
      final btnEstilo = find.byKey(const Key('btn_secao_filtro_estilo'));
      await tester.ensureVisible(btnEstilo);
      await tester.pumpAndSettle();
      await tester.tap(btnEstilo);
      await tester.pumpAndSettle();
      expect(pilulaTemIcone('btn_secao_filtro_estilo', Icons.expand_less), isTrue);
      await tester.tap(
        find.byKey(Key('chip_filtro_estilo_${TipoAscensao.aVista.codigo}')),
      );
      await tester.pumpAndSettle();
      expect(filtroAtual.estilosSelecionados, contains(TipoAscensao.aVista));
      expect(find.text('Estilo (1)'), findsOneWidget);

      final btnMod = find.byKey(const Key('btn_secao_filtro_modalidade'));
      await tester.ensureVisible(btnMod);
      await tester.pumpAndSettle();
      await tester.tap(btnMod);
      await tester.pumpAndSettle();
      expect(
        pilulaTemIcone('btn_secao_filtro_modalidade', Icons.expand_less),
        isTrue,
      );
      expect(pilulaTemIcone('btn_secao_filtro_estilo', Icons.expand_more), isTrue);
      await tester.tap(
        find.byKey(Key('chip_filtro_modalidade_${TipoEscalada.guiado.name}')),
      );
      await tester.pumpAndSettle();
      expect(filtroAtual.modalidadesSelecionadas, contains(TipoEscalada.guiado));
      expect(find.text('Modalidade (1)'), findsOneWidget);

      final btnAno = find.byKey(const Key('btn_secao_filtro_ano'));
      await tester.ensureVisible(btnAno);
      await tester.pumpAndSettle();
      await tester.tap(btnAno);
      await tester.pumpAndSettle();
      expect(pilulaTemIcone('btn_secao_filtro_ano', Icons.expand_less), isTrue);
      expect(
        pilulaTemIcone('btn_secao_filtro_modalidade', Icons.expand_more),
        isTrue,
      );
      expect(
        tester
            .widget<FilterChip>(find.byKey(const Key('chip_filtro_ano_2026')))
            .selected,
        isFalse,
      );
      await tester.tap(find.byKey(const Key('chip_filtro_ano_2026')));
      await tester.pumpAndSettle();
      expect(filtroAtual.anoSelecionado, equals(2026));
      expect(find.text('Ano: 2026'), findsOneWidget);
      expect(
        tester
            .widget<FilterChip>(find.byKey(const Key('chip_filtro_ano_2026')))
            .selected,
        isTrue,
      );
      expect(
        tester
            .widget<FilterChip>(find.byKey(const Key('chip_filtro_ano_2025')))
            .selected,
        isFalse,
      );
      // Recolhe Ano e verifica que pílula continua destacada (ativo: true, expandido: false)
      await tester.ensureVisible(btnAno);
      await tester.pumpAndSettle();
      await tester.tap(btnAno);
      await tester.pumpAndSettle();
      expect(pilulaTemIcone('btn_secao_filtro_ano', Icons.expand_more), isTrue);
      expect(pesoTextoPilula('btn_secao_filtro_ano'), equals(FontWeight.bold));

      // Digita texto novamente e limpa tudo pelo banner -> sincroniza TextEditingController e volta pesos neutros
      await tester.enterText(
        find.byKey(const Key('campo_busca_caderneta')),
        'fenda',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('btn_limpar_filtros_caderneta')));
      await tester.pumpAndSettle();
      expect(filtroAtual.possuiFiltroAtivo, isFalse);
      expect(find.text('Ano'), findsOneWidget);
      expect(pesoTextoPilula('btn_secao_filtro_pico'), equals(FontWeight.w500));
      expect(pesoTextoPilula('btn_secao_filtro_ano'), equals(FontWeight.w500));
      final campo = tester.widget<TextField>(
        find.byKey(const Key('campo_busca_caderneta')),
      );
      expect(campo.controller?.text, isEmpty);

      // Se pico selecionado ficar órfão (não presente em picosDisponiveis), exibe rótulo padrão de Pico sem falhar
      atualizarHost(() {
        filtroAtual = filtroAtual.copyWith(
          croquiUidSelecionado: () => 'crqRemovido999',
        );
      });
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
