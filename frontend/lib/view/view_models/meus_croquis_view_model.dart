// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../services/firebase/registro_primeira_visita.dart';
import '../../services/http/sync_service.dart';
import '../../services/repositorio_dataset.dart';
import 'card_croqui_view_model.dart';
import 'orquestrador_sincronizacao_abertura_view_model.dart';

/// Modelo de apresentação puro para a tela `MeusCroquisPage` (MVVM).
///
/// Observa as atualizações do [DatasetRepository], expõe a lista de croquis
/// offline já transformados no modelo passivo [CardCroquiViewModel] e retorna
/// desfechos tipados de domínio para sincronização e abertura, sem acoplamento
/// com `material.dart` ou `BuildContext`.
class MeusCroquisViewModel extends ChangeNotifier {
  /// Repositório de dados locais e catálogo de croquis.
  final DatasetRepository datasetRepo;

  /// Serviço de sincronização e download de dados.
  final SyncService syncService;

  /// Origem analítica de entrada na lista (`'perfil_meus_croquis'`, `'login_offline'`,
  /// `'home_salvos_offline'` ou `'meus_croquis'`).
  final String origemAbertura;

  MeusCroquisViewModel({
    required this.datasetRepo,
    required this.syncService,
    this.origemAbertura = 'meus_croquis',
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

  /// Executa a sincronização manual dos croquis salvos retornando o resultado tipado para a View.
  Future<ResultadoSincronizacaoManual> sincronizarManual({
    VoidCallback? aoIniciarVerificacao,
  }) =>
      executarSincronizacaoManualDominio(
        datasetRepo,
        syncService,
        aoIniciarVerificacao: aoIniciarVerificacao,
      );

  /// Carrega o croqui salvo offline e retorna [ResultadoAberturaCroqui] para a View navegar ou exibir erro.
  Future<ResultadoAberturaCroqui> abrirCroqui(
    String cragId, {
    Croqui? croquiPrecarregado,
    RegistroPrimeiraVisita? registroPrimeiraVisita,
  }) =>
      resolverAberturaCroquiDominio(
        datasetRepo,
        cragId,
        origem: origemAbertura,
        croquiPrecarregado: croquiPrecarregado,
        registroPrimeiraVisita: registroPrimeiraVisita,
        detalheModoAcessoForcado: 'offline',
      );

  /// Remove o croqui [cragId] do armazenamento local, retornando `true` em caso de sucesso.
  Future<bool> excluirCroqui(String cragId) => datasetRepo.deleteCrag(cragId);
}
