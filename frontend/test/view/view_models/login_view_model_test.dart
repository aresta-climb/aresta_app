// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/origem_foto_perfil.dart';
import 'package:frontend/services/autenticacao/autenticador_nativo.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/view/view_models/login_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/autenticador_nativo_fake.dart';
import '../../fakes/backend_auth_http_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/seletor_foto_perfil_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RepositorioCadernetaLocal repositorio;
  late ServicoAutenticacaoLocal servicoAuth;
  late BackendAuthHttpFake backend;
  late AutenticadorNativoFake autenticadorNativo;
  late AppLoggerFake mockLogger;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final auth = await criarAutenticacaoRealTeste(
      instalarComoInstanciaGlobal: true,
    );
    repositorio = auth.repositorio;
    servicoAuth = auth.servico;
    backend = auth.backend;
    autenticadorNativo = auth.autenticadorNativo;

    mockLogger = AppLoggerFake();
    AppLogger.instance = mockLogger;
  });

  tearDown(() {
    ServicoAutenticacaoLocal.redefinirParaTestes();
    AppLogger.resetForTesting();
  });

  group('LoginViewModel (Sem Senha / OTP 6 dígitos)', () {
    test('executa fluxo de Magic Code em 2 etapas, limpa avisos ao editar, permite alterar e-mail e autentica com sucesso', () async {
      var autenticado = 0;
      final vm = LoginViewModel(
        aoAutenticarComSucesso: () => autenticado++,
      );

      expect(vm.aguardandoCodigoOtp, isFalse);
      expect(vm.carregando, isFalse);
      expect(vm.mensagemErro, isNull);
      expect(vm.tituloCabecalho, equals('Entrar na sua conta'));
      expect(vm.subtituloCabecalho, contains('sem senha'));

      // 1. E-mail inválido gera mensagem amigável sem enviar erro ao Sentry
      vm.definirEmail('email-invalido');
      expect(await vm.solicitarCodigoEmail(), isFalse);
      expect(vm.mensagemErro, equals('Informe um endereço de e-mail válido.'));
      expect(mockLogger.recordedErrors, isEmpty);

      // Editar o e-mail limpa o erro automaticamente
      vm.definirEmail('escalador@aresta.com');
      expect(vm.mensagemErro, isNull);

      // 2. Solicitar OTP avança para a etapa de código de 6 dígitos
      expect(await vm.solicitarCodigoEmail(), isTrue);
      expect(vm.aguardandoCodigoOtp, isTrue);
      expect(vm.mensagemInfoOtp, contains('escalador@aresta.com'));
      expect(autenticado, equals(0));

      // 3. Código incorreto exibe erro amigável sem alertar Sentry e limpa ao digitar
      vm.definirCodigoOtp('000000');
      expect(await vm.confirmarCodigoEmail(), isFalse);
      expect(
        vm.mensagemErro,
        equals('O código de acesso expirou ou é inválido.'),
      );
      expect(mockLogger.recordedErrors, isEmpty);

      vm.definirCodigoOtp('123456');
      expect(vm.mensagemErro, isNull);

      // 4. Alterar e-mail retorna à etapa 1 limpando código e mensagens
      vm.alterarEmailOtp();
      expect(vm.aguardandoCodigoOtp, isFalse);
      expect(vm.codigoOtp, isEmpty);
      expect(vm.mensagemInfoOtp, isNull);

      // 5. Reenvia código e confirma 6 dígitos -> autentica com sucesso
      expect(await vm.solicitarCodigoEmail(), isTrue);
      vm.definirCodigoOtp('123456');
      expect(await vm.confirmarCodigoEmail(), isTrue);
      expect(autenticado, equals(1));
      expect(servicoAuth.estaAutenticado, isTrue);
      expect(vm.aguardandoCodigoOtp, isFalse);

      vm.dispose();
    });

    test('aplica janela deslizante de 6 envios de código OTP por 60 segundos com contagem regressiva', () {
      fakeAsync((async) {
        var agora = DateTime.utc(2026, 11, 19, 12, 0, 0);
        final vm = LoginViewModel(
          servicoAutenticacao: servicoAuth,
          obterAgora: () => agora,
        );
        vm.definirEmail('janela@aresta.com');

        for (var i = 0; i < 6; i++) {
          expect(vm.podeSolicitarCodigoOtp, isTrue);
          bool? enviado;
          vm.reenviarCodigoEmail().then((v) => enviado = v);
          async.flushMicrotasks();
          expect(enviado, isTrue);
          agora = agora.add(const Duration(seconds: 5));
        }

        // Após 6 envios em 30s, restam 30s até liberar a vaga mais antiga
        expect(vm.segundosRestantesReenvio, equals(30));
        expect(vm.podeSolicitarCodigoOtp, isFalse);

        // Avança 1s no Timer.periodic para validar atualização ao vivo e cancelamento automático ao zerar
        agora = agora.add(const Duration(seconds: 1));
        async.elapse(const Duration(seconds: 1));
        expect(vm.segundosRestantesReenvio, equals(29));

        // Tentativa durante o bloqueio informa contagem regressiva sem acionar rede nem Sentry
        bool? bloqueado;
        vm.reenviarCodigoEmail().then((v) => bloqueado = v);
        async.flushMicrotasks();
        expect(bloqueado, isFalse);
        expect(vm.mensagemErro, contains('29s'));
        expect(backend.totalEnviosOtp, equals(6));
        expect(mockLogger.recordedErrors, isEmpty);

        // Avança o relógio além de 60s da primeira solicitação -> timer encerra e libera novo envio
        agora = agora.add(const Duration(seconds: 30));
        async.elapse(const Duration(seconds: 1));
        expect(vm.segundosRestantesReenvio, equals(0));
        expect(vm.podeSolicitarCodigoOtp, isTrue);

        bool? reenviadoAposJanela;
        vm.reenviarCodigoEmail().then((v) => reenviadoAposJanela = v);
        async.flushMicrotasks();
        expect(reenviadoAposJanela, isTrue);
        expect(backend.totalEnviosOtp, equals(7));

        vm.dispose();
      });
    });

    test('trata ExcecaoAutenticacaoCancelada silenciosamente e diferencia offline (logAviso) de erro real (logError)', () async {
      var abriuConfiguracoes = 0;
      final vm = LoginViewModel(
        servicoAutenticacao: servicoAuth,
        aoAbrirConfiguracoes: () => abriuConfiguracoes++,
      );
      final geradorGooglePadrao = autenticadorNativo.geradorGoogle;
      final geradorApplePadrao = autenticadorNativo.geradorApple;

      // 1. Cancelamento voluntário no Google/Apple: sem mensagemErro e sem logError
      autenticadorNativo.geradorGoogle = (_) =>
          const CredencialNativaOAuth(cancelado: true);
      autenticadorNativo.geradorApple = (_) =>
          const CredencialNativaOAuth(cancelado: true);
      expect(await vm.entrarComGoogle(), isFalse);
      expect(vm.mensagemErro, isNull);
      expect(mockLogger.recordedErrors, isEmpty);

      expect(await vm.entrarComApple(), isFalse);
      expect(vm.mensagemErro, isNull);
      expect(mockLogger.recordedErrors, isEmpty);

      // 2. Queda de conexão (SocketException): mensagem offline amigável + logAviso
      autenticadorNativo.geradorGoogle = geradorGooglePadrao;
      autenticadorNativo.geradorApple = geradorApplePadrao;
      backend.erroNoLoginSocial = const SocketException('Failed host lookup');
      expect(await vm.entrarComGoogle(), isFalse);
      expect(vm.mensagemErro, contains('Sem conexão com a internet'));
      expect(mockLogger.recordedWarnings, isNotEmpty);
      expect(mockLogger.recordedErrors, isEmpty);

      // 3. ExcecaoAutenticacao operacional (ex.: HTTP 400 provider_disabled): registra logError com StackTrace
      backend.erroNoLoginSocial = const ExcecaoAutenticacao(
        'provider_disabled',
        codigoStatusHttp: 400,
        codigoErroServidor: 'provider_disabled',
        ehErroUsuario: false,
      );
      expect(await vm.entrarComApple(), isFalse);
      expect(
        vm.mensagemErro,
        equals('Provedor de autenticação não está habilitado no servidor.'),
      );
      expect(mockLogger.recordedErrors.length, equals(1));
      expect(mockLogger.recordedErrors.single['stackTrace'], isNotNull);

      // 4. ExcecaoAutenticacao com status HTTP transitório 503: registra logAviso sem abrir erro no Sentry
      mockLogger.recordedWarnings.clear();
      backend.erroNoLoginSocial = const ExcecaoAutenticacao(
        'Serviço temporariamente indisponível.',
        codigoStatusHttp: 503,
        ehErroUsuario: false,
      );
      expect(await vm.entrarComGoogle(), isFalse);
      expect(mockLogger.recordedWarnings, isNotEmpty);
      expect(mockLogger.recordedErrors.length, equals(1));

      // 4b. Dispositivo Android sem conta Google cadastrada (semCredencialDispositivo: true): logAviso sem poluir Sentry
      mockLogger.recordedWarnings.clear();
      backend.erroNoLoginSocial = null;
      autenticadorNativo.geradorGoogle = (_) => const CredencialNativaOAuth(
        semCredencialDispositivo: true,
        erroNativo: 'No credentials available',
      );
      expect(await vm.entrarComGoogle(), isFalse);
      expect(
        vm.mensagemErro,
        contains('Google'),
      );
      expect(mockLogger.recordedWarnings, isNotEmpty);
      expect(mockLogger.recordedErrors.length, equals(1));

      // 5. Exceção inesperada genérica: registra logError com StackTrace e exibe mensagem genérica
      autenticadorNativo.geradorGoogle = (_) =>
          throw StateError('Falha inesperada');
      expect(await vm.entrarComGoogle(), isFalse);
      expect(
        vm.mensagemErro,
        equals('Não foi possível entrar com o Google. Tente novamente.'),
      );
      expect(mockLogger.recordedErrors.length, equals(2));

      vm.abrirConfiguracoes();
      expect(abriuConfiguracoes, equals(1));
      expect(vm.mensagemErro, isNull);

      vm.dispose();
    });

    test('não lança FlutterError quando entrarComApple conclui após dispose do LoginViewModel (Fixes ARESTA-APP-G)', () async {
      final liberador = Completer<void>();
      final authLento = await criarAutenticacaoRealTeste(
        repositorio: repositorio,
        backend: BackendAuthHttpFake()..bloqueadorLoginSocial = liberador,
      );
      final vm = LoginViewModel(servicoAutenticacao: authLento.servico);
      var notificacoes = 0;
      vm.addListener(() => notificacoes++);

      final futuroApple = vm.entrarComApple();
      expect(notificacoes, equals(1));

      // Descarta o ViewModel enquanto o modal nativo da Apple ainda está aberto
      vm.dispose();

      // Conclui a operação assíncrona após o dispose -> NÃO deve chamar notifyListeners()
      liberador.complete();
      await expectLater(futuroApple, completes);
      expect(notificacoes, equals(1));
    });

    test('aceita códigos OTP de 6 a 8 dígitos, aplica cooldown mínimo anti-duplo-toque de 3s e sincroniza rate-limit do servidor', () {
      expect(ServicoAutenticacaoLocal.validarFormatoCodigoOtp('123456'), equals('123456'));
      expect(ServicoAutenticacaoLocal.validarFormatoCodigoOtp('1234567'), equals('1234567'));
      expect(ServicoAutenticacaoLocal.validarFormatoCodigoOtp(' 1234 5678 '), equals('12345678'));
      expect(
        () => ServicoAutenticacaoLocal.validarFormatoCodigoOtp('12345'),
        throwsA(isA<ExcecaoAutenticacao>()),
      );
      expect(
        () => ServicoAutenticacaoLocal.validarFormatoCodigoOtp('123456789'),
        throwsA(isA<ExcecaoAutenticacao>()),
      );

      fakeAsync((async) {
        var agora = DateTime.utc(2026, 12, 9, 12, 0, 0);
        backend.codigoOtpEsperado = '12345678';
        final vm = LoginViewModel(
          servicoAutenticacao: servicoAuth,
          obterAgora: () => agora,
        );
        vm.definirEmail('otp8@aresta.com');

        bool? enviado1;
        vm.solicitarCodigoEmail().then((v) => enviado1 = v);
        async.flushMicrotasks();
        expect(enviado1, isTrue);

        // Cooldown mínimo anti-duplo-toque de 3s ativo imediatamente após o envio
        expect(vm.segundosRestantesReenvio, equals(3));
        expect(vm.podeSolicitarCodigoOtp, isFalse);

        agora = agora.add(const Duration(seconds: 3));
        async.elapse(const Duration(seconds: 3));
        expect(vm.segundosRestantesReenvio, equals(0));
        expect(vm.podeSolicitarCodigoOtp, isTrue);

        // Quando o servidor responde rate-limit com segundosCooldownServidor, sincroniza o contador
        backend.erroAoSolicitarOtp = const ExcecaoAutenticacao(
          'Por motivos de segurança, você só pode solicitar um novo código após 42 segundos.',
          codigoStatusHttp: 429,
          ehErroUsuario: true,
          segundosCooldownServidor: 42,
        );
        bool? bloqueadoSrv;
        vm.reenviarCodigoEmail().then((v) => bloqueadoSrv = v);
        async.flushMicrotasks();
        expect(bloqueadoSrv, isFalse);
        expect(vm.segundosRestantesReenvio, equals(42));
        expect(vm.mensagemErro, contains('42'));

        // A cada segundo, o texto do banner de erro faz contagem regressiva junto com o botão
        agora = agora.add(const Duration(seconds: 5));
        async.elapse(const Duration(seconds: 5));
        expect(vm.segundosRestantesReenvio, equals(37));
        expect(vm.mensagemErro, contains('37'));

        // Ao zerar a contagem do servidor, o banner de erro de cooldown desaparece automaticamente
        agora = agora.add(const Duration(seconds: 37));
        async.elapse(const Duration(seconds: 37));
        expect(vm.segundosRestantesReenvio, equals(0));
        expect(vm.mensagemErro, isNull);

        backend.erroAoSolicitarOtp = null;
        vm.definirCodigoOtp('12345678');
        bool? confirmado8;
        vm.confirmarCodigoEmail().then((v) => confirmado8 = v);
        async.flushMicrotasks();
        expect(confirmado8, isTrue);
        expect(vm.obterPerfilSugerido().autorIdPublico, isNotEmpty);

        vm.dispose();
      });
    });

    test('capturarImagemFotoOnboarding e converterFotoRecortadaParaDataUri delegam ao SeletorFotoPerfil injetado', () async {
      final seletorFake = SeletorFotoPerfilFake(
        dataUriRetorno: 'data:image/webp;base64,UklGRg==',
      );
      final vmFoto = LoginViewModel(
        servicoAutenticacao: servicoAuth,
        seletorFotoPerfil: seletorFake,
      );
      final bytes = await vmFoto.capturarImagemFotoOnboarding(
        OrigemFotoPerfil.camera,
      );
      expect(bytes, equals(SeletorFotoPerfilFake.webpMinimoValido));
      expect(seletorFake.ultimaOrigem, OrigemFotoPerfil.camera);
      expect(
        await vmFoto.converterFotoRecortadaParaDataUri(bytes!),
        equals('data:image/webp;base64,UklGRg=='),
      );
      vmFoto.dispose();
    });

    test('abrirCroquisOffline limpa erro pendente e aciona callback aoAbrirCroquisOffline', () async {
      var abriuCroquis = false;
      final vmCroquis = LoginViewModel(
        servicoAutenticacao: servicoAuth,
        aoAbrirCroquisOffline: () => abriuCroquis = true,
      );
      vmCroquis.definirEmail('invalido');
      await vmCroquis.solicitarCodigoEmail();
      expect(vmCroquis.mensagemErro, isNotNull);

      vmCroquis.abrirCroquisOffline();
      expect(vmCroquis.mensagemErro, isNull);
      expect(abriuCroquis, isTrue);
      vmCroquis.dispose();
    });

    test(
      'bloqueia login Google e Apple sem abrir Credential Manager quando dispositivo está offline e trata erro [28404] sem enviar ao Sentry',
      () async {
        final geradorGoogleOriginal = autenticadorNativo.geradorGoogle;
        var invocouGoogle = 0;
        var invocouApple = 0;
        autenticadorNativo.geradorGoogle = (_) {
          invocouGoogle++;
          return const CredencialNativaOAuth(idToken: 'id-ok');
        };
        autenticadorNativo.geradorApple = (_) {
          invocouApple++;
          return const CredencialNativaOAuth(idToken: 'id-ok');
        };

        final vmOffline = LoginViewModel(
          servicoAutenticacao: servicoAuth,
          consultarConectividade: () async => const [ConnectivityResult.none],
        );

        expect(await vmOffline.entrarComGoogle(), isFalse);
        expect(invocouGoogle, equals(0));
        expect(vmOffline.mensagemErro, contains('Sem conexão com a internet'));
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isNotEmpty);

        mockLogger.recordedWarnings.clear();
        expect(await vmOffline.entrarComApple(), isFalse);
        expect(invocouApple, equals(0));
        expect(vmOffline.mensagemErro, contains('Sem conexão com a internet'));
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isNotEmpty);
        vmOffline.dispose();

        // Se a rede cair após abrir o modal nativo (Google Password Manager [28404]),
        // trata como sem conexão + logAviso sem poluir o Sentry
        mockLogger.recordedWarnings.clear();
        autenticadorNativo.geradorGoogle = (_) => const CredencialNativaOAuth(
          erroNativo:
              'Google Password Manager: [28404] Failed to retrieve an ID token',
        );
        final vmOnlineComQueda = LoginViewModel(
          servicoAutenticacao: servicoAuth,
          consultarConectividade: () async => const [ConnectivityResult.wifi],
        );
        expect(await vmOnlineComQueda.entrarComGoogle(), isFalse);
        expect(
          vmOnlineComQueda.mensagemErro,
          contains('Sem conexão com a internet'),
        );
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isNotEmpty);
        vmOnlineComQueda.dispose();

        // Se o plugin de conectividade lançar erro, registra aviso e prossegue com o fluxo normal
        mockLogger.recordedWarnings.clear();
        autenticadorNativo.geradorGoogle = geradorGoogleOriginal;
        final vmErroConectividade = LoginViewModel(
          servicoAutenticacao: servicoAuth,
          consultarConectividade: () async =>
              throw StateError('plugin indisponivel'),
        );
        expect(await vmErroConectividade.entrarComGoogle(), isTrue);
        expect(mockLogger.recordedWarnings, isNotEmpty);
        vmErroConectividade.dispose();
      },
    );
  });
}
