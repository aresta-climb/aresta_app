// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/catalogo.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/services/caderneta/catalogo_vias_caderneta.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/path_provider_platform_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dirTemp;
  late RepositorioCadernetaLocal repoCaderneta;
  late RepositorioCatalogo repoCatalogo;

  setUp(() async {
    dirTemp = await Directory.systemTemp.createTemp(
      'catalogo_vias_caderneta_test_',
    );
    PathProviderPlatform.instance = PathProviderPlatformFake(dirTemp.path, caminhoTemporario: '${dirTemp.path}/temp');
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
    await repoCaderneta.inicializar();

    repoCatalogo = RepositorioCatalogo(
      provedorCaminhoBanco: () async => '${dirTemp.path}/catalogo.db',
      fabricaBanco: databaseFactoryFfi,
    );
  });

  tearDown(() async {
    await repoCatalogo.fechar();
    excluirDiretorioTemporarioSeguro(dirTemp);
  });

  group('CatalogoViasCaderneta', () {
    test('retorna zero picos distintos e metadados nulos quando a caderneta está vazia', () async {
      final catalogoVias = CatalogoViasCaderneta(
        repositorioCaderneta: repoCaderneta,
        repositorioCatalogo: repoCatalogo,
      );
      await catalogoVias.atualizar();

      expect(catalogoVias.obterTotalPicosDistintos(), equals(0));
      expect(catalogoVias.obterNomeDaVia('uidInexistente'), isNull);
      expect(catalogoVias.obterGrauDaVia('uidInexistente'), isNull);
      expect(catalogoVias.obterCroquiUidDaVia('uidInexistente'), isNull);
      expect(catalogoVias.obterNomePicoDaVia('uidInexistente'), isNull);
      expect(catalogoVias.obterNomeSetorDaVia('uidInexistente'), isNull);
      expect(catalogoVias.obterMetadadosDaVia('uidInexistente'), isNull);

      catalogoVias.dispose();
    });

    test('hidrata nomes, graus normalizados e picos distintos a partir do catalogo.db SQLite real', () async {
      await repoCatalogo.aplicarDelta(
        const RespostaSyncCatalogo(
          acao: 'apply_delta',
          versaoDestino: 'v1',
          upserts: UpsertsSyncCatalogo(
            croquis: [
              CatalogoCroqui(
                croquiUid: 'croquiPedraR14',
                idSlug: 'br_mg_sabara_pedra_rachada',
                nome: 'Pedra Rachada',
              ),
              CatalogoCroqui(
                croquiUid: 'croquiSerraC14',
                idSlug: 'br_mg_serra_do_cipo',
                nome: 'Serra do Cipó',
              ),
            ],
            entidades: [
              CatalogoEntidade(
                uid: 'setorPedra0001',
                tipo: 'setor',
                croquiUid: 'croquiPedraR14',
                nome: 'Setor Clássico',
              ),
              CatalogoEntidade(
                uid: 'viaPedra1NanoX',
                tipo: 'escalada',
                croquiUid: 'croquiPedraR14',
                setorUid: 'setorPedra0001',
                nome: 'Via Deslize',
                escaladaGrau: '6sup',
                escaladaTipo: 'esportiva',
              ),
              CatalogoEntidade(
                uid: 'blocoPedra2Nan',
                tipo: 'escalada',
                croquiUid: 'croquiPedraR14',
                nome: 'Bloco da Gruta',
                escaladaGrau: 'v4',
                escaladaTipo: 'boulder',
              ),
              CatalogoEntidade(
                uid: 'viaCipo1NanoXY',
                tipo: 'escalada',
                croquiUid: 'croquiSerraC14',
                nome: 'Fenda do Cipó',
                escaladaGrau: '7b',
                escaladaTipo: 'tradicional',
              ),
              CatalogoEntidade(
                uid: 'highlineCipo1X',
                tipo: 'escalada',
                croquiUid: 'croquiSerraC14',
                nome: 'Fita Aérea',
                escaladaGrau: '45m',
                escaladaTipo: 'highline',
              ),
            ],
          ),
        ),
      );

      await repoCaderneta.salvarCadena(
        Cadena.criar(
          escaladaUid: 'viaPedra1NanoX',
          dataAscensao: DateTime(2026, 10, 1),
          tipoAscensao: TipoAscensao.aVista,
          tipoEscalada: TipoEscalada.guiado,
        ),
      );
      await repoCaderneta.salvarCadena(
        Cadena.criar(
          escaladaUid: 'blocoPedra2Nan',
          dataAscensao: DateTime(2026, 10, 2),
          tipoAscensao: TipoAscensao.flash,
          tipoEscalada: TipoEscalada.boulder,
        ),
      );

      final catalogoVias = CatalogoViasCaderneta(
        repositorioCaderneta: repoCaderneta,
        repositorioCatalogo: repoCatalogo,
      );
      await catalogoVias.atualizar();

      // Duas escaladas no mesmo croqui contam como 1 pico distinto
      expect(catalogoVias.obterTotalPicosDistintos(), equals(1));
      expect(catalogoVias.obterNomeDaVia('viaPedra1NanoX'), equals('Via Deslize'));
      expect(
        catalogoVias.obterPicoIdDaVia('viaPedra1NanoX'),
        equals('br_mg_sabara_pedra_rachada'),
      );
      expect(
        catalogoVias.obterPicoIdDaVia('viaPedra1NanoX'),
        isNot(equals('croquiPedraR14')),
      );
      // Normaliza '6sup' do catálogo para '6ºsup' compatível com a pirâmide de graus
      expect(catalogoVias.obterGrauDaVia('viaPedra1NanoX'), equals('6ºsup'));
      expect(
        catalogoVias.obterCroquiUidDaVia('viaPedra1NanoX'),
        equals('croquiPedraR14'),
      );
      expect(
        catalogoVias.obterNomePicoDaVia('viaPedra1NanoX'),
        equals('Pedra Rachada'),
      );
      expect(
        catalogoVias.obterNomeSetorDaVia('viaPedra1NanoX'),
        equals('Setor Clássico'),
      );
      final metaPedra = catalogoVias.obterMetadadosDaVia('viaPedra1NanoX');
      expect(metaPedra?.nomeVia, equals('Via Deslize'));
      expect(metaPedra?.grauOficial, equals('6ºsup'));
      expect(metaPedra?.nomePico, equals('Pedra Rachada'));
      expect(metaPedra?.nomeSetor, equals('Setor Clássico'));
      expect(metaPedra?.croquiUid, equals('croquiPedraR14'));
      expect(catalogoVias.obterNomeDaVia('blocoPedra2Nan'), equals('Bloco da Gruta'));
      expect(catalogoVias.obterNomeSetorDaVia('blocoPedra2Nan'), isNull);
      expect(catalogoVias.obterGrauDaVia('blocoPedra2Nan'), equals('V4'));

      // Ao salvar cadena em um segundo pico e em highline, reage automaticamente
      var notificou = false;
      catalogoVias.addListener(() => notificou = true);

      await repoCaderneta.salvarCadena(
        Cadena.criar(
          escaladaUid: 'viaCipo1NanoXY',
          dataAscensao: DateTime(2026, 10, 3),
          tipoAscensao: TipoAscensao.trabalhado,
          tipoEscalada: TipoEscalada.guiado,
        ),
      );
      await repoCaderneta.salvarCadena(
        Cadena.criar(
          escaladaUid: 'highlineCipo1X',
          dataAscensao: DateTime(2026, 10, 4),
          tipoAscensao: TipoAscensao.trabalhado,
          tipoEscalada: TipoEscalada.guiado,
        ),
      );
      await catalogoVias.atualizar();

      expect(notificou, isTrue);
      expect(catalogoVias.obterTotalPicosDistintos(), equals(2));
      expect(catalogoVias.obterNomeDaVia('viaCipo1NanoXY'), equals('Fenda do Cipó'));
      expect(catalogoVias.obterGrauDaVia('viaCipo1NanoXY'), equals('7b'));
      // Highline não possui grau esportivo de escalada para a pirâmide
      expect(catalogoVias.obterNomeDaVia('highlineCipo1X'), equals('Fita Aérea'));
      expect(catalogoVias.obterGrauDaVia('highlineCipo1X'), isNull);

      catalogoVias.dispose();
    });

    test('recarrega metadados reativamente quando o catalogo.db recebe um delta sync', () async {
      await repoCatalogo.aplicarDelta(
        const RespostaSyncCatalogo(
          acao: 'apply_delta',
          versaoDestino: 'v1',
          upserts: UpsertsSyncCatalogo(
            croquis: [
              CatalogoCroqui(
                croquiUid: 'croquiDelta001',
                idSlug: 'br_rj_urca',
                nome: 'Morro da Urca',
              ),
            ],
            entidades: [
              CatalogoEntidade(
                uid: 'viaMutavel0001',
                tipo: 'escalada',
                croquiUid: 'croquiDelta001',
                nome: 'Nome Antigo',
                escaladaGrau: '5',
                escaladaTipo: 'tradicional',
              ),
            ],
          ),
        ),
      );

      await repoCaderneta.salvarCadena(
        Cadena.criar(
          escaladaUid: 'viaMutavel0001',
          dataAscensao: DateTime(2026, 10, 5),
          tipoAscensao: TipoAscensao.flash,
          tipoEscalada: TipoEscalada.guiado,
        ),
      );

      final catalogoVias = CatalogoViasCaderneta(
        repositorioCaderneta: repoCaderneta,
        repositorioCatalogo: repoCatalogo,
      );
      await catalogoVias.atualizar();

      expect(catalogoVias.obterNomeDaVia('viaMutavel0001'), equals('Nome Antigo'));
      expect(catalogoVias.obterGrauDaVia('viaMutavel0001'), equals('5º'));

      await repoCatalogo.aplicarDelta(
        const RespostaSyncCatalogo(
          acao: 'apply_delta',
          versaoDestino: 'v2',
          upserts: UpsertsSyncCatalogo(
            croquis: [],
            entidades: [
              CatalogoEntidade(
                uid: 'viaMutavel0001',
                tipo: 'escalada',
                croquiUid: 'croquiDelta001',
                nome: 'Via K2',
                escaladaGrau: '5sup/6a',
                escaladaTipo: 'tradicional',
              ),
            ],
          ),
        ),
      );
      await catalogoVias.atualizar();

      expect(catalogoVias.obterNomeDaVia('viaMutavel0001'), equals('Via K2'));
      expect(catalogoVias.obterGrauDaVia('viaMutavel0001'), equals('5ºsup/6a'));

      // Delta com dados equivalentes para a mesma escalada não dispara notificação redundante pós-hidratação
      var notificacoes = 0;
      catalogoVias.addListener(() => notificacoes++);
      await repoCatalogo.aplicarDelta(
        const RespostaSyncCatalogo(
          acao: 'apply_delta',
          versaoDestino: 'v3',
          upserts: UpsertsSyncCatalogo(
            croquis: [
              CatalogoCroqui(
                croquiUid: 'croquiDelta002',
                idSlug: 'br_rj_babilonia',
                nome: 'Morro da Babilônia',
              ),
            ],
            entidades: [
              CatalogoEntidade(
                uid: 'setorDelta0001',
                tipo: 'setor',
                croquiUid: 'croquiDelta001',
                nome: 'Setor Leste',
              ),
              CatalogoEntidade(
                uid: 'setorDelta0002',
                tipo: 'setor',
                croquiUid: 'croquiDelta002',
                nome: 'Setor Norte',
              ),
              CatalogoEntidade(
                uid: 'viaMutavel0001',
                tipo: 'escalada',
                croquiUid: 'croquiDelta001',
                nome: 'Via K2',
                escaladaGrau: '5sup/6a',
                escaladaTipo: 'tradicional',
              ),
            ],
          ),
        ),
      );
      await catalogoVias.atualizar();
      expect(notificacoes, equals(1));
      expect(catalogoVias.obterNomeDaVia('viaMutavel0001'), equals('Via K2'));
      expect(catalogoVias.obterGrauDaVia('viaMutavel0001'), equals('5ºsup/6a'));

      // Cada campo individual de _DadosEscaladaCatalogo (nome, grau, setor, nomePico, picoId, croquiUid)
      // dispara notificação pós-hidratação quando alterado isoladamente
      Future<void> validarMudancaIsolada({
        required String versao,
        List<CatalogoCroqui> croquis = const [],
        required CatalogoEntidade entidade,
      }) async {
        notificacoes = 0;
        await repoCatalogo.aplicarDelta(
          RespostaSyncCatalogo(
            acao: 'apply_delta',
            versaoDestino: versao,
            upserts: UpsertsSyncCatalogo(
              croquis: croquis,
              entidades: [entidade],
            ),
          ),
        );
        await catalogoVias.atualizar();
        expect(notificacoes, equals(2), reason: 'Mudança em $versao deve notificar pós-hidratação');
      }

      // 1) Mudança apenas em nome
      await validarMudancaIsolada(
        versao: 'v4_nome',
        entidade: const CatalogoEntidade(
          uid: 'viaMutavel0001',
          tipo: 'escalada',
          croquiUid: 'croquiDelta001',
          nome: 'Via K2 Renovada',
          escaladaGrau: '5sup/6a',
          escaladaTipo: 'tradicional',
        ),
      );
      // 2) Mudança apenas em grau
      await validarMudancaIsolada(
        versao: 'v5_grau',
        entidade: const CatalogoEntidade(
          uid: 'viaMutavel0001',
          tipo: 'escalada',
          croquiUid: 'croquiDelta001',
          nome: 'Via K2 Renovada',
          escaladaGrau: '6b',
          escaladaTipo: 'tradicional',
        ),
      );
      // 3) Mudança apenas em setorUid -> nomeSetor
      await validarMudancaIsolada(
        versao: 'v6_setor',
        entidade: const CatalogoEntidade(
          uid: 'viaMutavel0001',
          tipo: 'escalada',
          croquiUid: 'croquiDelta001',
          setorUid: 'setorDelta0001',
          nome: 'Via K2 Renovada',
          escaladaGrau: '6b',
          escaladaTipo: 'tradicional',
        ),
      );
      // 4) Mudança apenas em nomePico (mesmo croquiUid e idSlug)
      await validarMudancaIsolada(
        versao: 'v7_nome_pico',
        croquis: const [
          CatalogoCroqui(
            croquiUid: 'croquiDelta001',
            idSlug: 'br_rj_urca',
            nome: 'Morro da Urca Oficial',
          ),
        ],
        entidade: const CatalogoEntidade(
          uid: 'viaMutavel0001',
          tipo: 'escalada',
          croquiUid: 'croquiDelta001',
          setorUid: 'setorDelta0001',
          nome: 'Via K2 Renovada',
          escaladaGrau: '6b',
          escaladaTipo: 'tradicional',
        ),
      );
      // 5) Mudança apenas em picoId (idSlug) mantendo croquiUid e nomePico
      await validarMudancaIsolada(
        versao: 'v8_pico_id',
        croquis: const [
          CatalogoCroqui(
            croquiUid: 'croquiDelta001',
            idSlug: 'br_rj_morro_da_urca',
            nome: 'Morro da Urca Oficial',
          ),
        ],
        entidade: const CatalogoEntidade(
          uid: 'viaMutavel0001',
          tipo: 'escalada',
          croquiUid: 'croquiDelta001',
          setorUid: 'setorDelta0001',
          nome: 'Via K2 Renovada',
          escaladaGrau: '6b',
          escaladaTipo: 'tradicional',
        ),
      );
      // 6) Mudança apenas em croquiUid (mantendo idSlug e nomePico idênticos no destino)
      await validarMudancaIsolada(
        versao: 'v9_croqui_uid',
        croquis: const [
          CatalogoCroqui(
            croquiUid: 'croquiDelta002',
            idSlug: 'br_rj_morro_da_urca',
            nome: 'Morro da Urca Oficial',
          ),
        ],
        entidade: const CatalogoEntidade(
          uid: 'viaMutavel0001',
          tipo: 'escalada',
          croquiUid: 'croquiDelta002',
          setorUid: 'setorDelta0001',
          nome: 'Via K2 Renovada',
          escaladaGrau: '6b',
          escaladaTipo: 'tradicional',
        ),
      );

      // 7) Remoção da escalada do catálogo invalida entrada anterior e notifica pós-hidratação
      notificacoes = 0;
      await repoCatalogo.aplicarDelta(
        const RespostaSyncCatalogo(
          acao: 'apply_delta',
          versaoDestino: 'v10_remocao',
          deletes: DeletesSyncCatalogo(
            croquis: [],
            entidades: ['viaMutavel0001'],
          ),
        ),
      );
      await catalogoVias.atualizar();
      expect(notificacoes, equals(2));
      expect(catalogoVias.obterNomeDaVia('viaMutavel0001'), isNull);

      catalogoVias.dispose();
    });

    test('utiliza croquis carregados no DatasetRepository como fallback síncrono imediato e contabiliza mínimo de 1 pico para UID desconhecido', () async {
      final datasetRepo = DatasetRepository(
        editorDeCroqui: EditorDeCroqui(),
        repositorioCatalogo: repoCatalogo,
      );

      final viaDireta = Escalada(
        uid: 'viaOffline0001',
        viaEsportiva: ViaEsportiva(
          nome: 'Via da Sessão Offline',
          dificuldade: GrauVia_GrauVia.BR_7C,
        ),
      );
      final blocoEmGrupo = Escalada(
        uid: 'blocoOnline001',
        boulder: Boulder(
          nome: 'Boulder do Grupo Online',
          dificuldade: GrauBoulder_GrauBoulder.VB_BARRA_V0,
        ),
      );

      final croquiBaixado = Croqui(
        id: 'br_sp_sao_bento',
        uid: 'croquiBaixado1',
        nome: '',
        picos: [
          Pico(
            nome: 'Pedra do Baú',
            setoresOuGrupos: [
              SetorOuGrupo(
                setor: ArquivoSetor(
                  conteudo: Setor(
                    uid: 'setorBaixado01',
                    nome: 'Face Sul',
                    escaladas: [viaDireta],
                  ),
                ),
              ),
            ],
          ),
        ],
      );

      final croquiOnline = Croqui(
        id: 'br_mg_ouro_preto',
        nome: 'Ouro Preto',
        picos: [
          Pico(
            nome: 'Ouro Preto',
            setoresOuGrupos: [
              SetorOuGrupo(
                grupo: ArquivoGrupo(
                  conteudo: Grupo(
                    uid: 'grupoOnline001',
                    nome: 'Grupo Central',
                    setores: [
                      ArquivoSetor(
                        conteudo: Setor(
                          uid: 'setorOnline001',
                          nome: 'Setor Blocos',
                          escaladas: [blocoEmGrupo],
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

      datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
        picosBaixados: [
          ResumoPico(
            id: 'br_sp_sao_bento',
            nome: 'Pedra do Baú',
            local: 'SP',
            isDownloaded: true,
            croqui: croquiBaixado,
          ),
        ],
        picosDisponiveis: const [],
        croquisBaixados: [croquiBaixado],
      );
      datasetRepo.gerenciadorSessaoOnline.registrarCroquiOnline(
        'br_mg_ouro_preto',
        croquiOnline,
      );

      // 1) Primeiro testa UID totalmente desconhecido: garante mínimo seguro de 1 pico quando há cadena
      await repoCaderneta.salvarCadena(
        Cadena.criar(
          escaladaUid: 'uidSemCatalogo',
          dataAscensao: DateTime(2026, 10, 1),
          tipoAscensao: TipoAscensao.tentativa,
          tipoEscalada: TipoEscalada.guiado,
        ),
      );

      final catalogoVias = CatalogoViasCaderneta(
        repositorioCaderneta: repoCaderneta,
        datasetRepo: datasetRepo,
      );
      await catalogoVias.atualizar();
      expect(catalogoVias.obterTotalPicosDistintos(), equals(1));

      // 2) Agora adiciona cadenas das escaladas presentes nos croquis em memória (sem estarem no catalogo.db)
      await repoCaderneta.salvarCadena(
        Cadena.criar(
          escaladaUid: 'viaOffline0001',
          dataAscensao: DateTime(2026, 10, 2),
          tipoAscensao: TipoAscensao.aVista,
          tipoEscalada: TipoEscalada.guiado,
        ),
      );
      await repoCaderneta.salvarCadena(
        Cadena.criar(
          escaladaUid: 'blocoOnline001',
          dataAscensao: DateTime(2026, 10, 3),
          tipoAscensao: TipoAscensao.flash,
          tipoEscalada: TipoEscalada.boulder,
        ),
      );

      expect(
        catalogoVias.obterNomeDaVia('viaOffline0001'),
        equals('Via da Sessão Offline'),
      );
      expect(
        catalogoVias.obterPicoIdDaVia('viaOffline0001'),
        equals('br_sp_sao_bento'),
      );
      expect(
        catalogoVias.obterCroquiUidDaVia('viaOffline0001'),
        equals('croquiBaixado1'),
      );
      expect(
        catalogoVias.obterNomePicoDaVia('viaOffline0001'),
        equals('Pedra do Baú'),
      );
      expect(
        catalogoVias.obterNomeSetorDaVia('viaOffline0001'),
        equals('Face Sul'),
      );
      expect(catalogoVias.obterGrauDaVia('viaOffline0001'), equals('7c'));
      expect(
        catalogoVias.obterNomeDaVia('blocoOnline001'),
        equals('Boulder do Grupo Online'),
      );
      expect(
        catalogoVias.obterPicoIdDaVia('blocoOnline001'),
        equals('br_mg_ouro_preto'),
      );
      // Croqui sem croqui.uid NanoID 14c jamais vaza id_slug em obterCroquiUidDaVia
      expect(catalogoVias.obterCroquiUidDaVia('blocoOnline001'), isNull);
      expect(
        catalogoVias.obterNomePicoDaVia('blocoOnline001'),
        equals('Ouro Preto'),
      );
      expect(
        catalogoVias.obterNomeSetorDaVia('blocoOnline001'),
        equals('Setor Blocos'),
      );
      expect(catalogoVias.obterGrauDaVia('blocoOnline001'), equals('VB/V0'));
      expect(catalogoVias.obterTotalPicosDistintos(), equals(2));

      catalogoVias.dispose();
    });

    test(
      'supervisiona chamadas unawaited de atualizar() no construtor e em _aoMudarFonteDeDados reportando ao AppLogger',
      () async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;
        addTearDown(AppLogger.resetForTesting);

        await repoCaderneta.salvarCadena(
          Cadena.criar(
            escaladaUid: 'viaFalhaSql01',
            dataAscensao: DateTime(2026, 10, 10),
            tipoAscensao: TipoAscensao.aVista,
            tipoEscalada: TipoEscalada.guiado,
          ),
        );

        final errosZona = <Object>[];
        final catalogoFalho = RepositorioCatalogo(
          provedorCaminhoBanco: () async =>
              throw StateError('Banco SQLite do catálogo indisponível'),
          fabricaBanco: databaseFactoryFfi,
        );
        await runZonedGuarded(() async {
          final catalogoVias = CatalogoViasCaderneta(
            repositorioCaderneta: repoCaderneta,
            repositorioCatalogo: catalogoFalho,
          );
          addTearDown(catalogoVias.dispose);
          await pumpEventQueue();

          await repoCaderneta.salvarCadena(
            Cadena.criar(
              escaladaUid: 'viaFalhaSql02',
              dataAscensao: DateTime(2026, 10, 11),
              tipoAscensao: TipoAscensao.flash,
              tipoEscalada: TipoEscalada.guiado,
            ),
          );
          await pumpEventQueue();
        }, (erro, _) {
          errosZona.add(erro);
        });

        expect(errosZona, isEmpty);
        expect(mockLogger.recordedErrors.length, greaterThanOrEqualTo(2));
      },
    );

    test(
      'hidrata múltiplas cadenas e alertas inéditos em uma única consulta em lote obterItensPorUids sem N+1 queries',
      () async {
        var chamadasAcessoBanco = 0;
        final catalogoContado = RepositorioCatalogo(
          provedorCaminhoBanco: () async {
            chamadasAcessoBanco++;
            return '${dirTemp.path}/catalogo_lote.db';
          },
          fabricaBanco: databaseFactoryFfi,
        );
        addTearDown(catalogoContado.fechar);

        await catalogoContado.aplicarDelta(
          const RespostaSyncCatalogo(
            acao: 'apply_delta',
            versaoDestino: 'v_batch',
            upserts: UpsertsSyncCatalogo(
              croquis: [
                CatalogoCroqui(
                  croquiUid: 'c_batch_1',
                  idSlug: 'br_mg_batch',
                  nome: 'Pico Batch',
                ),
              ],
              entidades: [
                CatalogoEntidade(
                  uid: 'via_b1',
                  tipo: 'escalada',
                  croquiUid: 'c_batch_1',
                  nome: 'Via B1',
                  escaladaGrau: '6a',
                  escaladaTipo: 'esportiva',
                ),
                CatalogoEntidade(
                  uid: 'via_b2',
                  tipo: 'escalada',
                  croquiUid: 'c_batch_1',
                  nome: 'Via B2',
                  escaladaGrau: '7a',
                  escaladaTipo: 'esportiva',
                ),
                CatalogoEntidade(
                  uid: 'via_b3',
                  tipo: 'escalada',
                  croquiUid: 'c_batch_1',
                  nome: 'Via B3',
                  escaladaGrau: '8a',
                  escaladaTipo: 'esportiva',
                ),
                CatalogoEntidade(
                  uid: 'viaAlertaBat01',
                  tipo: 'escalada',
                  croquiUid: 'c_batch_1',
                  nome: 'Via Alerta Batch',
                  escaladaGrau: '6sup',
                  escaladaTipo: 'esportiva',
                ),
              ],
            ),
          ),
        );

        for (final uid in const ['via_b1', 'via_b2', 'via_b3']) {
          await repoCaderneta.salvarCadena(
            Cadena.criar(
              escaladaUid: uid,
              dataAscensao: DateTime(2026, 11, 1),
              tipoAscensao: TipoAscensao.aVista,
              tipoEscalada: TipoEscalada.guiado,
            ),
          );
        }
        final repoInteracoesBatch =
            (await criarInteracoesViaRealTeste()).repositorio;
        await repoInteracoesBatch.reportarAlerta(
          picoId: 'br_mg_batch',
          escaladaUid: 'viaAlertaBat01',
          categoria: CategoriaAlertaSeguranca.fauna,
        );

        chamadasAcessoBanco = 0;

        final catalogoVias = CatalogoViasCaderneta(
          repositorioCaderneta: repoCaderneta,
          repositorioInteracoes: repoInteracoesBatch,
          repositorioCatalogo: catalogoContado,
        );
        addTearDown(catalogoVias.dispose);
        await catalogoVias.atualizar();

        // Uma única consulta em lote (obterItensPorUids) acessa o banco em 1 lote para 4 UIDs (<= 2 leituras de caminho: existência + abertura; sem N+1 de >= 8 chamadas)
        expect(chamadasAcessoBanco, lessThanOrEqualTo(2));
        expect(catalogoVias.obterNomeDaVia('via_b1'), equals('Via B1'));
        expect(catalogoVias.obterNomeDaVia('via_b3'), equals('Via B3'));
        expect(
          catalogoVias.obterNomeDaVia('viaAlertaBat01'),
          equals('Via Alerta Batch'),
        );
        expect(
          catalogoVias.obterPicoIdDaVia('viaAlertaBat01'),
          equals('br_mg_batch'),
        );
      },
    );

    test(
      'resolve picoId (id_slug) para vias apenas de Meus Alertas sem cadena local e nunca devolve croquiUid NanoID',
      () async {
        await repoCatalogo.aplicarDelta(
          const RespostaSyncCatalogo(
            acao: 'apply_delta',
            versaoDestino: 'v_alertas',
            upserts: UpsertsSyncCatalogo(
              croquis: [
                CatalogoCroqui(
                  croquiUid: 'crqNanoId14001',
                  idSlug: 'serra_das_agulhas',
                  nome: 'Serra das Agulhas',
                ),
                CatalogoCroqui(
                  croquiUid: 'crqSemSlug0002',
                  idSlug: '',
                  nome: 'Croqui Sem Slug',
                ),
              ],
              entidades: [
                CatalogoEntidade(
                  uid: 'viaApenasAlt01',
                  tipo: 'escalada',
                  croquiUid: 'crqNanoId14001',
                  nome: 'Via do Alerta',
                  escaladaGrau: '7a',
                  escaladaTipo: 'esportiva',
                ),
                CatalogoEntidade(
                  uid: 'viaSobDemanda2',
                  tipo: 'escalada',
                  croquiUid: 'crqNanoId14001',
                  nome: 'Via Sob Demanda',
                  escaladaGrau: '6sup',
                  escaladaTipo: 'esportiva',
                ),
                CatalogoEntidade(
                  uid: 'viaSemSlug0003',
                  tipo: 'escalada',
                  croquiUid: 'crqSemSlug0002',
                  nome: 'Via Sem Slug',
                  escaladaGrau: '5',
                  escaladaTipo: 'esportiva',
                ),
              ],
            ),
          ),
        );

        final repoInteracoes =
            (await criarInteracoesViaRealTeste()).repositorio;
        await repoInteracoes.reportarAlerta(
          picoId: 'serra_das_agulhas',
          escaladaUid: 'viaApenasAlt01',
          categoria: CategoriaAlertaSeguranca.fauna,
        );
        await repoInteracoes.reportarAlerta(
          picoId: 'serra_das_agulhas',
          escaladaUid: 'viaSemSlug0003',
          categoria: CategoriaAlertaSeguranca.fauna,
        );

        final croquiApenasUid = Croqui(
          uid: 'crqSoUidNano14',
          picos: [
            Pico(
              nome: 'Sem Slug',
              setoresOuGrupos: [
                SetorOuGrupo(
                  setor: ArquivoSetor(
                    conteudo: Setor(
                      escaladas: [
                        Escalada(
                          uid: 'viaCroquiSoUid',
                          viaEsportiva: ViaEsportiva(nome: 'Via Só UID'),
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
          repositorioCatalogo: repoCatalogo,
        );
        datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
          croquisBaixados: [croquiApenasUid],
        );

        final catalogoVias = CatalogoViasCaderneta(
          repositorioCaderneta: repoCaderneta,
          repositorioInteracoes: repoInteracoes,
          repositorioCatalogo: repoCatalogo,
          datasetRepo: datasetRepo,
        );
        await catalogoVias.atualizar();

        // Segunda atualização idêntica não emite nova notificação (exercita equivalência por valor)
        var notificacoes = 0;
        catalogoVias.addListener(() => notificacoes++);
        await catalogoVias.atualizar();
        expect(notificacoes, equals(0));

        // Via presente apenas em Meus Alertas (sem cadena!) é hidratada com id_slug canônico
        expect(
          catalogoVias.obterPicoIdDaVia('viaApenasAlt01'),
          equals('serra_das_agulhas'),
        );
        expect(
          await catalogoVias.resolverPicoIdDaVia('viaApenasAlt01'),
          equals('serra_das_agulhas'),
        );

        // Via fora do cache é resolvida sob demanda pelo SQLite
        expect(catalogoVias.obterPicoIdDaVia('viaSobDemanda2'), isNull);
        expect(
          await catalogoVias.resolverPicoIdDaVia('viaSobDemanda2'),
          equals('serra_das_agulhas'),
        );

        // Croqui sem id_slug (somente croquiUid NanoID) jamais devolve o NanoID como picoId
        expect(catalogoVias.obterPicoIdDaVia('viaSemSlug0003'), isNull);
        expect(catalogoVias.obterPicoIdDaVia('viaCroquiSoUid'), isNull);
        expect(await catalogoVias.resolverPicoIdDaVia('viaInexistente'), isNull);

        final semCatalogo = CatalogoViasCaderneta(
          repositorioCaderneta: repoCaderneta,
        );
        expect(await semCatalogo.resolverPicoIdDaVia('viaSobDemanda2'), isNull);
        semCatalogo.dispose();

        catalogoVias.dispose();
      },
    );
  });
}
