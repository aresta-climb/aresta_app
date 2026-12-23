// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../idioma/tradutor_app.dart';
import '../../services/repositorio_dataset.dart';
import '../../services/editor_croqui.dart';
import 'biblioteca_funcoes_comuns.dart';
import '../../pages/qr_scanner.dart';
import '../../services/http/cliente_http_aresta.dart';
import '../../services/http/sync_service.dart';
import '../../services/http/servico_download_segundo_plano.dart';
import '../../main.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import '../../theme/gerenciador_tema.dart';
import '../../theme/cores_app.dart';
import 'package:frontend/widgets/verificador_versao_app.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../navigation/analisador_rotas_deep_link.dart';
import '../../navigation/arvore_navegacao.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../navigation/localizador_destino_uid.dart';
import '../../navigation/servico_navegacao_deep_link.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../widgets/modal_beta_aberto.dart';
import '../../widgets/modal_confirmacao_previa_experimental.dart';

/// Normaliza a URL do editor, garantindo scheme correto e removendo formatações espúrias (ex: de QR Codes).
@visibleForTesting
String normalizeEditorUrl(String rawUrl) {
  String checkUrl = rawUrl.trim();
  if (checkUrl.isEmpty) return checkUrl;

  final lowerUrl = checkUrl.toLowerCase();
  if (!lowerUrl.startsWith('http://') &&
      !lowerUrl.startsWith('https://')) {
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

Future<bool> conectarEditor(
  BuildContext context,
  DatasetRepository datasetRepo,
  EditorDeCroqui configService,
  String url, {
  ClienteHttpAresta? client,
  SyncService? syncService,
}) async {
  if (url.isEmpty) return false;

  try {
    // Valida se o índice está acessível na URL fornecida, resolvendo códigos de prévia hibridamente
    final resolvedUrl = await configService.resolverUrlHibrida(
      url,
      client: client,
    );
    String checkUrl = normalizeEditorUrl(resolvedUrl);

    final httpClient = client ?? ClienteHttpAresta.instancia;
    final response = await httpClient
        .get(Uri.parse('$checkUrl/indice.binarypb'))
        .timeout(const Duration(seconds: 5));

    if (response.statusCode == 200) {
      await configService.activateExperimental(
        url: checkUrl,
      );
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

      // Auto-download imediato se houver exatamente 1 croqui no índice
      final croquis = datasetRepo.indiceData.value?.croquis ?? [];
      if (croquis.length == 1) {
        final resumo = croquis.first;
        try {
          await ServicoDownloadSegundoPlano(syncService: servicoSync)
              .executarDownload(resumo);
          await datasetRepo.init();
        } catch (e, stackTrace) {
          AppLogger.instance.logError(
            '[conectarEditor] Falha ao auto-baixar croqui único',
            error: e,
            stackTrace: stackTrace,
          );
        }

        // Se o download não completou offline (ex: streaming/remoto), garante disponibilidade na sessão online
        if (!datasetRepo.isPicoDownloaded(resumo.id)) {
          try {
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
          } catch (e, stackTrace) {
            AppLogger.instance.logError(
              '[conectarEditor] Falha ao carregar na sessão online',
              error: e,
              stackTrace: stackTrace,
            );
          }
        }
      }

      TelemetryService.instance.logAcaoConfiguracoes('conectar_editor_url');
      return true;
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(ChaveTexto.configErroIndiceStatus, {
                'status': '${response.statusCode}',
              }),
            ),
          ),
        );
      }
      return false;
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(ChaveTexto.configErroConexaoUrl))),
      );
    }
    return false;
  }
}

/// Navega para a tela adequada após uma conexão com o editor bem-sucedida.
///
/// Se o índice contiver exatamente 1 croqui, abre diretamente na tela do Pico (`PicoNode`).
/// Se contiver múltiplos croquis (ou nenhum), navega para a aba de exploração (`BrowseNode`).
void navegarAposConexaoExperimental(
  BuildContext context,
  DatasetRepository datasetRepo,
) {
  final croquis = datasetRepo.indiceData.value?.croquis ?? [];
  if (croquis.length == 1) {
    AppNav.toPico(context, cragId: croquis.first.id);
  } else {
    AppNav.toBrowse(context);
  }
}

