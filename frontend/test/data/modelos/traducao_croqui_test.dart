// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/traducao_croqui.pb.dart';
import 'package:frontend/data/modelos/traducao_croqui.dart';

void main() {
  PacoteTraducaoCroqui criarPacoteExemplo({
    OrigemTraducaoPacote_Enum origemGeral =
        OrigemTraducaoPacote_Enum.TOTALMENTE_IA,
    bool contemDesatualizada = false,
  }) {
    final entCroqui = TraducaoEntidade()
      ..campos['resumo'] = 'Limestone crag in Minas Gerais.'
      ..campos['paginas.regras.conteudo'] = 'Leave no trace.';

    final entVia = TraducaoEntidade()
      ..campos['descricao'] = 'Classic crimpy pitch.'
      ..campos['vazio_ignorado'] = '   ';

    return PacoteTraducaoCroqui(
      croquiUid: 'CrqUid00000001',
      idioma: 'en',
      idiomaOriginal: 'pt-BR',
      precomputados: PrecomputadosTraducaoCroqui(
        origemGeral: origemGeral,
        contemTraducaoDesatualizada: contemDesatualizada,
        totalCamposTraduzidos: 3,
        totalCamposDesatualizados: contemDesatualizada ? 1 : 0,
      ),
    )
      ..entidades['CrqUid00000001'] = entCroqui
      ..entidades['ViaUid00000001'] = entVia;
  }

  group('ResolvedorTraducaoCroqui e EstadoTraducaoCroqui', () {
    test(
      'deBytesEmIsolate decodifica PacoteTraducaoCroqui enxuto em background e resolve campos em O(1)',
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
        expect(resolvedor.origemGeral, OrigemTraducaoPacote_Enum.TOTALMENTE_IA);
        expect(resolvedor.contemTraducaoDesatualizada, isFalse);

        final resumo = resolvedor.resolver(
          'CrqUid00000001',
          CamposTraducaoCroqui.resumo,
          'Falésia de calcário em Minas Gerais.',
        );
        expect(resumo.texto, 'Limestone crag in Minas Gerais.');
        expect(resumo.traduzido, isTrue);
        expect(resumo.origemGeral, OrigemTraducaoPacote_Enum.TOTALMENTE_IA);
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
      'localizarPacoteDisponivel consulta precomputados.idiomasTraducaoDisponiveis com negociação BCP 47',
      () {
        final croqui = Croqui(
          id: 'pico_bcp',
          idiomaOriginal: 'pt-BR',
          precomputados: PrecomputadosCroqui(
            idiomasTraducaoDisponiveis: ['en', 'ja'],
          ),
          arquivosExternos: [
            ArquivoExterno(
              caminho: 'traducoes/en.binarypb',
              checksumSha256: 'sha_en',
            ),
            ArquivoExterno(
              caminho: '/traducoes/ja.binarypb',
              checksumSha256: 'sha_ja',
            ),
            // Presente só em arquivos_externos, ausente de precomputados -> ignorado
            ArquivoExterno(
              caminho: 'traducoes/fr.binarypb',
              checksumSha256: 'sha_fr',
            ),
          ],
        );

        final matchEnUs = ResolvedorTraducaoCroqui.localizarPacoteDisponivel(
          croqui,
          'en-US',
        );
        expect(matchEnUs?.idiomaResolvido, 'en');
        expect(matchEnUs?.entrada.checksumSha256, 'sha_en');

        final matchJa = ResolvedorTraducaoCroqui.localizarPacoteDisponivel(
          croqui,
          'ja',
        );
        expect(matchJa?.idiomaResolvido, 'ja');
        expect(matchJa?.entrada.checksumSha256, 'sha_ja');

        expect(
          ResolvedorTraducaoCroqui.localizarPacoteDisponivel(croqui, 'fr'),
          isNull,
        );

        // Idioma listado em precomputados mas sem entrada correspondente em arquivosExternos
        final croquiIncompleto = Croqui(
          precomputados: PrecomputadosCroqui(
            idiomasTraducaoDisponiveis: ['de'],
          ),
        );
        expect(
          ResolvedorTraducaoCroqui.localizarPacoteDisponivel(
            croquiIncompleto,
            'de',
          ),
          isNull,
        );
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
      'toggle exibirOriginal alterna instantaneamente entre tradução e original preservando precomputados',
      () {
        final pacoteSemIdioma = PacoteTraducaoCroqui(
          precomputados: PrecomputadosTraducaoCroqui(
            origemGeral: OrigemTraducaoPacote_Enum.MISTA_IA_E_HUMANA,
            contemTraducaoDesatualizada: false,
          ),
        )..entidades.addAll(criarPacoteExemplo().entidades);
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
        expect(resOrig.origemGeral, OrigemTraducaoPacote_Enum.MISTA_IA_E_HUMANA);
      },
    );

    test(
      'avaliarStatusSecao respeita prioridade estrita da PEA-0023 a partir de PrecomputadosTraducaoCroqui',
      () {
        const refResumo = [
          CampoTraduzivelReferencia(
            uid: 'CrqUid00000001',
            campo: 'resumo',
            textoOriginal: 'Falésia.',
          ),
        ];

        final estadoIa = EstadoTraducaoCroqui(
          resolvedor: ResolvedorTraducaoCroqui.dePacote(
            criarPacoteExemplo(
              origemGeral: OrigemTraducaoPacote_Enum.TOTALMENTE_IA,
            ),
          ),
        );
        final estadoMisto = EstadoTraducaoCroqui(
          resolvedor: ResolvedorTraducaoCroqui.dePacote(
            criarPacoteExemplo(
              origemGeral: OrigemTraducaoPacote_Enum.MISTA_IA_E_HUMANA,
            ),
          ),
        );
        final estadoHumano = EstadoTraducaoCroqui(
          resolvedor: ResolvedorTraducaoCroqui.dePacote(
            criarPacoteExemplo(
              origemGeral: OrigemTraducaoPacote_Enum.TOTALMENTE_HUMANA,
            ),
          ),
        );
        final estadoDesatualizado = EstadoTraducaoCroqui(
          resolvedor: ResolvedorTraducaoCroqui.dePacote(
            criarPacoteExemplo(
              origemGeral: OrigemTraducaoPacote_Enum.TOTALMENTE_IA,
              contemDesatualizada: true,
            ),
          ),
        );

        // 1. Apenas texto vazio -> nenhum
        expect(
          estadoIa.avaliarStatusSecao(const [
            CampoTraduzivelReferencia(
              uid: 'CrqUid00000001',
              campo: 'resumo',
              textoOriginal: '   ',
            ),
          ]),
          StatusTransparenciaTraducao.nenhum,
        );

        // 2. Pacote 100% humano e atualizado -> nenhum
        expect(
          estadoHumano.avaliarStatusSecao(refResumo),
          StatusTransparenciaTraducao.nenhum,
        );

        // 3. Pacote totalmente IA ou misto -> ia
        expect(
          estadoIa.avaliarStatusSecao(refResumo),
          StatusTransparenciaTraducao.ia,
        );
        expect(
          estadoMisto.avaliarStatusSecao(refResumo),
          StatusTransparenciaTraducao.ia,
        );

        // 4. Toggle exibirOriginal com tradução disponível -> exibindoOriginal
        expect(
          estadoIa.copiarCom(exibirOriginal: true).avaliarStatusSecao(refResumo),
          StatusTransparenciaTraducao.exibindoOriginal,
        );

        // 5. Desatualizada tem precedência sobre IA
        expect(
          estadoDesatualizado.avaliarStatusSecao(refResumo),
          StatusTransparenciaTraducao.desatualizada,
        );

        // 6. Sem tradução no pacote -> originalFallback
        expect(
          estadoIa.avaliarStatusSecao(const [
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
          inicialMesmoIdioma.avaliarStatusSecao(refResumo),
          StatusTransparenciaTraducao.nenhum,
        );
      },
    );
  });
}
