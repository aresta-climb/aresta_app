// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/filtro_caderneta.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/perfil_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/servico_compartilhamento_fake.dart';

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

  group('PerfilViewModel', () {
    test('inicializa com perfil e estatísticas do repositório', () {
      final viewModel = PerfilViewModel(repositorio: repositorio);

      expect(viewModel.perfil.autorIdPublico, isEmpty);
      expect(viewModel.perfil.autorNomePublico, '');
      expect(viewModel.modoVias, isTrue);
      expect(viewModel.historicoCadenas, isEmpty);
      expect(viewModel.estatisticas.totalCadenas, 0);
      expect(viewModel.piramideAtiva, isEmpty);

      viewModel.dispose();
    });

    test(
      'construtor padrão utiliza a instância singleton de RepositorioCadernetaLocal',
      () {
        RepositorioCadernetaLocal.instancia = repositorio;
        final viewModel = PerfilViewModel();
        expect(viewModel.repositorio, equals(repositorio));
        viewModel.dispose();
      },
    );

    test(
      'reage automaticamente a inserções e exclusões no repositório',
      () async {
        final viewModel = PerfilViewModel(
          repositorio: repositorio,
          obterGrauDaVia: (uid) => uid == 'v1' ? '7a' : 'V4',
          obterNomeDaVia: (uid) => uid == 'v1' ? 'Via Alfa' : 'Bloco Beta',
        );

        bool notificado = false;
        viewModel.addListener(() {
          notificado = true;
        });

        final c1 = Cadena.criar(
          escaladaUid: 'v1',
          dataAscensao: DateTime(2026, 9, 10),
          tipoAscensao: TipoAscensao.flash,
          tipoEscalada: TipoEscalada.guiado,
        );

        await repositorio.salvarCadena(c1);

        expect(notificado, isTrue);
        expect(viewModel.historicoCadenas.length, 1);
        expect(viewModel.estatisticas.totalCadenas, 1);
        expect(viewModel.estatisticas.maiorGrauVia, '7a');
        expect(viewModel.obterNomeEscalada('v1'), 'Via Alfa');
        expect(viewModel.obterGrauEscalada('v1'), '7a');

        // Exclui a cadena
        await viewModel.excluirCadena(c1.id);
        expect(viewModel.historicoCadenas, isEmpty);
        expect(viewModel.estatisticas.totalCadenas, 0);

        viewModel.dispose();
      },
    );

    test(
      'alterna a modalidade ativa da pirâmide entre Vias e Boulders',
      () async {
        final viewModel = PerfilViewModel(
          repositorio: repositorio,
          obterGrauDaVia: (uid) => uid == 'v1' ? '8a' : 'V7',
        );

        await repositorio.salvarCadena(
          Cadena.criar(
            escaladaUid: 'v1',
            dataAscensao: DateTime(2026, 9, 1),
            tipoAscensao: TipoAscensao.trabalhado,
            tipoEscalada: TipoEscalada.guiado,
          ),
        );
        await repositorio.salvarCadena(
          Cadena.criar(
            escaladaUid: 'b1',
            dataAscensao: DateTime(2026, 9, 2),
            tipoAscensao: TipoAscensao.flash,
            tipoEscalada: TipoEscalada.boulder,
          ),
        );

        expect(viewModel.modoVias, isTrue);
        expect(viewModel.piramideAtiva.containsKey('8a'), isTrue);
        expect(viewModel.piramideAtiva.containsKey('V7'), isFalse);

        viewModel.alternarModoModalidade(false);
        expect(viewModel.modoVias, isFalse);
        expect(viewModel.piramideAtiva.containsKey('V7'), isTrue);
        expect(viewModel.piramideAtiva.containsKey('8a'), isFalse);

        viewModel.dispose();
      },
    );

    test('permite atualizar o apelido público do escalador', () async {
      final viewModel = PerfilViewModel(repositorio: repositorio);

      await viewModel.atualizarNome('Carlos Escalador');
      expect(viewModel.perfil.autorNomePublico, 'Carlos Escalador');
      expect(repositorio.obterPerfil().autorNomePublico, 'Carlos Escalador');

      viewModel.dispose();
    });

    test(
      'obterNomeEscalada retorna identificador como fallback quando não resolvido',
      () {
        final viewModel = PerfilViewModel(repositorio: repositorio);
        expect(
          viewModel.obterNomeEscalada('sem-nome-uid'),
          'Via (sem-nome-uid)',
        );
        viewModel.dispose();
      },
    );

      test(
        'formatarDataAscensao formata datas corretamente em padrão DD/MM/AAAA',
        () {
          final viewModel = PerfilViewModel(repositorio: repositorio);
          expect(
            viewModel.formatarDataAscensao(DateTime(2026, 4, 9)),
            '09/04/2026',
          );
          viewModel.dispose();
        },
      );

      test(
        'notifica ouvintes reativamente quando escutaMetadados emite atualização e remove listener no dispose',
        () {
          final gatilhoMetadados = ValueNotifier<int>(0);
          var nomeResolvido = 'Via Inicial';
          final viewModel = PerfilViewModel(
            repositorio: repositorio,
            obterNomeDaVia: (_) => nomeResolvido,
            escutaMetadados: gatilhoMetadados,
          );

          var notificacoes = 0;
          viewModel.addListener(() => notificacoes++);

          nomeResolvido = 'Via Hidratada do Catálogo';
          gatilhoMetadados.value = 1;

          expect(notificacoes, equals(1));
          expect(
            viewModel.obterNomeEscalada('via-1'),
            equals('Via Hidratada do Catálogo'),
          );

          viewModel.dispose();
          gatilhoMetadados.value = 2;
          expect(notificacoes, equals(1));
          gatilhoMetadados.dispose();
        },
      );

      test(
        'comCatalogo hidrata nomes e graus da pirâmide a partir de DatasetRepository real e descarta catálogo no dispose',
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
                            uid: 'via_cipo_7b',
                            viaEsportiva: ViaEsportiva(
                              nome: 'Via Estelar',
                              dificuldade: GrauVia_GrauVia.BR_7B,
                            ),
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
            'perfil_vm_catalogo_test_',
          );
          addTearDown(() async {
            excluirDiretorioTemporarioSeguro(tempDir);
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
              escaladaUid: 'via_cipo_7b',
              dataAscensao: DateTime(2026, 10, 2),
              tipoAscensao: TipoAscensao.flash,
              tipoEscalada: TipoEscalada.guiado,
            ),
          );

          final viewModel = PerfilViewModel.comCatalogo(
            repositorio: repositorio,
            datasetRepo: datasetRepo,
          );

          expect(
            viewModel.obterNomeEscalada('via_cipo_7b'),
            equals('Via Estelar'),
          );
          expect(viewModel.obterGrauEscalada('via_cipo_7b'), equals('7b'));
          expect(viewModel.piramideAtiva['7b'], equals(1));

          viewModel.dispose();
        },
      );

      test(
        'formatarSubtituloAscensao, formatarCitacaoNotas, tituloSecaoHistorico e callbacks delegam ações para a Dumb UI',
        () {
          Cadena? editada;
          Cadena? excluida;
          Cadena? tocada;

          final viewModel = PerfilViewModel(
            repositorio: repositorio,
            aoEditarCadena: (c) => editada = c,
            aoExcluirCadena: (c) => excluida = c,
            aoTocarVia: (c) => tocada = c,
          );
          final cUmaTentativa = Cadena.criar(
            escaladaUid: 'v1',
            dataAscensao: DateTime(2026, 4, 9),
            tipoAscensao: TipoAscensao.aVista,
            tipoEscalada: TipoEscalada.guiado,
            tentativas: 1,
            notasPrivadas: 'Crux técnico',
          );
          final cVariasTentativas = Cadena.criar(
            escaladaUid: 'v2',
            dataAscensao: DateTime(2026, 4, 10),
            tipoAscensao: TipoAscensao.trabalhado,
            tipoEscalada: TipoEscalada.boulder,
            tentativas: 3,
            notasPrivadas: '',
          );

          expect(viewModel.tituloSecaoHistorico, 'Histórico de Ascensões (0)');
          expect(
            viewModel.formatarSubtituloAscensao(cUmaTentativa),
            '09/04/2026 • Guiado • 1 tentativa',
          );
          expect(
            viewModel.formatarSubtituloAscensao(cVariasTentativas),
            '10/04/2026 • Boulder • 3 tentativas',
          );
          expect(
            viewModel.formatarCitacaoNotas(cUmaTentativa),
            '“Crux técnico”',
          );
          expect(viewModel.formatarCitacaoNotas(cVariasTentativas), isNull);

          expect(viewModel.possuiCallbackEditar, isTrue);
          expect(viewModel.possuiCallbackExcluir, isTrue);
          expect(viewModel.possuiCallbackTocarVia, isTrue);

          viewModel.editarCadena(cUmaTentativa);
          viewModel.solicitarExclusaoCadena(cUmaTentativa);
          viewModel.tocarVia(cUmaTentativa);

          expect(editada, equals(cUmaTentativa));
          expect(excluida, equals(cUmaTentativa));
          expect(tocada, equals(cUmaTentativa));

          final vmEdicao = viewModel.criarViewModelEdicao(cUmaTentativa);
          expect(vmEdicao.editando, isTrue);
          vmEdicao.dispose();
          viewModel.dispose();
        },
      );

      test(
        'acompanha alertas criados e confirmados na Caderneta com janela de Desfazer, expiração, falha de sync e dispose',
        () async {
          final comunidade = await criarInteracoesViaRealTeste(
            repositorioCaderneta: repositorio,
          );
          final repoAlertas = comunidade.repositorio;
          comunidade.prefsPlataforma.erroAoGravar = StateError(
            'Sync offline adiado',
          );
          final vm = PerfilViewModel(
            repositorio: repositorio,
            repositorioInteracoes: repoAlertas,
            duracaoJanelaDesfazer: const Duration(milliseconds: 50),
          );
          await Future<void>.delayed(Duration.zero);
          comunidade.prefsPlataforma.erroAoGravar = null;

          final alerta1 = await repoAlertas.reportarAlerta(
            picoId: 'serra_do_cipo',
            escaladaUid: 'viaFaraoUid001',
            categoria: CategoriaAlertaSeguranca.fauna,
            detalhe: 'Colmeia na 4ª costura',
          );
          final alerta2 = await repoAlertas.reportarAlerta(
            picoId: 'serra_do_cipo',
            escaladaUid: 'viaLunarUid002',
            categoria: CategoriaAlertaSeguranca.rochaAgarraInstavel,
          );
          expect(vm.meusAlertas, hasLength(2));
          expect(vm.tituloSecaoMeusAlertas, 'Meus Alertas na Rocha (2)');

          // Desfazer restaura ativo imediatamente
          vm.iniciarResolucaoMeuAlertaComDesfazer(alerta1);
          expect(
            vm.meusAlertas.firstWhere((m) => m.alerta.uid == alerta1.uid).ativo,
            isFalse,
          );
          vm.desfazerResolucaoMeuAlerta(alerta1.uid);
          expect(
            vm.meusAlertas.firstWhere((m) => m.alerta.uid == alerta1.uid).ativo,
            isTrue,
          );

          // Expiração definitiva do timer
          vm.iniciarResolucaoMeuAlertaComDesfazer(alerta1);
          await Future<void>.delayed(const Duration(milliseconds: 70));
          expect(repoAlertas.obterDadosEscalada('viaFaraoUid001').alertasAtivos, isEmpty);

          // Edição e exclusão direta em Meus Alertas na Caderneta (com sucesso e com falha)
          final alerta3 = await repoAlertas.reportarAlerta(
            picoId: 'serra_do_cipo',
            escaladaUid: 'viaSolarUid003',
            categoria: CategoriaAlertaSeguranca.fauna,
            detalhe: 'Marimbondos',
          );
          expect(
            await vm.editarMeuAlerta(
              alerta3,
              CategoriaAlertaSeguranca.protecaoPrecaria,
              detalhe: 'Grampo 2 girando',
            ),
            isTrue,
          );
          expect(
            vm.meusAlertas
                .firstWhere((m) => m.alerta.uid == alerta3.uid)
                .alerta
                .detalhe,
            'Grampo 2 girando',
          );

          comunidade.prefsPlataforma.erroAoGravar = StateError(
            'Erro ao editar',
          );
          expect(
            await vm.editarMeuAlerta(
              alerta3,
              CategoriaAlertaSeguranca.fauna,
            ),
            isFalse,
          );
          comunidade.prefsPlataforma.erroAoGravar = null;
          final alertaInexistente = AlertaSegurancaVia.criar(
            uid: 'alertaInex0099',
            escaladaUid: 'viaSolarUid003',
            picoId: 'serra_do_cipo',
            categoria: CategoriaAlertaSeguranca.fauna,
            autorIdPublico: 'outroAutor0001',
          );
          expect(await vm.excluirMeuAlerta(alertaInexistente), isFalse);

          vm.iniciarResolucaoMeuAlertaComDesfazer(alerta3);
          expect(await vm.excluirMeuAlerta(alerta3), isTrue);
          expect(
            vm.meusAlertas.any((m) => m.alerta.uid == alerta3.uid),
            isFalse,
          );

          // Resolução pendente no dispose também efetiva confirmação propagando picoId
          vm.iniciarResolucaoMeuAlertaComDesfazer(alerta2);
          vm.dispose();
          await Future<void>.delayed(Duration.zero);
          expect(repoAlertas.obterDadosEscalada('viaLunarUid002').alertasAtivos, isEmpty);

          // Resolve picoId via callbacks quando alerta não traz picoId embutido, e falha rápido se irrecuperável
          final alertaSemPico = AlertaSegurancaVia.criar(
            uid: 'alertaSemPico1',
            escaladaUid: 'viaResolvida01',
            categoria: CategoriaAlertaSeguranca.fauna,
            autorIdPublico: repoAlertas.autorIdPublicoAtual,
          );
          semearComunidadeEscaladaNoLeitor(
            comunidade.leitorComunidade,
            picoId: 'pico_assincrono',
            escaladaUid: 'viaResolvida01',
            alertasAtivos: [
              AlertaAtivoComunidade(
                uid: 'alertaSemPico1',
                categoria: CategoriaAlertaComunidade_Enum.FAUNA,
                autorIdPublico: repoAlertas.autorIdPublicoAtual,
                autorNomePublico: 'Escalador Teste',
                criadoEm: '2026-11-20T12:00:00Z',
                confirmadoresUids: [repoAlertas.autorIdPublicoAtual],
              ),
            ],
            notificar: false,
          );
          await repoAlertas.sincronizarEscalada(
            'viaResolvida01',
            picoId: 'pico_assincrono',
          );
          final vmResolver = PerfilViewModel(
            repositorio: repositorio,
            repositorioInteracoes: repoAlertas,
            obterPicoIdDaVia: (uid) =>
                uid == 'viaSincrona001' ? 'pico_sincrono' : null,
            resolverPicoIdDaVia: (uid) async =>
                uid == 'viaResolvida01' ? 'pico_assincrono' : null,
          );
          expect(
            await vmResolver.editarMeuAlerta(
              alertaSemPico,
              CategoriaAlertaSeguranca.protecaoPrecaria,
            ),
            isTrue,
          );
          expect(
            repoAlertas
                .obterDadosEscalada('viaResolvida01')
                .alertasAtivos
                .single
                .categoria,
            CategoriaAlertaSeguranca.protecaoPrecaria,
          );

          final alertaSincrono = AlertaSegurancaVia.criar(
            uid: 'alertaSincron1',
            escaladaUid: 'viaSincrona001',
            categoria: CategoriaAlertaSeguranca.fauna,
            autorIdPublico: repoAlertas.autorIdPublicoAtual,
          );
          semearComunidadeEscaladaNoLeitor(
            comunidade.leitorComunidade,
            picoId: 'pico_sincrono',
            escaladaUid: 'viaSincrona001',
            alertasAtivos: [
              AlertaAtivoComunidade(
                uid: 'alertaSincron1',
                categoria: CategoriaAlertaComunidade_Enum.FAUNA,
                autorIdPublico: repoAlertas.autorIdPublicoAtual,
                autorNomePublico: 'Escalador Teste',
                criadoEm: '2026-11-20T12:00:00Z',
                confirmadoresUids: [repoAlertas.autorIdPublicoAtual],
              ),
            ],
            notificar: false,
          );
          await repoAlertas.sincronizarEscalada(
            'viaSincrona001',
            picoId: 'pico_sincrono',
          );
          expect(
            await vmResolver.editarMeuAlerta(
              alertaSincrono,
              CategoriaAlertaSeguranca.rochaAgarraInstavel,
            ),
            isTrue,
          );
          vmResolver.iniciarResolucaoMeuAlertaComDesfazer(alertaSincrono);

          final alertaOrfao = AlertaSegurancaVia.criar(
            uid: 'alertaOrfao001',
            escaladaUid: 'viaSemPico0001',
            categoria: CategoriaAlertaSeguranca.fauna,
            autorIdPublico: repoAlertas.autorIdPublicoAtual,
          );
          expect(
            await vmResolver.editarMeuAlerta(
              alertaOrfao,
              CategoriaAlertaSeguranca.protecaoPrecaria,
            ),
            isFalse,
          );
          expect(await vmResolver.excluirMeuAlerta(alertaOrfao), isFalse);
          vmResolver.iniciarResolucaoMeuAlertaComDesfazer(alertaOrfao);
          vmResolver.dispose();
          await Future<void>.delayed(Duration.zero);
          expect(
            comunidade.clienteRemoto.itensInseridos.any(
              (i) => i.picoId == 'pico_sincrono',
            ),
            isTrue,
          );
        },
      );

      test(
        'classifica erro de sincronização inicial e supervisiona confirmarAlerta no timer e no dispose via AppLogger',
        () async {
          final mockLogger = AppLoggerFake();
          AppLogger.instance = mockLogger;
          addTearDown(AppLogger.resetForTesting);

          final comunidade = await criarInteracoesViaRealTeste(
            repositorioCaderneta: repositorio,
          );
          final repoAlertas = comunidade.repositorio;
          final alertaA = await repoAlertas.reportarAlerta(
            picoId: 'serra_do_cipo',
            escaladaUid: 'viaSupAlerta01',
            categoria: CategoriaAlertaSeguranca.fauna,
          );
          final alertaB = await repoAlertas.reportarAlerta(
            picoId: 'serra_do_cipo',
            escaladaUid: 'viaSupAlerta02',
            categoria: CategoriaAlertaSeguranca.protecaoPrecaria,
          );

          final errosZona = <Object>[];
          await runZonedGuarded(() async {
            // 1. Falha inesperada (não-offline) na sincronização inicial deve ir para logError (Sentry), não logAviso
            comunidade.prefsPlataforma.erroAoGravar = StateError(
              'Bug de contrato em alertas',
            );
            final vm = PerfilViewModel(
              repositorio: repositorio,
              repositorioInteracoes: repoAlertas,
              duracaoJanelaDesfazer: const Duration(milliseconds: 25),
            );
            await Future<void>.delayed(const Duration(milliseconds: 20));

            // 2. Falha em confirmarAlerta no timer de desfazer e no dispose não vaza para a Zone
            vm.iniciarResolucaoMeuAlertaComDesfazer(alertaA);
            await Future<void>.delayed(const Duration(milliseconds: 50));

            vm.iniciarResolucaoMeuAlertaComDesfazer(alertaB);
            vm.dispose();
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }, (erro, _) {
            errosZona.add(erro);
          });

          expect(errosZona, isEmpty);
          expect(mockLogger.recordedErrors.length, greaterThanOrEqualTo(3));
        },
      );

      test(
        'comCatalogo filtra dinamicamente resumo, pirâmide e histórico preservando meusAlertas intactos e exporta CSV via ServicoCompartilhamento',
        () async {
          final tempDir = await Directory.systemTemp.createTemp(
            'perfil_vm_filtro_csv_test_',
          );
          addTearDown(() => excluirDiretorioTemporarioSeguro(tempDir));

          final croquiCipo = Croqui(
            id: 'cipo',
            uid: 'crqCipoUid0001',
            picos: [
              Pico(
                nome: 'Serra do Cipó',
                setoresOuGrupos: [
                  SetorOuGrupo(
                    setor: ArquivoSetor(
                      conteudo: Setor(
                        nome: 'Setor Grande',
                        escaladas: [
                          Escalada(
                            uid: 'viaCipoUid0001',
                            viaEsportiva: ViaEsportiva(
                              nome: 'Fenda da Águia',
                              dificuldade: GrauVia_GrauVia.BR_7B,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
          final croquiIgarape = Croqui(
            id: 'igarape',
            uid: 'crqIgarape0002',
            picos: [
              Pico(
                nome: 'Pedra Grande',
                setoresOuGrupos: [
                  SetorOuGrupo(
                    setor: ArquivoSetor(
                      conteudo: Setor(
                        nome: 'Família I',
                        escaladas: [
                          Escalada(
                            uid: 'boulderIga0002',
                            boulder: Boulder(
                              nome: 'Bloco Democracia',
                              dificuldade: GrauBoulder_GrauBoulder.V5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );

          final datasetRepo = DatasetRepository(
            editorDeCroqui: EditorDeCroqui(),
            repositorioCatalogo: RepositorioCatalogo(
              provedorCaminhoBanco: () async => '${tempDir.path}/catalogo.db',
              fabricaBanco: databaseFactoryFfi,
            ),
          );
          datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
            croquisBaixados: [croquiCipo, croquiIgarape],
          );

          await repositorio.salvarCadena(
            Cadena.criar(
              escaladaUid: 'viaCipoUid0001',
              dataAscensao: DateTime(2026, 8, 12),
              tipoAscensao: TipoAscensao.aVista,
              tipoEscalada: TipoEscalada.guiado,
              notasPrivadas: 'Calcanhar esquerdo',
            ),
          );
          await repositorio.salvarCadena(
            Cadena.criar(
              escaladaUid: 'boulderIga0002',
              dataAscensao: DateTime(2025, 6, 3),
              tipoAscensao: TipoAscensao.flash,
              tipoEscalada: TipoEscalada.boulder,
            ),
          );

          final comunidade = await criarInteracoesViaRealTeste(
            repositorioCaderneta: repositorio,
          );
          await comunidade.repositorio.reportarAlerta(
            picoId: 'igarape',
            escaladaUid: 'boulderIga0002',
            categoria: CategoriaAlertaSeguranca.fauna,
          );

          final shareFake = ServicoCompartilhamentoFake();
          final vm = PerfilViewModel.comCatalogo(
            repositorio: repositorio,
            repositorioInteracoes: comunidade.repositorio,
            datasetRepo: datasetRepo,
            servicoCompartilhamento: shareFake,
            relogio: () => DateTime(2027, 1, 2),
          );
          addTearDown(vm.dispose);

          expect(vm.possuiFiltroAtivo, isFalse);
          expect(vm.totalCadenasBruto, equals(2));
          expect(vm.historicoCadenas, hasLength(2));
          expect(vm.anosDisponiveisFiltro, equals([2026, 2025]));
          expect(
            vm.picosDisponiveisFiltro.map((p) => p.nomePico),
            equals(['Pedra Grande', 'Serra do Cipó']),
          );

          // Aplica filtros combinados: apenas 2026 + Serra do Cipó + Guiado + À Vista + busca
          vm.alternarPicoFiltro('crqCipoUid0001');
          vm.alternarAnoFiltro(2026);
          vm.alternarEstiloFiltro(TipoAscensao.aVista);
          vm.alternarModalidadeFiltro(TipoEscalada.guiado);
          vm.definirTermoBusca('cipo calcanhar');

          expect(vm.possuiFiltroAtivo, isTrue);
          expect(vm.historicoCadenas, hasLength(1));
          expect(vm.estatisticas.totalCadenas, equals(1));
          expect(vm.estatisticas.maiorGrauVia, equals('7b'));
          expect(vm.estatisticas.maiorGrauBoulder, isNull);
          expect(
            vm.textoBannerFiltroAtivo,
            equals('Mostrando 1 de 2 registros'),
          );
          // Meus Alertas permanece intacto mesmo pertencendo ao croqui filtrado fora!
          expect(vm.meusAlertas, hasLength(1));

          final statusCsv = await vm.exportarCsvCaderneta(
            escopo: EscopoExportacaoCsvCaderneta.apenasFiltroAtual,
          );
          expect(statusCsv, equals(StatusExportacaoCsvCaderneta.sucesso));
          expect(vm.exportandoCsv, isFalse);
          expect(shareFake.arquivosCsvCompartilhados, hasLength(1));

          vm.limparFiltros();
          expect(vm.possuiFiltroAtivo, isFalse);
          expect(vm.historicoCadenas, hasLength(2));
          expect(vm.estatisticas.maiorGrauBoulder, equals('V5'));

          // Fallback leve quando PerfilViewModel é instanciado apenas com obterNomeDaVia/obterGrauDaVia
          final vmLeve = PerfilViewModel(
            repositorio: repositorio,
            obterNomeDaVia: (uid) => uid == 'viaCipoUid0001' ? 'Via Leve' : null,
            obterGrauDaVia: (uid) => uid == 'viaCipoUid0001' ? '7b' : null,
          );
          vmLeve.definirTermoBusca('leve');
          expect(vmLeve.historicoCadenas, hasLength(1));
          vmLeve.dispose();

          // Exercita defaults singleton de PerfilViewModel.comCatalogo()
          RepositorioCadernetaLocal.instancia = repositorio;
          final vmPadrao = PerfilViewModel.comCatalogo();
          expect(vmPadrao.repositorio, same(repositorio));
          vmPadrao.dispose();
        },
      );
  });
}
