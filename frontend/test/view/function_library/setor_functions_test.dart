// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/view/function_library/setor_functions.dart';

void main() {
  group('resolveRouteLabels e RotulosVia', () {
    test('retorna rótulos vazios quando não há mapas no setor', () {
      final rotulos = resolveRouteLabels(Escalada(), Setor());
      expect(rotulos.mapIndicator, isEmpty);
      expect(rotulos.resolvedLabel, isEmpty);
    });

    test('instancia RotulosVia corretamente com valores tipados', () {
      const rotulos = RotulosVia(
        mapIndicator: 'M1',
        resolvedLabel: '1-A',
      );
      expect(rotulos.mapIndicator, 'M1');
      expect(rotulos.resolvedLabel, '1-A');
    });

    test('resolve rótulos e indicador do mapa quando há mapas e pontos', () {
      final mapa1 = Mapa(
        referencias: [
          Mapa_Referencia(
            alvoUid: 'via-sonhos-1',
            pontosUids: ['p1', 'p2'],
          ),
        ],
        pontosDeInteresse: [
          Mapa_PontoDeInteresse(uid: 'p1', rotulo: '1'),
          Mapa_PontoDeInteresse(uid: 'p2', rotulo: '2'),
        ],
      );
      final mapa2 = Mapa();
      final setor = Setor(mapas: [mapa1, mapa2]);
      final escalada = Escalada(
        uid: 'via-sonhos-1',
        viaEsportiva: ViaEsportiva(
          nome: 'Via dos Sonhos',
        ),
      );

      final rotulos = resolveRouteLabels(escalada, setor);
      expect(rotulos.mapIndicator, 'M1');
      expect(rotulos.resolvedLabel, '1-2');
    });

    test('resolve rótulos por alvoUid em múltiplos mapas indicando M2 corretamente', () {
      final mapa1 = Mapa(
        referencias: [
          Mapa_Referencia(
            alvoUid: 'outra-via',
            pontosUids: ['p-outra'],
          ),
        ],
        pontosDeInteresse: [
          Mapa_PontoDeInteresse(uid: 'p-outra', rotulo: 'X'),
        ],
      );
      final mapa2 = Mapa(
        referencias: [
          Mapa_Referencia(
            alvoUid: 'via-alvo-uid',
            pontosUids: ['p3'],
          ),
        ],
        pontosDeInteresse: [
          Mapa_PontoDeInteresse(uid: 'p3', rotulo: '7B'),
        ],
      );
      final setor = Setor(mapas: [mapa1, mapa2]);
      final escalada = Escalada(
        uid: 'via-alvo-uid',
        viaEsportiva: ViaEsportiva(nome: 'Via do Alvo'),
      );

      final rotulos = resolveRouteLabels(escalada, setor);
      expect(rotulos.mapIndicator, 'M2');
      expect(rotulos.resolvedLabel, '7B');
    });
  });

  group('resolveRouteLabels', () {
    test('retorna codenome correto para via com caminho vetorial de múltiplos segmentos', () {
      final via = Escalada(
        uid: 'esc-polydance',
        viaEsportiva: ViaEsportiva(nome: 'Polydance'),
      );
      final setor = Setor(
        mapas: [
          Mapa(
            pontosDeInteresse: [
              Mapa_PontoDeInteresse(
                uid: 'linha_12',
                linha: LinhaTrajeto(
                  compilado: DadosCompiladosLinha(
                    marcadores: [
                      MarcadorCompilado(
                        tipo: NoTrajeto_TipoNo.CIRCULO_IDENTIFICADOR,
                        rotulo: '5',
                      ),
                    ],
                  ),
                ),
              ),
              Mapa_PontoDeInteresse(
                uid: 'linha_16',
                linha: LinhaTrajeto(
                  compilado: DadosCompiladosLinha(
                    marcadores: [
                      MarcadorCompilado(
                        tipo: NoTrajeto_TipoNo.PASSAGEM,
                        rotulo: '',
                      ),
                    ],
                  ),
                ),
              ),
              Mapa_PontoDeInteresse(
                uid: 'linha_21',
                linha: LinhaTrajeto(
                  compilado: DadosCompiladosLinha(
                    marcadores: [
                      MarcadorCompilado(
                        tipo: NoTrajeto_TipoNo.FIM_TOP,
                        rotulo: 'C',
                      ),
                    ],
                  ),
                ),
              ),
            ],
            referencias: [
              Mapa_Referencia(
                alvoUid: 'esc-polydance',
                pontosUids: ['linha_12', 'linha_16', 'linha_21'],
              ),
            ],
          ),
        ],
      );

      final result = resolveRouteLabels(via, setor);
      expect(result.resolvedLabel, '5-C');
    });

    test('retorna vazio e sem IDs técnicos para linhas sem nós de círculo identificador', () {
      final via = Escalada(
        uid: 'esc-sem-circulo',
        viaEsportiva: ViaEsportiva(nome: 'Via Sem Circulo'),
      );
      final setor = Setor(
        mapas: [
          Mapa(
            pontosDeInteresse: [
              Mapa_PontoDeInteresse(
                uid: 'linha_curva',
                linha: LinhaTrajeto(
                  compilado: DadosCompiladosLinha(
                    marcadores: [
                      MarcadorCompilado(
                        tipo: NoTrajeto_TipoNo.PASSAGEM,
                        rotulo: '',
                      ),
                    ],
                  ),
                ),
              ),
            ],
            referencias: [
              Mapa_Referencia(
                alvoUid: 'esc-sem-circulo',
                pontosUids: ['linha_curva'],
              ),
            ],
          ),
        ],
      );

      final result = resolveRouteLabels(via, setor);
      expect(result.resolvedLabel, '');
    });

    test('retorna rótulo de POI convencional', () {
      final via = Escalada(
        uid: 'esc-tradicional',
        viaEsportiva: ViaEsportiva(nome: 'Via Tradicional'),
      );
      final setor = Setor(
        mapas: [
          Mapa(
            pontosDeInteresse: [
              Mapa_PontoDeInteresse(
                uid: 'p1',
                rotulo: '12',
                circulo: BoundingCirculo(x: 10, y: 10, raio: 5),
              ),
            ],
            referencias: [
              Mapa_Referencia(
                alvoUid: 'esc-tradicional',
                pontosUids: ['p1'],
              ),
            ],
          ),
        ],
      );

      final result = resolveRouteLabels(via, setor);
      expect(result.resolvedLabel, '12');
    });
  });
}

