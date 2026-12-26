// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../i18n/generated/strings.g.dart';
import '../../navigation/arvore_navegacao.dart';
import '../../navigation/localizador_destino_uid.dart';
import '../../navigation/servico_navegacao_deep_link.dart';
import '../../services/editor_croqui.dart';
import '../../services/firebase/telemetria.dart';
import '../../services/http/cliente_http_aresta.dart';
import '../../services/http/servico_download_segundo_plano.dart';
import '../../services/http/sync_service.dart';
import '../../services/repositorio_dataset.dart';

/// Resultado puro de domínio retornado pela tentativa de conexão ao servidor do Editor Desktop / Prévia.
@immutable
class ResultadoConexaoEditor {
  /// Verdadeiro quando o servidor respondeu HTTP 200 ao `/indice.binarypb` e a sessão experimental foi ativada.
  final bool sucesso;

  /// Mensagem localizada descrevendo o motivo da falha (quando [sucesso] for `false` e a entrada não era vazia).
  final String? mensagemErro;

  /// Cria um [ResultadoConexaoEditor] imutável.
  const ResultadoConexaoEditor({
    required this.sucesso,
    this.mensagemErro,
  });
}

/// Projeção reativa e conjunto de comandos de domínio para o cartão de conexão com o Editor Desktop.
class ControleCartaoEditorViewModel {
  /// Notificador indicando se o modo experimental está ativo.
  final ValueListenable<bool> modoExperimental;

  /// Notificador da URL ativa do servidor experimental conectado.
  final ValueListenable<String?> urlAtiva;

  /// Referência opaca da configuração atual para comparação de identidade em `didUpdateWidget`.
  final Object chaveConfiguracao;

  final DatasetRepository _datasetRepo;
  final EditorDeCroqui _configService;

  /// Cria um [ControleCartaoEditorViewModel] a partir de [datasetRepo].
  ControleCartaoEditorViewModel.deFonte(Object datasetRepo)
      : _datasetRepo = datasetRepo as DatasetRepository,
        _configService = (datasetRepo).editorDeCroqui,
        modoExperimental = (datasetRepo).editorDeCroqui.isExperimentalMode,
        urlAtiva = (datasetRepo).editorDeCroqui.editorUrl,
        chaveConfiguracao = (datasetRepo).editorDeCroqui;

  /// Consulta se existem dados experimentais persistidos em disco para reativação rápida.
  Future<bool> temDadosExperimentais() =>
      _configService.hasExperimentalData();

  /// Encerra a sessão experimental e retorna ao catálogo oficial, registrando telemetria.
  Future<void> desconectar() async {
    TelemetryService.instance.logAcaoConfiguracoes('desconectar_editor');
    await _configService.disconnect();
  }

  /// Reativa uma sessão experimental previamente salva e recarrega o repositório.
  Future<void> reativar() async {
    TelemetryService.instance.logAcaoConfiguracoes('reativar_experimental');
    await _configService.activateExperimental();
    await _datasetRepo.init();
  }

  /// Remove todos os arquivos do ambiente experimental em disco e limpa o dataset em memória.
  Future<void> limparDadosExperimentais() async {
    TelemetryService.instance.logAcaoConfiguracoes(
      'limpar_dados_experimentais',
    );
    await _configService.nukeExperimentalData();
    _datasetRepo.loadEmpty();
  }
}

/// Normaliza a URL do editor garantindo esquema HTTP/HTTPS apropriado e removendo barra final.
String normalizarUrlEditorDominio(String rawUrl) {
  String checkUrl = rawUrl.trim();
  if (checkUrl.isEmpty) return checkUrl;

  final lowerUrl = checkUrl.toLowerCase();
  if (!lowerUrl.startsWith('http://') && !lowerUrl.startsWith('https://')) {
    if (lowerUrl.startsWith('192.168.') ||
        lowerUrl.startsWith('10.') ||
        lowerUrl.startsWith('127.') ||
        lowerUrl.startsWith('localhost')) {
      checkUrl = 'http://$checkUrl';
    } else {
      checkUrl = 'https://$checkUrl';
    }
  }

  if (checkUrl.endsWith('/')) {
    checkUrl = checkUrl.substring(0, checkUrl.length - 1);
  }
  return checkUrl;
}

