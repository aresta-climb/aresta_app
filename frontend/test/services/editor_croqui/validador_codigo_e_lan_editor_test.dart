// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/editor_croqui/validador_codigo_e_lan_editor.dart';

void main() {
  test(
    'LiveReloadEvent e ValidadorCodigoELanEditor validam payloads WebSocket, códigos de prévia/PR e IPs RFC-1918',
    () {
      expect(LiveReloadEvent.deMensagem('invalido'), isNull);
      expect(LiveReloadEvent.deMensagem('{"outro":1}'), isNull);
      final ev = LiveReloadEvent.deMensagem(
        '{"tipo":"recarregar","dados":{"id_croqui":"cipo"}}',
      );
      expect(ev?.setorId, equals('cipo'));

      expect(
        ValidadorCodigoELanEditor.formatarCodigo('K9X2 P83A'),
        equals('k9x2-p83a'),
      );
      expect(ValidadorCodigoELanEditor.formatarCodigo('curto'), equals('curto'));
      expect(
        ValidadorCodigoELanEditor.ehCodigoPullRequest('pr00-0042'),
        isTrue,
      );
      expect(
        ValidadorCodigoELanEditor.ehCodigoPullRequest('k9x2-p83a'),
        isFalse,
      );
      expect(
        ValidadorCodigoELanEditor.extrairCodigoPrevia(
          'https://${ValidadorCodigoELanEditor.dominioPrevia}/k9x2-p83a',
        ),
        equals('k9x2p83a'),
      );
      expect(
        ValidadorCodigoELanEditor.extrairCodigoPrevia(
          'https://${ValidadorCodigoELanEditor.dominioPrevia}/resumo',
        ),
        isNull,
      );
      expect(
        ValidadorCodigoELanEditor.extrairCodigoPreviaDeLink(
          'aresta://previa/k9x2-p83a',
        ),
        equals('k9x2p83a'),
      );
      expect(
        ValidadorCodigoELanEditor.extrairCodigoPreviaDeLink(
          'https://${ValidadorCodigoELanEditor.dominioPrevia}/pr00-0012',
        ),
        equals('pr000012'),
      );
      expect(ValidadorCodigoELanEditor.extrairCodigoPreviaDeLink(null), isNull);

      expect(
        ValidadorCodigoELanEditor.normalizarUrlLanRfc1918(
          'http://192.168.1.25:8156/',
        ),
        equals('http://192.168.1.25:8156'),
      );
      expect(
        ValidadorCodigoELanEditor.normalizarUrlLanRfc1918(
          'http://127.0.0.1:8156',
        ),
        isNull,
      );
      expect(
        ValidadorCodigoELanEditor.normalizarUrlLanRfc1918(
          'http://10.0.0.2:80',
        ),
        isNull,
      );
      expect(
        ValidadorCodigoELanEditor.ehHandshakeEditorValido(
          '{"status":"conectado"}',
        ),
        isTrue,
      );
      expect(
        ValidadorCodigoELanEditor.ehHandshakeEditorValido('invalido'),
        isFalse,
      );
      expect(
        ValidadorCodigoELanEditor.urlPreviaParaCodigo('k9x2p83a'),
        contains('k9x2-p83a'),
      );
      expect(
        ValidadorCodigoELanEditor.urlPreviaParaCodigo(
          'k9x2p83a',
          comHifen: false,
        ),
        endsWith('/k9x2p83a'),
      );
    },
  );
}
