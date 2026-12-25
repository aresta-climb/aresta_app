// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../view/function_library/funcoes_hub_perfil_caderneta.dart';
import '../../view/view_models/edicao_perfil_view_model.dart';

/// Exibe o diálogo unificado de completar perfil (1º login) ou editar perfil do atleta.
///
/// Retorna um [ResultadoEdicaoPerfil] validado ou `null` quando cancelado/encerrado.
Future<ResultadoEdicaoPerfil?> exibirDialogoEditarPerfil(
  BuildContext context, {
  required String nomeAtual,
  String? fotoUrlAtual,
  String? clubeAtual,
  bool modoOnboardingPrimeiroLogin = false,
  Future<String?> Function()? aoSelecionarNovaFoto,
}) {
  return showDialog<ResultadoEdicaoPerfil>(
    context: context,
    barrierDismissible: !modoOnboardingPrimeiroLogin,
    builder: (_) => DialogoEditarPerfil(
      nomeAtual: nomeAtual,
      fotoUrlAtual: fotoUrlAtual,
      clubeAtual: clubeAtual,
      modoOnboardingPrimeiroLogin: modoOnboardingPrimeiroLogin,
      aoSelecionarNovaFoto: aoSelecionarNovaFoto,
    ),
  );
}

/// Diálogo declarativo (Dumb UI) para completar ou editar nome público, foto e clube/associação.
///
/// Delega o estado e a validação ao [EdicaoPerfilViewModel] e gerencia apenas o ciclo
/// de vida dos controladores visuais em [State.dispose].
class DialogoEditarPerfil extends StatefulWidget {
  /// Nome atual ou sugerido exibido inicialmente no campo de texto.
  final String nomeAtual;

  /// URL ou Data URI atual/sugerida da foto de perfil.
  final String? fotoUrlAtual;

  /// Clube ou associação atual do escalador, quando cadastrado.
  final String? clubeAtual;

  /// Indica se o diálogo foi aberto no onboarding obrigatório do 1º login.
  final bool modoOnboardingPrimeiroLogin;

  /// Callback opcional para selecionar uma nova foto de perfil a partir do diálogo.
  final Future<String?> Function()? aoSelecionarNovaFoto;

  /// ViewModel opcional injetado externamente para testes.
  final EdicaoPerfilViewModel? viewModel;

  /// Cria uma instância de [DialogoEditarPerfil].
  const DialogoEditarPerfil({
    super.key,
    required this.nomeAtual,
    this.fotoUrlAtual,
    this.clubeAtual,
    this.modoOnboardingPrimeiroLogin = false,
    this.aoSelecionarNovaFoto,
    this.viewModel,
  });

  @override
  State<DialogoEditarPerfil> createState() => _DialogoEditarPerfilState();
}

