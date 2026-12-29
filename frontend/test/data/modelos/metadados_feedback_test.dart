// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/metadados_feedback.dart';
import 'package:frontend/data/modelos/tipo_feedback.dart';

void main() {
  group('FeedbackMetadata', () {
    test('toJson converte FeedbackMetadata para Map corretamente incluindo app=arestaclimb', () {
      const metadata = FeedbackMetadata(
        navigationTree: 'Home -> Settings',
        submittedAt: '16 de junho de 2026 às 09:00:00 (GMT-3)',
        submittedAtTimestamp: '2026-06-16T09:00:00.000-03:00',
        feedbackId: 'test-uuid',
        appInstanceId: 'instance-123',
        os: 'android',
        osVersion: '13',
        deviceModel: 'Samsung SM-G991B',
        appVersion: '1.2.3',
        screenSize: '1080x1920',
        deviceOrientation: 'portrait',
        isDarkMode: 'true',
        connectivity: 'wifi',
        indiceSha256: 'hash_indice_123',
        croquiId: 'pico_pedra_grande',
        croquiSha256Esperado: 'hash_esperado_456',
        croquiSha256Real: 'hash_real_456',
        croquiStatus: 'INTEGRO',
        thumbnailSha256Esperado: 'hash_thumb_exp_789',
        thumbnailSha256Real: 'hash_thumb_real_789',
        thumbnailStatus: 'INTEGRO',
        modoAcessoCroqui: 'online',
      );

      final json = metadata.toJson();

      expect(json['app'], 'arestaclimb');
      expect(json['navigationTree'], 'Home -> Settings');
      expect(json['submittedAt'], '16 de junho de 2026 às 09:00:00 (GMT-3)');
      expect(json['submittedAtTimestamp'], '2026-06-16T09:00:00.000-03:00');
      expect(json['feedbackId'], 'test-uuid');
      expect(json['appInstanceId'], 'instance-123');
      expect(json['os'], 'android');
      expect(json['osVersion'], '13');
      expect(json['deviceModel'], 'Samsung SM-G991B');
      expect(json['appVersion'], '1.2.3');
      expect(json['screenSize'], '1080x1920');
      expect(json['deviceOrientation'], 'portrait');
      expect(json['isDarkMode'], 'true');
      expect(json['connectivity'], 'wifi');
      expect(json['indice_sha256'], 'hash_indice_123');
      expect(json['croqui_id'], 'pico_pedra_grande');
      expect(json['croqui_sha256_esperado'], 'hash_esperado_456');
      expect(json['croqui_sha256_real'], 'hash_real_456');
      expect(json['croqui_status'], 'INTEGRO');
      expect(json['thumbnail_sha256_esperado'], 'hash_thumb_exp_789');
      expect(json['thumbnail_sha256_real'], 'hash_thumb_real_789');
      expect(json['thumbnail_status'], 'INTEGRO');
      expect(json['modo_acesso_croqui'], 'online');
    });

    test('fromJson converte Map para FeedbackMetadata corretamente', () {
      final json = {
        'app': 'arestaclimb',
        'navigationTree': 'Home -> Settings',
        'submittedAt': '16 de junho de 2026 às 09:00:00 (GMT-3)',
        'submittedAtTimestamp': '2026-06-16T09:00:00.000-03:00',
        'feedbackId': 'test-uuid',
        'appInstanceId': 'instance-123',
        'os': 'android',
        'osVersion': '13',
        'deviceModel': 'Samsung SM-G991B',
        'appVersion': '1.2.3',
        'screenSize': '1080x1920',
        'deviceOrientation': 'portrait',
        'isDarkMode': 'true',
        'connectivity': 'wifi',
        'indice_sha256': 'hash_indice_123',
        'croqui_id': 'pico_pedra_grande',
        'croqui_sha256_esperado': 'hash_esperado_456',
        'croqui_sha256_real': 'hash_real_456',
        'croqui_status': 'INTEGRO',
        'thumbnail_sha256_esperado': 'hash_thumb_exp_789',
        'thumbnail_sha256_real': 'hash_thumb_real_789',
        'thumbnail_status': 'INTEGRO',
        'modo_acesso_croqui': 'offline',
      };

      final metadata = FeedbackMetadata.fromJson(json);

      expect(metadata.app, 'arestaclimb');
      expect(metadata.navigationTree, 'Home -> Settings');
      expect(metadata.submittedAt, '16 de junho de 2026 às 09:00:00 (GMT-3)');
      expect(metadata.submittedAtTimestamp, '2026-06-16T09:00:00.000-03:00');
      expect(metadata.feedbackId, 'test-uuid');
      expect(metadata.appInstanceId, 'instance-123');
      expect(metadata.os, 'android');
      expect(metadata.osVersion, '13');
      expect(metadata.deviceModel, 'Samsung SM-G991B');
      expect(metadata.appVersion, '1.2.3');
      expect(metadata.screenSize, '1080x1920');
      expect(metadata.deviceOrientation, 'portrait');
      expect(metadata.isDarkMode, 'true');
      expect(metadata.connectivity, 'wifi');
      expect(metadata.indiceSha256, 'hash_indice_123');
      expect(metadata.croquiId, 'pico_pedra_grande');
      expect(metadata.croquiSha256Esperado, 'hash_esperado_456');
      expect(metadata.croquiSha256Real, 'hash_real_456');
      expect(metadata.croquiStatus, 'INTEGRO');
      expect(metadata.thumbnailSha256Esperado, 'hash_thumb_exp_789');
      expect(metadata.thumbnailSha256Real, 'hash_thumb_real_789');
      expect(metadata.thumbnailStatus, 'INTEGRO');
      expect(metadata.modoAcessoCroqui, 'offline');
    });

    test('fromJson utiliza valores default para chaves ausentes', () {
      final json = <String, dynamic>{};

      final metadata = FeedbackMetadata.fromJson(json);

      expect(metadata.app, 'arestaclimb');
      expect(metadata.navigationTree, 'unknown');
      expect(metadata.submittedAt, 'unknown');
      expect(metadata.submittedAtTimestamp, 'unknown');
      expect(metadata.feedbackId, 'unknown');
      expect(metadata.appInstanceId, 'unknown');
      expect(metadata.os, 'unknown');
      expect(metadata.osVersion, 'unknown');
      expect(metadata.deviceModel, 'unknown');
      expect(metadata.appVersion, 'unknown');
      expect(metadata.screenSize, 'unknown');
      expect(metadata.deviceOrientation, 'unknown');
      expect(metadata.isDarkMode, 'unknown');
      expect(metadata.connectivity, 'unknown');
      expect(metadata.tipoFeedback, TipoFeedback.aplicativo);
    });

    test('toJson e fromJson preservam tipoFeedback como croqui', () {
      final json = {
        'tipo_feedback': 'croqui',
      };

      final metadata = FeedbackMetadata.fromJson(json);
      expect(metadata.tipoFeedback, TipoFeedback.croqui);
      expect(metadata.toJson()['tipo_feedback'], 'croqui');
    });

    test('copyWith altera propriedades corretamente mantendo as demais', () {
      const original = FeedbackMetadata(
        navigationTree: 'Nav',
        submittedAt: 'sub',
        submittedAtTimestamp: 'ts',
        feedbackId: 'id',
        appInstanceId: 'inst',
        os: 'os',
        osVersion: 'v',
        deviceModel: 'model',
        appVersion: 'appV',
        screenSize: 'screen',
        deviceOrientation: 'ori',
        isDarkMode: 'dark',
        connectivity: 'conn',
        tipoFeedback: TipoFeedback.aplicativo,
      );

      final alterado = original.copyWith(
        app: 'arestaclimb',
        tipoFeedback: TipoFeedback.croqui,
        modoAcessoCroqui: 'online',
        breadcrumbs: [
          {'evento': 'acao_croqui', 'timestamp': '2026-10-05T00:00:00Z'},
        ],
      );
      expect(alterado.app, 'arestaclimb');
      expect(alterado.tipoFeedback, TipoFeedback.croqui);
      expect(alterado.modoAcessoCroqui, 'online');
      expect(alterado.feedbackId, 'id');
      expect(alterado.navigationTree, 'Nav');
      expect(alterado.breadcrumbs.length, 1);
    });

    test('serializa e deserializa breadcrumbs corretamente', () {
      final breadcrumbsExemplo = [
        {
          'timestamp': '2026-10-05T00:00:00.000-03:00',
          'evento': 'acao_croqui',
          'parametros': {'id_croqui': 'pico_1'},
        },
        {
          'timestamp': '2026-10-05T00:01:00.000-03:00',
          'evento': 'abrir_setor',
          'parametros': {'nome_setor': 'Setor 1'},
        },
      ];

      final metadata = FeedbackMetadata(
        navigationTree: 'Nav',
        submittedAt: 'sub',
        submittedAtTimestamp: 'ts',
        feedbackId: 'id',
        appInstanceId: 'inst',
        os: 'os',
        osVersion: 'v',
        deviceModel: 'model',
        appVersion: 'appV',
        screenSize: 'screen',
        deviceOrientation: 'ori',
        isDarkMode: 'dark',
        connectivity: 'conn',
        breadcrumbs: breadcrumbsExemplo,
      );

      final json = metadata.toJson();
      expect(json['breadcrumbs'], breadcrumbsExemplo);

      final restaurado = FeedbackMetadata.fromJson(json);
      expect(restaurado.breadcrumbs, breadcrumbsExemplo);
    });

    test('operator ==, hashCode e copyWith preservam igualdade estrutural e breadcrumbs', () {
      final crumbs = [
        {'evento': 'abrir_pico', 'id': 'bau'},
      ];
      final a = FeedbackMetadata(
        navigationTree: 'Início -> Pico',
        submittedAt: '16 de junho de 2026 às 09:00:00 (GMT-3)',
        submittedAtTimestamp: '2026-06-16T09:00:00.000-03:00',
        feedbackId: 'uuid-1',
        appInstanceId: 'inst-1',
        os: 'android',
        osVersion: '14',
        deviceModel: 'Pixel 8',
        appVersion: '2.0.0',
        screenSize: '412x915',
        deviceOrientation: 'portrait',
        isDarkMode: 'true',
        connectivity: 'wifi',
        tipoFeedback: TipoFeedback.croqui,
        indiceSha256: 'hash_ind',
        croquiId: 'bau',
        croquiSha256Esperado: 'hash_c_exp',
        croquiSha256Real: 'hash_c_real',
        croquiStatus: 'INTEGRO',
        thumbnailSha256Esperado: 'hash_t_exp',
        thumbnailSha256Real: 'hash_t_real',
        thumbnailStatus: 'INTEGRO',
        modoAcessoCroqui: 'offline',
        breadcrumbs: crumbs,
      );

      final copiaSemArgs = a.copyWith();
      expect(a == a, isTrue);
      expect(copiaSemArgs, equals(a));
      expect(copiaSemArgs.hashCode, equals(a.hashCode));
      expect(copiaSemArgs.breadcrumbs, equals(crumbs));

      expect(a.copyWith(feedbackId: 'uuid-2'), isNot(equals(a)));
      expect(a.copyWith(breadcrumbs: const []), isNot(equals(a)));
      expect(a == Object(), isFalse);
    });
  });
}
