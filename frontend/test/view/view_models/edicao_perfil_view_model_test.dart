// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/identidade_perfil.dart';
import 'package:frontend/view/view_models/edicao_perfil_view_model.dart';

void main() {
  group('EdicaoPerfilViewModel', () {
    test(
      'gerencia nome, seleção de nova foto, retorno ao avatar padrão, catálogo/filtro de clubes e validação obrigatória',
      () async {
        var notificacoes = 0;
        final vm = EdicaoPerfilViewModel(
          nomeInicial: 'Fernanda Rocha',
          fotoUrlInicial: 'https://serving.arestaclimb.com/perfil/x8siJek3FiG3aB/avatar.webp',
          clubeInicial: catalogoClubesAssociacoesBrasil.first,
          aoSelecionarNovaFoto: () async => 'data:image/webp;base64,UklGRg==',
        )..addListener(() => notificacoes++);
        addTearDown(vm.dispose);

        expect(vm.nomeDigitado, 'Fernanda Rocha');
        expect(vm.possuiFotoPersonalizada, isTrue);
        expect(vm.permiteAlterarFoto, isTrue);
        expect(vm.removerFoto, isFalse);
        expect(vm.opcaoClubeSelecionada, catalogoClubesAssociacoesBrasil.first);
        expect(vm.exibindoCampoOutroClube, isFalse);

        // 1. Reverter para avatar padrão Aresta
        vm.usarAvatarPadrao();
        expect(vm.fotoUrlExibida, isNull);
        expect(vm.possuiFotoPersonalizada, isFalse);
        expect(vm.removerFoto, isTrue);

        // 2. Selecionar nova foto desativa flag removerFoto
        await vm.selecionarNovaFoto();
        expect(vm.fotoUrlExibida, 'data:image/webp;base64,UklGRg==');
        expect(vm.removerFoto, isFalse);

        // 3. Filtrar lista de clubes preserva "Não sou associado" e "Outro" e valida seleção de item do catálogo
        expect(
          vm.validarEConstruirResultado()?.clubeAssociacao,
          catalogoClubesAssociacoesBrasil.first,
        );
        vm.definirFiltroClube('femerj');
        expect(vm.opcoesClubeFiltradas.first, opcaoNaoAssociado);
        expect(vm.opcoesClubeFiltradas.last, opcaoOutroClube);
        expect(
          vm.opcoesClubeFiltradas.any((c) => c.startsWith('FEMERJ')),
          isTrue,
        );

        // 4. Selecionar "Outro" trunca texto acima de 160 caracteres e nome acima de 50 caracteres
        vm.selecionarOpcaoClube(opcaoOutroClube);
        expect(vm.exibindoCampoOutroClube, isTrue);
        vm.definirNome('N' * 60);
        vm.definirClubeOutro('C' * 190);
        final truncado = vm.validarEConstruirResultado()!;
        expect(truncado.nome.length, 50);
        expect(truncado.clubeAssociacao?.length, 160);
        vm.definirClubeOutro('  Clube Montanha Livre  ');

        // 5. Nome em branco falha validação e limpa erro ao editar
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
        expect(res.clubeAssociacao, 'Clube Montanha Livre');
        expect(notificacoes, greaterThanOrEqualTo(4));
      },
    );

    test(
      'inicializa clube customizado na opção Outro, suporta Não sou associado e ignora seleção de foto ausente/cancelada',
      () async {
        final vmCustom = EdicaoPerfilViewModel(
          nomeInicial: 'Tonico',
          clubeInicial: 'Associação Local da Serra',
          modoOnboardingPrimeiroLogin: true,
        );
        addTearDown(vmCustom.dispose);

        expect(vmCustom.modoOnboardingPrimeiroLogin, isTrue);
        expect(vmCustom.opcaoClubeSelecionada, opcaoOutroClube);
        expect(vmCustom.clubeOutroDigitado, 'Associação Local da Serra');
        expect(vmCustom.permiteAlterarFoto, isFalse);
        await vmCustom.selecionarNovaFoto();

        // Selecionar "Outro" com texto vazio resulta em clubeAssociacao == null
        vmCustom.definirClubeOutro('   ');
        expect(vmCustom.validarEConstruirResultado()?.clubeAssociacao, isNull);

        // Selecionar "Não sou associado" resulta em clubeAssociacao == null
        vmCustom.selecionarOpcaoClube(opcaoNaoAssociado);
        expect(vmCustom.exibindoCampoOutroClube, isFalse);
        expect(vmCustom.validarEConstruirResultado()?.clubeAssociacao, isNull);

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
        expect(() => vm.definirFiltroClube('femerj'), returnsNormally);
        expect(() => vm.usarAvatarPadrao(), returnsNormally);
        expect(() => vm.validarEConstruirResultado(), returnsNormally);
      },
    );
  });
}
