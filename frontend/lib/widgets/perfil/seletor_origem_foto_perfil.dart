// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../data/modelos/origem_foto_perfil.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../bottom_sheets/cabecalho_modal_aresta.dart';

/// Exibe a folha inferior padronizada para escolher a origem da foto de perfil
/// (Câmera ou Galeria) e, opcionalmente, remover a foto atual para voltar ao avatar padrão.
///
/// Usa `useRootNavigator: true` e [CabecalhoModalAresta] para respeitar o empilhamento
/// acima do `PopScope` raiz e oferecer saída ergonômica explícita no iOS e Android.
Future<AcaoFotoPerfil?> exibirFolhaOrigemFotoPerfil(
  BuildContext context, {
  bool exibirRemoverFoto = false,
}) {
  return showModalBottomSheet<AcaoFotoPerfil>(
    context: context,
    useRootNavigator: true,
    backgroundColor: context.colors.deepBasalt,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) {
      final coresSheet = sheetCtx.colors;
      final perfilTextos = sheetCtx.textos.perfil;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 0, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CabecalhoModalAresta(titulo: perfilTextos.alterarFoto),
              ListTile(
                key: const Key('opcao_foto_camera'),
                leading: Icon(
                  Icons.photo_camera_rounded,
                  color: coresSheet.rustIron,
                ),
                title: Text(
                  perfilTextos.tirarFoto,
                  style: TextStyle(
                    color: coresSheet.chalkWhite,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => Navigator.of(sheetCtx).pop(AcaoFotoPerfil.camera),
              ),
              ListTile(
                key: const Key('opcao_foto_galeria'),
                leading: Icon(
                  Icons.photo_library_rounded,
                  color: coresSheet.rustIron,
                ),
                title: Text(
                  perfilTextos.escolherGaleria,
                  style: TextStyle(
                    color: coresSheet.chalkWhite,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => Navigator.of(sheetCtx).pop(AcaoFotoPerfil.galeria),
              ),
              if (exibirRemoverFoto)
                ListTile(
                  key: const Key('opcao_remover_foto_hub'),
                  leading: Icon(
                    Icons.person_outline_rounded,
                    color: coresSheet.ashGrey,
                  ),
                  title: Text(
                    perfilTextos.usarAvatarPadrao,
                    style: TextStyle(
                      color: coresSheet.ashGrey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () =>
                      Navigator.of(sheetCtx).pop(AcaoFotoPerfil.remover),
                ),
            ],
          ),
        ),
      );
    },
  );
}