/// Exibe o diálogo para conectar o aplicativo a um servidor do Editor Desktop.
///
/// Permite que o usuário digite manualmente a URL ou código de 8 caracteres gerado
/// no Editor, ou escaneie o QR Code diretamente pela câmera.
///
/// Parâmetros:
/// - [context]: O contexto de build da tela de origem (usado como fallback de navegação).
/// - [datasetRepo]: Repositório de dados que gerencia a sessão e os índices de croquis.
/// - [titulo]: Título opcional do diálogo (padrão: "Conectar Editor").
/// - [client]: Cliente HTTP opcional para injeção de dependência em testes.
/// - [syncService]: Serviço de sincronização opcional para download e atualização de índices.
/// - [construtorScannerQr]: Construtor opcional de widget para a tela de escaneamento de QR Code.
///   Permite injetar telas de simulação em testes automatizados, evitando acionar plugins nativos
///   de câmera em ambientes headless. Por padrão, instancia [QRScannerPage].
///
/// Detalhes Arquiteturais de Navegação:
/// O diálogo é exibido no `Navigator` raiz (`useRootNavigator: true`). Para garantir que a tela da câmera
/// do scanner cubra completamente o diálogo e seu fundo sem sobreposições visuais, a rota do scanner
/// é empilhada a partir do `dialogContext` no `Navigator` raiz. Ao ler um QR Code válido, a conexão
/// é disparada automaticamente via [conectarEditor].
void mostrarDialogConexao(
  BuildContext context,
  DatasetRepository datasetRepo, {
  String? titulo,
  ClienteHttpAresta? client,
  SyncService? syncService,
  WidgetBuilder? construtorScannerQr,
}) {
  final BuildContext parentContext = context;
  showDialog(
    context: parentContext,
    builder: (_) => _DialogoConexaoEditor(
      parentContext: parentContext,
      datasetRepo: datasetRepo,
      titulo: titulo,
      client: client,
      syncService: syncService,
      construtorScannerQr: construtorScannerQr,
    ),
  );
}

class _DialogoConexaoEditor extends StatefulWidget {
  final BuildContext parentContext;
  final DatasetRepository datasetRepo;
  final String? titulo;
  final ClienteHttpAresta? client;
  final SyncService? syncService;
  final WidgetBuilder? construtorScannerQr;

  const _DialogoConexaoEditor({
    required this.parentContext,
    required this.datasetRepo,
    this.titulo,
    this.client,
    this.syncService,
    this.construtorScannerQr,
  });

  @override
  State<_DialogoConexaoEditor> createState() => _DialogoConexaoEditorState();
}

class _DialogoConexaoEditorState extends State<_DialogoConexaoEditor> {
  static const Color _corDestaque = Color(0xFFC04F34);
  late final TextEditingController _urlController;
  bool _carregando = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _executarConexao(String urlAlvo) async {
    final url = urlAlvo.trim();
    if (url.isEmpty || _carregando) return;

    setState(() => _carregando = true);

    final sucesso = await conectarEditor(
      context,
      widget.datasetRepo,
      widget.datasetRepo.editorDeCroqui,
      url,
      client: widget.client,
      syncService: widget.syncService,
    );
    if (!mounted) return;
    setState(() => _carregando = false);
    if (sucesso) {
      Navigator.of(context).pop();
      final navContext =
          TreeNavigationWrapper.navKey.currentContext ?? widget.parentContext;
      if (!navContext.mounted) return;
      navegarAposConexaoExperimental(navContext, widget.datasetRepo);
      ScaffoldMessenger.of(navContext).showSnackBar(
        SnackBar(
          content: Text(tr(ChaveTexto.configConectadoEditorToast)),
        ),
      );
    }
  }