/// Valida `/indice.binarypb`, ativa o modo experimental, sincroniza o catálogo e pré-carrega
/// automaticamente o croqui único quando aplicável, sem acoplamento com `BuildContext`.
Future<ResultadoConexaoEditor> conectarEditorDominio({
  required Object datasetRepoFonte,
  Object? configServiceFonte,
  required String url,
  Object? clientFonte,
  Object? syncServiceFonte,
}) async {
  if (url.isEmpty) {
    return const ResultadoConexaoEditor(sucesso: false);
  }

  final datasetRepo = datasetRepoFonte as DatasetRepository;
  final configService =
      (configServiceFonte as EditorDeCroqui?) ?? datasetRepo.editorDeCroqui;
  final client = clientFonte as ClienteHttpAresta?;
  final syncService = syncServiceFonte as SyncService?;

  try {
    final resolvedUrl = await configService.resolverUrlHibrida(
      url,
      client: client,
    );
    final checkUrl = normalizarUrlEditorDominio(resolvedUrl);

    final httpClient = client ?? ClienteHttpAresta.instancia;
    final response = await httpClient
        .get(Uri.parse('$checkUrl/indice.binarypb'))
        .timeout(const Duration(seconds: 5));

    if (response.statusCode != 200) {
      return ResultadoConexaoEditor(
        sucesso: false,
        mensagemErro: t.configuracoes.erroIndiceStatus(
          status: '${response.statusCode}',
        ),
      );
    }

    await configService.activateExperimental(url: checkUrl);
    final servicoSync = syncService ??
        ((SyncService.instance != null &&
                SyncService.instance!.datasetRepository == datasetRepo)
            ? SyncService.instance
            : null) ??
        SyncService(
          datasetRepository: datasetRepo,
          client: httpClient,
        );
    await servicoSync.syncIndex(auto: false, forceBypassCache: true);
    await servicoSync.tarefaMidiasEmSegundoPlano;
    await datasetRepo.init();

    final croquis = datasetRepo.indiceData.value?.croquis ?? [];
    if (croquis.length == 1) {
      final resumo = croquis.first;
      await ServicoDownloadSegundoPlano(syncService: servicoSync)
          .executarDownload(resumo);
      await datasetRepo.init();

      if (!datasetRepo.isPicoDownloaded(resumo.id)) {
        final baseUrl = datasetRepo.editorDeCroqui.activeBaseUrl;
        final relPath = resumo.caminhoRelativo.isNotEmpty
            ? resumo.caminhoRelativo
            : 'picos/${resumo.id}/compilado.binarypb';
        final checksum = resumo.checksumSha256Croqui;
        final croquiUrl = checksum.isNotEmpty
            ? '$baseUrl/$relPath?v=$checksum'
            : '$baseUrl/$relPath';
        final servicoOnline = ServicoCroquiOnline(
          client: httpClient,
          sessaoOnline: datasetRepo.gerenciadorSessaoOnline,
        );
        await servicoOnline.carregarCroquiRemoto(
          croquiUrl,
          picoId: resumo.id,
          checksumSha256: checksum.isNotEmpty ? checksum : null,
        );
        datasetRepo.notificarAtualizacaoSessaoOnline(resumo.id);
      }
    }

    TelemetryService.instance.logAcaoConfiguracoes('conectar_editor_url');
    return const ResultadoConexaoEditor(sucesso: true);
  } catch (_) {
    return ResultadoConexaoEditor(
      sucesso: false,
      mensagemErro: t.configuracoes.erroConexaoUrl,
    );
  }
}

/// Retorna o identificador do croqui único quando o índice conectado contém exatamente 1 guia,
/// ou `null` quando a navegação pós-conexão deve abrir a aba `Explorar`.
String? obterIdCroquiUnicoAposConexao(Object datasetRepoFonte) {
  final datasetRepo = datasetRepoFonte as DatasetRepository;
  final croquis = datasetRepo.indiceData.value?.croquis ?? [];
  if (croquis.length == 1) {
    return croquis.first.id;
  }
  return null;
}

/// Constrói um [DeepLinkNavigatorService] de contingência para links oficiais lidos pelo scanner QR
/// quando o wrapper raiz não está montado no contexto de testes isolados.
DeepLinkNavigatorService criarNavegadorDeepLinkPorFonte({
  required Object datasetRepoFonte,
  required TreeNavigationController treeController,
  Object? syncServiceFonte,
}) {
  final datasetRepo = datasetRepoFonte as DatasetRepository;
  final syncService = syncServiceFonte as SyncService?;
  return DeepLinkNavigatorService(
    datasetRepo: datasetRepo,
    treeController: treeController,
    syncService: syncService,
    localizadorUid: LocalizadorDestinoUid(
      datasetRepo: datasetRepo,
      syncService: syncService,
    ),
  );
}

/// Registra uma interação analítica originada na tela de Configurações.
void registrarAcaoConfiguracoesUi(String acao) {
  TelemetryService.instance.logAcaoConfiguracoes(acao);
}
