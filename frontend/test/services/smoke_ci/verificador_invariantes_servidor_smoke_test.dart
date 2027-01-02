// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/smoke_ci/configuracao_smoke_ci.dart';
import 'package:frontend/services/smoke_ci/verificador_invariantes_servidor_smoke.dart';

void main() {
  test(
    'VerificadorInvariantesServidorSmoke valida invariantes, estado de exclusão, modo offline e bloqueio 401',
    () async {
      VerificadorInvariantesServidorSmoke.exigirInvariante(true, 'ok');
      expect(
        () => VerificadorInvariantesServidorSmoke.exigirInvariante(
          false,
          'falhou',
        ),
        throwsStateError,
      );

      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      var modoOffline = false;
      var falhasFilaArmadas = 0;
      server.listen((req) async {
        if (req.uri.path == '/__smoke__/estado-exclusao') {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'em_carencia': true}));
        } else if (req.uri.path == '/__smoke__/configurar-offline') {
          final body =
              jsonDecode(await utf8.decoder.bind(req).join())
                  as Map<String, dynamic>;
          modoOffline = body['offline'] as bool;
          req.response.statusCode = 200;
        } else if (req.uri.path == '/__smoke__/falhar-proxima-escrita-fila') {
          final body =
              jsonDecode(await utf8.decoder.bind(req).join())
                  as Map<String, dynamic>;
          falhasFilaArmadas = body['quantidade'] as int;
          req.response.statusCode = 200;
        } else {
          req.response.statusCode = 401;
        }
        await req.response.close();
      });

      final cfg = ConfiguracaoSmokeCi.validar(
        servidorUrl: 'http://127.0.0.1:${server.port}',
        token: 'tok',
      );

      final estado =
          await VerificadorInvariantesServidorSmoke.consultarEstadoExclusaoServidor(
            cfg,
          );
      expect(estado['em_carencia'], isTrue);

      await VerificadorInvariantesServidorSmoke.configurarModoOfflineServidor(
        cfg,
        true,
      );
      expect(modoOffline, isTrue);

      await VerificadorInvariantesServidorSmoke.armarFalhaProximaEscritaFila(
        cfg,
        quantidade: 2,
      );
      expect(falhasFilaArmadas, equals(2));

      await VerificadorInvariantesServidorSmoke.validarGetAnonimoInteracoesBloqueado(
        cfg,
      );

      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final sync = SyncService(datasetRepository: repo);
      // Sem índice carregado e sem croqui baixado -> no-op idempotente
      await VerificadorInvariantesServidorSmoke.garantirCroquiSmokeBaixado(
        idCroquiSmoke: 'serra_smoke_ci',
        datasetRepo: repo,
        syncService: sync,
      );
      repo.activeDataset.value = ConjuntoDadosCroqui(
        croquisBaixados: [Croqui(id: 'serra_smoke_ci')],
      );
      // Já baixado em activeDataset -> retorno imediato sem rede
      await VerificadorInvariantesServidorSmoke.garantirCroquiSmokeBaixado(
        idCroquiSmoke: 'serra_smoke_ci',
        datasetRepo: repo,
        syncService: sync,
      );
    },
  );
}
