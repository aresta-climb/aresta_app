// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Origem física para captura ou escolha da foto de perfil do escalador.
enum OrigemFotoPerfil {
  /// Seleciona uma imagem na galeria nativa do sistema operacional (Android Photo Picker / iOS PHPicker).
  galeria,

  /// Captura uma nova imagem diretamente pela câmera do dispositivo.
  camera,
}

/// Ação escolhida pelo escalador na folha de opções de foto de perfil.
enum AcaoFotoPerfil {
  /// Abre a câmera do dispositivo para tirar uma nova foto.
  camera,

  /// Abre a galeria nativa de fotos do dispositivo.
  galeria,

  /// Remove a foto personalizada atual e restaura o avatar padrão do Aresta.
  remover;

  /// Converte esta ação na [OrigemFotoPerfil] correspondente, ou retorna `null` para remoção.
  OrigemFotoPerfil? get origemCaptura => switch (this) {
    AcaoFotoPerfil.camera => OrigemFotoPerfil.camera,
    AcaoFotoPerfil.galeria => OrigemFotoPerfil.galeria,
    AcaoFotoPerfil.remover => null,
  };
}
