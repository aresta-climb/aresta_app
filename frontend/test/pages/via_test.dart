// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:typed_data';
import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/application_managers/feedback/caso_uso_enviar_feedback.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:frontend/aresta_api/proto/generated/beta.pb.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/data/modelos/tipo_feedback.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/pages/via.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/compartilhamento/servico_compartilhamento.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/secao_caderneta_via_view_model.dart';
import 'package:frontend/view/view_models/via_view_model.dart';
import 'package:frontend/widgets/caderneta/modal_registro_cadena.dart';
import 'package:frontend/widgets/compartilhamento/modal_compartilhamento_entidade.dart';
import 'package:frontend/widgets/feedback/construtor_feedback_usuario.dart';
import 'package:frontend/widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import 'package:frontend/widgets/via/bolha_alerta_seguranca_via.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../fakes/servico_compartilhamento_fake.dart';
import '../fakes/telemetria_service_fake.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/path_provider_platform_fake.dart';
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RepositorioInteracoesViaMemoria.redefinirParaTestes();
  });

  tearDown(() {
    RepositorioInteracoesViaMemoria.redefinirParaTestes();
    ServicoCompartilhamento.restaurarPadrao();
  });

  Widget envolver(Widget pagina) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: pagina,
    );
  }

  testWidgets('ViaPage envolve o corpo em SafeArea inferior e expõe hierarquia de localização', (tester) async {
    final pico = Pico(nome: 'Pedra do Baú');
    final grupo = Grupo(nome: 'Face Leste');
    final setor = Setor(nome: 'Setor da Divisa');
    final escalada = Escalada(
      viaEsportiva: ViaEsportiva(
        nome: 'Sol e Chuva',
        destaque: true,
        dificuldade: GrauVia_GrauVia.BR_7A,
        extensao: 24,
        quantidadeProtecoesIntermediarias: 10,
        quantidadeProtecoesParada: 2,
      ),
    );

    await tester.pumpWidget(
      envolver(
        ViaPage(
          escalada: escalada,
          cragId: 'crag1',
          pico: pico,
          setor: setor,
          grupo: grupo,
        ),
      ),
    );

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.body, isA<SafeArea>());
    expect((scaffold.body as SafeArea).bottom, isTrue);

    expect(find.text('Sol e Chuva'), findsOneWidget);
    expect(find.text('ESPORTIVA'), findsOneWidget);
    expect(find.text('CLÁSSICA'), findsOneWidget);
    expect(find.textContaining('Face Leste > Setor da Divisa'), findsOneWidget);
    expect(find.text('Ver no croqui'), findsOneWidget);
    expect(find.text('GRAU OFICIAL'), findsOneWidget);
    expect(find.text('7a'), findsOneWidget);
    expect(find.byKey(const Key('bloco_protecoes_destaque_via')), findsOneWidget);
    expect(find.text('10+2'), findsOneWidget);
    expect(find.text('PROTEÇÕES'), findsOneWidget);
    expect(find.text('24m'), findsOneWidget);

    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(appBar.scrolledUnderElevation, 0);
    expect(appBar.surfaceTintColor, Colors.transparent);
    final iconeFeedback = tester.widget<Icon>(
      find.byIcon(Icons.warning_amber_rounded),
    );
    expect(iconeFeedback.color, AppColors.dark.chalkWhite);
    expect(find.byType(BotaoVoltarComRetornoInicio), findsNothing);
  });

  testWidgets('ViaPage permite reportar alerta pelo AppBar, exibe bolha vermelha flutuante e confirma Ainda está lá?', (tester) async {
    final comunidade = await criarInteracoesViaRealTeste();
    final repo = comunidade.repositorio;
    final escalada = Escalada(
      uid: 'viaUidAlerta01',
      viaEsportiva: ViaEsportiva(
        nome: 'Via das Abelhas',
        dificuldade: GrauVia_GrauVia.BR_6SUP,
      ),
    );
    final vm = ViaViewModel(
      escalada: escalada,
      cragId: 'crag1',
      repositorioInteracoes: repo,
    );
    addTearDown(vm.dispose);

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 840);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewPadding();
      tester.view.resetPadding();
    });

    await tester.pumpWidget(
      envolver(
        ViaPage(
          escalada: escalada,
          cragId: 'crag1',
          viewModel: vm,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Reportar novo alerta pela barra superior
    await tester.tap(find.byKey(const Key('btn_reportar_alerta_via')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('campo_detalhe_alerta_via')),
      'Colmeia ativa no diedro',
    );
    await tester.tap(find.byKey(const Key('btn_enviar_alerta_via')));
    await tester.pumpAndSettle();

    expect(find.text('Alerta de segurança registrado!'), findsOneWidget);
    expect(find.byType(BolhaEmojiAlertaVia), findsOneWidget);
    expect(find.text('🐝'), findsOneWidget);

    ScaffoldMessenger.of(tester.element(find.byType(ViaPage))).clearSnackBars();
    await tester.pumpAndSettle();

    // 2. Criador vê "+1" bloqueado ("✓ Reportado por você"); segundo perfil confirma 1 vez e vê "✓ Confirmado por você"
    await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
    await tester.pumpAndSettle();
    expect(find.text('✓ Reportado por você'), findsOneWidget);
    Navigator.of(tester.element(find.text('✓ Reportado por você'))).pop();
    await tester.pumpAndSettle();

    await comunidade.repositorioCaderneta.salvarPerfil(
      PerfilEscalador(
        autorIdPublico: 'segundoEscal01',
        autorNomePublico: 'Segundo Escalador',
        userId: 'usr_segundo',
        accessToken: 'jwt_segundo',
        perfilRemotoConfirmado: true,
      ),
    );
    await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_confirmar_alerta_ativo')));
    await tester.pumpAndSettle();
    expect(find.byType(BolhaEmojiAlertaVia), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
    await tester.pumpAndSettle();

    expect(find.text('Ainda está lá?'), findsOneWidget);
    expect(find.text('✓ Confirmado por você'), findsOneWidget);
    expect(find.textContaining('Colmeia ativa no diedro'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_confirmar_alerta_resolvido')));
    await tester.pumpAndSettle();

    expect(find.byType(BolhaEmojiAlertaVia), findsNothing);
    expect(find.text('Alerta marcado como resolvido.'), findsOneWidget);
    expect(find.text('Desfazer'), findsOneWidget);
    final pillSnackVia = tester.getRect(
      find
          .descendant(
            of: find.byType(SnackBar),
            matching: find.byType(Material),
          )
          .first,
    );
    final topoBotaoDock = tester.getTopLeft(
      find.byKey(const Key('btn_registrar_cadena')),
    );
    // Garante que o SnackBar flutua acima dos 48px dos botões do SO E acima do botão inferior da via
    expect(pillSnackVia.bottom, lessThanOrEqualTo(840.0 - 48.0 - 16.0));
    expect(pillSnackVia.bottom, lessThan(topoBotaoDock.dy));

    // 3. Tocar em Desfazer restaura imediatamente a bolha de alerta na ViaPage
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(find.byType(BolhaEmojiAlertaVia), findsOneWidget);

    // 4. Confirmar resolução novamente sem desfazer efetiva a remoção após a janela
    await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_confirmar_alerta_resolvido')));
    await tester.pumpAndSettle();
    expect(find.byType(BolhaEmojiAlertaVia), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    expect(repo.obterDadosEscalada('viaUidAlerta01').alertasAtivos, isEmpty);

    // 5. Sem conta autenticada: reportar alerta ou tocar em "Entrar na conta" no modal do alerta redireciona para LoginNode
    final treeCtrl = TreeNavigationController(
      estadoInicial: const ArvoreNavegacao(
        noAtual: ViaNode(
          escaladaNome: 'Via das Abelhas',
          cragId: 'crag1',
          parent: HomeNode(),
        ),
      ),
    );
    final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
    semearComunidadeEscaladaNoLeitor(
      comunidade.leitorComunidade,
      picoId: 'crag1',
      escaladaUid: 'viaUidAlerta01',
      alertasAtivos: [
        AlertaAtivoComunidade(
          uid: 'alertaOutroVia1',
          categoria: CategoriaAlertaComunidade_Enum.FAUNA,
          detalhe: 'Agarra solta na 3a costura',
          autorIdPublico: 'outroAutor0001',
          autorNomePublico: 'Outro Escalador',
          criadoEm: '2026-11-20T12:00:00Z',
          confirmadoresUids: const ['outroAutor0001'],
        ),
      ],
    );
    await repo.sincronizarEscalada('viaUidAlerta01', picoId: 'crag1');
    await comunidade.repositorioCaderneta.salvarPerfil(
      PerfilEscalador.criarPadrao(),
    );
    await tester.pumpWidget(
      envolver(
        TreeNavigationWrapper(
          key: TreeNavigationWrapper.navKey,
          datasetRepo: datasetRepo,
          syncService: SyncService(datasetRepository: datasetRepo),
          treeController: treeCtrl,
          child: ViaPage(
            escalada: escalada,
            cragId: 'crag1',
            viewModel: vm,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('btn_reportar_alerta_via')));
    await tester.pumpAndSettle();
    expect(treeCtrl.currentNode, isA<LoginNode>());
    treeCtrl.goBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_entrar_alerta_via')));
    await tester.pumpAndSettle();
    expect(treeCtrl.currentNode, isA<LoginNode>());
    expect(find.byKey(const Key('pilula_voto_grau_0')), findsNothing);
  });

  testWidgets('ViaPage abre modal de caderneta, exibe selo Flash, copia chave Pix, abre vídeo beta e compartilha via', (tester) async {
    final fakeServico = ServicoCompartilhamentoFake();
    String? pixCopiado;
    Uri? betaAberto;

    ServicoCompartilhamento.instancia = fakeServico;

    final escalada = Escalada(
      uid: 'uidViaCompleta1',
      betas: [
        MidiaBeta(
          url: 'https://youtube.com/watch?v=xyz',
          titulo: 'Beta Oficial no YouTube',
          fonte: FonteMidia_Enum.YOUTUBE,
        ),
      ],
      viaEsportiva: ViaEsportiva(
        nome: 'Via Master',
        dificuldade: GrauVia_GrauVia.BR_7A,
        chavePixManutencao: 'pix@manutencao.org',
      ),
    );

    final repoCaderneta = RepositorioCadernetaLocal();
    await repoCaderneta.salvarPerfil(
      PerfilEscalador(
        autorIdPublico: 'u1ViaMaster001',
        autorNomePublico: 'Escalador Master',
        userId: 'uuid-master',
        accessToken: 'jwt-master',
      ),
    );
    await repoCaderneta.salvarCadena(
      Cadena.criar(
        escaladaUid: 'uidViaCompleta1',
        dataAscensao: DateTime(2026, 9, 14),
        tipoAscensao: TipoAscensao.flash,
        notasPrivadas: 'Costurou leve e rápido',
      ),
    );
    final cadernetaVm = SecaoCadernetaViaViewModel(
      escalada: escalada,
      cragId: 'br_mg_serra_do_cipo',
      repositorio: repoCaderneta,
    );
    final viaVm = ViaViewModel(
      escalada: escalada,
      cragId: 'br_mg_serra_do_cipo',
      servicoCompartilhamento: fakeServico,
      copiadorAreaTransferencia: (texto) async => pixCopiado = texto,
      lancadorUrlExterna: (uri) async {
        betaAberto = uri;
        return true;
      },
    );
    addTearDown(() {
      cadernetaVm.dispose();
      viaVm.dispose();
    });

    await tester.pumpWidget(
      envolver(
        ViaPage(
          escalada: escalada,
          cragId: 'br_mg_serra_do_cipo',
          pico: Pico(nome: 'Serra do Cipó'),
          setor: Setor(nome: 'Fenda'),
          viewModel: viaVm,
          cadernetaViewModel: cadernetaVm,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Encadenada'), findsOneWidget);
    expect(find.textContaining('Flash'), findsOneWidget);
    expect(find.textContaining('Costurou leve e rápido'), findsOneWidget);

    // Abre modal de nova ascensão
    await tester.tap(find.text('Nova Ascensão / Tentativa'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ModalRegistroCadena),
        matching: find.text('Via Master'),
      ),
      findsOneWidget,
    );
    Navigator.of(tester.element(find.byType(ModalRegistroCadena))).pop();
    await tester.pumpAndSettle();

    // Seção de vídeos & betas inicia recolhida e expande ao tocar
    expect(find.text('VÍDEOS & BETAS (1)'), findsOneWidget);
    expect(find.text('Beta Oficial no YouTube'), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('cabecalho_betas_midia_via')));
    await tester.tap(find.byKey(const Key('cabecalho_betas_midia_via')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Beta Oficial no YouTube'));
    await tester.tap(find.text('Beta Oficial no YouTube'));
    await tester.pumpAndSettle();
    expect(betaAberto.toString(), 'https://youtube.com/watch?v=xyz');

    // Copia Pix de manutenção
    await tester.ensureVisible(find.byKey(const Key('btn_copiar_pix_manutencao')));
    await tester.tap(find.byKey(const Key('btn_copiar_pix_manutencao')));
    await tester.pumpAndSettle();
    expect(pixCopiado, 'pix@manutencao.org');
    expect(find.text('Chave Pix copiada para a área de transferência!'), findsOneWidget);

    // Compartilha via pelo AppBar -> abre Modal omitindo notas privadas
    await tester.tap(find.byIcon(Icons.share_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(ModalCompartilhamentoEntidade), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ModalCompartilhamentoEntidade),
        matching: find.textContaining('Encadenada'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(ModalCompartilhamentoEntidade),
        matching: find.textContaining('Costurou leve e rápido'),
      ),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('btn_compartilhar_link_rapido')));
    await tester.pumpAndSettle();
    expect(
      fakeServico.textosCompartilhados.single,
      contains('https://aresta.cc/s/uidViaCompleta1'),
    );

    // Gatilho rápido no selo de ascensão abre o mesmo modal e exporta imagem Stories
    await tester.ensureVisible(find.byKey(const Key('btn_compartilhar_selo_ascensao')));
    await tester.tap(find.byKey(const Key('btn_compartilhar_selo_ascensao')));
    await tester.pumpAndSettle();
    expect(find.byType(ModalCompartilhamentoEntidade), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_compartilhar_imagem_stories')));
    await tester.pumpAndSettle();
    expect(fakeServico.imagensCompartilhadas, hasLength(1));
    expect(
      fakeServico.textosCopiadosClipboard,
      equals(['https://aresta.cc/s/uidViaCompleta1']),
    );
  });

  testWidgets('ViaPage exibe ação Compartilhar no toast após salvar cadena na caderneta', (tester) async {
    final fakeServico = ServicoCompartilhamentoFake();
    ServicoCompartilhamento.instancia = fakeServico;
    final escalada = Escalada(
      uid: 'uidToastCad01',
      viaEsportiva: ViaEsportiva(
        nome: 'Via do Toast',
        dificuldade: GrauVia_GrauVia.BR_6SUP,
      ),
    );
    final repoCaderneta = RepositorioCadernetaLocal();
    await repoCaderneta.salvarPerfil(
      PerfilEscalador(
        autorIdPublico: 'u1ToastCad0001',
        autorNomePublico: 'Escalador Toast',
        userId: 'uuid-toast',
        accessToken: 'jwt-toast',
      ),
    );
    final cadernetaVm = SecaoCadernetaViaViewModel(
      escalada: escalada,
      cragId: 'crag1',
      repositorio: repoCaderneta,
    );
    final viaVm = ViaViewModel(
      escalada: escalada,
      cragId: 'crag1',
      servicoCompartilhamento: fakeServico,
    );
    addTearDown(() {
      cadernetaVm.dispose();
      viaVm.dispose();
    });

    await tester.pumpWidget(
      envolver(
        ViaPage(
          escalada: escalada,
          cragId: 'crag1',
          pico: Pico(nome: 'Pedra Grande'),
          viewModel: viaVm,
          cadernetaViewModel: cadernetaVm,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('btn_registrar_cadena')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('btn_salvar_cadena')));
    await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
    await tester.pumpAndSettle();

    expect(find.text('Cadena salva na caderneta!'), findsOneWidget);
    expect(find.text('Compartilhar'), findsOneWidget);

    await tester.tap(find.text('Compartilhar'));
    await tester.pumpAndSettle();

    expect(find.byType(ModalCompartilhamentoEntidade), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ModalCompartilhamentoEntidade),
        matching: find.textContaining('Encadenada'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'ViaPage redireciona para LoginNode ao tocar em Registrar Cadena sem estar autenticado',
    (tester) async {
      final repoCaderneta = RepositorioCadernetaLocal();
      final escalada = Escalada(
        uid: 'uidSemLogin01',
        viaEsportiva: ViaEsportiva(
          nome: 'Via Sem Conta',
          dificuldade: GrauVia_GrauVia.BR_6,
        ),
      );
      final cadernetaVm = SecaoCadernetaViaViewModel(
        escalada: escalada,
        cragId: 'crag1',
        repositorio: repoCaderneta,
      );
      final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final syncService = SyncService(datasetRepository: datasetRepo);
      final tree = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(
          noAtual: ViaNode(
            escaladaNome: 'Via Sem Conta',
            cragId: 'crag1',
            parent: HomeNode(),
          ),
        ),
      );
      addTearDown(cadernetaVm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: datasetRepo,
            syncService: syncService,
            treeController: tree,
            child: ViaPage(
              escalada: escalada,
              cragId: 'crag1',
              cadernetaViewModel: cadernetaVm,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_registrar_cadena')));
      await tester.pump();

      expect(find.byType(ModalRegistroCadena), findsNothing);
      expect(repoCaderneta.cadenasNotifier.value, isEmpty);
      expect(tree.currentNode, isA<LoginNode>());
    },
  );

  testWidgets('ViaPage recria ViewModel interno ao receber nova escalada em didUpdateWidget e renderiza Highline mapeado sem overflow em 320x568 @ 1.5x', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final highline = Escalada(
      uid: 'uidHighline001',
      highline: Highline(
        nome: 'Travessia Aérea do Abismo',
        distancia: 90,
        altura: 150,
      ),
    );
    final mapaSetor = Mapa(
      caminhoImagemMapa: 'mapas/highline.png',
      larguraMapa: 800,
      alturaMapa: 600,
      referencias: [
        Mapa_Referencia(alvoUid: 'uidHighline001', pontosUids: ['h1']),
      ],
    );
    final setor = Setor(
      uid: 'set-hl',
      nome: 'Cânion',
      escaladas: [highline],
      mapas: [mapaSetor],
    );
    final pico = Pico(
      nome: 'Pico Alto',
      setoresOuGrupos: [SetorOuGrupo(setor: ArquivoSetor(conteudo: setor))],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.5),
          ),
          child: child!,
        ),
        home: ViaPage(
          escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via Inicial')),
          cragId: 'crag1',
        ),
      ),
    );
    expect(find.text('Via Inicial'), findsOneWidget);

    // Atualiza escalada para o Highline mapeado
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.5),
          ),
          child: child!,
        ),
        home: ViaPage(
          escalada: highline,
          cragId: 'crag1',
          pico: pico,
          setor: setor,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Travessia Aérea do Abismo'), findsOneWidget);
    expect(find.text('HIGHLINE'), findsOneWidget);
    expect(find.text('VER NO CROQUI INTERATIVO'), findsOneWidget);
    expect(find.text('Abrir Mapa Interativo'), findsNothing);
    expect(find.byKey(const Key('btn_dock_croqui_via')), findsNothing);
    expect(find.text('90m'), findsOneWidget);
  });

  testWidgets('ViaPage atualiza consenso de grau e notas da comunidade ao registrar cadena com voto e beta público', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
    await repoCaderneta.inicializar();
    await repoCaderneta.salvarPerfil(
      PerfilEscalador(
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana Silva',
        userId: 'uuid-mariana',
        accessToken: 'jwt-mariana',
      ),
    );
    final comunidade = await criarInteracoesViaRealTeste(
      repositorioCaderneta: repoCaderneta,
      instalarComoInstanciaGlobal: true,
    );
    final repo = comunidade.repositorio;
    addTearDown(RepositorioInteracoesViaMemoria.redefinirParaTestes);

    final escalada = Escalada(
      uid: 'x8siJek3FiG3aB',
      viaEsportiva: ViaEsportiva(
        nome: 'Via Deslize',
        dificuldade: GrauVia_GrauVia.BR_7A,
      ),
    );
    final viaVm = ViaViewModel(
      escalada: escalada,
      cragId: 'crag1',
      repositorioInteracoes: repo,
    );
    final cadernetaVm = SecaoCadernetaViaViewModel(
      escalada: escalada,
      cragId: 'crag1',
      repositorio: repoCaderneta,
      repositorioInteracoes: repo,
    );
    addTearDown(() {
      viaVm.dispose();
      cadernetaVm.dispose();
    });

    await tester.pumpWidget(
      envolver(
        ViaPage(
          escalada: escalada,
          cragId: 'crag1',
          viewModel: viaVm,
          cadernetaViewModel: cadernetaVm,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(comunidade.leitorComunidade.consultas, contains('crag1'));
    expect(find.text('Sem votos'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_registrar_cadena')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flash'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('chip_delta_grau_1')));
    await tester.tap(find.byKey(const Key('chip_delta_grau_1')));
    await tester.pumpAndSettle();

    final campoComentario = find.byKey(
      const Key('campo_comentario_publico_cadena'),
    );
    await tester.ensureVisible(campoComentario);
    await tester.enterText(campoComentario, 'Clipar a 3ª da orelha esquerda.');
    await tester.pumpAndSettle();

    final btnSalvar = find.byKey(const Key('btn_salvar_cadena'));
    await tester.ensureVisible(btnSalvar);
    await tester.tap(btnSalvar);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    // Com apenas 1 voto (< 3), oculta o grau comunitário e exibe estado estático Em formação (1/3)
    expect(find.text('7a'), findsWidgets);
    expect(find.text('Em formação'), findsOneWidget);
    expect(find.text('Mínimo de 3 votos (1/3)'), findsOneWidget);
    expect(find.byKey(const Key('anel_consenso_grau_via')), findsNothing);
    expect(find.byKey(const Key('grafico_distribuicao_grau_via')), findsNothing);
    expect(find.byKey(const Key('pilula_voto_grau_1')), findsNothing);
    expect(find.byKey(const Key('btn_ver_caderneta_via')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_ver_caderneta_via')));
    await tester.pump();
    expect(find.text('BETAS DA COMUNIDADE (1)'), findsOneWidget);
    expect(find.text('Clipar a 3ª da orelha esquerda.'), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('cabecalho_betas_comunidade_via')));
    await tester.tap(find.byKey(const Key('cabecalho_betas_comunidade_via')));
    await tester.pumpAndSettle();
    expect(find.text('Clipar a 3ª da orelha esquerda.'), findsOneWidget);
    expect(find.text('FLASH ★'), findsOneWidget);

    // Quando a via acumula 3 votos válidos, revela o grau comunitário estático (7b) e o gráfico
    semearComunidadeEscaladaNoLeitor(
      comunidade.leitorComunidade,
      picoId: 'crag1',
      escaladaUid: 'x8siJek3FiG3aB',
      votosGrau: [
        VotoGrauComunidade(
          autorIdPublico: 'outroAutor0001',
          deltaGrau: 1,
          tipoAscensao: TipoAscensaoComunidade_Enum.A_VISTA,
        ),
        VotoGrauComunidade(
          autorIdPublico: 'outroAutor0002',
          deltaGrau: 1,
          tipoAscensao: TipoAscensaoComunidade_Enum.FLASH,
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('7b'), findsWidgets);
    expect(find.text('100% sugerem +1'), findsOneWidget);
    expect(find.byKey(const Key('anel_consenso_grau_via')), findsOneWidget);
    expect(find.byKey(const Key('grafico_distribuicao_grau_via')), findsOneWidget);
    expect(find.text('7b (+1)'), findsOneWidget);
  });

  testWidgets('ViaPage exibe selo de Tentativa clicável no Passaporte e permite voltar pelo botão do AppBar', (tester) async {
    final escalada = Escalada(
      uid: 'uidProjeto99',
      viaEsportiva: ViaEsportiva(
        nome: 'Projeto Impossível',
        dificuldade: GrauVia_GrauVia.BR_9A,
      ),
    );
    final repoCaderneta = RepositorioCadernetaLocal();
    await repoCaderneta.salvarPerfil(
      PerfilEscalador(
        autorIdPublico: 'u1ViaMaster001',
        autorNomePublico: 'Escalador Master',
        userId: 'uuid-master',
        accessToken: 'jwt-master',
      ),
    );
    await repoCaderneta.salvarCadena(
      Cadena.criar(
        escaladaUid: 'uidProjeto99',
        dataAscensao: DateTime(2026, 10, 1),
        tipoAscensao: TipoAscensao.tentativa,
        tentativas: 3,
      ),
    );
    await repoCaderneta.salvarPerfil(
      PerfilEscalador(
        autorIdPublico: 'u1Tentativa001',
        autorNomePublico: 'Escalador Tentativa',
        userId: 'uuid-tentativa',
        accessToken: 'jwt-tentativa',
      ),
    );
    final cadernetaVm = SecaoCadernetaViaViewModel(
      escalada: escalada,
      cragId: 'crag1',
      repositorio: repoCaderneta,
    );
    addTearDown(cadernetaVm.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ViaPage(
                      escalada: escalada,
                      cragId: 'crag1',
                      cadernetaViewModel: cadernetaVm,
                    ),
                  ),
                );
              },
              child: const Text('Abrir Via'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir Via'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tentativa em 01/10'), findsOneWidget);

    // Tocar no selo pessoal dentro do Passaporte abre o ModalRegistroCadena
    await tester.tap(find.textContaining('Tentativa em 01/10'));
    await tester.pumpAndSettle();
    expect(find.byType(ModalRegistroCadena), findsOneWidget);
    Navigator.of(tester.element(find.byType(ModalRegistroCadena))).pop();
    await tester.pumpAndSettle();

    // Tocar na seta de retorno do AppBar desempilha a ViaPage
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.byType(ViaPage), findsNothing);
    expect(find.text('Abrir Via'), findsOneWidget);

    // Reabre em uma pilha mais profunda e segura o botão voltar para retornar direto ao início
    await tester.tap(find.text('Abrir Via'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(ViaPage))).push(
      MaterialPageRoute<void>(
        builder: (_) => ViaPage(
          escalada: escalada,
          cragId: 'crag1',
          cadernetaViewModel: cadernetaVm,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final gestoInicio = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.arrow_back).last),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await gestoInicio.up();
    await tester.pumpAndSettle();

    expect(find.byType(ViaPage), findsNothing);
    expect(find.text('Abrir Via'), findsOneWidget);
  });

  testWidgets(
    'ViaPage expõe buildFeedbackButton contextual na AppBar, enfileira feedback offline com cragId e não causa overflow em 320px nos idiomas pt-BR, de, ar e ja',
    (tester) async {
      final dirTemp = await tester.runAsync(
        () => Directory.systemTemp.createTemp('via_feedback_e2e_'),
      );
      final pathOriginal = PathProviderPlatform.instance;
      PathProviderPlatform.instance = PathProviderPlatformFake(dirTemp!.path);
      final telemetriaFake = TelemetriaServiceFake();
      TelemetryService.instance = telemetriaFake;
      FeedbackOrchestrator.debugIsConfiguredOverride = true;
      SubmitFeedbackUseCase.ultimoEnvioConcluido = false;
      addTearDown(() async {
        PathProviderPlatform.instance = pathOriginal;
        FeedbackOrchestrator.debugIsConfiguredOverride = null;
        TelemetryService.resetForTesting();
        ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await tester.runAsync(() async {
          if (dirTemp.existsSync()) {
            dirTemp.deleteSync(recursive: true);
          }
        });
      });

      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final sync = SyncService(datasetRepository: repo);
      final pico = Pico(
        nome: 'Parque Estadual da Serra do Cipó — Setor Grande Face Oeste',
      );
      final escalada = Escalada(
        uid: 'uidViaFeedback01',
        viaEsportiva: ViaEsportiva(
          nome: 'Aresta do Sol',
          dificuldade: GrauVia_GrauVia.BR_7B,
        ),
      );
      final tree = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(
          noAtual: ViaNode(
            escaladaNome: 'Aresta do Sol',
            cragId: 'crag1',
            parent: PicoNode(cragId: 'crag1', parent: HomeNode()),
          ),
        ),
      );

      // 1. Valida ausência de overflow em 320x640 com 3 ações na AppBar em pt-BR, de, ar (RTL) e ja
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(320, 640);

      for (final idioma in [
        IdiomaApp.portugues,
        IdiomaApp.alemao,
        IdiomaApp.arabe,
        IdiomaApp.japones,
      ]) {
        ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(idioma);
        await tester.pumpWidget(
          TranslationProvider(
            child: BetterFeedback(
              feedbackBuilder: (ctx, onSubmit, scroll) =>
                  construtorFeedbackUsuario(ctx, onSubmit, scroll),
              child: MaterialApp(
                locale: idioma.locale,
                supportedLocales: AppLocaleUtils.supportedLocales,
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                theme: ThemeData.dark().copyWith(
                  extensions: const [AppColors.dark],
                ),
                home: TreeNavigationWrapper(
                  key: TreeNavigationWrapper.navKey,
                  datasetRepo: repo,
                  syncService: sync,
                  treeController: tree,
                  child: ViaPage(
                    escalada: escalada,
                    cragId: 'crag1',
                    pico: pico,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('btn_reportar_alerta_via')), findsOneWidget);
        expect(find.byIcon(Icons.share_outlined), findsOneWidget);
        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      }

      // 2. Jornada E2E de feedback contextual em pt-BR com enfileiramento offline
      ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
      tester.view.physicalSize = const Size(400, 840);
      await tester.pumpWidget(
        TranslationProvider(
          child: BetterFeedback(
            feedbackBuilder: (ctx, onSubmit, scroll) =>
                construtorFeedbackUsuario(ctx, onSubmit, scroll),
            child: MaterialApp(
              theme: ThemeData.dark().copyWith(
                extensions: const [AppColors.dark],
              ),
              home: TreeNavigationWrapper(
                key: TreeNavigationWrapper.navKey,
                datasetRepo: repo,
                syncService: sync,
                treeController: tree,
                child: ViaPage(
                  escalada: escalada,
                  cragId: 'crag1',
                  pico: pico,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.warning_amber_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(SegmentedButton<TipoFeedback>), findsOneWidget);
      expect(find.text('Sobre o Croqui'), findsOneWidget);
      expect(find.text('Sobre o App'), findsOneWidget);

      final ctxVia = tester.element(find.byType(ViaPage));
      final ctrlFeedback = BetterFeedback.of(ctxVia);
      expect(ctrlFeedback.isVisible, isTrue);

      telemetriaFake.clear();
      await tester.runAsync(() async {
        await ctrlFeedback.onFeedback!(
          UserFeedback(
            text: 'Chapeleta 3 solta na Aresta do Sol',
            screenshot: Uint8List.fromList([1, 2, 3, 4]),
            extra: const {'tipo_feedback': 'croqui'},
          ),
        );
      });
      await tester.pumpAndSettle();

      expect(SubmitFeedbackUseCase.ultimoEnvioConcluido, isTrue);
      // Submissão concluída emite enviar_feedback (e despacho imediato em foreground),
      // sem cancelar_feedback espúrio no hide()
      final acoesFeedback = telemetriaFake.recordedEventEntries
          .where((e) => e['evento'] == 'acao_feedback')
          .map((e) => e['parametros'] as Map<String, dynamic>)
          .toList();
      expect(
        acoesFeedback.any((p) => p['acao'] == 'cancelar_feedback'),
        isFalse,
      );
      final envio = acoesFeedback.firstWhere(
        (p) => p['acao'] == 'enviar_feedback',
      );
      expect(envio['id_croqui'], 'crag1');
      expect(envio['tipo_feedback'], 'croqui');
      expect(envio['tem_croqui'], 'true');

      // O feedback foi enfileirado (criando feedback_queue) e despachado em primeiro plano
      final filaDir = Directory('${dirTemp.path}/feedback_queue');
      expect(filaDir.existsSync(), isTrue);
      final prazoDespacho = DateTime.now().add(const Duration(seconds: 3));
      await tester.runAsync(() async {
        while (!telemetriaFake.recordedEventEntries.any(
              (e) =>
                  e['evento'] == 'acao_feedback' &&
                  (e['parametros'] as Map<String, dynamic>)['acao'] ==
                      'despacho_feedback',
            ) &&
            DateTime.now().isBefore(prazoDespacho)) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      final despacho = telemetriaFake.recordedEventEntries
          .where(
            (e) =>
                e['evento'] == 'acao_feedback' &&
                (e['parametros'] as Map<String, dynamic>)['acao'] ==
                    'despacho_feedback',
          )
          .map((e) => e['parametros'] as Map<String, dynamic>)
          .toList();
      expect(despacho, isNotEmpty);
      expect(despacho.last['dispatcher'], 'foreground_imediato');
      expect(despacho.last['id_croqui'], 'crag1');
      expect(despacho.last['tipo_feedback'], 'croqui');
    },
  );

  testWidgets(
    'ViaPage.didUpdateWidget atualiza ViewModels apenas ao trocar instância injetada ou escalada gerenciada internamente',
    (tester) async {
      final viaA = Escalada(
        uid: 'viaUpdA',
        viaEsportiva: ViaEsportiva(
          nome: 'Via Alfa',
          dificuldade: GrauVia_GrauVia.BR_6SUP,
        ),
      );
      final viaB = Escalada(
        uid: 'viaUpdB',
        viaEsportiva: ViaEsportiva(
          nome: 'Via Beta',
          dificuldade: GrauVia_GrauVia.BR_7A,
        ),
      );
      final vmA = ViaViewModel(escalada: viaA, cragId: 'crag1');
      final vmB = ViaViewModel(escalada: viaB, cragId: 'crag1');
      final prefsCad = await SharedPreferences.getInstance();
      final repoCadVazio = RepositorioCadernetaLocal(preferencias: prefsCad);
      final repoCadComCadena = RepositorioCadernetaLocal(preferencias: prefsCad);
      await repoCadVazio.inicializar();
      await repoCadComCadena.inicializar();
      await repoCadComCadena.salvarCadena(
        Cadena.criar(
          escaladaUid: viaA.uid,
          dataAscensao: DateTime(2026, 12, 1),
          tipoAscensao: TipoAscensao.aVista,
          tipoEscalada: TipoEscalada.guiado,
        ),
      );
      final cadA = SecaoCadernetaViaViewModel(
        escalada: viaA,
        cragId: 'crag1',
        repositorio: repoCadVazio,
        repositorioInteracoes: vmA.repositorioInteracoes,
      );
      final cadB = SecaoCadernetaViaViewModel(
        escalada: viaA,
        cragId: 'crag1',
        repositorio: repoCadComCadena,
        repositorioInteracoes: vmB.repositorioInteracoes,
      );
      addTearDown(() {
        vmA.dispose();
        vmB.dispose();
        cadA.dispose();
        cadB.dispose();
      });

      // 1. Com VMs injetados: trocar viewModel ou cadernetaViewModel atualiza a tela
      await tester.pumpWidget(
        envolver(
          ViaPage(
            escalada: viaA,
            cragId: 'crag1',
            viewModel: vmA,
            cadernetaViewModel: cadA,
          ),
        ),
      );
      expect(find.text('Via Alfa'), findsOneWidget);
      expect(find.textContaining('Encadenada em'), findsNothing);

      await tester.pumpWidget(
        envolver(
          ViaPage(
            escalada: viaA,
            cragId: 'crag1',
            viewModel: vmB,
            cadernetaViewModel: cadA,
          ),
        ),
      );
      expect(find.text('Via Beta'), findsOneWidget);

      await tester.pumpWidget(
        envolver(
          ViaPage(
            escalada: viaA,
            cragId: 'crag1',
            viewModel: vmB,
            cadernetaViewModel: cadB,
          ),
        ),
      );
      expect(find.textContaining('Encadenada em'), findsOneWidget);

      // 2. Com VMs internos (null): reconstruir com mesma escalada preserva o VM interno
      //    (não cancela janela de desfazer de alerta) e trocar a escalada recria para exibir a nova via.
      final comunidadeInterna = await criarInteracoesViaRealTeste();
      RepositorioInteracoesViaMemoria.instancia = comunidadeInterna.repositorio;
      await comunidadeInterna.repositorio.reportarAlerta(
        picoId: 'crag1',
        escaladaUid: viaA.uid,
        categoria: CategoriaAlertaSeguranca.fauna,
      );
      await tester.pumpWidget(
        envolver(
          ViaPage(
            escalada: viaA,
            cragId: 'crag1',
            pico: Pico(nome: 'Pico 1'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bolha_alerta_FAUNA')), findsOneWidget);

      // Inicia resolução com desfazer (4s) -> bolha desaparece imediatamente
      await tester.tap(find.byKey(const Key('bolha_alerta_FAUNA')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_confirmar_alerta_resolvido')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bolha_alerta_FAUNA')), findsNothing);

      // Reconstruir ViaPage com mesma escalada (apenas mudando pico) NÃO deve descartar o VM interno:
      // a resolução continua pendente na janela de desfazer e o botão Desfazer restaura a bolha.
      await tester.pumpWidget(
        envolver(
          ViaPage(
            escalada: viaA,
            cragId: 'crag1',
            pico: Pico(nome: 'Pico 1 Atualizado'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('bolha_alerta_FAUNA')), findsNothing);
      expect(
        comunidadeInterna.repositorio.obterDadosEscalada(viaA.uid).alertasAtivos,
        hasLength(1),
      );
      await tester.tap(find.byType(SnackBarAction));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bolha_alerta_FAUNA')), findsOneWidget);

      await tester.pumpWidget(
        envolver(
          ViaPage(
            escalada: viaB,
            cragId: 'crag1',
            pico: Pico(nome: 'Pico 1 Atualizado'),
          ),
        ),
      );
      expect(find.text('Via Beta'), findsOneWidget);

      // 3. Propriedade mista (viewModel externo + cadernetaViewModel interno):
      //    trocar escalada deve recriar apenas o cadernetaViewModel interno para refletir a cadena da nova via.
      final instanciaAnteriorCaderneta = RepositorioCadernetaLocal.instancia;
      addTearDown(
        () => RepositorioCadernetaLocal.instancia = instanciaAnteriorCaderneta,
      );
      SharedPreferences.setMockInitialValues({});
      final prefsMisto = await SharedPreferences.getInstance();
      final repoMisto = RepositorioCadernetaLocal(preferencias: prefsMisto);
      await repoMisto.inicializar();
      await repoMisto.salvarCadena(
        Cadena.criar(
          escaladaUid: viaB.uid,
          dataAscensao: DateTime(2026, 12, 2),
          tipoAscensao: TipoAscensao.flash,
          tipoEscalada: TipoEscalada.guiado,
        ),
      );
      RepositorioCadernetaLocal.instancia = repoMisto;

      await tester.pumpWidget(
        envolver(
          ViaPage(
            escalada: viaA,
            cragId: 'crag1',
            viewModel: vmA,
          ),
        ),
      );
      expect(find.textContaining('Encadenada em'), findsNothing);

      await tester.pumpWidget(
        envolver(
          ViaPage(
            escalada: viaB,
            cragId: 'crag1',
            viewModel: vmA,
          ),
        ),
      );
      expect(find.textContaining('Encadenada em'), findsOneWidget);
    },
  );
}
