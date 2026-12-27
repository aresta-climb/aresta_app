// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import '../idioma/controlador_idioma_app.dart';
import '../theme/cores_app.dart';
import '../view/view_models/migracao_banco_view_model.dart';

export '../view/view_models/migracao_banco_view_model.dart' show EtapaMigracao;

/// Tela declarativa (Dumb UI / MVVM) de Migração de Banco de Dados.
///
/// Exibida quando uma alteração estrutural no formato de dados (`kDataVersion`) é detectada
/// na inicialização da aplicação. Delega a sincronização, o auto-retry reativo por conectividade
/// e a observabilidade ao [MigracaoBancoViewModel].
class DatabaseMigrationScreen extends StatefulWidget {
  final Object syncService;
  final VoidCallback onMigrationComplete;
  final Stream<List<ConnectivityResult>>? connectivityStream;

  const DatabaseMigrationScreen({
    super.key,
    required this.syncService,
    required this.onMigrationComplete,
    this.connectivityStream,
  });

  @override
  State<DatabaseMigrationScreen> createState() =>
      _DatabaseMigrationScreenState();
}

class _DatabaseMigrationScreenState extends State<DatabaseMigrationScreen> {
  late final MigracaoBancoViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = MigracaoBancoViewModel(
      syncService: widget.syncService,
      aoConcluirMigracao: widget.onMigrationComplete,
      connectivityStream: widget.connectivityStream,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  String _obterTextoEtapa(BuildContext context, EtapaMigracao etapa) {
    switch (etapa) {
      case EtapaMigracao.verificando:
        return context.textos.sistema.migracaoVerificando;
      case EtapaMigracao.sincronizando:
        return context.textos.sistema.migracaoBaixando;
      case EtapaMigracao.concluido:
        return context.textos.comum.catalogoAtualizadoSucesso;
      case EtapaMigracao.erro:
        return context.textos.sistema.migracaoErro;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _viewModel,
        ControladorIdiomaApp.instancia.notificadorIdioma,
      ]),
      builder: (context, _) {
        final isLoading = _viewModel.carregando;
        final isError = _viewModel.temErro;

        return Scaffold(
          backgroundColor: context.colors.deepBasalt,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32.0,
                  vertical: 24.0,
                ),
                child: Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: context.colors.caveShadow,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: context.colors.graniteEdge),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isError
                            ? Icons.error_outline
                            : Icons.cloud_sync_outlined,
                        size: 56,
                        color: isError ? Colors.red : AppColors.brandColor,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        context.textos.sistema.migracaoTitulo,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.textos.sistema.migracaoCorpo,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: context.colors.ashGrey,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (isLoading) ...[
                        const SizedBox(
                          width: 36,
                          height: 36,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: AppColors.brandColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _obterTextoEtapa(context, _viewModel.etapa),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ] else if (isError) ...[
                        Text(
                          _obterTextoEtapa(context, _viewModel.etapa),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _viewModel.iniciarMigracao,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            context.textos.sistema.migracaoTentarNovamente,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
