// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/navigation/arvore/modelo_arvore_navegacao.dart';
import 'package:frontend/navigation/arvore/navegador_arvore.dart';
import 'package:frontend/navigation/arvore/nos_globais.dart';
import 'package:frontend/navigation/arvore/nos_pico.dart';

void main() {
  group('TreeNavigationController', () {
    test('notifica ouvintes ao navegar e atualizar estado', () {
      final controller = TreeNavigationController();
      int notificacoes = 0;
      controller.addListener(() {
        notificacoes++;
      });

      expect(controller.currentNode, isA<HomeNode>());
      expect(controller.arvore.noAtual, isA<HomeNode>());

      controller.navigateTo(BrowseNode(controller.currentNode));
      expect(controller.currentNode, isA<BrowseNode>());
      expect(controller.arvore.noAtual, isA<BrowseNode>());
      expect(notificacoes, 1);

      controller.goBack();
      expect(controller.currentNode, isA<HomeNode>());
      expect(notificacoes, 2);
    });

    test('goBack respeita onBackInterceptor quando interceptado', () {
      final controller = TreeNavigationController();
      controller.navigateTo(BrowseNode(controller.currentNode));

      bool interceptorChamado = false;
      controller.onBackInterceptor = () {
        interceptorChamado = true;
        return true; // Interceptou e consumiu
      };

      final tratou = controller.goBack();
      expect(tratou, isTrue);
      expect(interceptorChamado, isTrue);
      expect(controller.currentNode, isA<BrowseNode>()); // Não desceu na árvore
    });

    test('goHome retorna para a raiz da árvore e emite notificação', () {
      final controller = TreeNavigationController();
      controller.navigateTo(BrowseNode(controller.currentNode));
      controller.navigateTo(PicoNode(cragId: '123', parent: controller.currentNode));

      expect(controller.currentNode, isA<PicoNode>());

      int notificacoes = 0;
      controller.addListener(() {
        notificacoes++;
      });

      controller.goHome();
      expect(controller.currentNode, isA<HomeNode>());
      expect(controller.noAtual, isA<HomeNode>());
      expect(notificacoes, 1);

      controller.navigateTo(BrowseNode(controller.noAtual));
      expect(controller.voltar(), isTrue);
      expect(controller.noAtual, isA<HomeNode>());

      controller.navigateTo(BrowseNode(controller.noAtual));
      controller.irParaHome();
      expect(controller.noAtual, isA<HomeNode>());
    });

    test(
      'goBack preserva PerfilNode intermediário tanto desautenticado quanto autenticado (PMA-0014)',
      () {
        final controller = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: SettingsNode(PerfilNode(HomeNode())),
          ),
        );

        expect(controller.goBack(), isTrue);
        expect(controller.currentNode, isA<PerfilNode>());

        expect(controller.goBack(), isTrue);
        expect(controller.currentNode, isA<HomeNode>());
        expect(controller.goBack(), isFalse);
      },
    );

    test('podarNosMapaGlobal notifica ouvintes apenas quando MapaGlobalNode estava na pilha', () {
      final controller = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(
          noAtual: MapaGlobalNode(
            picoIds: ['bau'],
            parent: BrowseNode(HomeNode()),
          ),
        ),
      );
      var notificacoes = 0;
      controller.addListener(() => notificacoes++);

      controller.podarNosMapaGlobal();
      expect(controller.currentNode, isA<BrowseNode>());
      expect(notificacoes, 1);

      controller.podarNosMapaGlobal();
      expect(notificacoes, 1);
    });

    test(
      'registrarInterceptadorSaida preserva interceptador em subpáginas e conclui transição alvo (goHome, goBack ou navigateTo externo) ao autorizar',
      () {
        const picoA = PicoNode(cragId: 'pico_a', parent: BrowseNode(HomeNode()));
        const setorA = SetorNode(
          cragId: 'pico_a',
          setorNome: 'Setor 1',
          parent: picoA,
        );
        const viaA = ViaNode(
          cragId: 'pico_a',
          setorNome: 'Setor 1',
          escaladaNome: 'Via 1',
          parent: setorA,
        );

        final controller = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(noAtual: picoA),
        );

        VoidCallback? acaoProsseguirPendente;
        int acionamentos = 0;
        // Substituir interceptador existente para o mesmo nó remove o anterior sem duplicar
        controller.registrarInterceptadorSaida(picoA, (_) => false);
        controller.registrarInterceptadorSaida(picoA, (prosseguir) {
          acionamentos++;
          acaoProsseguirPendente = prosseguir;
          return true;
        });

        // 1. Navegar para Setor e Via do mesmo Pico NÃO dispara o interceptador
        controller.navigateTo(setorA);
        controller.navigateTo(viaA);
        expect(acionamentos, equals(0));
        expect(controller.currentNode, isA<ViaNode>());

        // 2. Voltar de Via para Setor (ainda dentro de picoA) NÃO dispara o interceptador
        expect(controller.goBack(), isTrue);
        expect(acionamentos, equals(0));
        expect(controller.currentNode, isA<SetorNode>());

        // 3. Acionar goHome() a partir de ViaNode intercepta a saída de picoA e, ao confirmar, vai DIRETO para HomeNode!
        controller.navigateTo(viaA);
        controller.goHome();
        expect(acionamentos, equals(1));
        expect(controller.currentNode, isA<ViaNode>());

        acaoProsseguirPendente!();
        expect(controller.currentNode, isA<HomeNode>());

        // 4. Re-registrar e trocar de aba (navigateTo PerfilNode) também intercepta e conclui a ida para PerfilNode
        controller.navigateTo(picoA);
        controller.registrarInterceptadorSaida(picoA, (prosseguir) {
          acionamentos++;
          acaoProsseguirPendente = prosseguir;
          return true;
        });
        controller.navigateTo(const PerfilNode(HomeNode()));
        expect(acionamentos, equals(2));
        expect(controller.currentNode, isA<PicoNode>());

        acaoProsseguirPendente!();
        expect(controller.currentNode, isA<PerfilNode>());
      },
    );

    test(
      'removerInterceptadorSaida respeita identidade do interceptador e preserva interceptadores de outros nós',
      () {
        const picoA = PicoNode(cragId: 'pico_a', parent: HomeNode());
        const picoB = PicoNode(cragId: 'pico_b', parent: picoA);
        final controller = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(noAtual: picoB),
        );

        var interceptouA = 0;
        var interceptouB = 0;
        bool callbackA(VoidCallback _) {
          interceptouA++;
          return true;
        }

        bool callbackB(VoidCallback _) {
          interceptouB++;
          return true;
        }

        bool callbackOutro(VoidCallback _) => true;

        controller.registrarInterceptadorSaida(picoA, callbackA);
        controller.registrarInterceptadorSaida(picoB, callbackB);

        // Passar referência diferente não deve remover callbackA de picoA
        controller.removerInterceptadorSaida(picoA, callbackOutro);
        // Remover picoB sem informar callback deve remover apenas picoB e preservar picoA
        controller.removerInterceptadorSaida(picoB);

        // Voltar de picoB -> picoA não é mais interceptado (picoB foi removido)
        expect(controller.goBack(), isTrue);
        expect(controller.currentNode, equals(picoA));
        expect(interceptouB, equals(0));

        // Voltar de picoA -> HomeNode ainda é interceptado (callbackA preservado)
        expect(controller.goBack(), isTrue);
        expect(controller.currentNode, equals(picoA));
        expect(interceptouA, equals(1));

        // Remover passando a referência idêntica callbackA libera a saída
        controller.removerInterceptadorSaida(picoA, callbackA);
        expect(controller.goBack(), isTrue);
        expect(controller.currentNode, isA<HomeNode>());
      },
    );
  });
}
