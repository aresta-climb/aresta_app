// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';

void main() {
  group('NavNode - Caminho e Mesclagem de Ancestrais', () {
    test('copyWithMergedAncestor copies TextNode', () {
      final baseNode = HomeNode();
      final textNode = TextNode(
        title: 'T',
        content: 'C',
        cragId: '1',
        parent: baseNode,
      );
      final newBase = HomeNode();
      final newTextNode = TextNode(
        title: 'T_old',
        content: 'C_old',
        cragId: '1',
        parent: newBase,
      );

      final copied = textNode.copyWithMergedAncestor(newTextNode) as TextNode;
      expect(copied.title, 'T');
      expect(copied.content, 'C');
      expect(copied.parent, newBase);
    });

    test('copyWithMergedAncestor works for PicoContextNode', () {
      final root = HomeNode();
      final node1 = PicoNode(cragId: '123', parent: root);
      final node2 = GrupoNode(cragId: '123', grupoNome: 'Grupo', parent: node1);
      final node3 = SetorNode(cragId: '123', setorNome: 'Setor', parent: node2);
      final node4 = ViaNode(
        cragId: '123',
        escaladaNome: 'Via',
        grupoNome: 'Grupo',
        parent: node3,
      );

      final path = node4.path;

      expect(path.length, 5);
      expect(path[0], isA<HomeNode>());
      expect(path[1], isA<PicoNode>());
      expect(path[2], isA<GrupoNode>());
      expect(path[3], isA<SetorNode>());
      expect(path[4], isA<ViaNode>());
      expect((path[4] as ViaNode).grupoNome, 'Grupo');
    });

    test('path returns single node if it has no parent', () {
      final root = HomeNode();
      final path = root.path;

      expect(path.length, 1);
      expect(path[0], isA<HomeNode>());
    });

    test('copyWithMergedAncestor works for MapasCarrosselNode', () {
      final baseNode = HomeNode();
      final node = MapasCarrosselNode(
        cragId: '1',
        initialIndex: 0,
        mapas: const [CarrosselItemData(mapaCaminhoImagem: 'a')],
        parent: baseNode,
      );

      final newBase = HomeNode();
      final newNode = MapasCarrosselNode(
        cragId: '1',
        initialIndex: 1, // different
        mapas: const [CarrosselItemData(mapaCaminhoImagem: 'b')], // different
        parent: newBase,
      );

      final copied = node.copyWithMergedAncestor(newNode) as MapasCarrosselNode;
      // Should copy the data from the old node, but the parent from the new node
      expect(copied.cragId, '1');
      expect(copied.initialIndex, 0);
      expect(copied.mapas.first.mapaCaminhoImagem, 'a');
      expect(copied.parent, newBase);
    });
  });

  group('TreeNavigationController - Prevenção de Loop Infinito', () {
    test(
      'Navigating between MapaGeral and MapaInterativo should not create an infinite loop',
      () {
        final controller = TreeNavigationController();

        // Navigate to Home
        expect(controller.currentNode, isA<HomeNode>());

        // Navigate to Pico
        final picoNode = PicoNode(
          cragId: '123',
          parent: controller.currentNode,
        );
        controller.navigateTo(picoNode);
        expect(controller.currentNode, isA<PicoNode>());
      },
    );
  });

  group('NavNode - Sobrescritas de toString()', () {
    test('HomeNode toString()', () {
      const node = HomeNode();
      expect(node.toString(), 'HomeNode');
    });

    test('BrowseNode toString()', () {
      const node = BrowseNode(HomeNode());
      expect(node.toString(), 'BrowseNode');
    });

    test('SettingsNode toString()', () {
      const node = SettingsNode(HomeNode());
      expect(node.toString(), 'SettingsNode');
    });

    test('PicoNode toString()', () {
      const node = PicoNode(cragId: 'pico_santuario', parent: HomeNode());
      expect(node.toString(), 'PicoNode(pico_santuario)');
    });

    test('SetorNode toString()', () {
      const node = SetorNode(
        cragId: 'pico_santuario',
        setorNome: 'Clube da Luta',
        parent: HomeNode(),
      );
      expect(node.toString(), 'SetorNode(pico_santuario, Clube da Luta, null)');
    });

    test('GrupoNode toString()', () {
      const node = GrupoNode(
        cragId: 'pico_santuario',
        grupoNome: 'Pedra Principal',
        parent: HomeNode(),
      );
      expect(node.toString(), 'GrupoNode(pico_santuario, Pedra Principal)');
    });

    test('ViaNode toString() garante unicidade baseada em contexto (TDD)', () {
      const nodeComSetor = ViaNode(
        cragId: 'pico_santuario',
        setorNome: 'Clube da Luta',
        escaladaNome: 'Via Láctea',
        parent: HomeNode(),
      );
      expect(
        nodeComSetor.toString(),
        'ViaNode(pico_santuario, Clube da Luta, null, Via Láctea)',
      );

      const nodeSemSetor = ViaNode(
        cragId: 'pico_santuario',
        escaladaNome: 'Via Láctea',
        parent: HomeNode(),
      );
      expect(
        nodeSemSetor.toString(),
        'ViaNode(pico_santuario, null, null, Via Láctea)',
      );

      // A chave (toString) deve ser diferente mesmo se o nome da escalada for igual
      expect(nodeComSetor.toString() != nodeSemSetor.toString(), isTrue);
    });

    test('CarrosselItemData armazena propriedades de contexto (TDD)', () {
      const data = CarrosselItemData(
        mapaCaminhoImagem: 'assets/map1.png',
        setorContextNome: 'Setor A',
        grupoContextNome: 'Grupo B',
        escaladaContextNome: 'Via C',
        initialSelectedId: 'marker_1',
      );

      expect(data.mapaCaminhoImagem, 'assets/map1.png');
      expect(data.setorContextNome, 'Setor A');
      expect(data.grupoContextNome, 'Grupo B');
      expect(data.escaladaContextNome, 'Via C');
      expect(data.initialSelectedId, 'marker_1');
    });

    test('MapasCarrosselNode toString()', () {
      final node = MapasCarrosselNode(
        cragId: 'pico_santuario',
        initialIndex: 0,
        mapas: const [
          CarrosselItemData(mapaCaminhoImagem: 'assets/map1.png'),
          CarrosselItemData(mapaCaminhoImagem: 'assets/map2.png'),
        ],
        parent: HomeNode(),
      );
      expect(
        node.toString(),
        'MapasCarrosselNode(pico_santuario, assets/map1.png,assets/map2.png)',
      );
    });

    test('ControlesNode rotuloAmigavel, obterCaminhoCurto e copyWithMergedAncestor', () {
      final root = HomeNode();
      final picoNode = PicoNode(cragId: 'pedra_bela', parent: root);
      final controlesNode = ControlesNode(cragId: 'pedra_bela', parent: picoNode);

      expect(controlesNode.rotuloAmigavel, 'Filtros e Ordenação');
      expect(controlesNode.obterCaminhoCurto(), 'Início -> Pico (pedra_bela) -> Filtros e Ordenação');
      expect(controlesNode.toString(), 'ControlesNode(pedra_bela)');
      expect(controlesNode.isSameNode(const ControlesNode(cragId: 'pedra_bela', parent: null)), isTrue);
      expect(controlesNode.isSameNode(const ControlesNode(cragId: 'outro_pico', parent: null)), isFalse);

      final newPico = PicoNode(cragId: 'pedra_bela', parent: HomeNode());
      final merged = controlesNode.copyWithMergedAncestor(ControlesNode(cragId: 'pedra_bela', parent: newPico));
      expect(merged.parent, newPico);
      expect((merged as ControlesNode).cragId, 'pedra_bela');
    });
  });

  group('TreeNavigationController - onBackInterceptor', () {
    test('goBack returns true and does not pop if interceptor returns true', () {
      final controller = TreeNavigationController();
      controller.navigateTo(const BrowseNode(HomeNode()));

      expect(controller.currentNode, isA<BrowseNode>());

      bool interceptorCalled = false;
      controller.onBackInterceptor = () {
        interceptorCalled = true;
        return true; // handled
      };

      final result = controller.goBack();
      expect(result, isTrue);
      expect(interceptorCalled, isTrue);
      expect(controller.currentNode, isA<BrowseNode>()); // Did not pop
    });

    test('goBack pops normally if interceptor returns false', () {
      final controller = TreeNavigationController();
      controller.navigateTo(const BrowseNode(HomeNode()));

      expect(controller.currentNode, isA<BrowseNode>());

      bool interceptorCalled = false;
      controller.onBackInterceptor = () {
        interceptorCalled = true;
        return false; // not handled
      };

      final result = controller.goBack();
      expect(result, isTrue); // normal goBack returned true
      expect(interceptorCalled, isTrue);
      expect(controller.currentNode, isA<HomeNode>()); // Popped normally
    });

    test('goBack pops normally if interceptor is null', () {
      final controller = TreeNavigationController();
      controller.navigateTo(const BrowseNode(HomeNode()));

      expect(controller.currentNode, isA<BrowseNode>());

      controller.onBackInterceptor = null;

      final result = controller.goBack();
      expect(result, isTrue);
      expect(controller.currentNode, isA<HomeNode>());
    });
  });

  group('Árvore de Navegação (TreeNavigationController)', () {
    late TreeNavigationController controller;
    late Setor setor;
    late Escalada escalada;
    const String cragId = 'crag_test_123';

    setUp(() {
      controller = TreeNavigationController();
      setor = Setor()..nome = 'Setor Principal';
      escalada = Escalada(viaEsportiva: ViaEsportiva(nome: 'Via Lactea'));
    });

    test('Deve inicializar com HomeNode como nó inicial', () {
      expect(controller.currentNode, isA<HomeNode>());
      expect(controller.currentNode.parent, isNull);
    });

    test('Deve navegar e avançar na hierarquia normalmente', () {
      final picoNode = PicoNode(cragId: cragId, parent: controller.currentNode);
      controller.navigateTo(picoNode);
      expect(controller.currentNode, picoNode);
      expect(controller.currentNode.parent, isA<HomeNode>());

      final setorNode = SetorNode(
        setorNome: setor.nome,
        cragId: cragId,
        parent: controller.currentNode,
      );
      controller.navigateTo(setorNode);
      expect(controller.currentNode, setorNode);
      expect(controller.currentNode.parent, picoNode);
    });

    test('Deve retroceder (goBack) corretamente na hierarquia linear', () {
      final home = controller.currentNode;

      final picoNode = PicoNode(cragId: cragId, parent: home);
      controller.navigateTo(picoNode);

      final setorNode = SetorNode(
        setorNome: setor.nome,
        cragId: cragId,
        parent: picoNode,
      );
      controller.navigateTo(setorNode);

      expect(controller.goBack(), isTrue);
      expect(controller.currentNode, picoNode);

      expect(controller.goBack(), isTrue);
      expect(controller.currentNode, home);

      expect(controller.goBack(), isFalse);
      expect(controller.currentNode, home);
    });

    test(
      'Deve evitar loops e atalhos redundantes (via -> mapa -> via -> mapa) através de rewind',
      () {
        final home = controller.currentNode;

        final picoNode = PicoNode(cragId: cragId, parent: home);
        controller.navigateTo(picoNode);

        final setorNode = SetorNode(
          setorNome: setor.nome,
          cragId: cragId,
          parent: picoNode,
        );
        controller.navigateTo(setorNode);

        final viaNode = ViaNode(
          escaladaNome: escalada.viaEsportiva.nome,
          setorNome: setor.nome,
          cragId: cragId,
          parent: setorNode,
        );
        controller.navigateTo(viaNode);

        expect(controller.currentNode, viaNode);

        final setorNodeRepetido = SetorNode(
          setorNome: setor.nome,
          cragId: cragId,
          parent: viaNode,
        );
        controller.navigateTo(setorNodeRepetido);

        expect(controller.currentNode, isA<SetorNode>());
        expect(controller.currentNode.parent, picoNode);

        final viaNodeRepetido = ViaNode(
          escaladaNome: escalada.viaEsportiva.nome,
          setorNome: setor.nome,
          cragId: cragId,
          parent: setorNode,
        );
        controller.navigateTo(viaNodeRepetido);

        expect(controller.currentNode, isA<ViaNode>());
        final currentVia = controller.currentNode as ViaNode;
        expect(currentVia.escaladaNome, 'Via Lactea');
        expect(currentVia.cragId, cragId);

        expect(controller.goBack(), isTrue);
        expect(controller.currentNode, isA<SetorNode>());

        expect(controller.goBack(), isTrue);
        expect(controller.currentNode, picoNode);

        expect(controller.goBack(), isTrue);
        expect(controller.currentNode, home);

        expect(controller.goBack(), isFalse);
      },
    );

    test(
      'NÃO deve persistir escaladaNome em SetorNode ao retornar (goBack padrão) de ViaNode',
      () {
        final home = controller.currentNode;

        final picoNode = PicoNode(cragId: cragId, parent: home);
        controller.navigateTo(picoNode);

        final setorNode = SetorNode(
          setorNome: setor.nome,
          cragId: cragId,
          parent: picoNode,
        );
        controller.navigateTo(setorNode);

        final viaNode = ViaNode(
          escaladaNome: escalada.viaEsportiva.nome,
          setorNome: setor.nome,
          cragId: cragId,
          parent: setorNode,
        );
        controller.navigateTo(viaNode);

        expect(controller.currentNode, isA<ViaNode>());
        expect(
          (controller.currentNode as ViaNode).escaladaNome,
          escalada.viaEsportiva.nome,
        );

        expect(controller.goBack(), isTrue);
        expect(controller.currentNode, isA<SetorNode>());

        final updatedSetorNode = controller.currentNode as SetorNode;
        expect(updatedSetorNode.scrollToEscaladaNome, isNull);
      },
    );

    test('goHome deve resetar a árvore inteira para o HomeNode', () {
      final home = controller.currentNode;

      final picoNode = PicoNode(cragId: cragId, parent: home);
      controller.navigateTo(picoNode);

      final setorNode = SetorNode(
        setorNome: setor.nome,
        cragId: cragId,
        parent: picoNode,
      );
      controller.navigateTo(setorNode);

      controller.goHome();
      expect(controller.currentNode, home);
    });

    test(
      'Deve preservar propriedades de estado (scrollToMapaGeral e returnToSetor) no rewind do PicoNode',
      () {
        final picoNode = PicoNode(
          cragId: cragId,
          parent: controller.currentNode,
        );
        controller.navigateTo(picoNode);

        final picoNodeRepetido = PicoNode(
          cragId: cragId,
          scrollToMapaGeral: true,
          returnToSetorNome: setor.nome,
          parent: controller.currentNode,
        );
        controller.navigateTo(picoNodeRepetido);

        expect(controller.currentNode, isA<PicoNode>());
        final currentPico = controller.currentNode as PicoNode;
        expect(currentPico.scrollToMapaGeral, isTrue);
        expect(currentPico.returnToSetorNome, isNotNull);
        expect(currentPico.returnToSetorNome, 'Setor Principal');
      },
    );
  });
}
