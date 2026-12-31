// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../main.dart';
import '../../navigation/analisador_rotas_deep_link.dart';
import '../../navigation/arvore_navegacao.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../pages/qr_scanner.dart';
import '../../theme/cores_app.dart';
import '../../view/view_models/conexao_servidor_view_model.dart';
import '../modal_confirmacao_previa_experimental.dart';

/// Normaliza a URL do editor, garantindo scheme correto e removendo formatações espúrias.
@visibleForTesting
String normalizeEditorUrl(String rawUrl) => normalizarUrlEditorDominio(rawUrl);

/// Executa a conexão ao servidor do Editor Desktop / prévia e apresenta erro em [SnackBar] se falhar.
Future<bool> conectarEditor(
  BuildContext context,
  Object datasetRepo,
  Object configService,
  String url, {
  Object? client,
  Object? syncService,
}) async {
  final resultado = await conectarEditorDominio(
    datasetRepoFonte: datasetRepo,
    configServiceFonte: configService,
    url: url,
    clientFonte: client,
    syncServiceFonte: syncService,
  );
  if (!resultado.sucesso &&
      resultado.mensagemErro != null &&
      context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(resultado.mensagemErro!)));
  }
  return resultado.sucesso;
}

/// Navega para a tela adequada após uma conexão com o editor bem-sucedida.
void navegarAposConexaoExperimental(
  BuildContext context,
  Object datasetRepo,
) {
  final cragIdUnico = obterIdCroquiUnicoAposConexao(datasetRepo);
  if (cragIdUnico != null) {
    AppNav.toPico(context, cragId: cragIdUnico);
  } else {
    AppNav.toBrowse(context);
  }
}

/// Exibe o diálogo para conectar o aplicativo a um servidor do Editor Desktop.
void mostrarDialogConexao(
  BuildContext context,
  Object datasetRepo, {
  String? titulo,
  Object? client,
  Object? syncService,
  WidgetBuilder? construtorScannerQr,
}) {
  final parentContext = context;
  showDialog<void>(
    context: parentContext,
    builder: (_) => DialogoConexaoEditor(
      parentContext: parentContext,
      datasetRepo: datasetRepo,
      titulo: titulo,
      client: client,
      syncService: syncService,
      construtorScannerQr: construtorScannerQr,
    ),
  );
}

/// Diálogo declarativo (Dumb UI) para conexão manual ou via QR Code ao servidor do Editor / prévia.
class DialogoConexaoEditor extends StatefulWidget {
  final BuildContext parentContext;
  final Object datasetRepo;
  final String? titulo;
  final Object? client;
  final Object? syncService;
  final WidgetBuilder? construtorScannerQr;

  const DialogoConexaoEditor({
    super.key,
    required this.parentContext,
    required this.datasetRepo,
    this.titulo,
    this.client,
    this.syncService,
    this.construtorScannerQr,
  });

  @override
  State<DialogoConexaoEditor> createState() => _DialogoConexaoEditorState();
}

class _DialogoConexaoEditorState extends State<DialogoConexaoEditor> {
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

    final controle = ControleCartaoEditorViewModel.deFonte(widget.datasetRepo);
    final sucesso = await conectarEditor(
      context,
      widget.datasetRepo,
      controle.chaveConfiguracao,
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
        SnackBar(content: Text(t.configuracoes.conectadoEditorToast)),
      );
    }
  }

  Future<void> _aoEscanearQrCode() async {
    registrarAcaoConfiguracoesUi('abrir_qr_scanner');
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
      final navegador =
          wrapperState?.deepLinkNavigator ??
          criarNavegadorDeepLinkPorFonte(
            datasetRepoFonte: widget.datasetRepo,
            treeController:
                TreeNavigationWrapper.currentTreeController ??
                TreeNavigationController(),
            syncServiceFonte: widget.syncService,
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
    final textos = context.textos;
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
            widget.titulo ?? textos.configuracoes.conectarEditorTitulo,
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
      contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 20, 24, 0),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              textos.configuracoes.conectarEditorInstrucao,
              style: TextStyle(color: cores.ashGrey, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _urlController,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                hintText: textos.configuracoes.conectarEditorHint,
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
                  textos.configuracoes.escanearQrBtn,
                  style: const TextStyle(
                    color: _corDestaque,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: _corDestaque.withValues(alpha: 0.5)),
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
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    size: 14,
                    color: cores.ashGrey,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      textos.configuracoes.comoFuncionaEditor,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: cores.ashGrey,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        decorationColor: cores.ashGrey,
                      ),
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
          padding: const EdgeInsetsDirectional.only(bottom: 8, end: 8),
          child: TextButton(
            onPressed: _carregando ? null : () => Navigator.of(context).pop(),
            child: Text(
              textos.comum.cancelarCaixaAlta,
              style: TextStyle(
                color: cores.ashGrey,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 8, end: 8),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _corDestaque,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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
                    textos.configuracoes.conectarBtn,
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
