// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/dados_cartao_compartilhamento.dart';
import 'package:frontend/view/view_models/compartilhamento_entidade_view_model.dart';
import '../../fakes/servico_compartilhamento_fake.dart';

void main() {
  const dados = DadosCartaoCompartilhamento(
    tipoEntidade: TipoEntidadeCompartilhavel.pico,
    idCroqui: 'serra_do_cipo',
    uid: 'uid_pico',
    titulo: 'Serra do Cipó',
    subtituloLocalizacao: 'Santana do Riacho - MG',
    etiquetaCategoria: 'CROQUI',
    nomePico: 'Serra do Cipó',
  );

  test('captura PNG para Stories, compartilha link rápido e restaura processando mesmo em erro', () async {
    final servico = ServicoCompartilhamentoFake();
    final vm = CompartilhamentoEntidadeViewModel(
      dados: dados,
      servicoCompartilhamento: servico,
      capturadorCartao: (_) async =>
          Uint8List.fromList(ServicoCompartilhamentoFake.pngMinimoValido),
    );
    addTearDown(vm.dispose);

    final chave = GlobalKey();
    final bytes = await vm.capturarBytesParaStories(chave);
    expect(bytes, isNotNull);
    expect(vm.processando, isTrue);
    expect(await vm.capturarBytesParaStories(chave), isNull);

    await vm.concluirEnvioImagemStories(bytes!);
    expect(vm.processando, isFalse);
    expect(servico.imagensCompartilhadas, hasLength(1));

    await vm.compartilharLinkRapido();
    expect(servico.textosCompartilhados, hasLength(1));

    final vmFalho = CompartilhamentoEntidadeViewModel(
      dados: dados,
      servicoCompartilhamento: servico,
      capturadorCartao: (_) async => throw StateError('Falha PNG'),
    );
    addTearDown(vmFalho.dispose);
    await expectLater(
      vmFalho.capturarBytesParaStories(chave),
      throwsStateError,
    );
    expect(vmFalho.processando, isFalse);
  });
}