class _DialogoEditarPerfilState extends State<DialogoEditarPerfil> {
  late final EdicaoPerfilViewModel _viewModel;
  late final TextEditingController _controladorNome;
  late final TextEditingController _controladorClubeOutro;
  bool _gerenciaViewModel = false;

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
    } else {
      _viewModel = EdicaoPerfilViewModel(
        nomeInicial: widget.nomeAtual,
        fotoUrlInicial: widget.fotoUrlAtual,
        clubeInicial: widget.clubeAtual,
        modoOnboardingPrimeiroLogin: widget.modoOnboardingPrimeiroLogin,
        aoSelecionarNovaFoto: widget.aoSelecionarNovaFoto,
      );
      _gerenciaViewModel = true;
    }
    _controladorNome = TextEditingController(text: _viewModel.nomeDigitado)
      ..addListener(() => _viewModel.definirNome(_controladorNome.text));
    _controladorClubeOutro =
        TextEditingController(text: _viewModel.clubeOutroDigitado)
          ..addListener(
            () => _viewModel.definirClubeOutro(_controladorClubeOutro.text),
          );
  }

  @override
  void dispose() {
    _controladorNome.dispose();
    _controladorClubeOutro.dispose();
    if (_gerenciaViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _abrirSeletorPesquisavelClubes(BuildContext context) async {
    _viewModel.definirFiltroClube('');
    final selecionado = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.deepBasalt,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final coresSheet = sheetContext.colors;
        return SafeArea(
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: 16,
              end: 16,
              top: 16,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 12,
            ),
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.58,
              child: ListenableBuilder(
                listenable: _viewModel,
                builder: (ctx, _) {
                  final opcoes = _viewModel.opcoesClubeFiltradas;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const Key('campo_pesquisar_clube_perfil'),
                        onChanged: _viewModel.definirFiltroClube,
                        style: TextStyle(color: coresSheet.chalkWhite),
                        decoration: InputDecoration(
                          hintText: ctx.textos.perfil.clubePesquisarHint,
                          hintStyle: TextStyle(color: coresSheet.ashGrey),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: coresSheet.ashGrey,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: coresSheet.graniteEdge,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE05A47),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: ListView.builder(
                          itemCount: opcoes.length,
                          itemBuilder: (_, indice) {
                            final item = opcoes[indice];
                            final ativo =
                                item == _viewModel.opcaoClubeSelecionada;
                            return ListTile(
                              dense: true,
                              title: Text(
                                item,
                                style: TextStyle(
                                  color: ativo
                                      ? const Color(0xFFE05A47)
                                      : coresSheet.chalkWhite,
                                  fontWeight: ativo
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 13,
                                ),
                              ),
                              trailing: ativo
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Color(0xFFE05A47),
                                      size: 18,
                                    )
                                  : null,
                              onTap: () => Navigator.of(sheetContext).pop(item),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
    if (selecionado != null) {
      _viewModel.selecionarOpcaoClube(selecionado);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;

    return ListenableBuilder(
      listenable: Listenable.merge([
        _viewModel,
        ControladorIdiomaApp.instancia.notificadorIdioma,
      ]),
      builder: (context, _) {
        final provedorImagem = construirProvedorAvatarPerfil(
          _viewModel.fotoUrlExibida,
        );
        final emOnboarding = _viewModel.modoOnboardingPrimeiroLogin;

        return AlertDialog(
          backgroundColor: cores.deepBasalt,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: cores.graniteEdge),
          ),
          title: Text(
            emOnboarding
                ? context.textos.perfil.completarTitulo
                : context.textos.perfil.dialogEditarTitulo,
            style: TextStyle(
              color: cores.chalkWhite,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_viewModel.permiteAlterarFoto ||
                    _viewModel.possuiFotoPersonalizada) ...[
                  Center(
                    child: Column(
                      children: [
                        if (_viewModel.permiteAlterarFoto)
                          TextButton.icon(
                            key: const Key('btn_alterar_foto_dialogo'),
                            onPressed: _viewModel.selecionarNovaFoto,
                            icon: CircleAvatar(
                              radius: 20,
                              backgroundColor: cores.caveShadow,
                              backgroundImage: provedorImagem,
                              child: provedorImagem == null
                                  ? Icon(
                                      Icons.camera_alt_rounded,
                                      color: cores.chalkWhite,
                                      size: 18,
                                    )
                                  : null,
                            ),
                            label: Text(
                              context.textos.perfil.alterarFoto,
                              style: const TextStyle(color: Color(0xFFE05A47)),
                            ),
                          ),
                        if (_viewModel.possuiFotoPersonalizada)
                          TextButton(
                            key: const Key(
                              'btn_usar_avatar_padrao_dialogo',
                            ),
                            onPressed: _viewModel.usarAvatarPadrao,
                            child: Text(
                              context.textos.perfil.usarAvatarPadrao,
                              style: TextStyle(
                                color: cores.ashGrey,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                TextField(
                  key: const Key('campo_editar_perfil_nome'),
                  controller: _controladorNome,
                  autofocus: true,
                  maxLength: limiteCaracteresNomePublico,
                  style: TextStyle(color: cores.chalkWhite),
                  decoration: InputDecoration(
                    labelText: context.textos.perfil.nomeAtletaLabel,
                    labelStyle: TextStyle(color: cores.ashGrey),
                    counterText: '',
                    errorText: _viewModel.erroValidacao,
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: cores.graniteEdge),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFFE05A47)),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.textos.perfil.avisoNomePublico,
                  key: const Key('aviso_visibilidade_nome_publico'),
                  style: TextStyle(
                    color: cores.ashGrey,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  context.textos.perfil.clubeAssociacaoLabel,
                  style: TextStyle(
                    color: cores.ashGrey,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  key: const Key('btn_selecionar_clube_perfil'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _abrirSeletorPesquisavelClubes(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: cores.caveShadow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: cores.graniteEdge),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _viewModel.opcaoClubeSelecionada,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: cores.chalkWhite,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          color: cores.ashGrey,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_viewModel.exibindoCampoOutroClube) ...[
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('campo_clube_outro_perfil'),
                    controller: _controladorClubeOutro,
                    maxLength: limiteCaracteresClubeAssociacao,
                    style: TextStyle(color: cores.chalkWhite, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: context.textos.perfil.clubeOutroLabel,
                      labelStyle: TextStyle(color: cores.ashGrey),
                      counterText: '',
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: cores.graniteEdge),
                      ),
                      focusedBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: Color(0xFFE05A47)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              key: const Key('btn_cancelar_editar_perfil'),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                emOnboarding
                    ? context.textos.perfil.sair
                    : context.textos.comum.cancelar,
                style: const TextStyle(color: Color(0xFF94A3B8)),
              ),
            ),
            ElevatedButton(
              key: const Key('btn_salvar_editar_perfil'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE05A47),
                foregroundColor: cores.chalkWhite,
              ),
              onPressed: () {
                final resultado = _viewModel.validarEConstruirResultado();
                if (resultado != null) {
                  Navigator.of(context).pop(resultado);
                }
              },
              child: Text(
                emOnboarding
                    ? context.textos.perfil.concluirCadastroBtn
                    : context.textos.comum.salvar,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Exibe o modal inferior com detalhes de soberania de dados, identificador NanoID 14c,
/// privacidade e (quando autenticado) acesso resguardado à tela de exclusão definitiva de conta.
Future<void> exibirModalDadosPrivacidade(
  BuildContext context, {
  required String autorIdPublico,
  required VoidCallback aoCopiarId,
  VoidCallback? aoSolicitarExclusaoConta,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: context.colors.deepBasalt,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => ModalDadosPrivacidade(
      autorIdPublico: autorIdPublico,
      aoCopiarId: aoCopiarId,
      aoSolicitarExclusaoConta: aoSolicitarExclusaoConta,
    ),
  );
}

/// Conteúdo declarativo (Dumb UI) do modal de Dados e Privacidade do atleta.
class ModalDadosPrivacidade extends StatelessWidget {
  /// Identificador NanoID público de 14 caracteres do escalador.
  final String autorIdPublico;

  /// Callback acionado quando o usuário toca no botão de cópia do ID público.
  final VoidCallback aoCopiarId;

  /// Callback opcional exibido apenas para contas autenticadas para abrir a tela de exclusão.
  final VoidCallback? aoSolicitarExclusaoConta;

  const ModalDadosPrivacidade({
    super.key,
    required this.autorIdPublico,
    required this.aoCopiarId,
    this.aoSolicitarExclusaoConta,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: cores.graniteEdge,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              context.textos.perfil.privacidadeTitulo,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: cores.chalkWhite,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              context.textos.perfil.privacidadeCorpo,
              style: TextStyle(
                color: cores.chalkWhite.withValues(alpha: 0.88),
                fontSize: 15,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cores.caveShadow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cores.graniteEdge),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.textos.perfil.idPublicoLabel,
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          autorIdPublico,
                          style: TextStyle(
                            color: cores.chalkWhite,
                            fontFamily: 'monospace',
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('btn_copiar_id_privacidade'),
                    icon: const Icon(
                      Icons.copy_rounded,
                      color: Color(0xFFE05A47),
                    ),
                    tooltip: context.textos.perfil.copiarIdTooltip,
                    onPressed: () {
                      aoCopiarId();
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),
            if (aoSolicitarExclusaoConta != null) ...[
              const SizedBox(height: 20),
              Divider(color: cores.graniteEdge, height: 1),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('btn_abrir_exclusao_conta'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFF87171),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: () {
                    aoSolicitarExclusaoConta!();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  label: Text(
                    context.textos.perfil.excluirConta,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

/// Exibe o diálogo de confirmação de saída do Hub de Perfil.
Future<bool?> exibirDialogoConfirmarSaida(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (_) => const DialogoConfirmarSaida(),
  );
}

/// Diálogo declarativo de confirmação de saída do Hub de Perfil.
class DialogoConfirmarSaida extends StatelessWidget {
  const DialogoConfirmarSaida({super.key});

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return AlertDialog(
      backgroundColor: cores.deepBasalt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: cores.graniteEdge),
      ),
      title: Text(
        context.textos.perfil.sairPergunta,
        style: TextStyle(color: cores.chalkWhite, fontWeight: FontWeight.bold),
      ),
      content: Text(
        context.textos.perfil.sairCorpo,
        style: TextStyle(color: cores.ashGrey, fontSize: 13, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            context.textos.comum.cancelar,
            style: const TextStyle(color: Color(0xFF94A3B8)),
          ),
        ),
        ElevatedButton(
          key: const Key('btn_confirmar_saida'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFEF4444),
            foregroundColor: cores.chalkWhite,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(context.textos.perfil.sair),
        ),
      ],
    );
  }
}
