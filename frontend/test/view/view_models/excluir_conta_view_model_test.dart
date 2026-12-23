// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/utils/validador_confirmacao_exclusao_conta.dart';
import 'package:frontend/view/view_models/excluir_conta_view_model.dart';

void main() {
  setUp(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  group('ExcluirContaViewModel', () {
    test(
      'inicia bloqueado e só habilita exclusão com checkbox marcado e nome válido',
      () {
        final vm = ExcluirContaViewModel(
          nomePublico: 'João Magalhães 🧗‍♂️',
          palavraChaveFallback: 'EXCLUIR',
          aoExecutarExclusao: () async => null,
        );
        addTearDown(vm.dispose);

        expect(vm.alvo.modo, ModoConfirmacaoExclusao.nomePublico);
        expect(vm.alvo.textoExibicao, 'João Magalhães 🧗‍♂️');
        expect(vm.cienciaConfirmada, isFalse);
        expect(vm.textoDigitado, isEmpty);
        expect(vm.textoCorresponde, isFalse);
        expect(vm.podeConfirmarExclusao, isFalse);
        expect(vm.excluindo, isFalse);
        expect(vm.mensagemErro, isNull);

        // Só o checkbox não basta
        vm.definirCienciaConfirmada(true);
        expect(vm.cienciaConfirmada, isTrue);
        expect(vm.podeConfirmarExclusao, isFalse);

        // Nome errado (ou com emoji inexistente) não basta
        vm.definirTextoDigitado('joao magalhaes 😈');
        expect(vm.textoCorresponde, isFalse);
        expect(vm.podeConfirmarExclusao, isFalse);

        // Nome válido sem acento e sem emoji libera quando checkbox está marcado
        vm.definirTextoDigitado('joao magalhaes');
        expect(vm.textoDigitado, 'joao magalhaes');
        expect(vm.textoCorresponde, isTrue);
        expect(vm.podeConfirmarExclusao, isTrue);

        // Desmarcar checkbox volta a travar
        vm.definirCienciaConfirmada(false);
        expect(vm.podeConfirmarExclusao, isFalse);
      },
    );

    test('ignora chamada a confirmarExclusao quando travas não foram atendidas', () async {
      var executou = false;
      final vm = ExcluirContaViewModel(
        nomePublico: 'Renato',
        palavraChaveFallback: 'EXCLUIR',
        aoExecutarExclusao: () async {
          executou = true;
          return null;
        },
      );
      addTearDown(vm.dispose);

      final resultado = await vm.confirmarExclusao();

      expect(resultado, isFalse);
      expect(executou, isFalse);
    });

    test(
      'mantém estado bloqueante durante exclusão, ignora edições concorrentes e conclui com sucesso',
      () async {
        final completador = Completer<String?>();
        final vm = ExcluirContaViewModel(
          nomePublico: 'Ana',
          palavraChaveFallback: 'EXCLUIR',
          aoExecutarExclusao: () => completador.future,
        );
        addTearDown(vm.dispose);

        vm.definirCienciaConfirmada(true);
        vm.definirTextoDigitado('ana');

        final futuro = vm.confirmarExclusao();
        expect(vm.excluindo, isTrue);
        expect(vm.podeConfirmarExclusao, isFalse);

        // Edições enquanto exclui devem ser ignoradas
        vm.definirCienciaConfirmada(false);
        vm.definirTextoDigitado('outro');
        expect(vm.cienciaConfirmada, isTrue);
        expect(vm.textoDigitado, 'ana');

        completador.complete(null);
        final sucesso = await futuro;

        expect(sucesso, isTrue);
        expect(vm.mensagemErro, isNull);
      },
    );

    test(
      'preserva estado e expõe erro inline quando exclusão retorna mensagem de falha',
      () async {
        final vm = ExcluirContaViewModel(
          nomePublico: '🧗‍♂️⛰️',
          palavraChaveFallback: 'EXCLUIR',
          aoExecutarExclusao: () async => 'Sem conexão com a internet.',
        );
        addTearDown(vm.dispose);

        expect(vm.alvo.usaPalavraChaveFallback, isTrue);
        vm.definirCienciaConfirmada(true);
        vm.definirTextoDigitado('excluir');

        final sucesso = await vm.confirmarExclusao();

        expect(sucesso, isFalse);
        expect(vm.excluindo, isFalse);
        expect(vm.mensagemErro, 'Sem conexão com a internet.');
        expect(vm.podeConfirmarExclusao, isTrue);

        // Alterar texto ou checkbox limpa o banner de erro anterior
        vm.definirTextoDigitado('excluir ');
        expect(vm.mensagemErro, isNull);
      },
    );

    test(
      'captura exceção inesperada, encerra carregamento e exibe erro genérico localizado',
      () async {
        final vm = ExcluirContaViewModel(
          nomePublico: 'Lucas',
          palavraChaveFallback: 'EXCLUIR',
          aoExecutarExclusao: () async => throw StateError('Falha inesperada'),
        );
        addTearDown(vm.dispose);

        vm.definirCienciaConfirmada(true);
        vm.definirTextoDigitado('lucas');

        final sucesso = await vm.confirmarExclusao();

        expect(sucesso, isFalse);
        expect(vm.excluindo, isFalse);
        expect(vm.mensagemErro, t.perfil.erroExcluirConta);
      },
    );

    test(
      'ignora notificações após dispose se a exclusão terminar depois da tela fechar',
      () async {
        final completador = Completer<String?>();
        final vm = ExcluirContaViewModel(
          nomePublico: 'Carlos',
          palavraChaveFallback: 'EXCLUIR',
          aoExecutarExclusao: () => completador.future,
        );

        vm.definirCienciaConfirmada(true);
        vm.definirTextoDigitado('carlos');

        final futuro = vm.confirmarExclusao();
        vm.dispose();

        completador.complete('Erro tardio');
        final sucesso = await futuro;

        expect(sucesso, isFalse);
      },
    );
  });
}
