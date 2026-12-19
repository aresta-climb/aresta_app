// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:path/path.dart' as p;
import '../services/firebase/app_logger.dart';

/// Exceção lançada quando um identificador de croqui ou caminho de arquivo viola a jaula de diretório.
class ExcecaoCaminhoNaoConfinado implements Exception {
  /// Descrição técnica da violação de confinamento.
  final String mensagem;

  /// Valor bruto que tentou escapar da raiz autorizada.
  final String entrada;

  /// Cria uma instância imutável de [ExcecaoCaminhoNaoConfinado].
  const ExcecaoCaminhoNaoConfinado(this.mensagem, {required this.entrada});

  @override
  String toString() => 'ExcecaoCaminhoNaoConfinado($entrada): $mensagem';
}

/// Jaula canônica centralizada contra *Path Traversal* (`../`, barras invertidas e caminhos absolutos do SO).
///
/// Garante que todo identificador `picoId` siga estritamente o formato de slug (`^[a-z0-9_-]+$`)
/// e que qualquer leitura, escrita, renomeação ou exclusão de arquivo permaneça contida
/// dentro da raiz autorizada (`p.isWithin`), reportando tentativas de escape ao Sentry via [AppLogger].
class ValidadorCaminhoConfinado {
  static final RegExp _padraoSlugPico = RegExp(r'^[a-z0-9_-]+$');

  static final RegExp _prefixosAbsolutosSistema = RegExp(
    r'^(?://|/(?:data|etc|proc|var|private|system|storage|sdcard|users|home|mnt|tmp|opt|usr|bin|sbin|dev)(?:/|$))',
    caseSensitive: false,
  );

  /// Verifica de forma booleana pura (sem lançar nem registrar log) se [picoId] é um slug válido.
  static bool ehSlugPicoValido(String picoId) =>
      _padraoSlugPico.hasMatch(picoId.trim());

  /// Valida estritamente [picoId] contra `^[a-z0-9_-]+$`, registrando erro no Sentry e lançando
  /// [ExcecaoCaminhoNaoConfinado] em caso de violação.
  static String validarSlugPico(String picoId) {
    final limpo = picoId.trim();
    if (!_padraoSlugPico.hasMatch(limpo)) {
      final erro = ExcecaoCaminhoNaoConfinado(
        'Identificador de pico fora do padrão slug estrito.',
        entrada: picoId,
      );
      AppLogger.instance.logError(
        '[Seguranca] Identificador de pico bloqueado contra path traversal: "$picoId"',
        error: erro,
        stackTrace: StackTrace.current,
      );
      throw erro;
    }
    return limpo;
  }

  /// Higieniza e valida um caminho relativo de mídia de croqui, removendo `./` ou `/` inicial de asset
  /// relativo ao croqui e rejeitando `..`, `\`, `:`, bytes nulos ou caminhos absolutos do SO.
  static String normalizarCaminhoMidiaRelativo(String caminhoBruto) {
    final aparado = caminhoBruto.trim();
    if (aparado.isEmpty ||
        aparado.contains('\x00') ||
        aparado.contains(r'\') ||
        aparado.contains(':') ||
        _prefixosAbsolutosSistema.hasMatch(aparado)) {
      return _falharConfinamento(
        'Caminho relativo inválido ou absoluto do sistema operacional.',
        caminhoBruto,
      );
    }

    var limpo = aparado;
    while (limpo.startsWith('./')) {
      limpo = limpo.substring(2);
    }
    if (limpo.startsWith('/')) {
      limpo = limpo.substring(1);
    }
    if (limpo.isEmpty || limpo.startsWith('/')) {
      return _falharConfinamento(
        'Caminho relativo vazio após normalização.',
        caminhoBruto,
      );
    }

    final segmentos = limpo.split('/');
    for (final seg in segmentos) {
      if (seg.isEmpty || seg == '.' || seg == '..') {
        return _falharConfinamento(
          'Segmento de escape de diretório detectado.',
          caminhoBruto,
        );
      }
    }
    return limpo;
  }

  /// Resolve [caminhoRelativo] dentro de [diretorioRaiz] garantindo contenção estrita via `p.isWithin`.
  static String resolverCaminhoConfinado(
    String diretorioRaiz,
    String caminhoRelativo,
  ) {
    final relativoNormalizado = normalizarCaminhoMidiaRelativo(caminhoRelativo);
    final raizSemBarra = diretorioRaiz.replaceAll(RegExp(r'[/\\]+$'), '');
    final candidato = '$raizSemBarra/$relativoNormalizado';
    garantirDentroDaRaiz(diretorioRaiz, candidato);
    return candidato;
  }

  /// Verifica se [caminhoAlvo] está estritamente contido dentro de [diretorioRaiz] após normalização canônica.
  static bool estaDentroDaRaiz(String diretorioRaiz, String caminhoAlvo) {
    if (caminhoAlvo.trim().isEmpty || caminhoAlvo.contains('\x00')) {
      return false;
    }
    final raizCanonica = p.normalize(p.absolute(diretorioRaiz));
    final alvoCanonico = p.normalize(p.absolute(caminhoAlvo));
    return p.isWithin(raizCanonica, alvoCanonico);
  }

  /// Confirma que [caminhoAlvo] reside dentro de [diretorioRaiz], registrando erro e lançando
  /// [ExcecaoCaminhoNaoConfinado] caso escape da raiz.
  static String garantirDentroDaRaiz(String diretorioRaiz, String caminhoAlvo) {
    if (!estaDentroDaRaiz(diretorioRaiz, caminhoAlvo)) {
      _falharConfinamento(
        'Caminho resolvido escapa da raiz autorizada ($diretorioRaiz).',
        caminhoAlvo,
      );
    }
    return caminhoAlvo;
  }

  static Never _falharConfinamento(String mensagem, String entrada) {
    final erro = ExcecaoCaminhoNaoConfinado(mensagem, entrada: entrada);
    AppLogger.instance.logError(
      '[Seguranca] Bloqueio de path traversal: $mensagem ("$entrada")',
      error: erro,
      stackTrace: StackTrace.current,
    );
    throw erro;
  }
}