  Future<void> _aoEscanearQrCode() async {
    TelemetryService.instance.logAcaoConfiguracoes('abrir_qr_scanner');
    final urlEscaneada = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: widget.construtorScannerQr ?? (_) => const QRScannerPage(),
      ),
    );
    if (!mounted || urlEscaneada == null || urlEscaneada.trim().isEmpty) {
      return;
    }

    final limpa = urlEscaneada.trim();
    if (DeepLinkRouteParser.parse(limpa) != null) {
      final navContext =
          TreeNavigationWrapper.navKey.currentContext ?? widget.parentContext;
      final wrapperState = TreeNavigationWrapper.navKey.currentState;
      Navigator.of(context).pop();
      final navegador = wrapperState?.deepLinkNavigator ??
          DeepLinkNavigatorService(
            datasetRepo: widget.datasetRepo,
            treeController:
                TreeNavigationWrapper.currentTreeController ??
                TreeNavigationController(),
            syncService: widget.syncService,
            localizadorUid: LocalizadorDestinoUid(
              datasetRepo: widget.datasetRepo,
              syncService: widget.syncService,
            ),
          );
      await navegador.processarLink(
        limpa,
        context: navContext.mounted ? navContext : null,
        tipoStart: 'warm_start',
      );
      return;
    }

    _urlController.text = urlEscaneada;
    final confirmado = await ModalConfirmacaoPreviaExperimental.confirmar(
      context,
      identificadorAlvo:
          ModalConfirmacaoPreviaExperimental.extrairIdentificadorLegivel(
            urlEscaneada,
          ),
    );
    if (!mounted || !confirmado) return;
    await _executarConexao(urlEscaneada);
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return AlertDialog(
      backgroundColor: cores.caveShadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cores.graniteEdge),
      ),
      title: Column(
        children: [
          const Icon(Icons.link, color: _corDestaque, size: 32),
          const SizedBox(height: 8),
          Text(
            widget.titulo ?? context.tr(ChaveTexto.configConectarEditorTitulo),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.tr(ChaveTexto.configConectarEditorInstrucao),
              style: TextStyle(color: cores.ashGrey, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _urlController,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                hintText: context.tr(ChaveTexto.configConectarEditorHint),
                hintStyle: TextStyle(
                  color: cores.ashGrey.withValues(alpha: 0.5),
                  fontSize: 13,
                ),
                filled: true,
                fillColor: cores.deepBasalt,
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: cores.graniteEdge),
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: _corDestaque),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                icon: const Icon(
                  Icons.qr_code_scanner,
                  color: _corDestaque,
                  size: 20,
                ),
                label: Text(
                  context.tr(ChaveTexto.configEscanearQrBtn),
                  style: const TextStyle(
                    color: _corDestaque,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: _corDestaque.withValues(alpha: 0.5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _aoEscanearQrCode,
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () async {
                final uri = Uri.parse('https://arestaclimb.com/editor');
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    size: 14,
                    color: cores.ashGrey,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    context.tr(ChaveTexto.configComoFuncionaEditor),
                    style: TextStyle(
                      color: cores.ashGrey,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: cores.ashGrey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, right: 8),
          child: TextButton(
            onPressed: _carregando ? null : () => Navigator.of(context).pop(),
            child: Text(
              context.tr(ChaveTexto.comumCancelarCaixaAlta),
              style: TextStyle(
                color: cores.ashGrey,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8, right: 8),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _corDestaque,
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            onPressed: _carregando
                ? null
                : () => _executarConexao(_urlController.text),
            child: _carregando
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    context.tr(ChaveTexto.configConectarBtn),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

Widget buildEditorCard({
  required BuildContext context,
  required DatasetRepository datasetRepo,
  int clickCount = 0,
  Function(int)? onSetClickCount,
}) {
  final configService = datasetRepo.editorDeCroqui;

  return ValueListenableBuilder<bool>(
    valueListenable: configService.isExperimentalMode,
    builder: (context, isExperimental, _) {
      return ValueListenableBuilder<String?>(
        valueListenable: configService.editorUrl,
        builder: (context, activeUrl, _) {
          final isEditor = isExperimental;

          IconData statusIcon;
          String statusLabel;
          String description;
          String buttonText;

          if (isEditor) {
            statusIcon = Icons.science;
            statusLabel = context.tr(ChaveTexto.configModoExperimentalTitulo);
            description = context.tr(ChaveTexto.configModoExperimentalSub);
            buttonText = context.tr(ChaveTexto.configVoltarModoOficialBtn);
          } else {
            statusIcon = Icons.verified;
            statusLabel = context.tr(ChaveTexto.configModoOficialTitulo);
            description = context.tr(ChaveTexto.configModoOficialSub);
            buttonText = context.tr(ChaveTexto.configConectarEditorPreviaBtn);
          }

          return Card(
            elevation: 0,
            color: context.colors.caveShadow,
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isEditor
                              ? const Color(0xFFC04F34).withValues(alpha: 0.15)
                              : context.colors.graniteEdge,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          statusIcon,
                          color: isEditor
                              ? const Color(0xFFC04F34)
                              : context.colors.ashGrey,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              statusLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              description,
                              style: TextStyle(
                                color: context.colors.ashGrey,
                                fontSize: 12,
                                height: 1.3,
                              ),
                            ),
                            if (!isEditor) ...[
                              const SizedBox(height: 6),
                              GestureDetector(
                                onTap: () async {
                                  final uri = Uri.parse(
                                    'https://arestaclimb.com/editor',
                                  );
                                  if (await canLaunchUrl(uri)) {
                                    await launchUrl(
                                      uri,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  }
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.help_outline_rounded,
                                      size: 14,
                                      color: Color(0xFFC04F34),
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        context.tr(
                                          ChaveTexto.configComoFazerSaibaMais,
                                        ),
                                        style: const TextStyle(
                                          color: Color(0xFFC04F34),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          decoration: TextDecoration.underline,
                                          decorationColor: Color(0xFFC04F34),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (isExperimental && activeUrl != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.colors.deepBasalt,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: context.colors.graniteEdge,
                        ),
                      ),
                      child: Text(
                        activeUrl,
                        style: TextStyle(
                          color: context.colors.ashGrey,
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () async {
                      if (isEditor) {
                        TelemetryService.instance.logAcaoConfiguracoes(
                          'desconectar_editor',
                        );
                        await configService.disconnect();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                tr(ChaveTexto.configVoltandoOficialToast),
                              ),
                            ),
                          );
                        }
                      } else {
                        mostrarDialogConexao(context, datasetRepo);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC04F34),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        buttonText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                        if (!isEditor)
                          _BotaoReativarExperimental(
                            parentContext: context,
                            datasetRepo: datasetRepo,
                            configService: configService,
                          ),
                        if (isEditor) ...[
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  backgroundColor: context.colors.caveShadow,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  title: Text(
                                    context.tr(ChaveTexto.configApagarTudoTitulo),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  content: Text(
                                    context.tr(ChaveTexto.configApagarTudoCorpo),
                                    style: TextStyle(
                                      color: context.colors.ashGrey,
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: Text(
                                        context.tr(
                                          ChaveTexto.comumCancelarCaixaAlta,
                                        ),
                                        style: TextStyle(
                                          color: context.colors.ashGrey,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: Text(
                                        context.tr(
                                          ChaveTexto.configApagarTudoBtn,
                                        ),
                                        style: const TextStyle(
                                          color: Colors.red,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );

                              if (confirm == true) {
                                TelemetryService.instance.logAcaoConfiguracoes(
                                  'limpar_dados_experimentais',
                                );
                                await configService.nukeExperimentalData();
                                datasetRepo.loadEmpty();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        tr(
                                          ChaveTexto
                                              .configAmbienteExpLimpoToast,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                border: Border.all(
                                  color: Colors.red.withValues(alpha: 0.5),
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.delete_forever,
                                    color: Colors.red.withValues(alpha: 0.8),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      context.tr(ChaveTexto.configLimparExpBtn),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.red.withValues(alpha: 0.8),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () {
                              ScaffoldMessenger.of(context).clearSnackBars();
                              Future.microtask(() {
                                if (context.mounted) {
                                  showDeprecatedAppVersionSnackBar(context);
                                }
                              });
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                border: Border.all(
                                  color: Colors.orange.withValues(alpha: 0.5),
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: Colors.orange.withValues(alpha: 0.8),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      context.tr(
                                        ChaveTexto.configTestarObsolescenciaBtn,
                                      ),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.orange.withValues(
                                          alpha: 0.8,
                                        ),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () {
                              Navigator.of(context, rootNavigator: true).push(
                                MaterialPageRoute(
                                  builder: (rotaContext) =>
                                      AppVersionHardBlockScreen(
                                        onUpdatePressed: () =>
                                            Navigator.of(rotaContext).pop(),
                                      ),
                                ),
                              );
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                border: Border.all(
                                  color: Colors.red.shade900.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.system_update_rounded,
                                    color: Colors.red.shade900.withValues(
                                      alpha: 0.8,
                                    ),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      context.tr(
                                        ChaveTexto.configTestarBloqueioBtn,
                                      ),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.red.shade900.withValues(
                                          alpha: 0.8,
                                        ),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
}

Widget buildThemeSelectionCard(BuildContext context) {
  return Card(
    elevation: 0,
    color: context.colors.caveShadow,
    margin: const EdgeInsets.only(bottom: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.colors.graniteEdge,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.palette,
                  color: context.colors.ashGrey,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(ChaveTexto.configAparenciaTitulo),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr(ChaveTexto.configAparenciaSub),
                      style: TextStyle(
                        color: context.colors.ashGrey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeController().themeMode,
            builder: (context, currentMode, _) {
              final isManual = currentMode != ThemeMode.system;
              return Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          context.tr(ChaveTexto.configEscolherTemaManual),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Switch(
                        value: isManual,
                        onChanged: (value) {
                          if (value) {
                            ThemeController().setThemeMode(ThemeMode.dark);
                          } else {
                            ThemeController().setThemeMode(ThemeMode.system);
                          }
                        },
                        activeThumbColor: Colors.white,
                        activeTrackColor: Colors.white.withValues(alpha: 0.5),
                        inactiveThumbColor: context.colors.ashGrey,
                        inactiveTrackColor: context.colors.graniteEdge,
                      ),
                    ],
                  ),
                  if (isManual) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: buildThemeOption(
                            context: context,
                            title: context.tr(ChaveTexto.configTemaEscuro),
                            icon: Icons.dark_mode,
                            isSelected: currentMode == ThemeMode.dark,
                            onTap: () {
                              TelemetryService.instance.logAcaoConfiguracoes(
                                'tema_escuro',
                              );
                              ThemeController().setThemeMode(ThemeMode.dark);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

Widget buildThemeOption({
  required BuildContext context,
  required String title,
  required IconData icon,
  required bool isSelected,
  required VoidCallback onTap,
}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isSelected
            ? Colors.white.withValues(alpha: 0.1)
            : Colors.transparent,
        border: Border.all(
          color: isSelected ? Colors.white : context.colors.graniteEdge,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: isSelected ? Colors.white : context.colors.ashGrey,
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              color: isSelected ? Colors.white : context.colors.ashGrey,
              fontWeight: FontWeight.w900,
              fontSize: 12,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    ),
  );
}

/*
Widget buildLegalLinks(BuildContext context) {
  return Center(
    child: TextButton(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      onPressed: () => showTermsBottomSheet(context),
      child: Text(
        'Termos de Uso e Privacidade',
        style: TextStyle(
          color: context.colors.ashGrey,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}
*/

/// Constrói o rodapé informativo de versão com o rótulo de Beta Aberto na tela de Configurações.
///
/// Ao ser tocado, exibe o [ModalBetaAberto] com detalhes do projeto e atalho para envio de feedback.
Widget buildVersaoBetaFooter(BuildContext context) {
  return const _RodapeVersaoBeta();
}

class _BotaoReativarExperimental extends StatefulWidget {
  final BuildContext parentContext;
  final DatasetRepository datasetRepo;
  final EditorDeCroqui configService;

  const _BotaoReativarExperimental({
    required this.parentContext,
    required this.datasetRepo,
    required this.configService,
  });

  @override
  State<_BotaoReativarExperimental> createState() =>
      _BotaoReativarExperimentalState();
}

class _BotaoReativarExperimentalState
    extends State<_BotaoReativarExperimental> {
  late Future<bool> _temDadosExperimentaisFuture;

  @override
  void initState() {
    super.initState();
    _temDadosExperimentaisFuture = widget.configService.hasExperimentalData();
  }

  @override
  void didUpdateWidget(covariant _BotaoReativarExperimental oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.configService, widget.configService)) {
      _temDadosExperimentaisFuture = widget.configService.hasExperimentalData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _temDadosExperimentaisFuture,
      builder: (context, snapshot) {
        if (snapshot.data != true) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 12.0),
          child: GestureDetector(
            onTap: () async {
              final contextoPai = widget.parentContext;
              final datasetRepo = widget.datasetRepo;
              TelemetryService.instance.logAcaoConfiguracoes(
                'reativar_experimental',
              );
              await widget.configService.activateExperimental();
              await datasetRepo.init();
              final navContext =
                  TreeNavigationWrapper.navKey.currentContext ??
                  (contextoPai.mounted ? contextoPai : null);
              if (navContext != null && navContext.mounted) {
                navegarAposConexaoExperimental(navContext, datasetRepo);
                ScaffoldMessenger.of(navContext).showSnackBar(
                  SnackBar(
                    content: Text(tr(ChaveTexto.configReativandoExpToast)),
                  ),
                );
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.transparent,
                border: Border.all(color: context.colors.graniteEdge),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history_rounded,
                    color: context.colors.ashGrey,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      context.tr(ChaveTexto.configReativarExpBtn),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.colors.ashGrey,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RodapeVersaoBeta extends StatefulWidget {
  const _RodapeVersaoBeta();

  @override
  State<_RodapeVersaoBeta> createState() => _RodapeVersaoBetaState();
}

class _RodapeVersaoBetaState extends State<_RodapeVersaoBeta> {
  late final Future<PackageInfo> _infoPacoteFuture;

  @override
  void initState() {
    super.initState();
    _infoPacoteFuture = PackageInfo.fromPlatform();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: _infoPacoteFuture,
      builder: (context, snapshot) {
        final versao = snapshot.data?.version ?? '0.2.8';
        return Center(
          child: InkWell(
            onTap: () => exibirModalBetaAberto(context),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                context.tr(ChaveTexto.sistemaRodapeVersaoBeta, {
                  'versao': versao,
                }),
                style: TextStyle(
                  color: context.colors.ashGrey,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

