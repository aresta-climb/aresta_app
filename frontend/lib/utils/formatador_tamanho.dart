// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Utilitário puro responsável pela formatação e conversão de tamanhos em bytes
/// para representações textuais legíveis para humanos (B, KB, MB, GB).
abstract final class FormatadorTamanho {
  static const int _umKb = 1024;
  static const int _umMb = _umKb * 1024;
  static const int _umGb = _umMb * 1024;

  /// Converte uma quantidade de [bytes] em uma [String] amigável e legível.
  ///
  /// Exemplos de retorno:
  /// - `null` ou `<= 0` -> `'0 B'`
  /// - `512` -> `'512 B'`
  /// - `1536` -> `'1.5 KB'`
  /// - `19293798` -> `'18.4 MB'`
  /// - `1073741824` -> `'1.0 GB'`
  static String formatarBytes(int? bytes) {
    if (bytes == null || bytes <= 0) {
      return '0 B';
    }

    if (bytes < _umKb) {
      return '$bytes B';
    } else if (bytes < _umMb) {
      final valorKb = bytes / _umKb;
      return '${valorKb.toStringAsFixed(1)} KB';
    } else if (bytes < _umGb) {
      final valorMb = bytes / _umMb;
      return '${valorMb.toStringAsFixed(1)} MB';
    } else {
      final valorGb = bytes / _umGb;
      return '${valorGb.toStringAsFixed(1)} GB';
    }
  }

  /// Formata [bytes] para exibição de armazenamento offline de croquis (PMA-0063).
  ///
  /// Retorna `null` quando [bytes] é `null` ou `<= 0` para impedir exibição de
  /// valores fabricados (`0,0 MB`, Princípio XI). Aplica faixas dedicadas:
  /// - `< 1 MB`: `KB` inteiros (mínimo `1 KB`, teto `1023 KB`);
  /// - `>= 1 MB` e `< 1 GB`: `MB` com 1 casa decimal;
  /// - `>= 1 GB`: `GB` com 2 casas decimais.
  static String? formatarBytesArmazenamento(
    int? bytes, {
    String separadorDecimal = '.',
  }) {
    if (bytes == null || bytes <= 0) {
      return null;
    }

    if (bytes < _umMb) {
      final kb = (bytes / _umKb).round().clamp(1, 1023);
      return '$kb KB';
    }

    String aplicarSeparador(String numero) => separadorDecimal == '.'
        ? numero
        : numero.replaceAll('.', separadorDecimal);

    if (bytes < _umGb) {
      final mb = (bytes / _umMb).toStringAsFixed(1);
      return '${aplicarSeparador(mb)} MB';
    }

    final gb = (bytes / _umGb).toStringAsFixed(2);
    return '${aplicarSeparador(gb)} GB';
  }
}
