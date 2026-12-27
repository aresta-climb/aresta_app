// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../data/modelos/dados_cartao_compartilhamento.dart';
import '../../services/compartilhamento/capturador_imagem_cartao.dart';
import '../../services/compartilhamento/servico_compartilhamento.dart';

/// Assinatura desacoplada para captura dos bytes PNG de um cartão montado na árvore visual.
typedef FuncaoCapturaCartaoPng = CapturadorBytesCartao;

/// Modelo de apresentação puro (sem `material.dart` nem `BuildContext`) para o modal
/// unificado de compartilhamento de entidades (Stories em PNG e Link Rápido).
class CompartilhamentoEntidadeViewModel extends ChangeNotifier {
  final DadosCartaoCompartilhamento dados;
  final ServicoCompartilhamento _servico;
  late final CapturadorBytesCartao _capturador;

  bool _processando = false;
  bool _descartado = false;

  /// Cria uma instância de [CompartilhamentoEntidadeViewModel] resolvendo dependências de serviço.
  CompartilhamentoEntidadeViewModel({
    required this.dados,
    Object? servicoCompartilhamento,
    FuncaoCapturaCartaoPng? capturadorCartao,
  }) : _servico =
           (servicoCompartilhamento as ServicoCompartilhamento?) ??
           ServicoCompartilhamento.instancia {
    _capturador =
        capturadorCartao ??
        _servico.capturadorCartao ??
        ServicoCompartilhamento.capturadorPadrao;
  }

  /// Indica se uma captura/exportação de imagem está em andamento.
  bool get processando => _processando;

  /// Inicia o estado de processamento e rasteriza o cartão associado a [chaveRepaint].
  Future<Uint8List?> capturarBytesParaStories(Object chaveRepaint) async {
    if (_processando) return null;
    _definirProcessando(true);
    try {
      return await _capturador(chaveRepaint as dynamic);
    } catch (_) {
      _definirProcessando(false);
      rethrow;
    }
  }

  /// Conclui o envio dos [bytesPng] capturados para o menu nativo de compartilhamento de Stories.
  Future<void> concluirEnvioImagemStories(Uint8List bytesPng) async {
    try {
      await _servico.compartilharImagemStories(
        dados: dados,
        bytesPng: bytesPng,
      );
    } finally {
      _definirProcessando(false);
    }
  }

  /// Compartilha o link clicável canônico da entidade em texto puro.
  Future<void> compartilharLinkRapido() async {
    if (_processando) return;
    await _servico.compartilharLinkPorDados(dados);
  }

  void _definirProcessando(bool valor) {
    if (_descartado) return;
    _processando = valor;
    notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
