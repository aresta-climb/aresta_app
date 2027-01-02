// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/utils/formatador_escalada.dart';

void main() {
  group('formatador_escalada', () {
    test('obterNomeEscalada extrai o nome conforme a modalidade da Escalada', () {
      expect(
        obterNomeEscalada(
          Escalada()..viaEsportiva = (ViaEsportiva()..nome = 'Via Esportiva 1'),
        ),
        equals('Via Esportiva 1'),
      );
      expect(
        obterNomeEscalada(
          Escalada()..viaMovel = (ViaMovel()..nome = 'Fenda Clássica'),
        ),
        equals('Fenda Clássica'),
      );
      expect(
        obterNomeEscalada(
          Escalada()..boulder = (Boulder()..nome = 'Bloco Lunar'),
        ),
        equals('Bloco Lunar'),
      );
      expect(
        obterNomeEscalada(
          Escalada()
            ..viaMultiplasEnfiadas = (ViaMultiplasEnfiadas()
              ..nome = 'Paredão Sul'),
        ),
        equals('Paredão Sul'),
      );
      expect(
        obterNomeEscalada(
          Escalada()..highline = (Highline()..nome = 'Travessia Aérea'),
        ),
        equals('Travessia Aérea'),
      );
    });

    test(
      'obterNomeEscalada retorna Sem Nome ou fallback personalizado quando modalidade não está definida',
      () {
        expect(obterNomeEscalada(Escalada()), equals('Sem Nome'));
        expect(obterNomeEscalada(Escalada(), padrao: ''), isEmpty);
      },
    );

    test(
      'formatarTextoGrau formata graduações brasileiras e de boulder e ignora valores vazios ou indefinidos',
      () {
        expect(formatarTextoGrau(''), isEmpty);
        expect(formatarTextoGrau('GRAU_VIA_INDEFINIDO'), isEmpty);
        expect(formatarTextoGrau('BR_4'), equals('4º'));
        expect(formatarTextoGrau('BR_6_SUP'), equals('6ºsup'));
        expect(formatarTextoGrau('BR_7A'), equals('7a'));
        expect(formatarTextoGrau('BR_7A_BARRA_7B'), equals('7a/7b'));
        expect(formatarTextoGrau('V4'), equals('v4'));
      },
    );

    test(
      'obterTextoGrauEscalada retorna o grau formatado para vias e boulders e vazio para highline ou indefinido',
      () {
        expect(
          obterTextoGrauEscalada(
            Escalada()
              ..viaEsportiva = (ViaEsportiva()
                ..dificuldade = GrauVia_GrauVia.BR_7B),
          ),
          equals('7b'),
        );
        expect(
          obterTextoGrauEscalada(
            Escalada()
              ..viaMovel = (ViaMovel()
                ..dificuldade = GrauVia_GrauVia.BR_5SUP),
          ),
          equals('5ºsup'),
        );
        expect(
          obterTextoGrauEscalada(
            Escalada()
              ..boulder = (Boulder()
                ..dificuldade = GrauBoulder_GrauBoulder.V5),
          ),
          equals('v5'),
        );
        expect(
          obterTextoGrauEscalada(
            Escalada()
              ..viaMultiplasEnfiadas = (ViaMultiplasEnfiadas()
                ..dificuldadeMaxima = GrauVia_GrauVia.BR_6SUP),
          ),
          equals('6ºsup'),
        );
        expect(
          obterTextoGrauEscalada(
            Escalada()..highline = (Highline()..nome = 'Highline'),
          ),
          isEmpty,
        );
        expect(obterTextoGrauEscalada(Escalada()), isEmpty);
      },
    );

    test(
      'obterCodigoGrauOficial retorna código inteiro válido ou null para graus indefinidos e modalidades sem grau',
      () {
        expect(
          obterCodigoGrauOficial(
            Escalada()
              ..viaEsportiva = (ViaEsportiva()
                ..dificuldade = GrauVia_GrauVia.BR_7A),
          ),
          equals(GrauVia_GrauVia.BR_7A.value),
        );
        expect(
          obterCodigoGrauOficial(
            Escalada()
              ..viaEsportiva = (ViaEsportiva()
                ..dificuldade = GrauVia_GrauVia.INDEFINIDO),
          ),
          isNull,
        );
        expect(
          obterCodigoGrauOficial(
            Escalada()
              ..viaMovel = (ViaMovel()
                ..dificuldade = GrauVia_GrauVia.BR_6SUP),
          ),
          equals(GrauVia_GrauVia.BR_6SUP.value),
        );
        expect(
          obterCodigoGrauOficial(
            Escalada()..viaMovel = ViaMovel(),
          ),
          isNull,
        );
        expect(
          obterCodigoGrauOficial(
            Escalada()
              ..viaMultiplasEnfiadas = (ViaMultiplasEnfiadas()
                ..dificuldadeMaxima = GrauVia_GrauVia.BR_8A),
          ),
          equals(GrauVia_GrauVia.BR_8A.value),
        );
        expect(
          obterCodigoGrauOficial(
            Escalada()..viaMultiplasEnfiadas = ViaMultiplasEnfiadas(),
          ),
          isNull,
        );
        expect(
          obterCodigoGrauOficial(
            Escalada()
              ..boulder = (Boulder()
                ..dificuldade = GrauBoulder_GrauBoulder.V3),
          ),
          equals(GrauBoulder_GrauBoulder.V3.value),
        );
        expect(
          obterCodigoGrauOficial(
            Escalada()..boulder = Boulder(),
          ),
          isNull,
        );
        expect(
          obterCodigoGrauOficial(
            Escalada()..highline = Highline(),
          ),
          isNull,
        );
        expect(obterCodigoGrauOficial(Escalada()), isNull);
      },
    );

    test(
      'normalizarGrauEscalada normaliza graus brasileiros e boulders e descarta nulos, vazios ou highline',
      () {
        expect(normalizarGrauEscalada(null), isNull);
        expect(normalizarGrauEscalada('   '), isNull);
        expect(
          normalizarGrauEscalada('45m', tipoEscalada: 'highline'),
          isNull,
        );

        expect(normalizarGrauEscalada('5'), equals('5º'));
        expect(normalizarGrauEscalada('6sup'), equals('6ºsup'));
        expect(normalizarGrauEscalada('5sup / 6a'), equals('5ºsup/6a'));
        expect(normalizarGrauEscalada('7b'), equals('7b'));

        expect(normalizarGrauEscalada('v4'), equals('V4'));
        expect(normalizarGrauEscalada('vb'), equals('VB'));
        expect(
          normalizarGrauEscalada('v2', tipoEscalada: 'boulder'),
          equals('V2'),
        );
      },
    );

    test(
      'iterarEscaladasDoCroqui percorre todas as escaladas em setores diretos e grupos aninhados',
      () {
        final viaSetorDireto = Escalada()
          ..uid = 'via-direta'
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via Direta');
        final viaEmGrupo = Escalada()
          ..uid = 'via-grupo'
          ..boulder = (Boulder()..nome = 'Bloco do Grupo');

        final croqui = Croqui(
          picos: [
            Pico(
              setoresOuGrupos: [
                SetorOuGrupo(
                  setor: ArquivoSetor(
                    conteudo: Setor(escaladas: [viaSetorDireto]),
                  ),
                ),
                SetorOuGrupo(
                  grupo: ArquivoGrupo(
                    conteudo: Grupo(
                      setores: [
                        ArquivoSetor(
                          conteudo: Setor(escaladas: [viaEmGrupo]),
                        ),
                      ],
                    ),
                  ),
                ),
                SetorOuGrupo(),
              ],
            ),
          ],
        );

        final uids = iterarEscaladasDoCroqui(croqui).map((e) => e.uid).toList();
        expect(uids, equals(['via-direta', 'via-grupo']));
      },
    );

    test(
      'localizarEscaladaPorUidEmCroquis resolve contexto completo de setor direto ou grupo aninhado e retorna null quando ausente',
      () {
        final viaSetorDireto = Escalada()
          ..uid = 'uid-direta'
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via Direta');
        final viaEmGrupo = Escalada()
          ..uid = 'uid-grupo'
          ..boulder = (Boulder()..nome = 'Bloco do Grupo');

        final croqui = Croqui(
          id: 'cipo_id',
          uid: 'cipo_uid_14c',
          picos: [
            Pico(
              nome: 'Serra do Cipó',
              setoresOuGrupos: [
                SetorOuGrupo(
                  setor: ArquivoSetor(
                    conteudo: Setor(
                      nome: 'Setor Sol',
                      escaladas: [viaSetorDireto],
                    ),
                  ),
                ),
                SetorOuGrupo(
                  grupo: ArquivoGrupo(
                    conteudo: Grupo(
                      nome: 'Grupo Vale',
                      setores: [
                        ArquivoSetor(
                          conteudo: Setor(
                            nome: 'Setor Sombra',
                            escaladas: [viaEmGrupo],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

        expect(localizarEscaladaPorUidEmCroquis('', [croqui]), isNull);
        expect(
          localizarEscaladaPorUidEmCroquis('inexistente', [croqui]),
          isNull,
        );

        final locDireta = localizarEscaladaPorUidEmCroquis('uid-direta', [
          croqui,
        ]);
        expect(locDireta, isNotNull);
        expect(locDireta!.idCroqui, equals('cipo_id'));
        expect(locDireta.croquiUid, equals('cipo_uid_14c'));
        expect(locDireta.picoNome, equals('Serra do Cipó'));
        expect(locDireta.escaladaNome, equals('Via Direta'));
        expect(locDireta.setorNome, equals('Setor Sol'));
        expect(locDireta.grupoNome, isNull);

        final locGrupo = localizarEscaladaPorUidEmCroquis('uid-grupo', [
          croqui,
        ]);
        expect(locGrupo, isNotNull);
        expect(locGrupo!.idCroqui, equals('cipo_id'));
        expect(locGrupo.picoNome, equals('Serra do Cipó'));
        expect(locGrupo.escaladaNome, equals('Bloco do Grupo'));
        expect(locGrupo.setorNome, equals('Setor Sombra'));
        expect(locGrupo.grupoNome, equals('Grupo Vale'));

        final croquiFallbackNome = Croqui(
          id: 'fallback_id',
          nome: '  Nome no Croqui  ',
          picos: [
            Pico(
              nome: '   ',
              setoresOuGrupos: [
                SetorOuGrupo(
                  setor: ArquivoSetor(
                    conteudo: Setor(
                      nome: 'Setor Único',
                      escaladas: [
                        Escalada()
                          ..uid = 'uid-fallback-croqui'
                          ..viaEsportiva = (ViaEsportiva()..nome = 'Via A'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
        final locFallback = localizarEscaladaPorUidEmCroquis(
          'uid-fallback-croqui',
          [croquiFallbackNome],
        );
        expect(locFallback?.picoNome, equals('Nome no Croqui'));

        final croquiSemNome = Croqui(
          id: 'sem_nome_id',
          picos: [
            Pico(
              setoresOuGrupos: [
                SetorOuGrupo(
                  setor: ArquivoSetor(
                    conteudo: Setor(
                      escaladas: [
                        Escalada()
                          ..uid = 'uid-sem-nome-pico'
                          ..viaEsportiva = (ViaEsportiva()..nome = 'Via B'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
        expect(
          localizarEscaladaPorUidEmCroquis('uid-sem-nome-pico', [croquiSemNome])
              ?.picoNome,
          isNull,
        );
      },
    );

    test(
      'calcularPesoOrdenacaoGrau e obterValorOrdenacaoGrau ordenam graus brasileiros, boulders, barras e projetos',
      () {
        expect(calcularPesoOrdenacaoGrau('INDEFINIDO'), equals(9998));
        expect(calcularPesoOrdenacaoGrau('PROJETO'), equals(9999));
        expect(calcularPesoOrdenacaoGrau('VB'), equals(10));
        expect(calcularPesoOrdenacaoGrau('VB_BARRA_V0'), equals(12));
        expect(
          calcularPesoOrdenacaoGrau('BR_6') <
              calcularPesoOrdenacaoGrau('BR_6SUP'),
          isTrue,
        );
        expect(
          calcularPesoOrdenacaoGrau('BR_7A') <
              calcularPesoOrdenacaoGrau('BR_7A_BARRA_7B'),
          isTrue,
        );
        expect(
          calcularPesoOrdenacaoGrau('BR_7B') <
              calcularPesoOrdenacaoGrau('BR_7C'),
          isTrue,
        );

        expect(
          obterValorOrdenacaoGrau(
            Escalada(
              viaEsportiva: ViaEsportiva(dificuldade: GrauVia_GrauVia.BR_7A),
            ),
          ),
          equals(810),
        );
        expect(
          obterValorOrdenacaoGrau(
            Escalada(viaMovel: ViaMovel(dificuldade: GrauVia_GrauVia.BR_6SUP)),
          ),
          equals(705),
        );
        expect(
          obterValorOrdenacaoGrau(
            Escalada(boulder: Boulder(dificuldade: GrauBoulder_GrauBoulder.V4)),
          ),
          equals(500),
        );
        expect(
          obterValorOrdenacaoGrau(
            Escalada(
              viaMultiplasEnfiadas: ViaMultiplasEnfiadas(
                dificuldadeMaxima: GrauVia_GrauVia.BR_7C,
              ),
            ),
          ),
          equals(830),
        );
        expect(obterValorOrdenacaoGrau(Escalada()), equals(9998));
      },
    );

    test(
      'obterTextoProtecoesEscalada, obterTotalProtecoesOrdenacao e aliases compatíveis formatam e somam proteções',
      () {
        final esp = Escalada(
          viaEsportiva: ViaEsportiva(
            nome: 'Via 1',
            dificuldade: GrauVia_GrauVia.BR_6SUP,
            quantidadeProtecoesIntermediarias: 7,
            quantidadeProtecoesParada: 2,
          ),
        );
        final mov = Escalada(
          viaMovel: ViaMovel(
            nome: 'Fenda 1',
            dificuldade: GrauVia_GrauVia.BR_5,
            quantidadeProtecoesIntermediarias: 3,
            quantidadeProtecoesParada: 2,
          ),
        );
        final multi = Escalada(
          viaMultiplasEnfiadas: ViaMultiplasEnfiadas(
            nome: 'Paredão',
            quantidadeCosturasIntermediarias: 10,
            quantidadeEquipamentosParada: 4,
          ),
        );
        final semProt = Escalada(
          viaEsportiva: ViaEsportiva(nome: 'Solo'),
        );

        expect(getEscaladaNome(esp), equals('Via 1'));
        expect(getGrauString(esp), equals('6ºsup'));
        expect(formatGradeString('BR_4'), equals('4º'));
        expect(getGradeSortWeight('BR_6SUP'), equals(705));
        expect(getGrauValue(esp), equals(705));
        expect(getProtecoesString(esp), equals('7+2'));
        expect(getProtecoesString(mov), equals('3+2'));
        expect(getProtecoesString(multi), equals('10+4'));
        expect(getProtecoesString(semProt), isEmpty);
        expect(getProtecoesString(Escalada()), isEmpty);
        expect(getProtecoesValue(esp), equals(9));
        expect(getProtecoesValue(mov), equals(5));
        expect(getProtecoesValue(multi), equals(0));
      },
    );
  });
}
