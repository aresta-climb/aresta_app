// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';
import '../../aresta_api/proto/generated/croqui.pbenum.dart';
import '../../data/modelos/cadena.dart';
import '../../data/modelos/filtro_caderneta.dart';
import '../../utils/formatador_escalada.dart';
import '../../utils/gerador_uid.dart';

const List<int> _bomUtf8 = <int>[0xEF, 0xBB, 0xBF];

const Set<String> _prefixosFormulaOwasp = <String>{
  '=',
  '+',
  '-',
  '@',
  '\t',
  '\r',
};

/// Cabeçalho canônico fixo de 12 colunas `snake_case` exigido pela PMA-0062
/// para garantir reimportação futura determinística independente do idioma.
const String cabecalhoCanonicoCsvCaderneta =
    'data_ascensao,pico,setor,via,grau_oficial,modalidade,estilo,tentativas,grau_sugerido,notas_privadas,escalada_uid,croqui_uid';

/// Serializador puro RFC 4180 da Caderneta Esportiva em arquivo CSV offline
/// (`UTF-8` com BOM, blindagem OWASP contra injeção de fórmulas e colunas
/// finais `escalada_uid` e `croqui_uid`).
abstract final class ExportadorCsvCaderneta {
  /// Quantidade de registros acima da qual a codificação RFC 4180 + UTF-8 roda
  /// fora do UI Isolate via [Isolate.run].
  static const int limiarLinhasIsolatePadrao = 200;

  /// Formata o nome de arquivo padrão `aresta_caderneta_AAAA-MM-DD.csv` a partir
  /// de [dataReferencia] injetável.
  static String gerarNomeArquivoPadrao(DateTime dataReferencia) {
    final data = _formatarDataIso(dataReferencia);
    return 'aresta_caderneta_$data.csv';
  }

  /// Gera os bytes `UTF-8` precedidos por BOM (`0xEF 0xBB 0xBF`) para [cadenas].
  ///
  /// Resolve rótulos localizados (`modalidade` e `estilo`) e metadados locais
  /// no Isolate chamador antes de despachar para [Isolate.run] quando o total
  /// de linhas ultrapassa [limiarIsolate].
  static Future<Uint8List> gerarBytesCsv(
    List<Cadena> cadenas, {
    required MetadadosViaCaderneta? Function(String escaladaUid) obterMetadados,
    int limiarIsolate = limiarLinhasIsolatePadrao,
  }) async {
    final cacheMetadados = <String, MetadadosViaCaderneta?>{};
    final linhas = <List<String>>[
      for (final cadena in cadenas)
        _montarCamposLinha(
          cadena,
          cacheMetadados.containsKey(cadena.escaladaUid)
              ? cacheMetadados[cadena.escaladaUid]
              : (cacheMetadados[cadena.escaladaUid] =
                  obterMetadados(cadena.escaladaUid)),
        ),
    ];

    if (linhas.length > limiarIsolate) {
      return Isolate.run(() => _codificarCsvComBom(linhas));
    }
    return _codificarCsvComBom(linhas);
  }

  static List<String> _montarCamposLinha(
    Cadena cadena,
    MetadadosViaCaderneta? meta,
  ) {
    final candidatoCroquiUid = meta?.croquiUid;
    final croquiUid =
        validarUid(candidatoCroquiUid) ? candidatoCroquiUid! : '';
    return <String>[
      _formatarDataIso(cadena.dataAscensao),
      meta?.nomePico ?? '',
      meta?.nomeSetor ?? '',
      meta?.nomeVia ?? '',
      meta?.grauOficial ?? '',
      cadena.tipoEscalada.rotulo,
      cadena.tipoAscensao.rotulo,
      '${cadena.tentativas}',
      _formatarGrauSugerido(cadena),
      cadena.notasPrivadas,
      cadena.escaladaUid,
      croquiUid,
    ];
  }

  static String _formatarDataIso(DateTime data) {
    final ano = data.year.toString().padLeft(4, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final dia = data.day.toString().padLeft(2, '0');
    return '$ano-$mes-$dia';
  }

  static String _formatarGrauSugerido(Cadena cadena) {
    final codigo = cadena.grauSugerido;
    if (codigo == null) return '';

    if (cadena.tipoEscalada.isBoulder) {
      final grauBoulder = GrauBoulder_GrauBoulder.valueOf(codigo);
      if (grauBoulder == null ||
          grauBoulder == GrauBoulder_GrauBoulder.INDEFINIDO) {
        return '';
      }
      return formatarTextoGrau(grauBoulder.name).toUpperCase();
    }

    final grauVia = GrauVia_GrauVia.valueOf(codigo);
    if (grauVia == null || grauVia.value < 2) {
      return '';
    }
    return formatarTextoGrau(grauVia.name);
  }
}

Uint8List _codificarCsvComBom(List<List<String>> linhas) {
  final buffer = StringBuffer()
    ..write(cabecalhoCanonicoCsvCaderneta)
    ..write('\r\n');

  for (final campos in linhas) {
    for (var i = 0; i < campos.length; i++) {
      if (i > 0) buffer.write(',');
      buffer.write(_escaparCelulaRfc4180EOwasp(campos[i]));
    }
    buffer.write('\r\n');
  }

  final bytesTexto = utf8.encode(buffer.toString());
  final resultado = Uint8List(_bomUtf8.length + bytesTexto.length)
    ..setRange(0, _bomUtf8.length, _bomUtf8)
    ..setRange(_bomUtf8.length, _bomUtf8.length + bytesTexto.length, bytesTexto);
  return resultado;
}

String _escaparCelulaRfc4180EOwasp(String valor) {
  if (valor.isEmpty) return '';

  final semEspacosIniciais = valor.trimLeft();
  final ehFormulaOwasp = _prefixosFormulaOwasp.contains(valor[0]) ||
      (semEspacosIniciais.isNotEmpty &&
          _prefixosFormulaOwasp.contains(semEspacosIniciais[0]));

  if (ehFormulaOwasp) {
    final neutralizado = "'$valor".replaceAll('"', '""');
    return '"$neutralizado"';
  }

  if (valor.contains(',') ||
      valor.contains('"') ||
      valor.contains('\n') ||
      valor.contains('\r')) {
    final escapado = valor.replaceAll('"', '""');
    return '"$escapado"';
  }

  return valor;
}
