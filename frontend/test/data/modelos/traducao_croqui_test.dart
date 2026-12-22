// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/traducao_croqui.dart';

void main() {
  PacoteTraducaoCroqui criarPacoteExemplo() {
    final entCroqui = TraducaoEntidade()
      ..campos['resumo'] = CampoTraduzido(
        texto: 'Limestone crag in Minas Gerais.',
        origem: OrigemTraducao_Enum.IA,
        desatualizada: false,
      )
      ..campos['paginas.regras.conteudo'] = CampoTraduzido(
        texto: 'Leave no trace.',
        origem: OrigemTraducao_Enum.HUMANO,
        desatualizada: false,
      );

    final entVia = TraducaoEntidade()
      ..campos['descricao'] = CampoTraduzido(
        texto: 'Classic crimpy pitch.',
        origem: OrigemTraducao_Enum.HUMANO,
        desatualizada: true,
      )
      ..campos['vazio_ignorado'] = CampoTraduzido(
        texto: '   ',
        origem: OrigemTraducao_Enum.IA,
      );

    return PacoteTraducaoCroqui(
      croquiUid: 'CrqUid00000001',
      idioma: 'en',
      idiomaOriginal: 'pt-BR',
    )
      ..entidades['CrqUid00000001'] = entCroqui
      ..entidades['ViaUid00000001'] = entVia;
  }

  group('ResolvedorTraducaoCroqui e EstadoTraducaoCroqui', () {
    test(
      'deBytesEmIsolate decodifica PacoteTraducaoCroqui em background e resolve campos em O(1)',
      () async {
        final bytes = Uint8List.fromList(criarPacoteExemplo().writeToBuffer());

        final resolvedor = await ResolvedorTraducaoCroqui.deBytesEmIsolate(
          bytes,
          idiomaOriginalFallback: 'pt-BR',
          idiomaAtivoFallback: 'en',
        );

        expect(resolvedor.idiomaOriginal, 'pt-BR');
        expect(resolvedor.idiomaAtivo, 'en');
        expect(resolvedor.siglaIdiomaOriginal, 'PT');
        expect(resolvedor.mesmoIdiomaOriginal, isFalse);
        expect(resolvedor.possuiTraducoes, isTrue);

        final resumo = resolvedor.resolver(
          'CrqUid00000001',
          'resumo',
          'Falésia de calcário em Minas Gerais.',
        );
        expect(resumo.texto, 'Limestone crag in Minas Gerais.');
        expect(resumo.traduzido, isTrue);
        expect(resumo.origem, OrigemTraducao_Enum.IA);
        expect(resumo.desatualizada, isFalse);
        expect(resumo.usouFallbackOriginal, isFalse);

        // Campo com texto em branco no pacote é ignorado e recorre ao original
        final ignorado = resolvedor.resolver(
          'ViaUid00000001',
          'vazio_ignorado',
          'Texto original',
        );
        expect(ignorado.texto, 'Texto original');
        expect(ignorado.usouFallbackOriginal, isTrue);
      },
    );

    test(
      'retorna texto original sem fallback quando idioma ativo coincide com idioma original ou texto vazio',
      () {
        final resolvedor = ResolvedorTraducaoCroqui.semTraducao(
          idiomaOriginal: 'pt-PT',
          idiomaAtivo: 'pt-BR',
        );

        expect(resolvedor.mesmoIdiomaOriginal, isTrue);
        expect(resolvedor.possuiTraducoes, isFalse);
        expect(
          ResolvedorTraducaoCroqui.idiomasEquivalentes('en-US', 'en'),
          isTrue,
        );
        expect(
          ResolvedorTraducaoCroqui.idiomasEquivalentes('ca', 'es'),
          isFalse,
        );

        final res = resolvedor.resolver(
          'CrqUid00000001',
          CamposTraducaoCroqui.resumo,
          'Texto PT',
        );
        expect(res.texto, 'Texto PT');
        expect(res.traduzido, isFalse);
        expect(res.usouFallbackOriginal, isFalse);

        expect(
          ResolvedorTraducaoCroqui.normalizarCodigoIdioma(''),
          'pt-BR',
        );
        expect(
          ResolvedorTraducaoCroqui.normalizarCodigoIdioma('pt'),
          'pt-BR',
        );
        expect(
          ResolvedorTraducaoCroqui.normalizarCodigoIdioma('zh_hans'),
          'zh-Hans',
        );
      },
    );

    test(
      'toggle exibirOriginal alterna instantaneamente entre tradução e original preservando metadados',
      () {
        final pacoteSemIdioma = PacoteTraducaoCroqui()
          ..entidades.addAll(criarPacoteExemplo().entidades);
        final resolvedor = ResolvedorTraducaoCroqui.dePacote(
          pacoteSemIdioma,
          idiomaOriginalFallback: 'pt',
          idiomaAtivoFallback: 'en',
        );
        final estado = EstadoTraducaoCroqui(
          resolvedor: resolvedor,
          exibirOriginal: false,
        );

        expect(
          estado.resolver('CrqUid00000001', 'resumo', 'Original PT').texto,
          'Limestone crag in Minas Gerais.',
        );

        final estadoOriginal =
            estado.copiarCom(exibirOriginal: true, carregando: true);
        expect(estadoOriginal.carregando, isTrue);
        final resOrig = estadoOriginal.resolver(
          'CrqUid00000001',
          'resumo',
          'Original PT',
        );
        expect(resOrig.texto, 'Original PT');
        expect(resOrig.traduzido, isFalse);
        expect(resOrig.origem, OrigemTraducao_Enum.IA);
      },
    );

    test(
      'avaliarStatusSecao respeita prioridade estrita da PEA-0023 (nenhum, exibindoOriginal, desatualizada, ia, fallback)',
      () {
        final resolvedor = ResolvedorTraducaoCroqui.dePacote(criarPacoteExemplo());
        final estado = EstadoTraducaoCroqui(resolvedor: resolvedor);

        // 1. Apenas texto vazio -> nenhum
        expect(
          estado.avaliarStatusSecao(const [
            CampoTraduzivelReferencia(
              uid: 'CrqUid00000001',
              campo: 'resumo',
              textoOriginal: '   ',
            ),
          ]),
          StatusTransparenciaTraducao.nenhum,
        );

        // 2. 100% humano e atualizado -> nenhum
        expect(
          estado.avaliarStatusSecao(const [
            CampoTraduzivelReferencia(
              uid: 'CrqUid00000001',
              campo: 'paginas.regras.conteudo',
              textoOriginal: 'Não deixe rastros.',
            ),
          ]),
          StatusTransparenciaTraducao.nenhum,
        );

        // 3. Campo traduzido por IA -> ia
        const refIa = [
          CampoTraduzivelReferencia(
            uid: 'CrqUid00000001',
            campo: 'resumo',
            textoOriginal: 'Falésia.',
          ),
        ];
        expect(estado.avaliarStatusSecao(refIa), StatusTransparenciaTraducao.ia);

        // 4. Toggle exibirOriginal com tradução disponível -> exibindoOriginal
        expect(
          estado.copiarCom(exibirOriginal: true).avaliarStatusSecao(refIa),
          StatusTransparenciaTraducao.exibindoOriginal,
        );

        // 5. Desatualizada tem precedência sobre IA
        expect(
          estado.avaliarStatusSecao(const [
            CampoTraduzivelReferencia(
              uid: 'CrqUid00000001',
              campo: 'resumo',
              textoOriginal: 'Falésia.',
            ),
            CampoTraduzivelReferencia(
              uid: 'ViaUid00000001',
              campo: 'descricao',
              textoOriginal: 'Via clássica.',
            ),
          ]),
          StatusTransparenciaTraducao.desatualizada,
        );

        // 6. Sem tradução no pacote -> originalFallback
        expect(
          estado.avaliarStatusSecao(const [
            CampoTraduzivelReferencia(
              uid: 'OutroUid000001',
              campo: 'descricao',
              textoOriginal: 'Sem tradução ainda.',
            ),
          ]),
          StatusTransparenciaTraducao.originalFallback,
        );

        // 7. Mesmo idioma original -> nenhum
        final inicialMesmoIdioma = EstadoTraducaoCroqui.inicial(
          idiomaOriginal: 'pt',
          idiomaAtivo: 'pt',
        );
        expect(
          inicialMesmoIdioma.avaliarStatusSecao(refIa),
          StatusTransparenciaTraducao.nenhum,
        );
      },
    );
  });
}
