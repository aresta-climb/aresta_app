// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/identidade_perfil.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';

void main() {
  group('PerfilEscalador', () {
    const autorIdValido = 'x8siJek3FiG3aB';

    test('cria uma instância com valores válidos e clube opcional', () {
      final perfil = PerfilEscalador(
        autorIdPublico: autorIdValido,
        autorNomePublico: 'Alex Honnold',
        clubeAssociacao: 'ACEMG (Associação de Escaladores de Minas Gerais)',
        userId: 'usr-123',
        perfilRemotoConfirmado: true,
      );

      expect(perfil.autorIdPublico, autorIdValido);
      expect(perfil.autorNomePublico, 'Alex Honnold');
      expect(
        perfil.clubeAssociacao,
        'ACEMG (Associação de Escaladores de Minas Gerais)',
      );
      expect(perfil.userId, 'usr-123');
      expect(perfil.perfilRemotoConfirmado, isTrue);
      expect(perfil.precisaCompletarPerfil, isFalse);
      expect(perfil.toString(), contains(autorIdValido));
      expect(perfil.toString(), contains('Alex Honnold'));
    });

    test('mantém autorNomePublico vazio sem fabricar default sintético e sanitiza clubeAssociacao', () {
      final perfilVazio = PerfilEscalador(
        autorIdPublico: autorIdValido,
        autorNomePublico: '   ',
        clubeAssociacao: opcaoNaoAssociado,
      );

      expect(perfilVazio.autorNomePublico, '');
      expect(perfilVazio.clubeAssociacao, isNull);
      expect(perfilVazio.precisaCompletarPerfil, isFalse);

      final logadoSemPerfil = perfilVazio.copyWith(userId: 'usr-novo');
      expect(logadoSemPerfil.precisaCompletarPerfil, isTrue);

      final logadoComNomeNaoConfirmado = logadoSemPerfil.copyWith(
        autorNomePublico: 'Tonico',
        perfilRemotoConfirmado: false,
      );
      expect(logadoComNomeNaoConfirmado.precisaCompletarPerfil, isTrue);
    });

    test('trunca autorNomePublico em 50 caracteres e clubeAssociacao em 160 caracteres', () {
      final perfil = PerfilEscalador(
        autorIdPublico: autorIdValido,
        autorNomePublico: 'X' * 60,
        clubeAssociacao: 'C' * 190,
      );

      expect(perfil.autorNomePublico.length, 50);
      expect(perfil.autorNomePublico, 'X' * 50);
      expect(perfil.clubeAssociacao?.length, 160);
      expect(perfil.clubeAssociacao, 'C' * 160);
    });

    test('PerfilEscalador.criarPadrao mantém autorIdPublico vazio quando deslogado e gera NanoID 14c quando autenticado', () {
      final padraoDeslogado = PerfilEscalador.criarPadrao();
      expect(padraoDeslogado.autorIdPublico, isEmpty);
      expect(padraoDeslogado.autorNomePublico, '');
      expect(padraoDeslogado.userId, isNull);

      final perfilLogado = PerfilEscalador.criarPadrao(
        autorNomePublico: 'Lynn Hill',
        clubeAssociacao: 'FEMERJ',
        userId: 'usr-lynn',
      );

      expect(perfilLogado.autorIdPublico.length, 14);
      expect(perfilLogado.autorNomePublico, 'Lynn Hill');
      expect(perfilLogado.clubeAssociacao, 'FEMERJ');
      expect(perfilLogado.userId, 'usr-lynn');
    });

    test('serialização toMap e fromMap omite segredos de sessão (access_token e refresh_token) preservando metadados públicos', () {
      final original = PerfilEscalador(
        autorIdPublico: autorIdValido,
        autorNomePublico: 'Tommy Caldwell',
        clubeAssociacao: 'FEMESP',
        userId: 'uuid-supabase-777',
        fotoUrl: 'https://serving.arestaclimb.com/perfil/x8siJek3FiG3aB/avatar.webp',
        accessToken: 'jwt-token-123',
        refreshToken: 'refresh-token-456',
        perfilRemotoConfirmado: true,
      );

      final map = original.toMap();
      expect(map['autor_id_publico'], autorIdValido);
      expect(map['autor_nome_publico'], 'Tommy Caldwell');
      expect(map['clube_associacao'], 'FEMESP');
      expect(map['user_id'], 'uuid-supabase-777');
      expect(
        map['foto_url'],
        'https://serving.arestaclimb.com/perfil/x8siJek3FiG3aB/avatar.webp',
      );
      expect(map.containsKey('access_token'), isFalse);
      expect(map.containsKey('refresh_token'), isFalse);
      expect(map['perfil_remoto_confirmado'], isTrue);

      final restaurado = PerfilEscalador.fromMap({
        ...map,
        'access_token': 'ignorado',
        'refresh_token': 'ignorado',
      });
      final esperadoSemTokens = original.copyWith(
        limparAccessToken: true,
        limparRefreshToken: true,
      );
      expect(restaurado, equals(esperadoSemTokens));
      expect(restaurado.hashCode, equals(esperadoSemTokens.hashCode));

      final viaAvatarUrl = PerfilEscalador.fromMap({
        'autor_id_publico': autorIdValido,
        'user_id': 'usr-avatar-1',
        'avatar_url': 'https://serving.arestaclimb.com/perfil/x8siJek3FiG3aB/avatar.webp',
      });
      expect(
        viaAvatarUrl.fotoUrl,
        'https://serving.arestaclimb.com/perfil/x8siJek3FiG3aB/avatar.webp',
      );
      expect(viaAvatarUrl.autorIdPublico, autorIdValido);
    });

    test('serialização toJson e fromJson com String JSON', () {
      final original = PerfilEscalador(
        autorIdPublico: autorIdValido,
        autorNomePublico: 'Chris Sharma',
        userId: 'usr-chris',
      );

      final jsonStr = original.toJson();
      final restaurado = PerfilEscalador.fromJson(jsonStr);

      expect(restaurado, equals(original));
    });

    test('fromMap com mapa vazio ou sem user_id mantém autorIdPublico vazio e gera NanoID apenas quando autenticado sem ID válido', () {
      final perfil = PerfilEscalador.fromMap(const {});

      expect(perfil.autorIdPublico, isEmpty);
      expect(perfil.autorNomePublico, '');
      expect(perfil.clubeAssociacao, isNull);
      expect(perfil.userId, isNull);
      expect(perfil.perfilRemotoConfirmado, isFalse);

      final deslogadoLegado = PerfilEscalador.fromMap({
        'autor_id_publico': autorIdValido,
      });
      expect(deslogadoLegado.autorIdPublico, isEmpty);

      final autenticadoSemId = PerfilEscalador.fromMap({
        'user_id': 'usr-sem-id',
      });
      expect(autenticadoSemId.autorIdPublico.length, 14);
    });

    test('copyWith clona e atualiza campos específicos, incluindo clubeAssociacao, fotoUrl, accessToken e refreshToken', () {
      final original = PerfilEscalador(
        autorIdPublico: autorIdValido,
        autorNomePublico: 'Janja Garnbret',
        clubeAssociacao: '   ',
        fotoUrl: '   ',
        accessToken: '   ',
        refreshToken: '   ',
      );
      expect(original.clubeAssociacao, isNull);
      expect(original.fotoUrl, isNull);
      expect(original.accessToken, isNull);
      expect(original.refreshToken, isNull);

      final clonado = original.copyWith(
        autorNomePublico: 'Janja G.',
        clubeAssociacao: 'CEB',
        userId: 'usr-novo',
        fotoUrl: 'data:image/webp;base64,UklGRg==',
        accessToken: 'token-abc',
        refreshToken: 'refresh-xyz',
        perfilRemotoConfirmado: true,
      );

      expect(clonado.autorIdPublico, original.autorIdPublico);
      expect(clonado.autorNomePublico, 'Janja G.');
      expect(clonado.clubeAssociacao, 'CEB');
      expect(clonado.userId, 'usr-novo');
      expect(clonado.fotoUrl, 'data:image/webp;base64,UklGRg==');
      expect(clonado.accessToken, 'token-abc');
      expect(clonado.refreshToken, 'refresh-xyz');
      expect(clonado.perfilRemotoConfirmado, isTrue);

      final semOpcionais = clonado.copyWith(
        limparClubeAssociacao: true,
        limparFotoUrl: true,
        limparAccessToken: true,
        limparRefreshToken: true,
      );
      expect(semOpcionais.clubeAssociacao, isNull);
      expect(semOpcionais.fotoUrl, isNull);
      expect(semOpcionais.accessToken, isNull);
      expect(semOpcionais.refreshToken, isNull);

      final identico = original.copyWith();
      expect(identico, equals(original));
    });

    test('estaAutenticado reflete presença de userId válido e copyWith(limparUserId: true) remove vínculo, tokens e confirmação remota', () {
      final anonimo = PerfilEscalador(
        autorIdPublico: autorIdValido,
        autorNomePublico: 'Escalador Offline',
      );
      expect(anonimo.estaAutenticado, isFalse);

      final comEspacos = anonimo.copyWith(userId: '   ');
      expect(comEspacos.estaAutenticado, isFalse);

      final logado = anonimo.copyWith(
        userId: 'usr-google-999',
        fotoUrl: 'https://serving.arestaclimb.com/perfil/x8siJek3FiG3aB/avatar.webp',
        accessToken: 'jwt-999',
        refreshToken: 'refresh-999',
        perfilRemotoConfirmado: true,
      );
      expect(logado.estaAutenticado, isTrue);
      expect(logado.perfilRemotoConfirmado, isTrue);

      final deslogado = logado.copyWith(limparUserId: true);
      expect(deslogado.estaAutenticado, isFalse);
      expect(deslogado.userId, isNull);
      expect(deslogado.autorIdPublico, isEmpty);
      expect(deslogado.accessToken, isNull);
      expect(deslogado.refreshToken, isNull);
      expect(deslogado.perfilRemotoConfirmado, isFalse);
      expect(deslogado.autorNomePublico, 'Escalador Offline');
    });

    test(
      'exclusaoAgendadaEm normaliza para UTC, ativa estaEmCarenciaExclusao, desativa precisaCompletarPerfil e persiste em toMap/fromMap',
      () {
        final dataLocal = DateTime(2026, 12, 31, 4, 15);
        final emCarencia = PerfilEscalador(
          autorIdPublico: autorIdValido,
          autorNomePublico: '',
          userId: 'usr-carencia',
          accessToken: 'jwt-carencia',
          perfilRemotoConfirmado: false,
          exclusaoAgendadaEm: dataLocal,
        );

        expect(emCarencia.exclusaoAgendadaEm?.isUtc, isTrue);
        expect(emCarencia.exclusaoAgendadaEm, equals(dataLocal.toUtc()));
        expect(emCarencia.estaEmCarenciaExclusao, isTrue);
        expect(emCarencia.precisaCompletarPerfil, isFalse);

        final mapa = emCarencia.toMap();
        expect(mapa['exclusao_agendada_em'], dataLocal.toUtc().toIso8601String());
        expect(mapa.containsKey('access_token'), isFalse);

        final restaurado = PerfilEscalador.fromJson(emCarencia.toJson());
        final esperadoSemToken = emCarencia.copyWith(limparAccessToken: true);
        expect(restaurado, equals(esperadoSemToken));
        expect(restaurado.hashCode, equals(esperadoSemToken.hashCode));

        final semCarencia = emCarencia.copyWith(limparExclusaoAgendadaEm: true);
        expect(semCarencia.exclusaoAgendadaEm, isNull);
        expect(semCarencia.estaEmCarenciaExclusao, isFalse);
        expect(semCarencia, isNot(equals(emCarencia)));

        final deslogado = emCarencia.copyWith(limparUserId: true);
        expect(deslogado.exclusaoAgendadaEm, isNull);
        expect(deslogado.estaEmCarenciaExclusao, isFalse);

        final vazio = PerfilEscalador.fromMap({
          'autor_id_publico': autorIdValido,
          'exclusao_agendada_em': '   ',
        });
        expect(vazio.exclusaoAgendadaEm, isNull);
      },
    );

    test(
      'fromMap lança FormatException quando exclusao_agendada_em possui ISO inválido ou tipo incorreto',
      () {
        expect(
          () => PerfilEscalador.fromMap({
            'autor_id_publico': autorIdValido,
            'user_id': 'usr-1',
            'exclusao_agendada_em': 'nao-eh-iso-valido',
          }),
          throwsFormatException,
        );
        expect(
          () => PerfilEscalador.fromMap({
            'autor_id_publico': autorIdValido,
            'user_id': 'usr-1',
            'exclusao_agendada_em': 123456,
          }),
          throwsFormatException,
        );
      },
    );
  });
}
