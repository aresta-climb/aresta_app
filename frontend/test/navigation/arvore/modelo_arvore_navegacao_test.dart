// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/navigation/arvore/modelo_arvore_navegacao.dart';
import 'package:frontend/navigation/arvore/nos_globais.dart';
import 'package:frontend/navigation/arvore/nos_modais.dart';
import 'package:frontend/navigation/arvore/nos_pico.dart';

void main() {
  group('ArvoreNavegacao (Modelo de Domínio Puro)', () {
    test('inicia na raiz com HomeNode por padrão', () {
      const arvore = ArvoreNavegacao();

      expect(arvore.noAtual, isA<HomeNode>());
      expect(arvore.currentNode, isA<HomeNode>());
      expect(arvore.profundidade, 1);
      expect(arvore.estaNaRaiz, isTrue);
      expect(arvore.caminho.length, 1);
      expect(arvore.path.length, 1);
      expect(arvore.hashCode, equals(const ArvoreNavegacao().hashCode));
      expect(arvore.toString(), contains('ArvoreNavegacao('));
    });

    test('navega adicionando nós em profundidade', () {
      const arvoreInicial = ArvoreNavegacao();
      final picoNode = PicoNode(cragId: 'bau', parent: arvoreInicial.noAtual);
      final arvorePico = arvoreInicial.navegarPara(picoNode);

      expect(arvorePico.noAtual, equals(picoNode));
      expect(arvorePico.profundidade, 2);
      expect(arvorePico.estaNaRaiz, isFalse);
      expect(arvorePico.caminho[0], isA<HomeNode>());
      expect(arvorePico.caminho[1], isA<PicoNode>());

      final setorNode = SetorNode(
        cragId: 'bau',
        setorNome: 'Principal',
        parent: arvorePico.noAtual,
      );
      final arvoreSetor = arvorePico.navegarPara(setorNode);

      expect(arvoreSetor.noAtual, equals(setorNode));
      expect(arvoreSetor.profundidade, 3);
    });

    test('poda a árvore e mescla estado ao navegar para nó já existente no ancestral (prevenção de loop)', () {
      const arvore0 = ArvoreNavegacao();
      final picoNode = PicoNode(cragId: 'bau', parent: arvore0.noAtual);
      final arvore1 = arvore0.navegarPara(picoNode);

      final setorNode = SetorNode(
        cragId: 'bau',
        setorNome: 'Principal',
        parent: arvore1.noAtual,
      );
      final arvore2 = arvore1.navegarPara(setorNode);

      final viaNode = ViaNode(
        cragId: 'bau',
        setorNome: 'Principal',
        escaladaNome: 'Via 1',
        parent: arvore2.noAtual,
      );
      final arvore3 = arvore2.navegarPara(viaNode);
      expect(arvore3.profundidade, 4);

      // Agora o usuário no mapa da via clica para voltar ao setor (mesmo setor)
      final novoSetorNode = SetorNode(
        cragId: 'bau',
        setorNome: 'Principal',
        scrollToEscaladaNome: 'Via 1',
        parent: arvore3.noAtual,
      );

      final arvorePodada = arvore3.navegarPara(novoSetorNode);

      // Deve ter podado a árvore de volta para o nível do Setor (profundidade 3)
      expect(arvorePodada.profundidade, 3);
      expect(arvorePodada.noAtual, isA<SetorNode>());
      final setorFinal = arvorePodada.noAtual as SetorNode;
      expect(setorFinal.scrollToEscaladaNome, equals('Via 1'));
      expect(setorFinal.parent, isA<PicoNode>());
    });

    test('voltar retorna novo estado com nó pai ou null na raiz', () {
      const arvoreRaiz = ArvoreNavegacao();
      expect(arvoreRaiz.voltar(), isNull);

      final browseNode = BrowseNode(arvoreRaiz.noAtual);
      final arvoreBrowse = arvoreRaiz.navegarPara(browseNode);
      expect(arvoreBrowse.profundidade, 2);

      final arvoreVoltou = arvoreBrowse.voltar();
      expect(arvoreVoltou, isNotNull);
      expect(arvoreVoltou!.noAtual, isA<HomeNode>());
      expect(arvoreVoltou.profundidade, 1);

      const arvoreComPerfil = ArvoreNavegacao(
        noAtual: SettingsNode(PerfilNode(HomeNode())),
      );
      expect(
        arvoreComPerfil.voltar()!.noAtual,
        isA<PerfilNode>(),
      );
      expect(
        arvoreComPerfil.voltar()!.voltar()!.noAtual,
        isA<HomeNode>(),
      );
    });

    test('irParaRaiz retorna diretamente para o nó Home raiz', () {
      const arvore0 = ArvoreNavegacao();
      final picoNode = PicoNode(cragId: 'bau', parent: arvore0.noAtual);
      final arvore1 = arvore0.navegarPara(picoNode);
      final setorNode = SetorNode(cragId: 'bau', setorNome: 'S1', parent: arvore1.noAtual);
      final arvore2 = arvore1.navegarPara(setorNode);

      expect(arvore2.profundidade, 3);

      final arvoreHome = arvore2.irParaRaiz();
      expect(arvoreHome.profundidade, 1);
      expect(arvoreHome.estaNaRaiz, isTrue);
      expect(arvoreHome.noAtual, isA<HomeNode>());
    });

    test('encontrarAncestralCorrespondente localiza nós equivalentes na hierarquia', () {
      const arvore0 = ArvoreNavegacao();
      final picoNode = PicoNode(cragId: 'bau', parent: arvore0.noAtual);
      final arvore1 = arvore0.navegarPara(picoNode);

      final candidatoPico = PicoNode(cragId: 'bau', parent: null);
      final candidatoOutro = PicoNode(cragId: 'outro_pico', parent: null);

      expect(arvore1.encontrarAncestralCorrespondente(candidatoPico), isNotNull);
      expect(arvore1.encontrarAncestralCorrespondente(candidatoOutro), isNull);
    });

    test('podarNosMapaGlobal remove MapaGlobalNode e reancora nós sobreviventes de configurações', () {
      const arvoreSemMapa = ArvoreNavegacao(noAtual: BrowseNode(HomeNode()));
      expect(identical(arvoreSemMapa.podarNosMapaGlobal(), arvoreSemMapa), isTrue);

      const arvoreMapaNoTopo = ArvoreNavegacao(
        noAtual: MapaGlobalNode(
          picoIds: ['bau'],
          parent: BrowseNode(HomeNode()),
        ),
      );
      final podadaTopo = arvoreMapaNoTopo.podarNosMapaGlobal();
      expect(podadaTopo.noAtual, isA<BrowseNode>());
      expect(podadaTopo.profundidade, 2);

      const arvoreComSettingsSobreMapa = ArvoreNavegacao(
        noAtual: SobreTimeNode(
          SettingsNode(
            MapaGlobalNode(
              picoIds: ['bau'],
              parent: BrowseNode(HomeNode()),
            ),
          ),
        ),
      );
      final podadaComSettings = arvoreComSettingsSobreMapa.podarNosMapaGlobal();
      expect(podadaComSettings.noAtual, isA<SobreTimeNode>());
      expect(podadaComSettings.noAtual.parent, isA<SettingsNode>());
      expect(podadaComSettings.noAtual.parent?.parent, isA<BrowseNode>());
    });

    test('podarNoInvalido poda via, setor, grupo ou pico inteiro e reancora todos os nós globais sobreviventes', () {
      const arvoreIntacta = ArvoreNavegacao(noAtual: BrowseNode(HomeNode()));
      expect(
        identical(
          arvoreIntacta.podarNoInvalido(cragId: 'inexistente'),
          arvoreIntacta,
        ),
        isTrue,
      );

      const noPico = PicoNode(cragId: 'cipo', parent: HomeNode());
      const noGrupo = GrupoNode(
        cragId: 'cipo',
        grupoNome: 'Grupo 1',
        parent: noPico,
      );
      const noVia = ViaNode(
        cragId: 'cipo',
        grupoNome: 'Grupo 1',
        setorNome: 'Setor 1',
        escaladaNome: 'Via Removida',
        parent: noGrupo,
      );
      const noMapaVia = MapasCarrosselNode(
        cragId: 'cipo',
        initialIndex: 0,
        mapas: [
          CarrosselItemData(
            mapaCaminhoImagem: 'm.webp',
            grupoContextNome: 'Grupo 1',
            setorContextNome: 'Setor 1',
            escaladaContextNome: 'Via Removida',
          ),
        ],
        parent: noVia,
      );

      // Poda por escaladaNome reancorando cadeia completa de nós globais (preservando origemEntrada de MeusCroquisNode)
      const cadeiaGlobais = BrowseNode(
        EstatisticasClimaNode(
          MeusCroquisNode(
            CadernetaNode(
              PerfilNode(
                LoginNode(
                  SobreTimeNode(
                    SettingsNode(noMapaVia),
                  ),
                ),
              ),
            ),
            origemEntrada: 'perfil_meus_croquis',
          ),
        ),
      );
      final podadaVia = const ArvoreNavegacao(noAtual: cadeiaGlobais)
          .podarNoInvalido(cragId: 'cipo', escaladaNome: 'Via Removida');
      expect(podadaVia.noAtual, isA<BrowseNode>());
      expect(podadaVia.caminho[2], isA<GrupoNode>());
      final noMeusCroquisReancorado =
          podadaVia.caminho.whereType<MeusCroquisNode>().single;
      expect(noMeusCroquisReancorado.origemEntrada, 'perfil_meus_croquis');

      // Poda por grupoNome
      final podadaGrupo = podadaVia.podarNoInvalido(
        cragId: 'cipo',
        grupoNome: 'Grupo 1',
      );
      expect(podadaGrupo.caminho[1], isA<PicoNode>());
      expect(podadaGrupo.caminho[2], isA<SettingsNode>());

      // Nó não-global (ex.: TextNode de outro pico) após poda não é reancorado indevidamente
      const noTexto = TextNode(
        title: 'T',
        content: 'C',
        cragId: 'outro',
        parent: noPico,
      );
      final podadaPico = const ArvoreNavegacao(noAtual: noTexto)
          .podarNoInvalido(cragId: 'cipo');
      expect(podadaPico.noAtual, isA<HomeNode>());

      // Poda de MapasCarrosselNode diretamente ancorado no PicoNode por setorNome e por grupoNome
      const noMapaDireto = MapasCarrosselNode(
        cragId: 'cipo',
        initialIndex: 0,
        mapas: [
          CarrosselItemData(
            mapaCaminhoImagem: 'm.webp',
            grupoContextNome: 'Grupo Mapa',
            setorContextNome: 'Setor Mapa',
          ),
        ],
        parent: noPico,
      );
      expect(
        const ArvoreNavegacao(noAtual: noMapaDireto)
            .podarNoInvalido(cragId: 'cipo', setorNome: 'Setor Mapa')
            .noAtual,
        isA<PicoNode>(),
      );
      expect(
        const ArvoreNavegacao(noAtual: noMapaDireto)
            .podarNoInvalido(cragId: 'cipo', grupoNome: 'Grupo Mapa')
            .noAtual,
        isA<PicoNode>(),
      );
    });
  });
}
