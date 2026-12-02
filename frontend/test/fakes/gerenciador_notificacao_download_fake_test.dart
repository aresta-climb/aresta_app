// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'gerenciador_notificacao_download_fake.dart';

void main() {
  group('GerenciadorNotificacaoDownloadFake', () {
    test(
      'registra inicializacao, permissoes imediatas ou bloqueadas por Completer, progresso, conclusao, falha e cancelamento',
      () async {
        final fake = GerenciadorNotificacaoDownloadFake();

        expect(await fake.inicializar(), isTrue);
        expect(fake.chamadasInicializar, equals(1));

        expect(await fake.solicitarPermissoes(), isTrue);
        expect(fake.chamadasSolicitarPermissoes, equals(1));

        final completer = Completer<bool>();
        fake.bloqueadorPermissao = completer;
        final futuroPermissao = fake.solicitarPermissoes();
        var concluiu = false;
        unawaited(futuroPermissao.then((_) => concluiu = true));
        await Future<void>.delayed(Duration.zero);
        expect(concluiu, isFalse);

        completer.complete(false);
        expect(await futuroPermissao, isFalse);
        expect(fake.chamadasSolicitarPermissoes, equals(2));

        await fake.atualizarProgresso('pico_1', 'Pedra Grande', 0.45);
        expect(fake.progressosRegistrados, hasLength(1));
        expect(fake.progressosRegistrados.single.picoId, equals('pico_1'));
        expect(fake.progressosRegistrados.single.nomePico, equals('Pedra Grande'));
        expect(fake.progressosRegistrados.single.progresso, equals(0.45));

        await fake.notificarConclusao('pico_1', 'Pedra Grande');
        expect(
          fake.conclusoesRegistradas,
          equals([(picoId: 'pico_1', nomePico: 'Pedra Grande')]),
        );

        await fake.notificarFalha('pico_2', 'Serra do Cipó', 'Sem rede');
        expect(fake.falhasRegistradas, hasLength(1));
        expect(fake.falhasRegistradas.single.picoId, equals('pico_2'));
        expect(fake.falhasRegistradas.single.nomePico, equals('Serra do Cipó'));
        expect(fake.falhasRegistradas.single.mensagemErro, equals('Sem rede'));

        await fake.cancelar('pico_2');
        expect(fake.idsCancelados, equals(['pico_2']));
      },
    );
  });
}
