// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pbenum.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/registro_cadena_view_model.dart';
import 'package:frontend/widgets/caderneta/modal_registro_cadena.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/canal_avaliacao_loja_fake.dart';
import '../../fakes/cliente_cadenas_supabase_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/telemetria_service_fake.dart';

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

  tearDown(() {
    RepositorioCadernetaLocal.instancia = null;
  });

  Widget criarWidgetDeTeste({
    required String escaladaUid,
    required String nomeEscalada,
    TipoEscalada tipoEscaladaPadrao = TipoEscalada.guiado,
    void Function(Cadena)? onSalvo,
  }) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: Scaffold(
        body: ModalRegistroCadena(
          construtorViewModel: () => RegistroCadenaViewModel(
            escaladaUid: escaladaUid,
            nomeEscalada: nomeEscalada,
            tipoEscaladaPadrao: tipoEscaladaPadrao,
            repositorio: repositorio,
          ),
          onSalvo: onSalvo,
        ),
      ),
    );
  }

  group('ModalRegistroCadena', () {
    testWidgets(
      'renderiza título, chips de estilo esportivo e botões principais',
      (tester) async {
        await tester.pumpWidget(
          criarWidgetDeTeste(
            escaladaUid: 'via-test-1234',
            nomeEscalada: 'Via do Macaco',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Registrar Ascensão'), findsOneWidget);
        expect(find.text('Via do Macaco'), findsOneWidget);

        // Chips de estilo esportivo
        expect(find.text('À Vista'), findsOneWidget);
        expect(find.text('Flash'), findsOneWidget);
        expect(find.text('Trabalhado'), findsOneWidget);
        expect(find.text('Tentativa'), findsOneWidget);

        // Botão de salvar
        expect(find.text('Salvar na Caderneta'), findsOneWidget);
      },
    );

    testWidgets(
      'permite selecionar estilo e ajustar quantidade de tentativas',
      (tester) async {
        await tester.pumpWidget(
          criarWidgetDeTeste(
            escaladaUid: 'via-test-1234',
            nomeEscalada: 'Via do Macaco',
          ),
        );
        await tester.pumpAndSettle();

        // Seleciona Flash
        await tester.tap(find.text('Flash'));
        await tester.pumpAndSettle();

        // Contador de tentativas inicial é 1
        expect(find.text('1'), findsOneWidget);

        // Toca em incrementar (+)
        final botaoMais = find.byKey(const Key('btn_incrementar_tentativas'));
        await tester.tap(botaoMais);
        await tester.pumpAndSettle();
        expect(find.text('2'), findsOneWidget);

        // Toca em decrementar (-)
        final botaoMenos = find.byKey(const Key('btn_decrementar_tentativas'));
        await tester.tap(botaoMenos);
        await tester.pumpAndSettle();
        expect(find.text('1'), findsOneWidget);

        // Tenta decrementar abaixo de 1 (deve permanecer 1)
        await tester.tap(botaoMenos);
        await tester.pumpAndSettle();
        expect(find.text('1'), findsOneWidget);
      },
    );

    testWidgets(
      'exibe contador de 200 caracteres para notas privadas e restringe texto',
      (tester) async {
        await tester.pumpWidget(
          criarWidgetDeTeste(
            escaladaUid: 'via-test-1234',
            nomeEscalada: 'Via do Macaco',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('0/200'), findsOneWidget);

        final campoNotas = find.byKey(const Key('campo_notas_privadas'));
        await tester.enterText(campoNotas, 'Agarras de reglete no crux');
        await tester.pumpAndSettle();

        expect(find.text('26/200'), findsOneWidget);

        // Digita exatamente 200 caracteres para atingir o limite visual
        final texto200 = 'A' * 200;
        await tester.enterText(campoNotas, texto200);
        await tester.pumpAndSettle();

        expect(find.text('200/200'), findsOneWidget);
      },
    );

    testWidgets('salva a ascensão na caderneta e executa o callback onSalvo', (
      tester,
    ) async {
      Cadena? cadenaSalva;

      await tester.pumpWidget(
        criarWidgetDeTeste(
          escaladaUid: 'via-salvar-uid',
          nomeEscalada: 'Paredão dos Sonhos',
          onSalvo: (c) {
            cadenaSalva = c;
          },
        ),
      );
      await tester.pumpAndSettle();

      // Seleciona À Vista
      await tester.tap(find.text('À Vista'));
      await tester.pumpAndSettle();

      final campoNotas = find.byKey(const Key('campo_notas_privadas'));
      await tester.enterText(campoNotas, 'Sem quedas na primeira entrada');
      await tester.pumpAndSettle();

      // Toca em salvar
      await tester.tap(find.text('Salvar na Caderneta'));
      await tester.pumpAndSettle();

      expect(cadenaSalva, isNotNull);
      expect(cadenaSalva!.escaladaUid, 'via-salvar-uid');
      expect(cadenaSalva!.tipoAscensao, TipoAscensao.aVista);
      expect(cadenaSalva!.notasPrivadas, 'Sem quedas na primeira entrada');

      // Verifica se está no repositório
      expect(repositorio.cadenasNotifier.value.length, 1);
      expect(repositorio.cadenasNotifier.value.first.id, cadenaSalva!.id);
    });

    testWidgets(
      'exibirModalRegistroCadena abre o modal como bottom sheet e seleciona data',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: const [AppColors.dark],
            ),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => exibirModalRegistroCadena(
                    ctx,
                    escaladaUid: 'via-bottom-sheet',
                    nomeEscalada: 'Fenda da Ilusão',
                  ),
                  child: const Text('Abrir Modal'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Abrir Modal'));
        await tester.pumpAndSettle();

        expect(find.text('Registrar Ascensão'), findsOneWidget);
        expect(find.text('Fenda da Ilusão'), findsOneWidget);

        // Abre date picker
        await tester.tap(find.byKey(const Key('btn_selecionar_data')));
        await tester.pumpAndSettle();

        // Confirma data de hoje no dialog
        expect(find.byType(DatePickerDialog), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        // Salva
        await tester.tap(find.text('Salvar na Caderneta'));
        await tester.pumpAndSettle();

        expect(find.text('Registrar Ascensão'), findsNothing);
        expect(repositorio.cadenasNotifier.value.length, 1);
        expect(
          repositorio.cadenasNotifier.value.first.escaladaUid,
          'via-bottom-sheet',
        );
      },
    );

    testWidgets(
      'renderiza e interage perfeitamente com RegistroCadenaViewModel injetado externamente',
      (tester) async {
        final vm = RegistroCadenaViewModel(
          escaladaUid: 'via-injetada-456',
          nomeEscalada: 'Fissura dos Sonhos',
          tipoAscensaoPadrao: TipoAscensao.aVista,
          tentativasIniciais: 2,
          repositorio: repositorio,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: const [AppColors.dark],
            ),
            home: Scaffold(body: ModalRegistroCadena(viewModel: vm)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Registrar Ascensão'), findsOneWidget);
        expect(find.text('Fissura dos Sonhos'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);

        // Decrementa tentativas
        await tester.tap(find.byKey(const Key('btn_decrementar_tentativas')));
        await tester.pumpAndSettle();
        expect(vm.tentativas, 1);
        expect(find.text('1'), findsOneWidget);

        // Salva
        await tester.tap(find.text('Salvar na Caderneta'));
        await tester.pumpAndSettle();

        expect(repositorio.cadenasNotifier.value.length, 1);
        expect(
          repositorio.cadenasNotifier.value.first.escaladaUid,
          'via-injetada-456',
        );
      },
    );

    testWidgets(
      'não causa overflow em tela ultracompacta (320x568) com escala de fonte aumentada (1.5x)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: const [AppColors.dark],
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.5),
              ),
              child: child!,
            ),
            home: const Scaffold(
              body: ModalRegistroCadena(
                escaladaUid: 'via-compacta-overflow',
                nomeEscalada: 'Fissura Extrema do Crepúsculo dos Deuses',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Registrar Ascensão'), findsOneWidget);
        expect(find.text('Tentativas / Pegas'), findsOneWidget);
        expect(find.text('Data da Ascensão'), findsOneWidget);
        expect(find.text('Notas Privadas (Crux / Métodos)'), findsOneWidget);
      },
    );

    testWidgets(
      'renderiza modo de edição com título e botão específicos e atualiza registro existente',
      (tester) async {
        final original = Cadena(
          id: 'cadena-edit-99',
          escaladaUid: 'via-edit-99',
          dataAscensao: DateTime(2026, 7, 15),
          tipoAscensao: TipoAscensao.tentativa,
          tipoEscalada: TipoEscalada.guiado,
          tentativas: 2,
          notasPrivadas: 'Queda no crux',
        );
        await repositorio.salvarCadena(original);

        final vm = RegistroCadenaViewModel.paraEdicao(
          cadena: original,
          nomeEscalada: 'Aresta Solar',
          repositorio: repositorio,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: const [AppColors.dark],
            ),
            home: Scaffold(body: ModalRegistroCadena(viewModel: vm)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Editar Ascensão'), findsOneWidget);
        expect(find.text('Aresta Solar'), findsOneWidget);
        expect(find.text('Salvar Alterações'), findsOneWidget);
        expect(find.text('Queda no crux'), findsOneWidget);

        await tester.tap(find.text('Trabalhado'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Salvar Alterações'));
        await tester.pumpAndSettle();

        expect(repositorio.cadenasNotifier.value.length, 1);
        final atualizada = repositorio.cadenasNotifier.value.first;
        expect(atualizada.id, 'cadena-edit-99');
        expect(atualizada.tipoAscensao, TipoAscensao.trabalhado);
      },
    );

    testWidgets(
      'permite votar no grau (+1) e enviar dica pública unificada ao salvar cadena autenticado',
      (tester) async {
        final interacoesFake = (await criarInteracoesViaRealTeste(
          repositorioCaderneta: repositorio,
        )).repositorio;
        await repositorio.salvarPerfil(
          PerfilEscalador(
            autorIdPublico: 'c3Lk9P1x4Vw8Mn',
            autorNomePublico: 'Mariana Silva',
            userId: 'uuid-mariana',
            accessToken: 'jwt-mariana',
          ),
        );

        final vm = RegistroCadenaViewModel(
          escaladaUid: 'x8siJek3FiG3aB',
          nomeEscalada: 'Via Deslize',
          picoId: 'pedra_rachada',
          grauSugerido: GrauVia_GrauVia.BR_7A.value,
          codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
          exibirContribuicaoPublica: true,
          repositorio: repositorio,
          repositorioInteracoes: interacoesFake,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(body: ModalRegistroCadena(viewModel: vm)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('CONTRIBUIÇÃO PÚBLICA'), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('chip_delta_grau_1')));
        await tester.tap(find.byKey(const Key('chip_delta_grau_1')));
        await tester.pumpAndSettle();

        final campoPublico = find.byKey(
          const Key('campo_comentario_publico_cadena'),
        );
        await tester.ensureVisible(campoPublico);
        await tester.enterText(campoPublico, 'Crux mais técnico que parece.');
        await tester.pumpAndSettle();

        final btnSalvar = find.byKey(const Key('btn_salvar_cadena'));
        await tester.ensureVisible(btnSalvar);
        await tester.tap(btnSalvar);
        await tester.pumpAndSettle();

        expect(
          repositorio.cadenasNotifier.value.single.grauSugerido,
          GrauVia_GrauVia.BR_7B.value,
        );
        final dados = interacoesFake.obterDadosEscalada('x8siJek3FiG3aB');
        expect(dados.consensoGrau.grauSugerido, '7b');
        expect(dados.comentarios.single.texto, 'Crux mais técnico que parece.');
      },
    );

    testWidgets(
      'ao selecionar Tentativa no modal, oculta chips de percepção de grau e salva sem computar voto comunitário',
      (tester) async {
        final interacoesFake = (await criarInteracoesViaRealTeste(
          repositorioCaderneta: repositorio,
        )).repositorio;
        await repositorio.salvarPerfil(
          PerfilEscalador(
            autorIdPublico: 'c3Lk9P1x4Vw8Mn',
            autorNomePublico: 'Mariana Silva',
            userId: 'uuid-mariana',
            accessToken: 'jwt-mariana',
          ),
        );

        final vm = RegistroCadenaViewModel(
          escaladaUid: 'viaTentModal01',
          nomeEscalada: 'Via Limite',
          codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
          exibirContribuicaoPublica: true,
          repositorio: repositorio,
          repositorioInteracoes: interacoesFake,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(body: ModalRegistroCadena(viewModel: vm)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('chip_delta_grau_0')), findsOneWidget);

        await tester.tap(find.text('Tentativa'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('chip_delta_grau_0')), findsNothing);
        expect(
          find.byKey(const Key('aviso_voto_somente_cadena')),
          findsOneWidget,
        );

        final btnSalvar = find.byKey(const Key('btn_salvar_cadena'));
        await tester.ensureVisible(btnSalvar);
        await tester.tap(btnSalvar);
        await tester.pumpAndSettle();

        expect(
          interacoesFake.obterDadosEscalada('viaTentModal01').consensoGrau.totalVotos,
          0,
        );
      },
    );

    testWidgets(
      'mantém cabeçalho fixo fora do scroll com botão fechar >= 48x48 e recolhe teclado ao tocar fora preservando rascunho no iOS',
      (tester) async {
        final interacoesFake = (await criarInteracoesViaRealTeste(
          repositorioCaderneta: repositorio,
        )).repositorio;
        await repositorio.salvarPerfil(
          PerfilEscalador(
            autorIdPublico: 'c3Lk9P1x4Vw8Mn',
            autorNomePublico: 'Mariana Silva',
            userId: 'uuid-mariana',
            accessToken: 'jwt-mariana',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => exibirModalRegistroCadena(
                    ctx,
                    construtorViewModel: () => RegistroCadenaViewModel(
                      escaladaUid: 'viaIosFechar01',
                      nomeEscalada: 'Via da Saída iOS',
                      codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
                      exibirContribuicaoPublica: true,
                      repositorio: repositorio,
                      repositorioInteracoes: interacoesFake,
                    ),
                  ),
                  child: const Text('Abrir Modal iOS'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Modal iOS'));
        await tester.pumpAndSettle();

        final btnFechar = find.byKey(
          const Key('btn_fechar_modal_registro_cadena'),
        );
        expect(btnFechar, findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: btnFechar,
          ),
          findsNothing,
        );
        final tam = tester.getSize(btnFechar);
        expect(tam.width, greaterThanOrEqualTo(48.0));
        expect(tam.height, greaterThanOrEqualTo(48.0));

        final campoComentario = find.byKey(
          const Key('campo_comentario_publico_cadena'),
        );
        await tester.tap(campoComentario);
        await tester.enterText(campoComentario, 'Beta rascunho iOS');
        await tester.pump();
        expect(
          tester.widget<EditableText>(
            find.descendant(
              of: campoComentario,
              matching: find.byType(EditableText),
            ),
          ).focusNode.hasFocus,
          isTrue,
        );

        // Toca no cabeçalho fora do TextField: recolhe foco sem apagar texto nem fechar o modal
        await tester.tap(find.text('Via da Saída iOS'));
        await tester.pump();
        expect(
          tester.widget<EditableText>(
            find.descendant(
              of: campoComentario,
              matching: find.byType(EditableText),
            ),
          ).focusNode.hasFocus,
          isFalse,
        );
        expect(
          tester.widget<TextField>(campoComentario).controller?.text,
          'Beta rascunho iOS',
        );

        final campoNotas = find.byKey(const Key('campo_notas_privadas'));
        await tester.ensureVisible(campoNotas);
        await tester.pumpAndSettle();
        await tester.tap(campoNotas);
        await tester.enterText(campoNotas, 'Nota privada iOS');
        await tester.pump();
        await tester.tap(find.text('Via da Saída iOS'));
        await tester.pump();
        expect(
          tester.widget<EditableText>(
            find.descendant(
              of: campoNotas,
              matching: find.byType(EditableText),
            ),
          ).focusNode.hasFocus,
          isFalse,
        );
        expect(
          tester.widget<TextField>(campoNotas).controller?.text,
          'Nota privada iOS',
        );

        // Toca no botão explícito de fechar sem salvar ascensão
        await tester.tap(btnFechar);
        await tester.pumpAndSettle();
        expect(find.byType(ModalRegistroCadena), findsNothing);
        expect(repositorio.obterMelhorAscensao('viaIosFechar01'), isNull);
      },
    );

    testWidgets(
      'abre o seletor de data sem falhar ao editar ascensão com data anterior a 1980',
      (tester) async {
        final antiga = Cadena(
          id: 'cadena-data-antiga-1970',
          escaladaUid: 'via-data-antiga',
          dataAscensao: DateTime.utc(1970, 1, 1),
          tipoAscensao: TipoAscensao.tentativa,
          tipoEscalada: TipoEscalada.solo,
          tentativas: 1,
        );
        await repositorio.salvarCadena(antiga);

        final vm = RegistroCadenaViewModel.paraEdicao(
          cadena: antiga,
          nomeEscalada: 'Via Clássica Antiga',
          repositorio: repositorio,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: const [AppColors.dark],
            ),
            home: Scaffold(body: ModalRegistroCadena(viewModel: vm)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_selecionar_data')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(DatePickerDialog), findsOneWidget);

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(vm.dataAscensao.year, 1970);
        expect(vm.dataAscensao.month, 1);
        expect(vm.dataAscensao.day, 1);
      },
    );

    testWidgets(
      'abre o seletor de data sem falhar ao editar ascensão com data futura',
      (tester) async {
        final futura = Cadena(
          id: 'cadena-data-futura-2099',
          escaladaUid: 'via-data-futura',
          dataAscensao: DateTime.utc(2099, 12, 31),
          tipoAscensao: TipoAscensao.flash,
          tipoEscalada: TipoEscalada.boulder,
          tentativas: 1,
        );
        await repositorio.salvarCadena(futura);

        final vm = RegistroCadenaViewModel.paraEdicao(
          cadena: futura,
          nomeEscalada: 'Via do Futuro',
          repositorio: repositorio,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: const [AppColors.dark],
            ),
            home: Scaffold(body: ModalRegistroCadena(viewModel: vm)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_selecionar_data')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(DatePickerDialog), findsOneWidget);

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(vm.dataAscensao.year, 2099);
        expect(vm.dataAscensao.month, 12);
        expect(vm.dataAscensao.day, 31);
      },
    );

    testWidgets(
      'dispara avaliação nativa após fechar o modal ao salvar nova cadena concluída e silencia em tentativa ou edição',
      (tester) async {
        var dia = DateTime(2026, 12, 10, 9, 0);
        final armazenamento = ArmazenamentoAvaliacaoLoja(
          relogioLocal: () => dia,
        );
        final canalFake = CanalAvaliacaoLojaFake();
        final rc = criarRemoteConfigRealTeste().servico;
        final orq = OrquestradorAvaliacaoLoja(
          armazenamento: armazenamento,
          remoteConfig: rc,
          telemetria: TelemetriaServiceFake(),
          canal: canalFake,
          verificarOnline: () async => true,
          obterVersaoApp: () async => '0.8.0',
          relogioLocal: () => dia,
          relogioUtc: () => dia.toUtc(),
          ehIosOverride: false,
          emAmbienteTesteOverride: false,
        );
        await orq.registrarDiaUsoApp();
        dia = DateTime(2026, 12, 11, 10, 0);
        await orq.registrarDiaUsoApp();
        // Usuário já elegível (2 cadenas prévias): tentativa ou edição NÃO podem disparar convite
        await orq.registrarNovaCadenaConcluida();
        await orq.registrarNovaCadenaConcluida();

        final cadenaExistente = Cadena.criar(
          escaladaUid: 'via-modal-edit',
          dataAscensao: DateTime(2026, 12, 1),
          tipoAscensao: TipoAscensao.trabalhado,
          tipoEscalada: TipoEscalada.guiado,
          tentativas: 2,
        );
        await repositorio.salvarCadena(cadenaExistente);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => exibirModalRegistroCadena(
                        ctx,
                        construtorViewModel: () => RegistroCadenaViewModel(
                          escaladaUid: 'via-modal-tent',
                          nomeEscalada: 'Via Tentativa Modal',
                          tipoAscensaoPadrao: TipoAscensao.tentativa,
                          repositorio: repositorio,
                          orquestradorAvaliacao: orq,
                        ),
                      ),
                      child: const Text('Abrir Tentativa'),
                    ),
                    ElevatedButton(
                      onPressed: () => exibirModalRegistroCadena(
                        ctx,
                        construtorViewModel: () =>
                            RegistroCadenaViewModel.paraEdicao(
                              cadena: cadenaExistente,
                              nomeEscalada: 'Via Edição Modal',
                              repositorio: repositorio,
                              orquestradorAvaliacao: orq,
                            ),
                      ),
                      child: const Text('Abrir Edição'),
                    ),
                    ElevatedButton(
                      onPressed: () => exibirModalRegistroCadena(
                        ctx,
                        construtorViewModel: () => RegistroCadenaViewModel(
                          escaladaUid: 'via-modal-cad',
                          nomeEscalada: 'Via Cadena Modal',
                          tipoAscensaoPadrao: TipoAscensao.trabalhado,
                          repositorio: repositorio,
                          orquestradorAvaliacao: orq,
                        ),
                      ),
                      child: const Text('Abrir Cadena'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        // Tentativa fecha o modal mas não dispara convite nativo
        await tester.tap(find.text('Abrir Tentativa'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pumpAndSettle();
        expect(find.byType(ModalRegistroCadena), findsNothing);
        expect(canalFake.chamadasSolicitar, 0);

        // Edição de cadena existente fecha o modal mas não dispara convite nativo
        await tester.tap(find.text('Abrir Edição'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pumpAndSettle();
        expect(find.byType(ModalRegistroCadena), findsNothing);
        expect(canalFake.chamadasSolicitar, 0);

        // Nova cadena fecha o modal e dispara avaliação nativa imediatamente após o pop
        await tester.tap(find.text('Abrir Cadena'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pumpAndSettle();
        expect(find.byType(ModalRegistroCadena), findsNothing);
        expect(canalFake.chamadasSolicitar, 1);
      },
    );

    testWidgets(
      'impede reentrância por duplo toque durante salvamento assíncrono e não dispara avaliação se o modal for fechado antes da conclusão',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        var barreiraRede = Completer<void>();
        final clienteCadenas = ClienteCadenasFake()
          ..aoRetornarListagemEmTransito = () => barreiraRede.future;
        final repoOnline = RepositorioCadernetaLocal(
          preferencias: prefs,
          clienteCadenas: clienteCadenas,
        );
        await repoOnline.inicializar();
        await repoOnline.salvarPerfil(
          PerfilEscalador(
            autorIdPublico: 'autModalReent1',
            autorNomePublico: 'Escalador Reentrância',
            userId: 'usr-reent',
            accessToken: 'jwt-reent',
            refreshToken: 'ref-reent',
            perfilRemotoConfirmado: true,
          ),
        );

        var dia = DateTime(2026, 12, 10, 9, 0);
        final armazenamento = ArmazenamentoAvaliacaoLoja(
          relogioLocal: () => dia,
        );
        final canalFake = CanalAvaliacaoLojaFake();
        final rc = criarRemoteConfigRealTeste().servico;
        final orq = OrquestradorAvaliacaoLoja(
          armazenamento: armazenamento,
          remoteConfig: rc,
          telemetria: TelemetriaServiceFake(),
          canal: canalFake,
          verificarOnline: () async => true,
          obterVersaoApp: () async => '0.8.0',
          relogioLocal: () => dia,
          relogioUtc: () => dia.toUtc(),
          ehIosOverride: false,
          emAmbienteTesteOverride: false,
        );
        await orq.registrarDiaUsoApp();
        dia = DateTime(2026, 12, 11, 10, 0);
        await orq.registrarDiaUsoApp();

        var totalOnSalvo = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => exibirModalRegistroCadena(
                    ctx,
                    construtorViewModel: () => RegistroCadenaViewModel(
                      escaladaUid: 'ViaModalReent1',
                      nomeEscalada: 'Via Reentrância',
                      tipoAscensaoPadrao: TipoAscensao.trabalhado,
                      repositorio: repoOnline,
                      orquestradorAvaliacao: orq,
                    ),
                    onSalvo: (_) => totalOnSalvo++,
                  ),
                  child: const Text('Abrir Modal Online'),
                ),
              ),
            ),
          ),
        );

        // 1. Duplo toque enquanto salvar() aguarda nuvem grava apenas 1 cadena (totalCadenas == 1, sem disparar loja na 1ª cadena)
        await tester.tap(find.text('Abrir Modal Online'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pump();

        barreiraRede.complete();
        await tester.pumpAndSettle();
        expect(find.byType(ModalRegistroCadena), findsNothing);
        expect(totalOnSalvo, 1);
        expect(repoOnline.cadenasNotifier.value.length, 1);
        expect((await armazenamento.carregarEstado()).totalCadenas, 1);
        expect(canalFake.chamadasSolicitar, 0);

        // 2. Fechar o modal manualmente enquanto a 2ª cadena salva na nuvem NÃO deve disparar avaliação após desmontagem
        barreiraRede = Completer<void>();
        await tester.tap(find.text('Abrir Modal Online'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pump();
        await tester.tap(
          find.byKey(const Key('btn_fechar_modal_registro_cadena')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ModalRegistroCadena), findsNothing);

        barreiraRede.complete();
        await tester.runAsync(() => pumpEventQueue());
        await tester.pumpAndSettle();
        expect((await armazenamento.carregarEstado()).totalCadenas, 2);
        expect(canalFake.chamadasSolicitar, 0);
      },
    );
  });
}
