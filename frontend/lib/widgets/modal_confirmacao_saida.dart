// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../idioma/tradutor_app.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../services/firebase/telemetria.dart';

/// Modal de confirmação e conscientização ("Guardião de Saída") exibido
/// quando o usuário tenta sair de um croqui explorado online sem tê-lo salvo offline.
class ModalConfirmacaoSaida extends StatelessWidget {
  /// Data e hora local da última exibição do aviso do Guardião na sessão em memória.
  static DateTime? _ultimaExibicaoLocal;

  /// Relógio local utilizado para detectar virada de dia calendário (injetável em testes).
  static DateTime Function() _relogio = DateTime.now;

  /// Indica se o aviso do Guardião já foi exibido no dia local atual dentro desta sessão.
  ///
  /// Mesmo que o processo permaneça vivo em segundo plano (`moveTaskToBack`), a mudança
  /// para um novo dia local reinicia automaticamente a elegibilidade de exibição.
  static bool get exibiuNoDiaAtual {
    final ultima = _ultimaExibicaoLocal;
    if (ultima == null) return false;
    final agora = _relogio();
    return ultima.year == agora.year &&
        ultima.month == agora.month &&
        ultima.day == agora.day;
  }

  /// Reseta o estado de exibição da sessão e opcionalmente injeta um [relogio] para testes.
  static void resetarSessaoParaTestes({DateTime Function()? relogio}) {
    _ultimaExibicaoLocal = null;
    _relogio = relogio ?? DateTime.now;
  }

  /// Nome do pico sendo explorado.
  final String nomePico;

  /// Tamanho pré-formatado do download (opcional).
  final String? tamanhoFormatado;

  /// Ação executada ao escolher salvar o croqui offline.
  final VoidCallback onSalvar;

  /// Ação executada ao escolher sair sem salvar.
  final VoidCallback onSairSemSalvar;

  const ModalConfirmacaoSaida({
    super.key,
    required this.nomePico,
    this.tamanhoFormatado,
    required this.onSalvar,
    required this.onSairSemSalvar,
  });

  /// Exibe o modal como bottom sheet ou diálogo estilizado.
  ///
  /// Garante que o aviso seja exibido no máximo **uma única vez por sessão em memória
  /// no mesmo dia local** (reiniciando automaticamente ao mudar o dia local),
  /// a menos que [forcarExibicao] seja explicitamente definido como `true`.
  static Future<void> mostrar({
    required BuildContext context,
    required String nomePico,
    String? cragId,
    String? tamanhoFormatado,
    required VoidCallback onSalvar,
    required VoidCallback onSairSemSalvar,
    bool forcarExibicao = false,
  }) {
    if (exibiuNoDiaAtual && !forcarExibicao) {
      onSairSemSalvar();
      return Future.value();
    }
    _ultimaExibicaoLocal = _relogio();
    final idCroqui = cragId ?? nomePico;
    TelemetryService.instance.logAcaoGuardiaoSaida(idCroqui, 'exibir_modal');

    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: context.colors.deepBasalt,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ModalConfirmacaoSaida(
        nomePico: nomePico,
        tamanhoFormatado: tamanhoFormatado,
        onSalvar: () {
          TelemetryService.instance.logAcaoGuardiaoSaida(idCroqui, 'guardiao_salvar_offline');
          Navigator.pop(ctx);
          onSalvar();
        },
        onSairSemSalvar: () {
          TelemetryService.instance.logAcaoGuardiaoSaida(idCroqui, 'guardiao_sair_sem_salvar');
          Navigator.pop(ctx);
          onSairSemSalvar();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String rotuloBotao = (tamanhoFormatado != null &&
            tamanhoFormatado!.isNotEmpty &&
            tamanhoFormatado != '0 B' &&
            tamanhoFormatado != 'Offline' &&
            tamanhoFormatado != tr(ChaveTexto.comumOffline))
        ? context.tr(
            ChaveTexto.offlineSalvarComTamanho,
            {'tamanho': tamanhoFormatado},
          )
        : context.tr(ChaveTexto.offlineSalvarSemTamanho);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.graniteEdge,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC05244).withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.signal_wifi_off_rounded,
                          color: Color(0xFFC05244),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          context.tr(ChaveTexto.offlineSalvarParaPedraTitulo),
                          style: TextStyle(
                            color: context.colors.chalkWhite,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                buildFeedbackButton(context, color: context.colors.chalkWhite),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              context.tr(
                ChaveTexto.offlineSalvarParaPedraCorpo,
                {'nome': nomePico},
              ),
              style: TextStyle(
                color: context.colors.ashGrey,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onSalvar,
                icon: const Icon(Icons.download, color: Colors.white, size: 18),
                label: Text(
                  rotuloBotao,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7B8B6F),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                key: const Key('btn_sair_sem_salvar_guardiao'),
                onPressed: onSairSemSalvar,
                child: Text(
                  context.tr(ChaveTexto.offlineSairSemSalvar),
                  style: TextStyle(
                    color: context.colors.ashGrey,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Exibe diálogo declarativo de confirmação antes de remover um guia salvo localmente.
Future<bool?> exibirDialogoConfirmarExclusaoGuia(
  BuildContext context, {
  required String nomePico,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => DialogoConfirmarExclusaoGuia(nomePico: nomePico),
  );
}

/// Diálogo declarativo (Dumb UI) de confirmação de exclusão local de um croqui.
class DialogoConfirmarExclusaoGuia extends StatelessWidget {
  /// Nome do pico/guia a ser removido do armazenamento local.
  final String nomePico;

  /// Cria uma instância de [DialogoConfirmarExclusaoGuia].
  const DialogoConfirmarExclusaoGuia({super.key, required this.nomePico});

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return AlertDialog(
      backgroundColor: cores.caveShadow,
      title: Text(
        tr(ChaveTexto.meusCroquisExcluirTitulo),
        style: const TextStyle(color: Colors.white),
      ),
      content: Text(
        tr(ChaveTexto.meusCroquisExcluirPergunta, {'nome': nomePico}),
        style: TextStyle(color: cores.ashGrey),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            tr(ChaveTexto.comumCancelarCaixaAlta),
            style: TextStyle(color: cores.ashGrey),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            tr(ChaveTexto.comumExcluirCaixaAlta),
            style: const TextStyle(color: Colors.red),
          ),
        ),
      ],
    );
  }
}
