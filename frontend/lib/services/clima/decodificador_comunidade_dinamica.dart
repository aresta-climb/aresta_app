// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:isolate';
import 'dart:typed_data';

import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../../utils/gerador_uid.dart';

/// Decodificador e validador Fail-Fast de `ComunidadePico` (`v1/picos/{pico_id}/comunidade.binarypb`).
///
/// Executa desserialização Protobuf e checagens de contrato, limites textuais e unicidade em
/// [Isolate.run], protegendo o orçamento de meio frame do UI Isolate (Princípio IX).
abstract final class DecodificadorComunidadeDinamica {
  /// Limite máximo de caracteres para comentários públicos de beta.
  static const int limiteTextoComentarioComunidade = 280;

  /// Limite máximo de caracteres para detalhe textual de alertas de segurança.
  static const int limiteDetalheAlertaComunidade = 100;

  /// Valida [uid] como NanoID 14c estritamente Base62 (`0-9A-Za-z`), lançando [FormatException] se inválido.
  static void validarUidNanoId(String uid, String contexto) {
    if (!validarUid(uid)) {
      throw FormatException('UID NanoID 14c inválido em $contexto: "$uid".');
    }
  }

  /// Decodifica e valida `ComunidadePico` em segundo plano via [Isolate.run].
  static Future<ComunidadePico> decodificarEmSegundoPlano(Uint8List bytes) {
    final copiaSegura = Uint8List.fromList(bytes);
    return Isolate.run(() => decodificarSincrono(copiaSegura));
  }

  /// Executa desserialização Protobuf e validação estrita Fail-Fast de `ComunidadePico`.
  static ComunidadePico decodificarSincrono(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw const FormatException('Payload binário de ComunidadePico vazio.');
    }

    final comunidade = ComunidadePico.fromBuffer(bytes);
    validarPicoIdSeguro(comunidade.picoId);

    if (comunidade.geradoEm.isEmpty ||
        DateTime.tryParse(comunidade.geradoEm) == null) {
      throw const FormatException(
        'Timestamp gerado_em inválido em ComunidadePico.',
      );
    }

    final escaladasVistas = <String>{};
    for (final escalada in comunidade.escaladas) {
      validarUidNanoId(
        escalada.escaladaUid,
        'ComunidadeEscalada.escalada_uid',
      );
      if (!escaladasVistas.add(escalada.escaladaUid)) {
        throw FormatException(
          'escalada_uid duplicado em ComunidadePico: "${escalada.escaladaUid}".',
        );
      }

      final autoresVoto = <String>{};
      for (final voto in escalada.votosGrau) {
        validarUidNanoId(
          voto.autorIdPublico,
          'VotoGrauComunidade.autor_id_publico',
        );
        if (!autoresVoto.add(voto.autorIdPublico)) {
          throw FormatException(
            'autor_id_publico duplicado em votos_grau de "${escalada.escaladaUid}".',
          );
        }
        if (voto.criadoEm.isEmpty || DateTime.tryParse(voto.criadoEm) == null) {
          throw const FormatException(
            'Timestamp criado_em inválido em VotoGrauComunidade.',
          );
        }
        if (!voto.hasDeltaGrau() && !voto.hasGrauSugerido()) {
          throw const FormatException(
            'VotoGrauComunidade sem delta_grau nem grau_sugerido explícito.',
          );
        }
        if (voto.hasDeltaGrau() && (voto.deltaGrau < -2 || voto.deltaGrau > 2)) {
          throw FormatException(
            'delta_grau fora do intervalo permitido (-2..+2): ${voto.deltaGrau}.',
          );
        }
      }

      final uidsComentarios = <String>{};
      for (final comentario in escalada.comentarios) {
        if (comentario.uid.trim().isEmpty) {
          throw const FormatException('uid vazio em ComentarioComunidade.');
        }
        if (!uidsComentarios.add(comentario.uid)) {
          throw FormatException(
            'uid duplicado em comentarios de "${escalada.escaladaUid}": "${comentario.uid}".',
          );
        }
        validarUidNanoId(
          comentario.autorIdPublico,
          'ComentarioComunidade.autor_id_publico',
        );
        final textoLimpo = comentario.texto.trim();
        if (textoLimpo.isEmpty ||
            textoLimpo.length > limiteTextoComentarioComunidade) {
          throw const FormatException(
            'Texto inválido ou acima de 280 caracteres em ComentarioComunidade.',
          );
        }
        if (comentario.criadoEm.isEmpty ||
            DateTime.tryParse(comentario.criadoEm) == null) {
          throw const FormatException(
            'Timestamp criado_em inválido em ComentarioComunidade.',
          );
        }
      }

      final uidsAlertas = <String>{};
      for (final alerta in escalada.alertasAtivos) {
        validarUidNanoId(alerta.uid, 'AlertaAtivoComunidade.uid');
        if (!uidsAlertas.add(alerta.uid)) {
          throw FormatException(
            'uid duplicado em alertas_ativos de "${escalada.escaladaUid}": "${alerta.uid}".',
          );
        }
        if (alerta.categoria == CategoriaAlertaComunidade_Enum.INDEFINIDO) {
          throw const FormatException(
            'categoria INDEFINIDO em AlertaAtivoComunidade.',
          );
        }
        validarUidNanoId(
          alerta.autorIdPublico,
          'AlertaAtivoComunidade.autor_id_publico',
        );
        if (alerta.detalhe.trim().length > limiteDetalheAlertaComunidade) {
          throw const FormatException(
            'Detalhe acima de 100 caracteres em AlertaAtivoComunidade.',
          );
        }
        if (alerta.criadoEm.isEmpty ||
            DateTime.tryParse(alerta.criadoEm) == null) {
          throw const FormatException(
            'Timestamp criado_em inválido em AlertaAtivoComunidade.',
          );
        }
        for (final confirmador in alerta.confirmadoresUids) {
          validarUidNanoId(
            confirmador,
            'AlertaAtivoComunidade.confirmadores_uids',
          );
        }
      }
    }

    return comunidade;
  }
}
