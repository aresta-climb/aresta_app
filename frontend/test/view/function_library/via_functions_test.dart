// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/function_library/via_functions.dart';
import 'package:frontend/view/view_models/secao_caderneta_via_view_model.dart';
import 'package:frontend/view/view_models/via_view_model.dart';
import 'package:frontend/widgets/mapa_thumbnail.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';

void main() {
  group('getGrauString', () {
    test('deve formatar grau de via esportiva', () {
      final escalada = Escalada()
        ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_7A);

      expect(getGrauString(escalada), '7a');
    });

    test('deve formatar grau de via móvel', () {
      final escalada = Escalada()
        ..viaMovel = (ViaMovel()..dificuldade = GrauVia_GrauVia.BR_5SUP);

      expect(getGrauString(escalada), '5ºsup');
    });

    test('deve formatar grau de boulder', () {
      final escalada = Escalada()
        ..boulder = (Boulder()..dificuldade = GrauBoulder_GrauBoulder.V4);

      expect(getGrauString(escalada), 'v4');
    });

    test('deve formatar grau de multipitch', () {
      final escalada = Escalada()
        ..viaMultiplasEnfiadas = (ViaMultiplasEnfiadas()
          ..dificuldadeMaxima = GrauVia_GrauVia.BR_6SUP_BARRA_7A);

      expect(getGrauString(escalada), '6ºsup/7a');
    });

    test('deve retornar string vazia para tipos não suportados', () {
      final escalada = Escalada()..highline = Highline();
      expect(getGrauString(escalada), '');
    });

    test('deve retornar string vazia quando a dificuldade for INDEFINIDO', () {
      final esportiva = Escalada()
        ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.INDEFINIDO);
      expect(getGrauString(esportiva), '');

      final movel = Escalada()
        ..viaMovel = (ViaMovel()..dificuldade = GrauVia_GrauVia.INDEFINIDO);
      expect(getGrauString(movel), '');

      final boulder = Escalada()
        ..boulder = (Boulder()..dificuldade = GrauBoulder_GrauBoulder.INDEFINIDO);
      expect(getGrauString(boulder), '');

      final multi = Escalada()
        ..viaMultiplasEnfiadas = (ViaMultiplasEnfiadas()
          ..dificuldadeMaxima = GrauVia_GrauVia.INDEFINIDO);
      expect(getGrauString(multi), '');
    });
  });

  group('obterCodigoGrauOficial', () {
    test('retorna o código numérico oficial do enum para vias e boulders com grau definido', () {
      final esportiva = Escalada(
        viaEsportiva: ViaEsportiva(dificuldade: GrauVia_GrauVia.BR_7A),
      );
      final movel = Escalada(
        viaMovel: ViaMovel(dificuldade: GrauVia_GrauVia.BR_6SUP),
      );
      final multi = Escalada(
        viaMultiplasEnfiadas: ViaMultiplasEnfiadas(
          dificuldadeMaxima: GrauVia_GrauVia.BR_8B,
        ),
      );
      final boulder = Escalada(
        boulder: Boulder(dificuldade: GrauBoulder_GrauBoulder.V4),
      );

      expect(obterCodigoGrauOficial(esportiva), equals(GrauVia_GrauVia.BR_7A.value));
      expect(obterCodigoGrauOficial(movel), equals(GrauVia_GrauVia.BR_6SUP.value));
      expect(obterCodigoGrauOficial(multi), equals(GrauVia_GrauVia.BR_8B.value));
      expect(
        obterCodigoGrauOficial(boulder),
        equals(GrauBoulder_GrauBoulder.V4.value),
      );
    });

    test('retorna null para highline, escalada vazia, INDEFINIDO ou PROJETO', () {
      expect(
        obterCodigoGrauOficial(Escalada(highline: Highline(nome: 'Fita'))),
        isNull,
      );
      expect(obterCodigoGrauOficial(Escalada()), isNull);
      expect(
        obterCodigoGrauOficial(
          Escalada(
            viaEsportiva: ViaEsportiva(dificuldade: GrauVia_GrauVia.INDEFINIDO),
          ),
        ),
        isNull,
      );
      expect(
        obterCodigoGrauOficial(
          Escalada(
            viaEsportiva: ViaEsportiva(dificuldade: GrauVia_GrauVia.PROJETO),
          ),
        ),
        isNull,
      );
      expect(
        obterCodigoGrauOficial(
          Escalada(
            boulder: Boulder(dificuldade: GrauBoulder_GrauBoulder.INDEFINIDO),
          ),
        ),
        isNull,
      );
    });
  });

  group('getModalidadeEscalada', () {
    test('deve retornar "Esportiva" para via esportiva', () {
      final escalada = Escalada()..viaEsportiva = ViaEsportiva(nome: 'Via A');
      expect(getModalidadeEscalada(escalada), 'Esportiva');
    });

    test('deve retornar "Móvel" para via móvel sem proteções fixas intermediárias', () {
      final escalada = Escalada()..viaMovel = ViaMovel(nome: 'Fenda Pura', quantidadeProtecoesIntermediarias: 0);
      expect(getModalidadeEscalada(escalada), 'Móvel');
    });

    test('deve retornar "Mista" para via móvel com proteções fixas intermediárias', () {
      final escalada = Escalada()..viaMovel = ViaMovel(nome: 'Vale Perdido', quantidadeProtecoesIntermediarias: 3);
      expect(getModalidadeEscalada(escalada), 'Mista');
    });

    test('deve retornar "Boulder" para boulder', () {
      final escalada = Escalada()..boulder = Boulder(nome: 'Bloco');
      expect(getModalidadeEscalada(escalada), 'Boulder');
    });

    test('deve retornar "Multienfiada" para via de múltiplas enfiadas comum', () {
      final escalada = Escalada()
        ..viaMultiplasEnfiadas = ViaMultiplasEnfiadas(
          nome: 'Paredão',
          tipoViaMultiplasEnfiadas: ViaMultiplasEnfiadas_TipoViaMultiplasEnfiadas.TODA_FIXA,
        );
      expect(getModalidadeEscalada(escalada), 'Multienfiada');
    });

    test('deve retornar "Mista" para via de múltiplas enfiadas mista', () {
      final escalada = Escalada()
        ..viaMultiplasEnfiadas = ViaMultiplasEnfiadas(
          nome: 'Paredão Misto',
          tipoViaMultiplasEnfiadas: ViaMultiplasEnfiadas_TipoViaMultiplasEnfiadas.MISTA,
        );
      expect(getModalidadeEscalada(escalada), 'Mista');
    });

    test('deve retornar "Highline" para highline', () {
      final escalada = Escalada()..highline = Highline(nome: 'Fita no Céu');
      expect(getModalidadeEscalada(escalada), 'Highline');
    });

    test('deve retornar string vazia para escalada não definida', () {
      final escalada = Escalada();
      expect(getModalidadeEscalada(escalada), '');
    });
  });

  group('getProtecoesString', () {
    test('deve formatar X+Y quando via esportiva tiver proteções intermediárias e na parada', () {
      final escalada = Escalada()
        ..viaEsportiva = ViaEsportiva(
          quantidadeProtecoesIntermediarias: 9,
          quantidadeProtecoesParada: 2,
        );
      expect(getProtecoesString(escalada), '9+2');
    });

    test('deve formatar X+0 quando via esportiva tiver apenas intermediárias', () {
      final escalada = Escalada()
        ..viaEsportiva = ViaEsportiva(
          quantidadeProtecoesIntermediarias: 5,
          quantidadeProtecoesParada: 0,
        );
      expect(getProtecoesString(escalada), '5+0');
    });

    test('deve formatar 0+Y quando via móvel tiver apenas parada', () {
      final escalada = Escalada()
        ..viaMovel = ViaMovel(
          quantidadeProtecoesIntermediarias: 0,
          quantidadeProtecoesParada: 2,
        );
      expect(getProtecoesString(escalada), '0+2');
    });

    test('deve retornar string vazia quando não houver proteções cadastradas', () {
      final escalada = Escalada()
        ..viaEsportiva = ViaEsportiva(
          quantidadeProtecoesIntermediarias: 0,
          quantidadeProtecoesParada: 0,
        );
      expect(getProtecoesString(escalada), '');
    });

    test('deve retornar string vazia para boulder e formatar X+Y para multienfiada', () {
      final escalada = Escalada()..boulder = Boulder();
      expect(getProtecoesString(escalada), '');

      final multi = Escalada()
        ..viaMultiplasEnfiadas = ViaMultiplasEnfiadas(
          nome: 'Parede Sul',
          quantidadeCosturasIntermediarias: 14,
          quantidadeEquipamentosParada: 2,
        );
      expect(getEscaladaNome(multi), 'Parede Sul');
      expect(getProtecoesString(multi), '14+2');
    });
  });

  group('getProtecoesValue', () {
    test('soma proteções fixas intermediárias e de parada em esportiva, móvel e demais tipos', () {
      expect(
        getProtecoesValue(
          Escalada(
            viaEsportiva: ViaEsportiva(
              quantidadeProtecoesIntermediarias: 8,
              quantidadeProtecoesParada: 2,
            ),
          ),
        ),
        10,
      );
      expect(
        getProtecoesValue(
          Escalada(
            viaMovel: ViaMovel(
              quantidadeProtecoesIntermediarias: 2,
              quantidadeProtecoesParada: 2,
            ),
          ),
        ),
        4,
      );
      expect(getProtecoesValue(Escalada(boulder: Boulder())), 0);
    });
  });

  group('formatGradeString', () {
    test('deve formatar grau puro sem sufixo', () {
      expect(formatGradeString('BR_4'), '4º');
      expect(formatGradeString('BR_7a'), '7a'); // Letras não ganham 'º'
      expect(formatGradeString('BR_9c'), '9c');
    });

    test('deve formatar grau com sup', () {
      expect(formatGradeString('BR_5sup'), '5ºsup');
      expect(formatGradeString('BR_6_sup'), '6ºsup');
    });

    test('deve formatar graus com barra (divididos)', () {
      expect(formatGradeString('BR_4_BARRA_5'), '4º/5º');
      expect(formatGradeString('BR_5_BARRA_5sup'), '5º/5ºsup');
      expect(formatGradeString('BR_6sup_BARRA_7a'), '6ºsup/7a');
      expect(formatGradeString('BR_7B_BARRA_7C'), '7b/7c');
      expect(formatGradeString('BR_10A_BARRA_10B'), '10a/10b');
      expect(formatGradeString('VB_BARRA_V0'), 'vb/v0');
      expect(formatGradeString('V3_BARRA_V4'), 'v3/v4');
    });

    test('deve retornar string vazia ou inalterada se não fizer match (ex: strings puras)', () {
      expect(formatGradeString('lixo'), 'lixo');
    });

    test('deve retornar string vazia para grau INDEFINIDO ou em branco', () {
      expect(formatGradeString('INDEFINIDO'), '');
      expect(formatGradeString('BR_INDEFINIDO'), '');
      expect(formatGradeString('indefinido'), '');
      expect(formatGradeString(''), '');
    });
  });

  group('getGrauValue', () {
    test('deve retornar valores ordenáveis corretos para vias', () {
      final facil = Escalada()
        ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_3);

      final medio = Escalada()
        ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_5);

      final dificil = Escalada()
        ..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_8C);

      final valFacil = getGrauValue(facil);
      final valMedio = getGrauValue(medio);
      final valDificil = getGrauValue(dificil);

      expect(valFacil < valMedio, isTrue);
      expect(valMedio < valDificil, isTrue);
    });

    test('deve retornar valores ordenáveis corretos para boulders, móveis e multienfiadas', () {
      final vb = Escalada()
        ..boulder = (Boulder()..dificuldade = GrauBoulder_GrauBoulder.VB);
      final vbBarra = Escalada()
        ..boulder = (Boulder()..dificuldade = GrauBoulder_GrauBoulder.VB_BARRA_V0);
      final facil = Escalada()
        ..boulder = (Boulder()..dificuldade = GrauBoulder_GrauBoulder.V1);
      final medio = Escalada()
        ..boulder = (Boulder()..dificuldade = GrauBoulder_GrauBoulder.V5);
      final dificil = Escalada()
        ..boulder = (Boulder()..dificuldade = GrauBoulder_GrauBoulder.V12);

      expect(getGrauValue(vb) < getGrauValue(vbBarra), isTrue);
      expect(getGrauValue(vbBarra) < getGrauValue(facil), isTrue);
      expect(getGrauValue(facil) < getGrauValue(medio), isTrue);
      expect(getGrauValue(medio) < getGrauValue(dificil), isTrue);

      final movelSup = Escalada(
        viaMovel: ViaMovel(dificuldade: GrauVia_GrauVia.BR_6SUP),
      );
      final esportiva7a = Escalada(
        viaEsportiva: ViaEsportiva(dificuldade: GrauVia_GrauVia.BR_7A),
      );
      final multi7b = Escalada(
        viaMultiplasEnfiadas: ViaMultiplasEnfiadas(
          dificuldadeMaxima: GrauVia_GrauVia.BR_7B,
        ),
      );
      expect(getGrauValue(movelSup) < getGrauValue(esportiva7a), isTrue);
      expect(getGrauValue(esportiva7a) < getGrauValue(multi7b), isTrue);
    });

    test('deve retornar 9998 (INDEFINIDO) para tipos não suportados ou sem grau', () {
      final escalada = Escalada()..highline = Highline();
      expect(getGrauValue(escalada), 9998);
    });

    test('deve ordenar PROJETO como a dificuldade máxima absoluta (acima de INDEFINIDO)', () {
      final projetoVia = Escalada()..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.PROJETO);
      final indefinidoVia = Escalada()..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.INDEFINIDO);
      final normalVia = Escalada()..viaEsportiva = (ViaEsportiva()..dificuldade = GrauVia_GrauVia.BR_8C);

      final valProjeto = getGrauValue(projetoVia);
      final valIndefinido = getGrauValue(indefinidoVia);
      final valNormal = getGrauValue(normalVia);

      expect(valNormal < valIndefinido, isTrue, reason: "Normal deve ser menor que INDEFINIDO");
      expect(valIndefinido < valProjeto, isTrue, reason: "INDEFINIDO deve ser menor que PROJETO");
      
      expect(valProjeto, 9999);
      expect(valIndefinido, 9998);
    });
  });

  group('buildViaBody', () {
    testWidgets(
      'deve renderizar chip Ver no mapa se houver mapa em pico maps index',
      (tester) async {
        final pico = Pico()..nome = 'Pico Teste';
        final escalada = Escalada()
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via Teste');
        final mapa = Mapa()..caminhoImagemMapa = 'mapa1.png';
        mapa.referencias.add(
          Mapa_Referencia(escalada: 'Via Teste', ids: ['p1']),
        );

        final setor = Setor()..nome = 'Setor Teste';
        setor.escaladas.add(escalada);
        setor.mapas.add(mapa);

        pico.setoresOuGrupos.add(
          SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setor),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return buildViaBody(
                    context,
                    escalada,
                    'crag1',
                    pico: pico,
                    setor: setor,
                    grupo: null,
                    fromSetorPage: false,
                    fromMapaPage: false,
                  );
                },
              ),
            ),
          ),
        );

        expect(find.text('VER NO CROQUI INTERATIVO'), findsOneWidget);
        expect(find.byType(MapaThumbnail), findsNothing);
        await tester.tap(find.text('VER NO CROQUI INTERATIVO'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'deve renderizar MapaThumbnail quando a escalada possui mapas próprios',
      (tester) async {
        final pico = Pico()..nome = 'Pico Boulder';
        final mapaLocal = Mapa(
          caminhoImagemMapa: 'boulder_saida.webp',
          larguraMapa: 1200,
          alturaMapa: 800,
        );
        final escalada = Escalada(
          boulder: Boulder(nome: 'Sit Start Crucial'),
        )..mapas.add(mapaLocal);

        final setor = Setor(nome: 'Bloco A')..escaladas.add(escalada);
        pico.setoresOuGrupos.add(
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return buildViaBody(
                    context,
                    escalada,
                    'crag_boulder',
                    pico: pico,
                    setor: setor,
                    grupo: null,
                    fromSetorPage: false,
                    fromMapaPage: false,
                  );
                },
              ),
            ),
          ),
        );

        expect(find.byType(MapaThumbnail), findsOneWidget);
        expect(find.text('VER NO CROQUI INTERATIVO'), findsNothing);
      },
    );

    testWidgets(
      'não deve renderizar nem MapaThumbnail nem botão quando não há mapas nem referências',
      (tester) async {
        final pico = Pico()..nome = 'Pico Sem Mapas';
        final escalada = Escalada(
          viaEsportiva: ViaEsportiva(nome: 'Via Isolada'),
        );
        final setor = Setor(nome: 'Falésia Isolada')..escaladas.add(escalada);
        pico.setoresOuGrupos.add(
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return buildViaBody(
                    context,
                    escalada,
                    'crag_sem_mapas',
                    pico: pico,
                    setor: setor,
                    grupo: null,
                    fromSetorPage: false,
                    fromMapaPage: false,
                  );
                },
              ),
            ),
          ),
        );

        expect(find.byType(MapaThumbnail), findsNothing);
        expect(find.text('VER NO CROQUI INTERATIVO'), findsNothing);
      },
    );

    testWidgets(
      'deve renderizar grau com barra formatado com "/" ao invés de "barra"',
      (tester) async {
        final escalada = Escalada()
          ..viaEsportiva = (ViaEsportiva()
            ..nome = 'Zig Marley'
            ..dificuldade = GrauVia_GrauVia.BR_7B_BARRA_7C);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return buildViaBody(
                    context,
                    escalada,
                    'crag1',
                    pico: null,
                    setor: null,
                    grupo: null,
                    fromSetorPage: false,
                    fromMapaPage: false,
                  );
                },
              ),
            ),
          ),
        );

        expect(find.text('7b/7c'), findsOneWidget);
        expect(find.text('7b barra 7c'), findsNothing);
      },
    );

    testWidgets(
      'deve renderizar botão compacto de croqui (sem MapaThumbnail gigante) quando via só possui referência no mapa do setor',
      (tester) async {
        final esc = Escalada(
          uid: 'via-ref-1',
          viaEsportiva: ViaEsportiva(nome: 'Via com Referencia'),
        );

        final mapaSetor = Mapa(
          caminhoImagemMapa: 'mapas/setor.png',
          larguraMapa: 800,
          alturaMapa: 600,
          referencias: [
            Mapa_Referencia(
              alvoUid: 'via-ref-1',
              pontosUids: ['p1'],
            ),
          ],
        );

        final setor = Setor(
          uid: 'set-1',
          nome: 'Setor Único',
          escaladas: [esc],
          mapas: [mapaSetor],
        );

        final pico = Pico(
          nome: 'Pico Teste',
          setoresOuGrupos: [
            SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => buildViaBody(
                  context,
                  esc,
                  'crag1',
                  pico: pico,
                  setor: setor,
                  grupo: null,
                  fromSetorPage: false,
                  fromMapaPage: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MapaThumbnail), findsNothing);
        expect(find.text('VER NO CROQUI INTERATIVO'), findsOneWidget);
        expect(find.byKey(const Key('btn_dock_croqui_via')), findsNothing);
      },
    );

    testWidgets(
      'deve renderizar MapaThumbnail rico quando via possui mapas próprios e referências',
      (tester) async {
        final mapaProprio = Mapa(
          caminhoImagemMapa: 'mapas/via_propria.png',
          larguraMapa: 600,
          alturaMapa: 800,
        );

        final esc = Escalada(
          uid: 'via-propria-1',
          viaEsportiva: ViaEsportiva(nome: 'Via com Mapa Próprio'),
          mapas: [mapaProprio],
        );

        final mapaSetor = Mapa(
          caminhoImagemMapa: 'mapas/setor.png',
          larguraMapa: 800,
          alturaMapa: 600,
          referencias: [
            Mapa_Referencia(
              alvoUid: 'via-propria-1',
              pontosUids: ['p1'],
            ),
          ],
        );

        final setor = Setor(
          uid: 'set-2',
          nome: 'Setor Dois',
          escaladas: [esc],
          mapas: [mapaSetor],
        );

        final pico = Pico(
          nome: 'Pico Teste',
          setoresOuGrupos: [
            SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => buildViaBody(
                  context,
                  esc,
                  'crag1',
                  pico: pico,
                  setor: setor,
                  grupo: null,
                  fromSetorPage: false,
                  fromMapaPage: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MapaThumbnail), findsOneWidget);

        // Atualiza escalada sem viewModel externo (exercita descarte e recriação interna em CorpoDetalhesVia)
        final novaEscalada = Escalada(
          viaEsportiva: ViaEsportiva(nome: 'Via Substituída no Corpo'),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => buildViaBody(context, novaEscalada, 'crag1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Via Substituída no Corpo'), findsOneWidget);
      },
    );

    testWidgets(
      'fechar modal de registro aberto pelo dock da via enquanto teclado recolhe na animação de saída não usa ViewModel descartado',
      (tester) async {
        addTearDown(tester.view.resetViewInsets);
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
        await repoCaderneta.inicializar();
        await repoCaderneta.salvarPerfil(
          PerfilEscalador(
            autorIdPublico: 'u1CicloVida001',
            autorNomePublico: 'Escalador Ciclo',
            userId: 'uuid-ciclo',
            accessToken: 'jwt-ciclo',
          ),
        );
        RepositorioCadernetaLocal.instancia = repoCaderneta;

        final esc = Escalada(
          uid: 'via-modal-ciclo-vida',
          viaEsportiva: ViaEsportiva(nome: 'Via Ciclo de Vida'),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => buildViaBody(context, esc, 'crag1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_registrar_cadena')));
        await tester.pumpAndSettle();
        expect(find.text('Registrar Ascensão'), findsOneWidget);

        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pump();

        Navigator.of(
          tester.element(find.text('Registrar Ascensão')),
        ).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Registrar Ascensão'), findsNothing);
      },
    );

    testWidgets(
      'CorpoDetalhesVia registra Tentativa sem voto, trata falha de edição e exclusão de alerta próprio e retorna ao croqui quando fromMapaPage é true',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
        await repoCaderneta.inicializar();
        await repoCaderneta.salvarPerfil(
          PerfilEscalador(
            autorIdPublico: 'c3Lk9P1x4Vw8Mn',
            autorNomePublico: 'Mariana Silva',
            userId: 'uuid-mariana',
            accessToken: 'jwt-mariana',
          ),
        );
        RepositorioCadernetaLocal.instancia = repoCaderneta;

        final comunidade = await criarInteracoesViaRealTeste(
          repositorioCaderneta: repoCaderneta,
          instalarComoInstanciaGlobal: true,
        );
        await comunidade.repositorio.reportarAlerta(
          picoId: 'crag1',
          escaladaUid: 'viaCompleta001',
          categoria: CategoriaAlertaSeguranca.fauna,
        );
        addTearDown(RepositorioInteracoesViaMemoria.redefinirParaTestes);

        final esc = Escalada(
          uid: 'viaCompleta001',
          viaEsportiva: ViaEsportiva(
            nome: 'Via do Mapa',
            dificuldade: GrauVia_GrauVia.BR_7A,
          ),
        );
        final mapaSetor = Mapa(
          caminhoImagemMapa: 'mapas/setor.png',
          larguraMapa: 800,
          alturaMapa: 600,
          referencias: [
            Mapa_Referencia(alvoUid: 'viaCompleta001', pontosUids: ['p1']),
          ],
        );
        final setor = Setor(
          uid: 'setMapa01',
          nome: 'Setor Mapa',
          escaladas: [esc],
          mapas: [mapaSetor],
        );
        final pico = Pico(
          nome: 'Pico Mapa',
          setoresOuGrupos: [
            SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (rotaCtx) => Scaffold(
                          body: buildViaBody(
                            rotaCtx,
                            esc,
                            'crag1',
                            pico: pico,
                            setor: setor,
                            fromMapaPage: true,
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('Ir para Via do Mapa'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Ir para Via do Mapa'));
        await tester.pumpAndSettle();

        // 1. Registra Tentativa pelo dock inferior -> exibe toast de tentativa sem voto
        await tester.tap(find.byKey(const Key('btn_registrar_cadena')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tentativa'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('btn_salvar_cadena')));
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(
          comunidade.repositorio
              .obterDadosEscalada('viaCompleta001')
              .consensoGrau
              .totalVotos,
          0,
        );

        // 2. Falha ao editar alerta próprio exibe toast de erro e mantém alerta
        comunidade.prefsPlataforma.erroAoGravar = StateError(
          'Erro simulado de rede',
        );
        await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_editar_alerta_modal')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_enviar_alerta_via')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(
          comunidade.repositorio
              .obterDadosEscalada('viaCompleta001')
              .alertasAtivos,
          hasLength(1),
        );

        // 3. Exclusão confirmada do alerta próprio remove a bolha da via
        comunidade.prefsPlataforma.erroAoGravar = null;
        await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_excluir_alerta_modal')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('btn_confirmar_exclusao_interacao_via')),
        );
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(
          comunidade.repositorio
              .obterDadosEscalada('viaCompleta001')
              .alertasAtivos,
          isEmpty,
        );

        // 4. Quando fromMapaPage == true, tocar no atalho compacto volta para o croqui anterior
        await tester.tap(find.text('VER NO CROQUI INTERATIVO'));
        await tester.pumpAndSettle();
        expect(find.text('Ir para Via do Mapa'), findsOneWidget);
      },
    );
  });

  group('Botões de Mapa no Topo da Via (via_functions)', () {
    testWidgets('nao deve exibir botao se escalada nao tiver referencia', (
      WidgetTester tester,
    ) async {
      final mapa = Mapa(pontosDeInteresse: []);
      final escalada = Escalada()
        ..viaEsportiva = (ViaEsportiva()..nome = 'Via Teste');
      final setor = Setor(
        nome: 'Setor A',
        mapas: [mapa],
        escaladas: [escalada],
      );
      final pico = Pico()
        ..setoresOuGrupos.add(
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
        );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return buildViaBody(
                  context,
                  escalada,
                  'cragId',
                  pico: pico,
                  setor: setor,
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('VER NO CROQUI INTERATIVO'), findsNothing);
    });

    testWidgets(
      'deve exibir botao agrupado quando tiver multiplos mapas contendo a referencia',
      (WidgetTester tester) async {
        final mapa1 = Mapa(
          referencias: [
            Mapa_Referencia(escalada: 'Via Dupla', ids: ['p1']),
          ],
        );
        final mapa2 = Mapa(
          referencias: [
            Mapa_Referencia(escalada: 'Via Dupla', ids: ['p2']),
          ],
        );
        final mapa3 = Mapa(referencias: []);
        final escalada = Escalada()
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via Dupla');
        final setor = Setor(
          nome: 'Setor B',
          mapas: [mapa1, mapa2, mapa3],
          escaladas: [escalada],
        );
        final pico = Pico()
          ..setoresOuGrupos.add(
            SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
          );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return buildViaBody(
                    context,
                    escalada,
                    'cragId',
                    pico: pico,
                    setor: setor,
                  );
                },
              ),
            ),
          ),
        );

        expect(find.text('VER NO CROQUI INTERATIVO'), findsOneWidget);
      },
    );
  });

  group('Layout, Caderneta e Edição Autoral (via_functions)', () {
    testWidgets(
      'deve exibir cartão unificado de proteções X+Y e não exibir cartão de paradas',
      (WidgetTester tester) async {
        final escalada = Escalada()
          ..viaEsportiva = (ViaEsportiva()
            ..nome = 'Vale Perdido'
            ..dificuldade = GrauVia_GrauVia.BR_6SUP
            ..quantidadeProtecoesIntermediarias = 3
            ..quantidadeProtecoesParada = 2);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => buildViaBody(context, escalada, 'crag1'),
              ),
            ),
          ),
        );

        expect(find.text('PROTEÇÕES'), findsOneWidget);
        expect(find.text('3+2'), findsOneWidget);
        expect(find.text('PARADAS'), findsNothing);
      },
    );

    testWidgets(
      'deve posicionar Grau Oficial e Especificações antes da Descrição e Histórico/Pix no rodapé',
      (WidgetTester tester) async {
        final escalada = Escalada()
          ..viaEsportiva = (ViaEsportiva()
            ..nome = 'Vale Perdido'
            ..dificuldade = GrauVia_GrauVia.BR_6SUP
            ..quantidadeProtecoesIntermediarias = 3
            ..quantidadeProtecoesParada = 2
            ..tipoAncoragem = 'Dupla com corrente'
            ..descricao = 'Via mista, laçar a ponte de pedra.'
            ..conquistadores.add('Emerson Alves')
            ..dataAbertura = '1993'
            ..chavePixManutencao = 'pix@aresta.app');

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => buildViaBody(context, escalada, 'crag1'),
              ),
            ),
          ),
        );

        final dyGrau = tester.getTopLeft(find.text('GRAU OFICIAL')).dy;
        final dyAncoragem =
            tester.getTopLeft(find.textContaining('Dupla com corrente')).dy;
        final dyDescricao = tester.getTopLeft(find.text('DESCRIÇÃO')).dy;
        final dyHistorico =
            tester.getTopLeft(find.text('HISTÓRICO & CONQUISTA')).dy;
        final dyAcoes =
            tester.getTopLeft(find.textContaining('Apoie a Manutenção')).dy;

        expect(dyGrau < dyAncoragem, isTrue);
        expect(dyAncoragem < dyDescricao, isTrue);
        expect(dyDescricao < dyHistorico, isTrue);
        expect(dyHistorico < dyAcoes, isTrue);
      },
    );

    testWidgets(
      'não deve exibir cartão de Dificuldade nem de Proteções quando forem indefinidos ou zero',
      (WidgetTester tester) async {
        final escalada = Escalada()
          ..viaEsportiva = (ViaEsportiva()
            ..nome = 'Via Sem Grau Nem Protecao'
            ..dificuldade = GrauVia_GrauVia.INDEFINIDO
            ..quantidadeProtecoesIntermediarias = 0
            ..quantidadeProtecoesParada = 0);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => buildViaBody(context, escalada, 'crag1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('DIFICULDADE'), findsNothing);
        expect(find.text('PROTEÇÕES'), findsNothing);
        expect(
          find.textContaining(RegExp(r'indefinido', caseSensitive: false)),
          findsNothing,
        );
      },
    );

    testWidgets('exibe botão e selo de caderneta por padrão', (
      WidgetTester tester,
    ) async {
      final escalada = Escalada()
        ..uid = 'escalada_teste_2'
        ..viaEsportiva = (ViaEsportiva()..nome = 'Via Teste Caderneta 2');

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: Builder(
              builder: (context) => buildViaBody(context, escalada, 'crag1'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('btn_registrar_cadena')), findsOneWidget);
    });

    testWidgets(
      'persiste grauSugerido oficial da escalada ao registrar cadena pelo modal da ViaPage',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repo = RepositorioCadernetaLocal(preferencias: prefs);
        await repo.inicializar();
        await repo.salvarPerfil(
          PerfilEscalador(
            autorIdPublico: 'u1GrauOficial1',
            autorNomePublico: 'Escalador Grau',
            userId: 'uuid-grau',
            accessToken: 'jwt-grau',
          ),
        );

        final escalada = Escalada(
          uid: 'viaGrauOficial1',
          viaEsportiva: ViaEsportiva(
            nome: 'Via Sete Bê',
            dificuldade: GrauVia_GrauVia.BR_7B,
          ),
        );

        final cadernetaVm = SecaoCadernetaViaViewModel(
          escalada: escalada,
          cragId: 'crag1',
          repositorio: repo,
        );
        addTearDown(cadernetaVm.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => buildViaBody(
                  context,
                  escalada,
                  'crag1',
                  cadernetaViewModel: cadernetaVm,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_registrar_cadena')));
        await tester.pumpAndSettle();

        final btnSalvar = find.byKey(const Key('btn_salvar_cadena'));
        await tester.ensureVisible(btnSalvar);
        await tester.tap(btnSalvar);
        await tester.pumpAndSettle();

        expect(repo.cadenasNotifier.value, hasLength(1));
        expect(
          repo.cadenasNotifier.value.first.grauSugerido,
          equals(GrauVia_GrauVia.BR_7B.value),
        );
      },
    );

    testWidgets(
      'atualiza o ViewModel interno de CorpoDetalhesVia ao trocar a Escalada',
      (WidgetTester tester) async {
        final primeira = Escalada(
          uid: 'viaPrimeira0001',
          viaEsportiva: ViaEsportiva(
            nome: 'Via Alfa',
            dificuldade: GrauVia_GrauVia.BR_6,
          ),
        );
        final segunda = Escalada(
          uid: 'viaSegunda00002',
          viaEsportiva: ViaEsportiva(
            nome: 'Via Beta',
            dificuldade: GrauVia_GrauVia.BR_8A,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => buildViaBody(context, primeira, 'crag1'),
              ),
            ),
          ),
        );
        expect(find.text('Via Alfa'), findsOneWidget);
        expect(find.text('6º'), findsAtLeastNWidgets(1));

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => buildViaBody(context, segunda, 'crag1'),
              ),
            ),
          ),
        );
        expect(find.text('Via Alfa'), findsNothing);
        expect(find.text('6º'), findsNothing);
        expect(find.text('Via Beta'), findsOneWidget);
        expect(find.text('8a'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      'permite ao próprio autor editar e excluir seus comentários e alertas na ViaPage',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});

        final escalada = Escalada(
          uid: 'viaEdicaoAut01',
          viaEsportiva: ViaEsportiva(
            nome: 'Via Autoral',
            dificuldade: GrauVia_GrauVia.BR_7A,
          ),
        );
        final comunidade = await criarInteracoesViaRealTeste();
        final repo = comunidade.repositorio;
        await repo.registrarAvaliacaoAscensao(
          picoId: 'crag1',
          escaladaUid: 'viaEdicaoAut01',
          deltaGrau: 0,
          comentarioPublico: 'Meu comentário inicial',
        );
        final comUid = repo
            .obterDadosEscalada('viaEdicaoAut01')
            .comentarios
            .single
            .uid;
        await repo.reportarAlerta(
          picoId: 'crag1',
          escaladaUid: 'viaEdicaoAut01',
          categoria: CategoriaAlertaSeguranca.fauna,
          detalhe: 'Abelhas no crux',
        );

        final viaVm = ViaViewModel(
          escalada: escalada,
          cragId: 'crag1',
          repositorioInteracoes: repo,
        );
        addTearDown(viaVm.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => buildViaBody(
                  context,
                  escalada,
                  'crag1',
                  viewModel: viaVm,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cabecalhoBetas = find.byKey(
          const Key('cabecalho_betas_comunidade_via'),
        );
        await tester.ensureVisible(cabecalhoBetas);
        await tester.tap(cabecalhoBetas);
        await tester.pumpAndSettle();

        final btnEditarCom = find.byKey(Key('btn_editar_comentario_$comUid'));
        await tester.ensureVisible(btnEditarCom);
        await tester.tap(btnEditarCom);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('campo_editar_comentario_via')),
          'Comentário revisado pela autora!',
        );
        await tester.tap(
          find.byKey(const Key('btn_salvar_comentario_editado_via')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Comentário atualizado!'), findsOneWidget);
        expect(find.text('Comentário revisado pela autora!'), findsOneWidget);
        ScaffoldMessenger.of(tester.element(find.byType(CorpoDetalhesVia)))
            .clearSnackBars();
        await tester.pumpAndSettle();

        final btnExcluirCom = find.byKey(Key('btn_excluir_comentario_$comUid'));
        await tester.ensureVisible(btnExcluirCom);
        await tester.tap(btnExcluirCom);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('btn_confirmar_exclusao_interacao_via')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Comentário excluído.'), findsOneWidget);
        expect(find.text('Comentário revisado pela autora!'), findsNothing);
        ScaffoldMessenger.of(tester.element(find.byType(CorpoDetalhesVia)))
            .clearSnackBars();
        await tester.pumpAndSettle();

        final bolhaFauna = find.byKey(const Key('bolha_alerta_FAUNA'));
        await tester.ensureVisible(bolhaFauna);
        comunidade.prefsPlataforma.erroAoGravar = StateError('Erro simulado');
        await tester.tap(bolhaFauna);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_editar_alerta_modal')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_enviar_alerta_via')));
        await tester.pumpAndSettle();
        expect(
          find.text('Não foi possível atualizar este alerta.'),
          findsOneWidget,
        );
        ScaffoldMessenger.of(tester.element(find.byType(CorpoDetalhesVia)))
            .clearSnackBars();
        await tester.pumpAndSettle();

        comunidade.prefsPlataforma.erroAoGravar = null;
        await tester.tap(bolhaFauna);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_editar_alerta_modal')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('opcao_alerta_PROTECAO_PRECARIA')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_enviar_alerta_via')));
        await tester.pumpAndSettle();
        expect(find.text('Alerta atualizado!'), findsOneWidget);
        ScaffoldMessenger.of(tester.element(find.byType(CorpoDetalhesVia)))
            .clearSnackBars();
        await tester.pumpAndSettle();

        final bolhaProt = find.byKey(
          const Key('bolha_alerta_PROTECAO_PRECARIA'),
        );
        await tester.ensureVisible(bolhaProt);
        await tester.tap(bolhaProt);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_excluir_alerta_modal')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('btn_confirmar_exclusao_interacao_via')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Alerta excluído.'), findsOneWidget);
        expect(
          find.byKey(const Key('bolha_alerta_PROTECAO_PRECARIA')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'ignora edição e exclusão de alerta sem lançar exceção quando CorpoDetalhesVia é desmontado com o modal aberto',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final comunidade = await criarInteracoesViaRealTeste();
        final repo = comunidade.repositorio;

        final escalada = Escalada()
          ..uid = 'viaDesmAlrt001'
          ..viaEsportiva = (ViaEsportiva()
            ..nome = 'Via Desmontada'
            ..dificuldade = GrauVia_GrauVia.BR_6SUP);

        await repo.reportarAlerta(
          picoId: 'pico_teste',
          escaladaUid: escalada.uid,
          categoria: CategoriaAlertaSeguranca.fauna,
        );

        for (final chaveAcao in const [
          'btn_editar_alerta_modal',
          'btn_excluir_alerta_modal',
        ]) {
          final viaVm = ViaViewModel(
            escalada: escalada,
            cragId: 'pico_teste',
            repositorioInteracoes: repo,
          );
          final exibirCorpo = ValueNotifier<bool>(true);

          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData.dark().copyWith(
                extensions: const [AppColors.dark],
              ),
              home: Scaffold(
                body: ValueListenableBuilder<bool>(
                  valueListenable: exibirCorpo,
                  builder: (_, visivel, _) => visivel
                      ? CorpoDetalhesVia(
                          escalada: escalada,
                          cragId: 'pico_teste',
                          viewModel: viaVm,
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
          await tester.pumpAndSettle();

          exibirCorpo.value = false;
          await tester.pump();

          await tester.tap(find.byKey(Key(chaveAcao)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          viaVm.dispose();
          exibirCorpo.dispose();
        }
      },
    );

    testWidgets(
      'CorpoDetalhesVia.didUpdateWidget preserva VMs internos quando escalada não muda e atualiza ao trocar VM injetado ou escalada',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final viaA = Escalada(
          uid: 'viaCorpoA',
          viaEsportiva: ViaEsportiva(
            nome: 'Corpo Alfa',
            dificuldade: GrauVia_GrauVia.BR_6SUP,
          ),
        );
        final viaB = Escalada(
          uid: 'viaCorpoB',
          viaEsportiva: ViaEsportiva(
            nome: 'Corpo Beta',
            dificuldade: GrauVia_GrauVia.BR_7A,
          ),
        );
        final vmA = ViaViewModel(escalada: viaA, cragId: 'pico_teste');
        final vmB = ViaViewModel(escalada: viaB, cragId: 'pico_teste');
        final prefsCad = await SharedPreferences.getInstance();
        final repoCadVazio = RepositorioCadernetaLocal(preferencias: prefsCad);
        final repoCadComCadena = RepositorioCadernetaLocal(preferencias: prefsCad);
        await repoCadVazio.inicializar();
        await repoCadComCadena.inicializar();
        await repoCadComCadena.salvarCadena(
          Cadena.criar(
            escaladaUid: viaA.uid,
            dataAscensao: DateTime(2026, 12, 1),
            tipoAscensao: TipoAscensao.aVista,
            tipoEscalada: TipoEscalada.guiado,
          ),
        );
        final cadA = SecaoCadernetaViaViewModel(
          escalada: viaA,
          cragId: 'pico_teste',
          repositorio: repoCadVazio,
          repositorioInteracoes: vmA.repositorioInteracoes,
        );
        final cadB = SecaoCadernetaViaViewModel(
          escalada: viaA,
          cragId: 'pico_teste',
          repositorio: repoCadComCadena,
          repositorioInteracoes: vmB.repositorioInteracoes,
        );
        addTearDown(() {
          vmA.dispose();
          vmB.dispose();
          cadA.dispose();
          cadB.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: CorpoDetalhesVia(
                escalada: viaA,
                cragId: 'pico_teste',
                viewModel: vmA,
                cadernetaViewModel: cadA,
              ),
            ),
          ),
        );
        expect(find.text('Corpo Alfa'), findsOneWidget);
        expect(find.textContaining('Encadenada em'), findsNothing);

        // Trocar viewModel injetado reflete imediatamente a nova via
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: CorpoDetalhesVia(
                escalada: viaA,
                cragId: 'pico_teste',
                viewModel: vmB,
                cadernetaViewModel: cadA,
              ),
            ),
          ),
        );
        expect(find.text('Corpo Beta'), findsOneWidget);

        // Trocar cadernetaViewModel injetado exibe imediatamente a cadena do novo VM
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: CorpoDetalhesVia(
                escalada: viaA,
                cragId: 'pico_teste',
                viewModel: vmB,
                cadernetaViewModel: cadB,
              ),
            ),
          ),
        );
        expect(find.textContaining('Encadenada em'), findsOneWidget);

        // Com VMs internos (null): reconstruir com mesma escalada preserva o VM interno
        // (não cancela janela de desfazer de alerta) e trocar a escalada recria para a nova via
        final comunidadeInterna = await criarInteracoesViaRealTeste();
        RepositorioInteracoesViaMemoria.instancia = comunidadeInterna.repositorio;
        addTearDown(RepositorioInteracoesViaMemoria.redefinirParaTestes);
        await comunidadeInterna.repositorio.reportarAlerta(
          picoId: 'pico_teste',
          escaladaUid: viaA.uid,
          categoria: CategoriaAlertaSeguranca.fauna,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: CorpoDetalhesVia(
                escalada: viaA,
                cragId: 'pico_teste',
                pico: Pico(nome: 'Pico 1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_confirmar_alerta_resolvido')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('bolha_alerta_FAUNA')), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: CorpoDetalhesVia(
                escalada: viaA,
                cragId: 'pico_teste',
                pico: Pico(nome: 'Pico 1 Atualizado'),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byKey(const Key('bolha_alerta_FAUNA')), findsNothing);
        // Se didUpdateWidget tivesse descartado o VM interno indevidamente,
        // dispose() teria efetivado a resolução imediatamente no repositório e quebrado o Desfazer.
        expect(
          comunidadeInterna.repositorio
              .obterDadosEscalada(viaA.uid)
              .alertasAtivos,
          hasLength(1),
        );
        await tester.tap(find.byType(SnackBarAction));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('bolha_alerta_FAUNA')), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: CorpoDetalhesVia(
                escalada: viaB,
                cragId: 'pico_teste',
                pico: Pico(nome: 'Pico 1 Atualizado'),
              ),
            ),
          ),
        );
        expect(find.text('Corpo Beta'), findsOneWidget);
      },
    );
  });
}
