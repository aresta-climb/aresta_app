// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import 'card_croqui_view_model.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../services/repositorio_dataset.dart';
import '../../services/firebase/performance_telemetria.dart';
import '../../services/firebase/registro_primeira_visita.dart';
import '../../services/http/sync_service.dart';
import '../function_library/biblioteca_funcoes_comuns.dart';

/// Modelo de apresentação para a tela [MeusCroquisPage] (MVVM).
///
/// Observa as atualizações do [DatasetRepository] e expõe a lista de croquis
/// offline já transformados no modelo passivo [CardCroquiViewModel], mantendo a UI
/// livre de regras de negócio e acoplamento com Protobuf.
class MeusCroquisViewModel extends ChangeNotifier {
  /// Repositório de dados locais e catálogo de croquis.
  final DatasetRepository datasetRepo;

  /// Serviço de sincronização e download de dados.
  final SyncService syncService;

  MeusCroquisViewModel({
    required this.datasetRepo,
    required this.syncService,
  }) {
    datasetRepo.activeDataset.addListener(_aoAtualizarDataset);
    ControladorIdiomaApp.instancia.notificadorIdioma
        .addListener(_aoAtualizarDataset);
  }

  void _aoAtualizarDataset() {
    notifyListeners();
  }

  @override
  void dispose() {
    ControladorIdiomaApp.instancia.notificadorIdioma
        .removeListener(_aoAtualizarDataset);
    datasetRepo.activeDataset.removeListener(_aoAtualizarDataset);
    super.dispose();
  }

  /// Retorna a lista de croquis salvos offline mapeados como [CardCroquiViewModel].
  List<CardCroquiViewModel> get croquisSalvos =>
      projetarCroquisSalvosOffline(datasetRepo.activeDataset.value);

  /// Indica se não há nenhum croqui salvo offline.
  bool get estaVazio => croquisSalvos.isEmpty;

  /// Dispara a rotina de sincronização manual dos croquis salvos.
  Future<void> sincronizarManual(BuildContext context) async {
    await handleManualSync(context, datasetRepo, syncService);
  }

  /// Carrega o croqui salvo offline e realiza a navegação para os detalhes do pico.
  ///
  /// Registra trace e evento único `acao_croqui` (`abrir_croqui`) via [ServicoPerformance]
  /// após o primeiro frame da tela do pico, evitando contagem duplicada no GA4.
  Future<void> abrirCroqui(
    BuildContext context,
    String cragId, {
    Croqui? croquiPrecarregado,
    RegistroPrimeiraVisita? registroPrimeiraVisita,
  }) async {
    final cronometro = Stopwatch()..start();

    Croqui? croqui = croquiPrecarregado ?? await datasetRepo.getCroqui(cragId);

    if (!context.mounted) return;

    if (croqui != null && croqui.picos.isNotEmpty) {
      datasetRepo.gerenciadorSessaoOnline.registrarCroquiOnline(cragId, croqui);
      datasetRepo.indexarMidiasDoCroqui(cragId, croqui);

      AppNav.toPico(
        context,
        pico: croqui.picos.first,
        croqui: croqui,
        cragId: cragId,
      );

      final registro =
          registroPrimeiraVisita ?? RegistroPrimeiraVisita.instancia;
      final primeiraVisita =
          await registro.registrarEVerificarPrimeiraVisita(cragId);
      final String camadaResolucao =
          datasetRepo.obterUltimaOrigemResolucao(cragId) ?? 'offline';
      await ServicoPerformance.instancia.concluirMedicaoPosFrame(
        cronometro,
        (duracaoMs) => ServicoPerformance.instancia.registrarAbrirCroqui(
          idCroqui: cragId,
          origem: 'meus_croquis',
          modoAcesso: camadaResolucao,
          primeiraVisita: primeiraVisita,
          duracaoMs: duracaoMs,
          detalhe: 'offline',
        ),
      );
      datasetRepo.updatePriorityAfterNavigation(cragId);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.meus_croquis.croquisErroAbrir),
        ),
      );
    }
  }

  /// Remove o croqui [cragId] do armazenamento local, retornando `true` em caso de sucesso.
  ///
  /// A confirmação e o feedback visual pertencem à View ([MeusCroquisPage]), mantendo
  /// este ViewModel livre de widgets (Dumb UI).
  Future<bool> excluirCroqui(String cragId) => datasetRepo.deleteCrag(cragId);
}
