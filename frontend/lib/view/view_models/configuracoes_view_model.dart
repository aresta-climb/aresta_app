// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../services/editor_croqui.dart';
import '../../services/preferencias/controlador_exploracao_clima_beta.dart';
import '../../services/repositorio_dataset.dart';
import '../function_library/funcoes_configuracoes.dart';

/// Modelo de apresentação e gerenciador de estado para a tela [SettingsPage] (MVVM).
///
/// Encapsula o controle das configurações do editor/modo experimental, idioma reativo
/// e alternância de servidores serving, isolando a UI de acessos diretos a serviços.
class SettingsViewModel extends ChangeNotifier {
  /// Repositório de dados.
  final DatasetRepository datasetRepo;

  /// Gerenciador de configurações de editor e URLs de serving.
  final EditorDeCroqui editorDeCroqui;

  final ControladorExploracaoClimaBeta _preferenciaBeta;

  SettingsViewModel({
    required this.datasetRepo,
    required this.editorDeCroqui,
    ControladorExploracaoClimaBeta? preferenciaBeta,
  }) : _preferenciaBeta =
           preferenciaBeta ?? ControladorExploracaoClimaBeta.instancia {
    editorDeCroqui.isExperimentalMode.addListener(_aoAtualizar);
    editorDeCroqui.editorUrl.addListener(_aoAtualizar);
    _preferenciaBeta.notificadorAtivo.addListener(_aoAtualizar);
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(_aoAtualizar);
  }

  void _aoAtualizar() => notifyListeners();

  @override
  void dispose() {
    editorDeCroqui.isExperimentalMode.removeListener(_aoAtualizar);
    editorDeCroqui.editorUrl.removeListener(_aoAtualizar);
    _preferenciaBeta.notificadorAtivo.removeListener(_aoAtualizar);
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _aoAtualizar,
    );
    super.dispose();
  }

  /// Indica se o novo modo Explorar (Globo 3D) e o indicador de umidade estão ativos.
  bool get exploracaoClimaBetaAtiva => _preferenciaBeta.ativo;

  /// Persiste e notifica a alteração do novo modo Explorar e indicador de umidade.
  Future<void> alterarExploracaoClimaBeta(bool ativado) =>
      _preferenciaBeta.definirAtivo(ativado);

  /// Indica se o modo experimental está habilitado.
  bool get modoExperimental => editorDeCroqui.isExperimentalMode.value;

  /// URL de servidor local de desenvolvimento conectada, se houver.
  String? get editorUrl => editorDeCroqui.editorUrl.value;

  /// URL ativa utilizada para requisições de mídias e croquis.
  String get activeBaseUrl => editorDeCroqui.activeBaseUrl;

  /// Altera o estado do modo experimental.
  void alterarModoExperimental(bool ativado) {
    editorDeCroqui.isExperimentalMode.value = ativado;
  }

  /// Define uma nova URL de servidor local ou desconecta (quando nulo).
  void alterarEditorUrl(String? url) {
    editorDeCroqui.editorUrl.value = url;
  }

  /// Abre o diálogo de conexão com servidor via IP ou QR code.
  void abrirDialogConexao(BuildContext context) {
    mostrarDialogConexao(
      context,
      datasetRepo,
      titulo: t.explorar.trocarServing,
    );
  }
}
