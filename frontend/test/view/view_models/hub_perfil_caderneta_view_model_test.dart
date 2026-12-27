// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/edicao_perfil_view_model.dart';
import 'package:frontend/view/view_models/hub_perfil_caderneta_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../fakes/seletor_foto_perfil_fake.dart';
import '../../services/autenticacao/servico_autenticacao_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late RepositorioCadernetaLocal repositorio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repositorio = RepositorioCadernetaLocal(preferencias: prefs);
    await repositorio.inicializar();
  });

  group('HubPerfilCadernetaViewModel', () {
    test('expõe dados padrão do perfil e métricas zeradas quando não há cadenas', () {
      final vm = HubPerfilCadernetaViewModel(repositorio: repositorio);

      expect(vm.nomeAtleta, 'Escalador');
      expect(vm.clubeAssociacao, isNull);
      expect(vm.autorIdPublico.length, 14);
      expect(vm.funcaoAtleta, 'Escalador');
      expect(vm.estaAutenticado, isFalse);
      expect(vm.totalCadenas, 0);
      expect(vm.totalTentativas, 0);
      expect(vm.totalPicos, 0);
      expect(vm.totalVias, 0);

      vm.dispose();
    });

    test('permite customizar a função do atleta e as consultas de picos e vias', () {
      final vm = HubPerfilCadernetaViewModel(
        repositorio: repositorio,
        funcaoAtleta: 'Escaladora',
        obterTotalPicos: () => 18,
        obterTotalVias: () => 64,
      );

      expect(vm.funcaoAtleta, 'Escaladora');
      expect(vm.totalPicos, 18);
      expect(vm.totalVias, 64);

      vm.dispose();
    });

    test('calcula métricas reativamente ao salvar e atualizar cadenas no repositório', () async {
      final vm = HubPerfilCadernetaViewModel(repositorio: repositorio);

      var notificou = false;
      vm.addListener(() => notificou = true);

      // Adiciona 1 cadena flash e 1 cadena trabalhada na via-1
      final c1 = Cadena.criar(
        escaladaUid: 'via-1',
        dataAscensao: DateTime(2026, 9, 20),
        tipoAscensao: TipoAscensao.flash,
        tipoEscalada: TipoEscalada.guiado,
      );
      final c2 = Cadena.criar(
        escaladaUid: 'via-1',
        dataAscensao: DateTime(2026, 9, 21),
        tipoAscensao: TipoAscensao.trabalhado,
        tipoEscalada: TipoEscalada.guiado,
      );
      // Adiciona 1 tentativa na via-2
      final c3 = Cadena.criar(
        escaladaUid: 'via-2',
        dataAscensao: DateTime(2026, 9, 22),
        tipoAscensao: TipoAscensao.tentativa,
        tipoEscalada: TipoEscalada.boulder,
      );

      await repositorio.salvarCadena(c1);
      await repositorio.salvarCadena(c2);
      await repositorio.salvarCadena(c3);

      expect(notificou, isTrue);
      expect(vm.totalCadenas, 2);
      expect(vm.totalTentativas, 1);
      // Vias únicas registradas (via-1 e via-2)
      expect(vm.totalVias, 2);

      vm.dispose();
    });

    test('atualiza o nome, clube e foto de perfil do atleta (incluindo remoção para avatar padrão) e notifica os ouvintes', () async {
      final seletorFake = SeletorFotoPerfilFake(cancelarProximaSelecao: true);
      final authFake = ServicoAutenticacaoFake(repositorio: repositorio);
      final vm = HubPerfilCadernetaViewModel(
        repositorio: repositorio,
        servicoAutenticacao: authFake,
        seletorFotoPerfil: seletorFake,
      );

      var notificou = false;
      vm.addListener(() => notificou = true);

      // Ignora atualização vazia
      await vm.atualizarNome('   ');

      await vm.atualizarNome('Fernanda Rocha');

      expect(notificou, isTrue);
      expect(vm.nomeAtleta, 'Fernanda Rocha');
      expect(repositorio.obterPerfil().autorNomePublico, 'Fernanda Rocha');
      expect(vm.fotoUrl, isNull);

      // Seleção cancelada pelo usuário retorna false e null
      expect(await vm.selecionarEAtualizarFoto(), isFalse);
      expect(await vm.selecionarEObterNovaFoto(), isNull);
      expect(await vm.selecionarFotoParaPrevia(), isNull);
      expect(vm.fotoUrl, isNull);

      // Seleção bem-sucedida atualiza fotoUrl e persiste no repositório
      const dataUriTeste = 'data:image/webp;base64,UklGRg==';
      seletorFake.cancelarProximaSelecao = false;
      seletorFake.dataUriRetorno = dataUriTeste;
      expect(await vm.selecionarEObterNovaFoto(), equals(dataUriTeste));
      expect(vm.fotoUrl, equals(dataUriTeste));
      expect(repositorio.obterPerfil().fotoUrl, equals(dataUriTeste));

      // Ignora foto vazia ou idêntica à atual
      await vm.atualizarFotoPerfil('   ');
      await vm.atualizarFotoPerfil(dataUriTeste);
      expect(vm.fotoUrl, equals(dataUriTeste));

      // salvarEdicaoPerfil persiste nome, clube e remoção de foto atomicamente
      await vm.salvarEdicaoPerfil(
        const ResultadoEdicaoPerfil(
          nome: 'Fernanda Cipó',
          removerFoto: true,
          clubeAssociacao: 'ACEMG',
        ),
      );
      expect(vm.nomeAtleta, equals('Fernanda Cipó'));
      expect(vm.fotoUrl, isNull);
      expect(vm.clubeAssociacao, equals('ACEMG'));
      expect(vm.funcaoAtleta, equals('ACEMG'));

      vm.dispose();
    });

    test('copia o autorIdPublico para a área de transferência', () async {
      final vm = HubPerfilCadernetaViewModel(repositorio: repositorio);

      String? textoCopiado;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            final args = methodCall.arguments as Map<dynamic, dynamic>?;
            textoCopiado = args?['text'] as String?;
            return null;
          }
          return null;
        },
      );

      await vm.copiarIdPublico();

      expect(textoCopiado, vm.autorIdPublico);
      expect(textoCopiado?.length, 14);

      vm.dispose();
    });

    test('gerencia encerrarSessao limpando autenticação e preservando ID público', () async {
      final vm = HubPerfilCadernetaViewModel(repositorio: repositorio);
      final idOriginal = vm.autorIdPublico;

      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(userId: 'usr-logado-1'),
      );
      expect(vm.estaAutenticado, isTrue);

      await vm.encerrarSessao();
      expect(vm.estaAutenticado, isFalse);
      expect(vm.autorIdPublico, equals(idOriginal));

      vm.dispose();
    });

    test('agendarExclusaoConta agenda exclusão autenticada, limpa caderneta e expõe erro amigável em falha de rede/servidor', () async {
      final authFake = ServicoAutenticacaoFake(repositorio: repositorio);
      await authFake.entrarComGoogle();
      await repositorio.salvarCadena(
        Cadena.criar(
          escaladaUid: 'x8siJek3FiG3aB',
          dataAscensao: DateTime(2026, 9, 10),
        ),
      );

      final vm = HubPerfilCadernetaViewModel(
        repositorio: repositorio,
        servicoAutenticacao: authFake,
      );
      addTearDown(vm.dispose);

      // 1. Falha transitória de rede -> retorna null com mensagem amigável sem apagar dados locais
      authFake.erroAoAgendarExclusaoConta = const SocketException('Sem rede');
      expect(await vm.agendarExclusaoConta(), isNull);
      expect(vm.mensagemErroExclusao, contains('conexão'));
      expect(vm.estaAutenticado, isTrue);
      expect(vm.totalCadenas, 1);

      // 2. ExcecaoAutenticacao explícita -> expõe mensagem da exceção
      authFake.erroAoAgendarExclusaoConta = const ExcecaoAutenticacao(
        'Não foi possível excluir a conta agora.',
        ehErroUsuario: false,
      );
      expect(await vm.agendarExclusaoConta(), isNull);
      expect(vm.mensagemErroExclusao, 'Não foi possível excluir a conta agora.');

      // 2b. Exceção operacional inesperada -> registra em AppLogger e expõe mensagem genérica
      authFake.erroAoAgendarExclusaoConta = StateError('Erro inesperado');
      expect(await vm.agendarExclusaoConta(), isNull);
      expect(
        vm.mensagemErroExclusao,
        'Não foi possível excluir a conta neste momento.',
      );

      // 3. Sucesso -> retorna data UTC confirmada, limpa sessão, caderneta e erro
      authFake.erroAoAgendarExclusaoConta = null;
      final dataPrevista = DateTime.utc(2026, 12, 31, 4, 15);
      authFake.exclusaoAgendadaEmSimulada = dataPrevista;
      expect(await vm.agendarExclusaoConta(), equals(dataPrevista));
      expect(vm.mensagemErroExclusao, isNull);
      expect(vm.estaAutenticado, isFalse);
      expect(vm.totalCadenas, 0);
    });

    test('notifica ouvintes reativamente quando escutaMetadados emite atualização e remove listener no dispose', () {
      final gatilhoMetadados = ChangeNotifier();
      var picosAtuais = 1;
      final vm = HubPerfilCadernetaViewModel(
        repositorio: repositorio,
        obterTotalPicos: () => picosAtuais,
        escutaMetadados: gatilhoMetadados,
      );

      var notificacoes = 0;
      vm.addListener(() => notificacoes++);

      picosAtuais = 3;
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      gatilhoMetadados.notifyListeners();

      expect(notificacoes, equals(1));
      expect(vm.totalPicos, equals(3));

      vm.dispose();
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      gatilhoMetadados.notifyListeners();
      expect(notificacoes, equals(1));
      gatilhoMetadados.dispose();
    });

    test(
      'comCatalogo hidrata totalPicos a partir de DatasetRepository real e descarta catálogo próprio no dispose',
      () async {
        final croqui = Croqui(
          id: 'cipo',
          uid: 'croqui_cipo_uid',
          picos: [
            Pico(
              nome: 'Serra do Cipó',
              setoresOuGrupos: [
                SetorOuGrupo(
                  setor: ArquivoSetor(
                    conteudo: Setor(
                      nome: 'Fenda',
                      escaladas: [
                        Escalada(
                          uid: 'via_cipo_1',
                          viaEsportiva: ViaEsportiva(nome: 'Via 1'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
        final tempDir = await Directory.systemTemp.createTemp(
          'hub_vm_catalogo_test_',
        );
        addTearDown(() async {
          if (tempDir.existsSync()) {
            try {
              await tempDir.delete(recursive: true);
            } catch (_) {}
          }
        });
        final datasetRepo = DatasetRepository(
          editorDeCroqui: EditorDeCroqui(),
          repositorioCatalogo: RepositorioCatalogo(
            provedorCaminhoBanco: () async => '${tempDir.path}/catalogo.db',
            fabricaBanco: databaseFactoryFfi,
          ),
        );
        datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
          croquisBaixados: [croqui],
        );

        await repositorio.salvarCadena(
          Cadena.criar(
            escaladaUid: 'via_cipo_1',
            dataAscensao: DateTime(2026, 10, 1),
            tipoAscensao: TipoAscensao.aVista,
          ),
        );

        final vm = HubPerfilCadernetaViewModel.comCatalogo(
          repositorio: repositorio,
          datasetRepo: datasetRepo,
        );

        expect(vm.totalPicos, equals(1));
        expect(vm.totalCadenas, equals(1));
        expect(vm.totalCroquisSalvos, equals(1));
        expect(vm.rotuloMenuCroquisOffline, equals('Meus croquis offline (1)'));

        var notificacoes = 0;
        vm.addListener(() => notificacoes++);
        datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
          croquisBaixados: const [],
        );
        expect(notificacoes, greaterThanOrEqualTo(1));
        expect(vm.totalCroquisSalvos, equals(0));
        expect(vm.rotuloMenuCroquisOffline, equals('Meus croquis offline'));

        vm.dispose();
      },
    );

    test(
      'traduz apelido padrão e função padrão reativamente ao alternar o idioma preservando nomes customizados',
      () async {
        addTearDown(ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria);
        final vm = HubPerfilCadernetaViewModel(repositorio: repositorio);
        addTearDown(vm.dispose);

        var notificacoes = 0;
        vm.addListener(() => notificacoes++);

        expect(vm.nomeAtleta, 'Escalador');
        expect(vm.funcaoAtleta, 'Escalador');

        await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.ingles);
        expect(notificacoes, 1);
        expect(vm.nomeAtleta, 'Climber');
        expect(vm.funcaoAtleta, 'Climber');

        await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.holandes);
        expect(vm.nomeAtleta, 'Klimmer');
        expect(vm.funcaoAtleta, 'Klimmer');

        await vm.atualizarNome('Marina Pedra');
        expect(vm.nomeAtleta, 'Marina Pedra');
      },
    );

    test(
      'comCatalogo reutiliza ServicoAutenticacaoLocal.instancia quando repositorio e servicoAutenticacao não são informados',
      () async {
        RepositorioCadernetaLocal.instancia = repositorio;
        final authCompartilhado = ServicoAutenticacaoFake(
          repositorio: repositorio,
        );
        ServicoAutenticacaoLocal.instancia = authCompartilhado;
        addTearDown(() {
          ServicoAutenticacaoLocal.redefinirParaTestes();
          RepositorioCadernetaLocal.instancia = null;
        });

        await authCompartilhado.entrarComGoogle();

        final vm = HubPerfilCadernetaViewModel.comCatalogo(
          datasetRepo: DatasetRepository(editorDeCroqui: EditorDeCroqui()),
        );
        addTearDown(vm.dispose);

        await vm.atualizarNome('Atleta Integrado');
        expect(vm.nomeAtleta, 'Atleta Integrado');

        expect(await vm.agendarExclusaoConta(), isNotNull);
        expect(vm.estaAutenticado, isFalse);
      },
    );

    test(
      'não lança FlutterError quando agendarExclusaoConta falha assincronamente após dispose do ViewModel',
      () async {
        final completerExclusao = Completer<DateTime>();
        final authLento = _ServicoAutenticacaoExclusaoLenta(
          repositorio: repositorio,
          completer: completerExclusao,
        );
        final vm = HubPerfilCadernetaViewModel(
          repositorio: repositorio,
          servicoAutenticacao: authLento,
        );

        final futuroExclusao = vm.agendarExclusaoConta();
        vm.dispose();

        completerExclusao.completeError(
          const ExcecaoAutenticacao('Falha tardia', ehErroUsuario: false),
        );
        expect(await futuroExclusao, isNull);
      },
    );

    test(
      'projeta contagem reativa em memória para fixture sintética fixa de 120 croquis salvos offline sem I/O de disco',
      () {
        final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        final croquisSinteticos = List<Croqui>.generate(
          120,
          (indice) => Croqui(
            id: 'croqui_escala_$indice',
            uid: 'uid_escala_$indice',
            picos: [Pico(nome: 'Pico Escala $indice')],
          ),
        );
        datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
          croquisBaixados: croquisSinteticos,
        );

        final vm = HubPerfilCadernetaViewModel.comCatalogo(
          repositorio: repositorio,
          datasetRepo: datasetRepo,
        );
        addTearDown(vm.dispose);

        expect(vm.totalCroquisSalvos, equals(120));
        expect(
          vm.rotuloMenuCroquisOffline,
          equals('Meus croquis offline (120)'),
        );

        var notificacoes = 0;
        vm.addListener(() => notificacoes++);

        datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
          croquisBaixados: croquisSinteticos.sublist(0, 119),
        );
        expect(notificacoes, greaterThanOrEqualTo(1));
        expect(vm.totalCroquisSalvos, equals(119));
        expect(
          vm.rotuloMenuCroquisOffline,
          equals('Meus croquis offline (119)'),
        );
      },
    );
  });
}

class _ServicoAutenticacaoExclusaoLenta extends ServicoAutenticacaoFake {
  final Completer<DateTime> completer;

  _ServicoAutenticacaoExclusaoLenta({
    required super.repositorio,
    required this.completer,
  });

  @override
  Future<DateTime> agendarExclusaoConta() => completer.future;
}
