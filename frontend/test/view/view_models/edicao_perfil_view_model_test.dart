// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/view/view_models/edicao_perfil_view_model.dart';

void main() {
  group('EdicaoPerfilViewModel', () {
    test(
      'gerencia nome, seleção de nova foto, retorno ao avatar padrão, validação obrigatória e preserva clube existente',
      () async {
        var notificacoes = 0;
        final vm = EdicaoPerfilViewModel(
          nomeInicial: 'Fernanda Rocha',
          fotoUrlInicial: 'https://serving.arestaclimb.com/perfil/x8siJek3FiG3aB/avatar.webp',
          clubeInicial: 'ACEMG',
          aoSelecionarNovaFoto: () async => 'data:image/webp;base64,UklGRg==',
        )..addListener(() => notificacoes++);
        addTearDown(vm.dispose);

        expect(vm.nomeDigitado, 'Fernanda Rocha');
        expect(vm.possuiFotoPersonalizada, isTrue);
        expect(vm.permiteAlterarFoto, isTrue);
        expect(vm.removerFoto, isFalse);

        // 1. Reverter para avatar padrão Aresta
        vm.usarAvatarPadrao();
        expect(vm.fotoUrlExibida, isNull);
        expect(vm.possuiFotoPersonalizada, isFalse);
        expect(vm.removerFoto, isTrue);

        // 2. Selecionar nova foto desativa flag removerFoto
        await vm.selecionarNovaFoto();
        expect(vm.fotoUrlExibida, 'data:image/webp;base64,UklGRg==');
        expect(vm.removerFoto, isFalse);

        // 3. Trunca nome acima de 50 caracteres e preserva clube existente
        vm.definirNome('N' * 60);
        final truncado = vm.validarEConstruirResultado()!;
        expect(truncado.nome.length, 50);
        expect(truncado.clubeAssociacao, 'ACEMG');

        // 4. Nome em branco falha validação e limpa erro ao editar
        vm.definirNome('   ');
        expect(vm.validarEConstruirResultado(), isNull);
        expect(vm.erroValidacao, isNotEmpty);

        vm.definirNome('  Roberta Rocha  ');
        expect(vm.erroValidacao, isNull);
        final res = vm.validarEConstruirResultado();
        expect(res, isNotNull);
        expect(res!.nome, 'Roberta Rocha');
        expect(res.fotoUrl, 'data:image/webp;base64,UklGRg==');
        expect(res.removerFoto, isFalse);
        expect(res.clubeAssociacao, 'ACEMG');
        expect(notificacoes, greaterThanOrEqualTo(3));
      },
    );

    test(
      'suporta modoOnboardingPrimeiroLogin sem clube e ignora seleção de foto ausente/cancelada',
      () async {
        final vmOnboarding = EdicaoPerfilViewModel(
          nomeInicial: 'Tonico',
          modoOnboardingPrimeiroLogin: true,
        );
        addTearDown(vmOnboarding.dispose);

        expect(vmOnboarding.modoOnboardingPrimeiroLogin, isTrue);
        expect(vmOnboarding.permiteAlterarFoto, isFalse);
        await vmOnboarding.selecionarNovaFoto();
        expect(vmOnboarding.validarEConstruirResultado()?.clubeAssociacao, isNull);

        var notificou = false;
        final vmCancelado = EdicaoPerfilViewModel(
          nomeInicial: 'Escalador',
          fotoUrlInicial: 'https://serving.arestaclimb.com/perfil/x8siJek3FiG3aB/avatar.webp',
          aoSelecionarNovaFoto: () async => '   ',
        )..addListener(() => notificou = true);
        addTearDown(vmCancelado.dispose);

        await vmCancelado.selecionarNovaFoto();
        expect(notificou, isFalse);
        expect(
          vmCancelado.fotoUrlExibida,
          'https://serving.arestaclimb.com/perfil/x8siJek3FiG3aB/avatar.webp',
        );
      },
    );

    test(
      'não dispara notifyListeners nem lança FlutterError quando selecionarNovaFoto conclui após dispose',
      () async {
        final completerFoto = Completer<String?>();
        final vm = EdicaoPerfilViewModel(
          nomeInicial: 'Escaladora',
          aoSelecionarNovaFoto: () => completerFoto.future,
        );

        final futuroSelecao = vm.selecionarNovaFoto();
        vm.dispose();

        completerFoto.complete('data:image/webp;base64,UklGRg==');
        await expectLater(futuroSelecao, completes);
        expect(() => vm.usarAvatarPadrao(), returnsNormally);
        expect(() => vm.validarEConstruirResultado(), returnsNormally);
      },
    );
  });
}
