// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'servico_autenticacao_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RepositorioCadernetaLocal repositorio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repositorio = RepositorioCadernetaLocal(preferencias: prefs);
    await repositorio.inicializar();
    RepositorioCadernetaLocal.instancia = repositorio;
  });

  group('ServicoAutenticacaoFake', () {
    test('cumpre contrato completo de OTP 6 a 8 dígitos, Google, Apple, atualização de perfil R2/clube e encerramento de sessão', () async {
      final fake = ServicoAutenticacaoFake(
        repositorio: repositorio,
        codigoOtpEsperado: '12345678',
      );
      expect(fake.estaAutenticado, isFalse);
      expect(fake.obterPerfil().estaAutenticado, isFalse);
      expect(fake.perfilListenable.value.estaAutenticado, isFalse);

      await expectLater(
        () => fake.solicitarCodigoOtpEmail(email: 'invalido'),
        throwsA(isA<ExcecaoAutenticacao>()),
      );
      await fake.solicitarCodigoOtpEmail(email: 'clara@aresta.com');
      expect(fake.ultimoEmailOtpSolicitado, equals('clara@aresta.com'));

      await expectLater(
        () => fake.verificarCodigoOtpEmail(
          email: 'clara@aresta.com',
          codigo: '000000',
        ),
        throwsA(isA<ExcecaoAutenticacao>()),
      );

      final perfilOtp = await fake.verificarCodigoOtpEmail(
        email: 'clara@aresta.com',
        codigo: '12345678',
      );
      expect(fake.estaAutenticado, isTrue);
      expect(perfilOtp.autorNomePublico, equals('clara'));
      expect(perfilOtp.precisaCompletarPerfil, isFalse);

      await fake.encerrarSessao();
      expect(fake.estaAutenticado, isFalse);

      final perfilGoogle = await fake.entrarComGoogle();
      expect(perfilGoogle.userId, equals('usr_fake_google'));

      await fake.encerrarSessao();
      final perfilApple = await fake.entrarComApple();
      expect(perfilApple.userId, equals('usr_fake_apple'));

      final atualizado = await fake.atualizarPerfilRemoto(
        novoNome: 'Clara Escaladora',
        novaFotoUrl: 'https://exemplo.com/clara.webp',
        novoClubeAssociacao: 'FEMERJ (Federação de Esportes de Montanha do Estado do Rio de Janeiro)',
        atualizarClubeAssociacao: true,
      );
      expect(atualizado.autorNomePublico, equals('Clara Escaladora'));
      expect(atualizado.fotoUrl, equals('https://exemplo.com/clara.webp'));
      expect(atualizado.clubeAssociacao, startsWith('FEMERJ'));

      // Upload de bytes WebP gera URL R2 determinística e removerFoto limpa para null
      final comBytesWebp = await fake.atualizarPerfilRemoto(
        novosBytesFotoWebp: Uint8List.fromList([1, 2, 3]),
      );
      expect(
        comBytesWebp.fotoUrl,
        startsWith(
          'https://serving.arestaclimb.com/perfil/${comBytesWebp.autorIdPublico}/avatar.webp?v=',
        ),
      );

      final semFotoEClube = await fake.atualizarPerfilRemoto(
        removerFoto: true,
        novoClubeAssociacao: 'Não sou associado',
        atualizarClubeAssociacao: true,
      );
      expect(semFotoEClube.fotoUrl, isNull);
      expect(semFotoEClube.clubeAssociacao, isNull);

      fake.autorIdPublicoRemotoReconciliado = 'z9Yx8Wv7Ut6Sr5';
      final reconciliado = await fake.garantirSessaoEPerfilSincronizados(
        forcarRenovacaoToken: true,
      );
      expect(reconciliado.autorIdPublico, equals('z9Yx8Wv7Ut6Sr5'));
      expect(reconciliado.accessToken, equals('jwt_renovado_1'));
      expect(fake.totalRenovacoesToken, equals(1));

      fake.erroAoGarantirSessao = StateError('Falha ao renovar');
      await expectLater(
        () => fake.garantirSessaoEPerfilSincronizados(),
        throwsStateError,
      );

      await fake.encerrarSessao();
      fake.erroAoGarantirSessao = null;
      final anonimo = await fake.garantirSessaoEPerfilSincronizados();
      expect(anonimo.estaAutenticado, isFalse);

      await expectLater(
        fake.agendarExclusaoConta,
        throwsA(isA<ExcecaoAutenticacao>()),
      );

      await fake.entrarComGoogle();
      fake.erroAoAgendarExclusaoConta = StateError('Offline na exclusão');
      await expectLater(fake.agendarExclusaoConta, throwsStateError);

      fake.erroAoAgendarExclusaoConta = null;
      final dataAgendada = await fake.agendarExclusaoConta();
      expect(dataAgendada.isUtc, isTrue);
      expect(fake.estaAutenticado, isFalse);
      expect(fake.totalContasAgendadasExclusao, 1);

      // Re-login em conta em carência e cancelamento
      fake.exclusaoAgendadaEmSimulada = dataAgendada;
      final reLogado = await fake.entrarComGoogle();
      expect(reLogado.estaEmCarenciaExclusao, isTrue);

      fake.erroAoCancelarExclusaoConta = StateError('Sem sinal');
      await expectLater(fake.cancelarExclusaoConta, throwsStateError);

      fake.erroAoCancelarExclusaoConta = null;
      await fake.cancelarExclusaoConta();
      expect(fake.obterPerfil().estaEmCarenciaExclusao, isFalse);
      expect(fake.totalExclusoesCanceladas, 1);

      await fake.sincronizarIdiomaPreferido('es');
      expect(fake.idiomasSincronizados, equals(['es']));
    });

    test('simula onboarding de 1º login sem perfil remoto para OTP (em branco) e OAuth (pré-preenchido)', () async {
      final fake = ServicoAutenticacaoFake(
        repositorio: repositorio,
        simularPrimeiroLoginSemPerfil: true,
        nomeSugeridoOAuth: 'Tonico Rocha',
        fotoSugeridaOAuth: 'https://lh3.googleusercontent.com/tonico.jpg',
      );

      final otpNovo = await fake.verificarCodigoOtpEmail(
        email: 'tonico@aresta.com',
        codigo: '123456',
      );
      expect(otpNovo.estaAutenticado, isTrue);
      expect(otpNovo.autorNomePublico, isEmpty);
      expect(otpNovo.perfilRemotoConfirmado, isFalse);
      expect(otpNovo.precisaCompletarPerfil, isTrue);

      await fake.encerrarSessao();
      final googleNovo = await fake.entrarComGoogle();
      expect(googleNovo.autorNomePublico, equals('Tonico Rocha'));
      expect(
        googleNovo.fotoUrl,
        equals('https://lh3.googleusercontent.com/tonico.jpg'),
      );
      expect(googleNovo.perfilRemotoConfirmado, isFalse);
      expect(googleNovo.precisaCompletarPerfil, isTrue);

      final concluido = await fake.atualizarPerfilRemoto(novoNome: 'Tonico');
      expect(concluido.autorNomePublico, equals('Tonico'));
      expect(concluido.perfilRemotoConfirmado, isTrue);
      expect(concluido.precisaCompletarPerfil, isFalse);
    });

    test('permite simular cancelamento voluntário e exceções determinísticas em cada operação', () async {
      final fake = ServicoAutenticacaoFake(
        repositorio: repositorio,
        cancelarProximoLoginSocial: true,
        erroAoSolicitarOtp: Exception('Sem conexão com a internet'),
        erroAoVerificarOtp: const ExcecaoAutenticacao(
          'Falha interna',
          codigoStatusHttp: 500,
          ehErroUsuario: false,
        ),
      );

      await expectLater(
        () => fake.solicitarCodigoOtpEmail(email: 'a@b.com'),
        throwsException,
      );
      await expectLater(
        () => fake.verificarCodigoOtpEmail(email: 'a@b.com', codigo: '123456'),
        throwsA(isA<ExcecaoAutenticacao>()),
      );
      await expectLater(
        fake.entrarComGoogle,
        throwsA(isA<ExcecaoAutenticacaoCancelada>()),
      );
      await expectLater(
        fake.entrarComApple,
        throwsA(isA<ExcecaoAutenticacaoCancelada>()),
      );

      fake.cancelarProximoLoginSocial = false;
      fake.erroNoLoginSocial = StateError('Erro inesperado');
      await expectLater(fake.entrarComGoogle, throwsStateError);
      await expectLater(fake.entrarComApple, throwsStateError);
    });

    test('permite configurar cancelamento único silencioso sem bloquear tentativas seguintes', () async {
      final fake = ServicoAutenticacaoFake(
        repositorio: repositorio,
        cancelarProximoLoginSocial: true,
        cancelarApenasUmaVez: true,
      );

      await expectLater(
        fake.entrarComGoogle,
        throwsA(isA<ExcecaoAutenticacaoCancelada>()),
      );
      expect(fake.estaAutenticado, isFalse);

      final perfil = await fake.entrarComGoogle();
      expect(perfil.estaAutenticado, isTrue);
    });
  });
}
