// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/armazenamento_clima_local.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/notificacoes/gerenciador_notificacao_download.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/pico_view_model.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/cliente_clima_altimetria_fake.dart';
import '../../fakes/cliente_http_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DatasetRepository repositorio;
  late Pico pico;
  late Croqui croqui;
  const cragId = 'crag_teste_1';

  setUp(() async {
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({
      'cached_data_version': NetworkConstants.kDataVersion,
    });
    PackageInfo.setMockInitialValues(
      appName: 'Aresta',
      packageName: 'com.aresta.climb',
      version: '1.0.0',
      buildNumber: '100',
      buildSignature: '',
    );
    TelemetryService.instance = TelemetriaServiceFake();

    tempDir = await Directory.systemTemp.createTemp('pico_view_model_test_');
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);

    repositorio = DatasetRepository(editorDeCroqui: EditorDeCroqui());
    pico = Pico()
      ..nome = 'Pedra do Baú'
      ..estado = 'SP';
    croqui = Croqui()
      ..id = cragId
      ..nome = 'Pedra do Baú'
      ..picos.add(pico);
  });

  tearDown(() async {
    SyncService.baseUrlOverride = null;
    SyncService.catalogoUrlOverride = null;
    GerenciadorNotificacaoDownload.instancia = null;
    ServicoClimaAltimetria.redefinirParaTestes();
    await SyncService.instance?.tarefaMidiasEmSegundoPlano;
    await repositorio.repositorioCatalogo.fechar();
    if (await tempDir.exists()) {
      try {
        await tempDir.delete(recursive: true);
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    }
  });

  /// Inicia um micro-servidor HTTP local servindo o índice e o binário do croqui.
  Future<(HttpServer, SyncService, Indice)> iniciarServidorESyncReal({
    required Croqui croquiRemoto,
  }) async {
    final croquiBytes = croquiRemoto.writeToBuffer();
    final hashCroqui = sha256.convert(croquiBytes).toString();
    const caminhoRelativo = '$cragId/compilado.binarypb';

    final indice = Indice()
      ..croquis.add(
        ResumoCroqui()
          ..id = cragId
          ..nome = croquiRemoto.nome.isNotEmpty ? croquiRemoto.nome : 'Pedra do Baú'
          ..caminhoRelativo = caminhoRelativo
          ..checksumSha256Croqui = hashCroqui
          ..timestampUpdate = Timestamp.fromDateTime(
            DateTime.utc(2026, 5, 20, 14, 30),
          ),
      );
    final indiceBytes = indice.writeToBuffer();

    final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() async => await servidor.close(force: true));

    servidor.listen((HttpRequest req) async {
      if (req.uri.path.endsWith('/indice.binarypb')) {
        req.response.statusCode = 200;
        req.response.headers.set('etag', '"etag-indice-1"');
        req.response.add(indiceBytes);
      } else if (req.uri.path.endsWith('/$caminhoRelativo')) {
        req.response.statusCode = 200;
        req.response.headers.set('etag', '"etag-croqui-1"');
        req.response.add(croquiBytes);
      } else {
        req.response.statusCode = 404;
      }
      await req.response.close();
    });

    final urlBase = 'http://127.0.0.1:${servidor.port}';
    SyncService.baseUrlOverride = urlBase;

    await repositorio.loadIndiceToMemory(indice);

    final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
    final syncService = SyncService(
      datasetRepository: repositorio,
      client: clienteLocal,
      network: SyncNetwork(clienteLocal, Duration.zero),
    );

    return (servidor, syncService, indice);
  }

  group('PicoViewModel - Estatísticas e Formatação de UI', () {
    test('calcula total de setores, modalidades e subtítulo corretamente', () {
      final setor1 = Setor(
        nome: 'Setor 1',
        escaladas: [
          Escalada(viaEsportiva: ViaEsportiva(nome: 'Via Normal')),
          Escalada(boulder: Boulder(nome: 'Boulder Teste')),
        ],
      );

      final setor2 = Setor(
        nome: 'Setor 2',
        escaladas: [
          Escalada(viaMovel: ViaMovel(nome: 'Fissura Móvel')),
          Escalada(
            viaMultiplasEnfiadas: ViaMultiplasEnfiadas(nome: 'Parede Sul'),
          ),
          Escalada(highline: Highline(nome: 'Highline do Abismo')),
        ],
      );

      final grupo1 = Grupo(
        nome: 'Complexo Norte',
        setores: [ArquivoSetor(conteudo: setor2)],
      );

      pico.setoresOuGrupos.addAll([
        SetorOuGrupo(setor: ArquivoSetor(conteudo: setor1)),
        SetorOuGrupo(grupo: ArquivoGrupo(conteudo: grupo1)),
      ]);

      final vm = PicoViewModel(
        pico: pico,
        croqui: croqui,
        cragId: cragId,
        datasetRepo: repositorio,
      );

      expect(vm.temRegras, isFalse);
      expect(vm.regras, isEmpty);
      expect(vm.comunidade, isEmpty);
      expect(vm.totalSetores, 2);
      expect(
        vm.subtitulo,
        'SP • 2 SETORES • 5 escaladas (1 esportivas, 1 boulders, 1 móveis, 1 múltiplas enfiadas, 1 highlines)',
      );
      expect(vm.tooltipBusca, 'Buscar via');
      vm.dispose();
    });

    test(
      'inclui cidade e estado (Cidade, UF) na localização e no subtítulo priorizando campos canônicos de Croqui',
      () {
        final croquiComCidade = Croqui()
          ..id = 'br_mg_januaria_salao_encantado'
          ..nome = 'Salão Encantado'
          ..cidade = 'Januária'
          ..estado = 'mg'
          ..picos.add(
            Pico()
              ..nome = 'Salão Encantado'
              ..cidade = 'Cidade Legada'
              ..estado = 'SP',
          );
        final vm = PicoViewModel(
          pico: croquiComCidade.picos.first,
          croqui: croquiComCidade,
          cragId: croquiComCidade.id,
          datasetRepo: repositorio,
        );

        expect(vm.localizacao, 'Januária, MG');
        expect(vm.subtitulo, 'Januária, MG • 0 SETORES');
        vm.dispose();

        // Quando só cidade está preenchida (sem UF), exibe cidade sem vírgula sobrando
        final croquiSoCidade = Croqui()
          ..id = 'br_so_cidade'
          ..nome = 'Pico Local'
          ..cidade = 'Diamantina'
          ..picos.add(Pico()..nome = 'Pico Local');
        final vmSoCidade = PicoViewModel(
          pico: croquiSoCidade.picos.first,
          croqui: croquiSoCidade,
          cragId: croquiSoCidade.id,
          datasetRepo: repositorio,
        );
        expect(vmSoCidade.localizacao, 'Diamantina');
        expect(vmSoCidade.subtitulo, 'Diamantina • 0 SETORES');
        vmSoCidade.dispose();

        // Quando nem cidade nem estado estão preenchidos, omite separador inicial
        final croquiSemLocal = Croqui()
          ..id = 'br_sem_local'
          ..nome = 'Pico Sem Local'
          ..picos.add(Pico()..nome = 'Pico Sem Local');
        final vmSemLocal = PicoViewModel(
          pico: croquiSemLocal.picos.first,
          croqui: croquiSemLocal,
          cragId: croquiSemLocal.id,
          datasetRepo: repositorio,
        );
        expect(vmSemLocal.localizacao, isEmpty);
        expect(vmSemLocal.subtitulo, '0 SETORES');
        vmSemLocal.dispose();
      },
    );

    test(
      'define tooltipBusca como boulder quando pico é focado em boulders',
      () {
        final setor = Setor(
          nome: 'Setor Boulder',
          escaladas: [Escalada(boulder: Boulder(nome: 'V3 dos Sonhos'))],
        );
        pico.setoresOuGrupos.add(
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
        );

        final vm = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
        );

        expect(vm.tooltipBusca, 'Buscar boulder');
        vm.dispose();
      },
    );

    test('obtém tamanhoFormatado e data de atualização do dataset', () {
      repositorio.activeDataset.value = TopoDataset(
        availablePicos: [
          {
            'id': cragId,
            'nome': 'Pedra do Baú',
            'tamanho_bytes': 15 * 1024 * 1024,
            'tamanhoFormatado': '15.0 MB',
            'url': 'https://exemplo.com/bau.zip',
          },
        ],
        downloadedPicos: [],
      );

      repositorio.indiceData.value = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = cragId
            ..nome = 'Pedra do Baú'
            ..timestampUpdate = Timestamp.fromDateTime(
              DateTime(2026, 5, 20, 14, 30),
            ),
        );

      final vm = PicoViewModel(
        pico: pico,
        croqui: croqui,
        cragId: cragId,
        datasetRepo: repositorio,
      );

      expect(vm.tamanhoFormatado, '15.0 MB');
      expect(vm.textoUltimaAtualizacao, contains('20/05/2026 às 14:30'));
      vm.dispose();
    });
  });

  group('PicoViewModel - Interceptação e Ciclo de Vida de Download', () {
    test(
      'deveInterceptarSaida retorna falso quando permanece no mesmo croqui',
      () {
        final vm = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
        );

        expect(vm.deveInterceptarSaida(staysInSameCroqui: true), isFalse);
        vm.dispose();
      },
    );

    test('deveInterceptarSaida retorna falso quando croqui está baixado', () {
      repositorio.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [
          {'id': cragId, 'nome': 'Pedra do Baú'},
        ],
      );

      final vm = PicoViewModel(
        pico: pico,
        croqui: croqui,
        cragId: cragId,
        datasetRepo: repositorio,
      );

      expect(vm.isDownloaded, isTrue);
      expect(vm.deveInterceptarSaida(staysInSameCroqui: false), isFalse);
      vm.dispose();
    });

    test(
      'deveInterceptarSaida retorna verdadeiro quando não baixado e sai do croqui',
      () {
        repositorio.activeDataset.value = TopoDataset(
          availablePicos: [
            {'id': cragId, 'nome': 'Pedra do Baú'},
          ],
          downloadedPicos: [],
        );

        final vm = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
        );

        expect(vm.isDownloaded, isFalse);
        expect(vm.deveInterceptarSaida(staysInSameCroqui: false), isTrue);
        vm.dispose();
      },
    );

    test(
      'excluirPico transiciona croqui para sessão online e remove arquivo local no DatasetRepository real',
      () async {
        final (_, syncService, _) = await iniciarServidorESyncReal(
          croquiRemoto: croqui,
        );

        final vm = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
        );

        final baixou = await vm.baixarPico(syncService: syncService);
        expect(baixou, isTrue);
        expect(repositorio.isPicoDownloaded(cragId), isTrue);

        final sucesso = await vm.excluirPico();

        expect(sucesso, isTrue);
        expect(repositorio.isPicoDownloaded(cragId), isFalse);
        expect(
          repositorio.gerenciadorSessaoOnline.obterCroquiOnline(cragId),
          isNotNull,
        );
        vm.dispose();
      },
    );

    test('baixarPico executa download real com sucesso e atualiza estado', () async {
      final (_, syncService, _) = await iniciarServidorESyncReal(
        croquiRemoto: croqui,
      );

      final vm = PicoViewModel(
        pico: pico,
        croqui: croqui,
        cragId: cragId,
        datasetRepo: repositorio,
      );

      expect(vm.isDownloaded, isFalse);
      final resultado = await vm.baixarPico(syncService: syncService);

      expect(resultado, isTrue);
      expect(vm.isDownloaded, isTrue);
      expect(vm.isInitiallyDownloaded, isTrue);
      vm.dispose();
    });

    test(
      'baixarPico não lança FlutterError quando PicoViewModel sofre dispose durante a atualização reativa do activeDataset',
      () async {
        final (_, syncService, _) = await iniciarServidorESyncReal(
          croquiRemoto: croqui,
        );

        final vm = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
        );

        // Simula o comportamento exato do PageListenableBuilder / didUpdateWidget (ou do botão Salvar e Sair):
        // Quando SyncService.downloadCrag atualiza o activeDataset antes do término de ServicoDownloadSegundoPlano,
        // a página reconstrói com um novo ViewModel e descarta a instância anterior ainda suspensa no await.
        void descartarAoAtualizarDataset() {
          if (repositorio.isPicoDownloaded(cragId)) {
            repositorio.activeDataset.removeListener(descartarAoAtualizarDataset);
            vm.dispose();
          }
        }

        repositorio.activeDataset.addListener(descartarAoAtualizarDataset);

        final resultado = await vm.baixarPico(syncService: syncService);
        expect(resultado, isTrue);
        expect(repositorio.isPicoDownloaded(cragId), isTrue);
      },
    );

    test(
      'excluirPico não lança FlutterError quando PicoViewModel sofre dispose durante a atualização reativa do activeDataset',
      () async {
        final (_, syncService, _) = await iniciarServidorESyncReal(
          croquiRemoto: croqui,
        );

        final vm = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
        );

        await vm.baixarPico(syncService: syncService);
        expect(repositorio.isPicoDownloaded(cragId), isTrue);

        // Quando deleteCrag atualiza o activeDataset, o PageListenableBuilder reconstrói
        // e descarta o PicoViewModel antigo antes do retorno final de excluirPico().
        void descartarAoExcluirDoDataset() {
          if (!repositorio.isPicoDownloaded(cragId)) {
            repositorio.activeDataset.removeListener(descartarAoExcluirDoDataset);
            vm.dispose();
          }
        }

        repositorio.activeDataset.addListener(descartarAoExcluirDoDataset);

        final resultado = await vm.excluirPico();
        expect(resultado, isTrue);
        expect(repositorio.isPicoDownloaded(cragId), isFalse);
      },
    );

    test(
      'PicoViewModel utiliza ServicoCroquiOnline compartilhado sem vazamento de polling',
      () {
        final servico = ServicoCroquiOnline(
          sessaoOnline: repositorio.gerenciadorSessaoOnline,
        );

        final vm1 = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
          servicoCroquiOnline: servico,
        );

        expect(servico.isPollingAtivo(cragId), isFalse);

        vm1.dispose();
        expect(servico.isPollingAtivo(cragId), isFalse);
      },
    );

    test(
      'PicoViewModel.dispose() não descarta o ServicoCroquiOnline compartilhado nem fecha seu cliente HTTP',
      () {
        final clienteRastreavel = ClienteHttpFake(
          respostaPadrao: http.Response.bytes(const [], 200),
        );
        final servico = ServicoCroquiOnline(
          client: ClienteHttpAresta.paraTestes(clienteRastreavel),
          sessaoOnline: repositorio.gerenciadorSessaoOnline,
        );

        final vm = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
          servicoCroquiOnline: servico,
        );

        vm.dispose();

        expect(clienteRastreavel.foiFechado, isFalse);
      },
    );

    test(
      'iniciarPollingOnlineSeNecessario notifica atualização na UI (modo oficial) e pulso de recarregamento (modo experimental) ao receber 200 OK',
      () async {
        final croquiNovo = Croqui()
          ..id = cragId
          ..nome = 'Pedra do Baú V2'
          ..picos.add(pico);
        final clienteRastreavel = ClienteHttpFake(
          respostaPadrao: http.Response.bytes(
            croquiNovo.writeToBuffer(),
            200,
            headers: {'etag': '"etag-v2"'},
          ),
        );
        final servico = ServicoCroquiOnline(
          client: ClienteHttpAresta.paraTestes(clienteRastreavel),
          sessaoOnline: repositorio.gerenciadorSessaoOnline,
          verificarPicoBaixado: (id) => repositorio.isPicoDownloaded(id),
        );

        repositorio.gerenciadorSessaoOnline.registrarCroquiOnline(
          cragId,
          croqui,
          etag: '"etag-v1"',
        );
        repositorio.activeDataset.value = TopoDataset(
          availablePicos: [
            {
              'id': cragId,
              'nome': 'Pedra do Baú',
              'url': 'https://exemplo.com/bau.binarypb',
            },
          ],
          downloadedPicos: [],
        );

        final vm = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
          servicoCroquiOnline: servico,
          intervaloPollingOnline: const Duration(milliseconds: 15),
        );

        expect(servico.isPollingAtivo(cragId), isTrue);

        // 1. Modo oficial: aguarda o tick real de polling ETag e valida notificação de croqui atualizado
        for (var i = 0;
            i < 50 && repositorio.notificadorCroquiAtualizado.value == null;
            i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(
          repositorio.notificadorCroquiAtualizado.value,
          equals('Pedra do Baú'),
        );

        // 2. Modo experimental: dispara novamente via polling real e valida o pulso de recarregamento
        repositorio.editorDeCroqui.isExperimentalMode.value = true;
        repositorio.gerenciadorSessaoOnline.registrarCroquiOnline(
          cragId,
          croqui,
          etag: '"etag-v1"',
        );
        final pulsoAntes =
            repositorio.editorDeCroqui.notificadorGatilhoRecarregamento.value;
        vm.iniciarPollingOnlineSeNecessario();
        for (var i = 0;
            i < 50 &&
                repositorio.editorDeCroqui.notificadorGatilhoRecarregamento.value ==
                    pulsoAntes;
            i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(
          repositorio.editorDeCroqui.notificadorGatilhoRecarregamento.value,
          greaterThan(pulsoAntes),
        );

        vm.dispose();
        expect(servico.isPollingAtivo(cragId), isFalse);

        // 3. Mesmo que uma requisição HTTP de ETag já em voo retorne após vm.dispose() (Issue #14),
        // o callback aoAtualizar não deve lançar FlutterError ao invocar notifyListeners().
        final requisicaoEmVoo = Completer<void>();
        final liberarResposta = Completer<void>();
        final clienteEmVoo = ClienteHttpFake(
          manipulador: (_) async {
            if (!requisicaoEmVoo.isCompleted) {
              requisicaoEmVoo.complete();
            }
            await liberarResposta.future;
            return http.Response.bytes(
              croquiNovo.writeToBuffer(),
              200,
              headers: {'etag': '"etag-v3"'},
            );
          },
        );
        final servicoEmVoo = ServicoCroquiOnline(
          client: ClienteHttpAresta.paraTestes(clienteEmVoo),
          sessaoOnline: repositorio.gerenciadorSessaoOnline,
          verificarPicoBaixado: (id) => repositorio.isPicoDownloaded(id),
        );
        repositorio.editorDeCroqui.isExperimentalMode.value = false;
        repositorio.gerenciadorSessaoOnline.registrarCroquiOnline(
          cragId,
          croqui,
          etag: '"etag-v2"',
        );
        repositorio.activeDataset.value = TopoDataset(
          availablePicos: [
            {
              'id': cragId,
              'nome': 'Pedra do Baú',
              'url': 'https://exemplo.com/bau.binarypb',
            },
          ],
          downloadedPicos: [],
        );
        final vmEmVoo = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
          servicoCroquiOnline: servicoEmVoo,
          intervaloPollingOnline: const Duration(milliseconds: 10),
        );
        await requisicaoEmVoo.future.timeout(const Duration(seconds: 2));
        vmEmVoo.dispose();
        liberarResposta.complete();
        await Future<void>.delayed(const Duration(milliseconds: 30));
      },
    );
  });

  group('PicoViewModel - Visibilidade de Subpáginas e URL Google Maps', () {
    test('temRegras e regras refletem páginas de Croqui.paginas.regras', () {
      final picoVazio = Pico();
      final vmVazio = PicoViewModel(
        pico: picoVazio,
        croqui: Croqui(),
        cragId: cragId,
        datasetRepo: repositorio,
      );
      expect(vmVazio.temRegras, isFalse);
      expect(vmVazio.regras, isEmpty);
      vmVazio.dispose();

      final paginaRegra = PaginaTexto(
        uid: 'r1',
        titulo: 'Conduta',
        conteudo: ArquivoMarkdown(conteudo: 'Respeite a rocha.'),
      );
      final croquiComRegras = Croqui(
        paginas: PaginasCroqui(
          regras: SecaoPaginas(subpaginas: [paginaRegra]),
        ),
      );
      final vmComRegras = PicoViewModel(
        pico: picoVazio,
        croqui: croquiComRegras,
        cragId: cragId,
        datasetRepo: repositorio,
      );
      expect(vmComRegras.temRegras, isTrue);
      expect(vmComRegras.regras, equals([paginaRegra]));
      vmComRegras.dispose();

      final croquiComRegrasBase = Croqui(
        paginas: PaginasCroqui(
          regras: SecaoPaginas(
            conteudo: ArquivoMarkdown(conteudo: 'Regras gerais do pico.'),
          ),
        ),
      );
      final vmComRegrasBase = PicoViewModel(
        pico: picoVazio,
        croqui: croquiComRegrasBase,
        cragId: cragId,
        datasetRepo: repositorio,
      );
      expect(vmComRegrasBase.temRegras, isTrue);
      expect(vmComRegrasBase.regras, isEmpty);
      vmComRegrasBase.dispose();
    });

    test('temExplorarLocal reflete conteúdo existente ou ausente', () {
      final picoVazio = Pico();
      final croquiVazio = Croqui();
      final vmVazio = PicoViewModel(
        pico: picoVazio,
        croqui: croquiVazio,
        cragId: cragId,
        datasetRepo: repositorio,
      );
      expect(vmVazio.temExplorarLocal, isFalse);
      vmVazio.dispose();

      final picoComCoord = Pico()
        ..localizacao = (Coordenada()
          ..latitude = -198500000
          ..longitude = -436000000);
      final vmComCoord = PicoViewModel(
        pico: picoComCoord,
        croqui: croquiVazio,
        cragId: cragId,
        datasetRepo: repositorio,
      );
      expect(vmComCoord.temExplorarLocal, isTrue);
      vmComCoord.dispose();

      final croquiComCapa = Croqui(
        paginas: PaginasCroqui(
          explorar: SecaoPaginas(
            conteudo: ArquivoMarkdown(conteudo: '# Capa do Pico'),
          ),
        ),
      );
      final vmComCapa = PicoViewModel(
        pico: picoVazio,
        croqui: croquiComCapa,
        cragId: cragId,
        datasetRepo: repositorio,
      );
      expect(vmComCapa.temExplorarLocal, isTrue);
      vmComCapa.dispose();
    });

    test('temComunidade e comunidade refletem conteúdo existente ou ausente', () {
      final picoVazio = Pico();
      final croquiVazio = Croqui();
      final vmVazio = PicoViewModel(
        pico: picoVazio,
        croqui: croquiVazio,
        cragId: cragId,
        datasetRepo: repositorio,
      );
      expect(vmVazio.temComunidade, isFalse);
      expect(vmVazio.comunidade, isEmpty);
      expect(vmVazio.temAssociacaoLocal, isFalse);
      vmVazio.dispose();

      final paginaComunidade = PaginaTexto(
        uid: 'c1',
        titulo: 'Comunidade e Contato',
        conteudo: ArquivoMarkdown(conteudo: 'Grupo local'),
      );
      final croquiComComunidade = Croqui(
        paginas: PaginasCroqui(
          comunidade: SecaoPaginas(subpaginas: [paginaComunidade]),
        ),
      );
      final vmComComunidade = PicoViewModel(
        pico: picoVazio,
        croqui: croquiComComunidade,
        cragId: cragId,
        datasetRepo: repositorio,
      );
      expect(vmComComunidade.temComunidade, isTrue);
      expect(vmComComunidade.comunidade, equals([paginaComunidade]));
      vmComComunidade.dispose();
    });

    test('urlGoogleMaps delega para resolverUrlGoogleMapsPico', () {
      final picoComUrl = Pico()..urlGoogleMaps = 'https://maps.app.goo.gl/teste';
      final vm = PicoViewModel(
        pico: picoComUrl,
        croqui: croqui,
        cragId: cragId,
        datasetRepo: repositorio,
      );
      expect(vm.urlGoogleMaps, 'https://maps.app.goo.gl/teste');
      vm.dispose();
    });

    test(
      'exibirStatusUmidade permanece oculto e sem sincronizar clima quando toggle beta esta desligado e hidrata ao ativar',
      () async {
        final fakeClima = ClienteClimaAltimetriaFake(
          snapshotInicial: SnapshotClimaAltimetria(
            geradoEm: DateTime.utc(2026, 12, 6, 12),
            bolhasChuva: const [],
            altimetriaPorPico: const {},
          ),
          historicoInicial: [
            RegistroHistoricoChuvaPico(
              picoId: cragId,
              data: DateTime.utc(2026, 12, 5),
              status: StatusMedicaoChuva.medido,
              milimetros: 15.0,
              estacaoNome: 'Santana',
              distanciaKm: 5.8,
            ),
          ],
        );
        final srvClima = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaLocal(
            provedorDiretorioBase: () async => '${tempDir.path}/clima_pico_beta',
          ),
          fonteRemota: fakeClima,
          relogioUtc: () => DateTime.utc(2026, 12, 6, 14),
        );
        addTearDown(srvClima.dispose);

        final prefBeta = ControladorExploracaoClimaBeta.criarIsolado();
        final vm = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
          servicoClima: srvClima,
          preferenciaBeta: prefBeta,
        );
        addTearDown(vm.dispose);

        await Future<void>.delayed(const Duration(milliseconds: 25));
        expect(vm.exibirStatusUmidade, isFalse);
        expect(fakeClima.totalChamadas, equals(0));

        await prefBeta.definirAtivo(true);
        for (var i = 0;
            i < 100 && vm.umidadePico.nivel != NivelUmidadePico.possivelmenteUmido;
            i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        expect(fakeClima.totalChamadas, equals(1));
        expect(fakeClima.totalChamadasHistorico, equals(1));
        expect(vm.exibirStatusUmidade, isTrue);
        expect(vm.umidadePico.nivel, NivelUmidadePico.possivelmenteUmido);
        expect(vm.historicoChuvaPico.textoTotalPeriodo, contains('15.0 mm'));

        await prefBeta.definirAtivo(false);
        expect(vm.exibirStatusUmidade, isFalse);

        // Escalador offline sem snapshot em disco, mas com histórico de chuva salvo localmente -> exibe cartão offline
        final srvApenasHistoricoOffline = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaMemoriaFake(
            historicoInicial: HistoricoChuvaSincronizado(
              registros: [
                RegistroHistoricoChuvaPico(
                  picoId: cragId,
                  data: DateTime.utc(2026, 12, 5),
                  status: StatusMedicaoChuva.medido,
                  milimetros: 0.0,
                ),
              ],
              atualizadoEm: DateTime.utc(2026, 12, 5, 18),
            ),
          ),
          fonteRemota: ClienteClimaAltimetriaFake(
            erroSimulado: StateError('Sem sinal no pé da via'),
          ),
          relogioUtc: () => DateTime.utc(2026, 12, 6, 14),
        );
        addTearDown(srvApenasHistoricoOffline.dispose);
        await srvApenasHistoricoOffline.inicializar();
        await prefBeta.definirAtivo(true);
        final vmOffline = PicoViewModel(
          pico: pico,
          croqui: croqui,
          cragId: cragId,
          datasetRepo: repositorio,
          servicoClima: srvApenasHistoricoOffline,
          preferenciaBeta: prefBeta,
        );
        addTearDown(vmOffline.dispose);
        expect(vmOffline.exibirStatusUmidade, isTrue);
        expect(vmOffline.umidadePico.nivel, NivelUmidadePico.seco);
      },
    );

    test(
      'sincronizarDadosCroqui, decisões de navegação do Hub (Regras/Comunidade/Setores/Explorar) e resolução de busca interna operam via ViewModel',
      () {
        final mockTelemetria = TelemetriaServiceFake();
        TelemetryService.instance = mockTelemetria;
        addTearDown(TelemetryService.resetForTesting);

        final via = Escalada()
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via Estrela');
        final setor = Setor()
          ..nome = 'Setor Central'
          ..escaladas.add(via)
          ..mapas.add(Mapa()..caminhoImagemMapa = 'central.webp');
        final picoLocal = Pico()
          ..nome = 'Pico Inicial'
          ..setoresOuGrupos.add(
            SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setor),
          );

        final croquiUmaRegraUmaComunidade = Croqui(
          paginas: PaginasCroqui(
            regras: SecaoPaginas(
              subpaginas: [
                PaginaTexto(
                  uid: 'r1',
                  titulo: 'Regra Única',
                  conteudo: ArquivoMarkdown(conteudo: 'Respeite a trilha.'),
                ),
              ],
            ),
            comunidade: SecaoPaginas(
              subpaginas: [
                PaginaTexto(
                  uid: 'c1',
                  titulo: 'Comunidade Única',
                  conteudo: ArquivoMarkdown(conteudo: 'Pousada local.'),
                ),
              ],
            ),
          ),
        );

        final vm = PicoViewModel(
          pico: picoLocal,
          croqui: croquiUmaRegraUmaComunidade,
          cragId: cragId,
          datasetRepo: repositorio,
        );
        addTearDown(vm.dispose);

        // 1. 1 regra -> abre texto direto; 1 comunidade sem associação -> abre texto direto
        final destRegraUnica = vm.resolverAberturaRegras();
        expect(destRegraUnica, isA<AbrirPaginaTextoDiretaPico>());
        expect(
          (destRegraUnica as AbrirPaginaTextoDiretaPico).titulo,
          equals('Regra Única'),
        );

        final destComUnica = vm.resolverAberturaComunidade();
        expect(destComUnica, isA<AbrirPaginaTextoDiretaPico>());
        expect(
          (destComUnica as AbrirPaginaTextoDiretaPico).titulo,
          equals('Comunidade Única'),
        );

        // 2. sincronizarDadosCroqui com 2 regras e associação local -> abre subpáginas
        var notificacoes = 0;
        vm.addListener(() => notificacoes++);
        vm.sincronizarDadosCroqui(
          novoPico: picoLocal,
          novoCroqui: croquiUmaRegraUmaComunidade,
        );
        expect(notificacoes, equals(0));

        final picoComAssociacao = (picoLocal.deepCopy())
          ..nome = 'Pico Atualizado'
          ..nomeAssociacao = 'AMEC'
          ..urlFiliacaoAssociacao = 'https://amec.org.br';
        final croquiDuasRegras = Croqui(
          paginas: PaginasCroqui(
            regras: SecaoPaginas(
              subpaginas: [
                PaginaTexto(
                  uid: 'r1',
                  titulo: 'R1',
                  conteudo: ArquivoMarkdown(conteudo: '1'),
                ),
                PaginaTexto(
                  uid: 'r2',
                  titulo: 'R2',
                  conteudo: ArquivoMarkdown(conteudo: '2'),
                ),
              ],
            ),
            comunidade: SecaoPaginas(
              subpaginas: [
                PaginaTexto(
                  uid: 'c1',
                  titulo: 'C1',
                  conteudo: ArquivoMarkdown(conteudo: '1'),
                ),
              ],
            ),
          ),
        );
        vm.sincronizarDadosCroqui(
          novoPico: picoComAssociacao,
          novoCroqui: croquiDuasRegras,
        );
        expect(notificacoes, equals(1));
        expect(vm.pico.nome, equals('Pico Atualizado'));
        expect(vm.resolverAberturaRegras(), isA<AbrirSubpaginaSecaoPico>());
        expect(vm.resolverAberturaComunidade(), isA<AbrirSubpaginaSecaoPico>());

        // 3. Comandos de telemetria e resolução de busca interna
        vm.registrarAberturaSetores();
        vm.registrarAberturaExplorarLocal();
        vm.registrarAcaoCroqui('buscar');

        expect(vm.resolverResultadoBuscaInterna(null), isNull);
        final resEscalada = vm.resolverResultadoBuscaInterna(via);
        expect(resEscalada, isA<ResultadoBuscaEscaladaPico>());
        expect(
          (resEscalada as ResultadoBuscaEscaladaPico).setor?.nome,
          equals('Setor Central'),
        );

        final resSetor = vm.resolverResultadoBuscaInterna(setor);
        expect(resSetor, isA<ResultadoBuscaSetorPico>());
        expect(
          (resSetor as ResultadoBuscaSetorPico).setor.nome,
          equals('Setor Central'),
        );
      },
    );

    test(
      'resolverAberturaRegras e resolverAberturaComunidade abrem texto direto quando há apenas conteúdo base e submenu quando há base + subpágina',
      () {
        final mockTelemetria = TelemetriaServiceFake();
        TelemetryService.instance = mockTelemetria;
        addTearDown(TelemetryService.resetForTesting);

        final picoSemAssoc = Pico()..nome = 'Pico Base';
        final croquiSoBase = Croqui(
          paginas: PaginasCroqui(
            regras: SecaoPaginas(
              conteudo: ArquivoMarkdown(conteudo: '# Regras Base'),
            ),
            comunidade: SecaoPaginas(
              conteudo: ArquivoMarkdown(conteudo: '# Comunidade Base'),
            ),
          ),
        );

        final vmSoBase = PicoViewModel(
          pico: picoSemAssoc,
          croqui: croquiSoBase,
          cragId: cragId,
          datasetRepo: repositorio,
        );
        addTearDown(vmSoBase.dispose);

        final destRegrasBase = vmSoBase.resolverAberturaRegras();
        expect(destRegrasBase, isA<AbrirPaginaTextoDiretaPico>());
        final regrasDireta = destRegrasBase as AbrirPaginaTextoDiretaPico;
        expect(regrasDireta.titulo, equals('Regras e recomendações'));
        expect(regrasDireta.conteudo, equals('# Regras Base'));

        final destComBase = vmSoBase.resolverAberturaComunidade();
        expect(destComBase, isA<AbrirPaginaTextoDiretaPico>());
        final comDireta = destComBase as AbrirPaginaTextoDiretaPico;
        expect(comDireta.titulo, equals('Comunidade'));
        expect(comDireta.conteudo, equals('# Comunidade Base'));

        // Com conteúdo base + 1 subpágina -> abre submenu em ambas as seções
        final croquiBaseMaisSub = Croqui(
          paginas: PaginasCroqui(
            regras: SecaoPaginas(
              conteudo: ArquivoMarkdown(conteudo: '# Regras Base'),
              subpaginas: [
                PaginaTexto(
                  uid: 'rs1',
                  titulo: 'Anexo Regras',
                  conteudo: ArquivoMarkdown(conteudo: 'Anexo'),
                ),
              ],
            ),
            comunidade: SecaoPaginas(
              conteudo: ArquivoMarkdown(conteudo: '# Comunidade Base'),
              subpaginas: [
                PaginaTexto(
                  uid: 'cs1',
                  titulo: 'Parceiros',
                  conteudo: ArquivoMarkdown(conteudo: 'Lista'),
                ),
              ],
            ),
          ),
        );
        vmSoBase.sincronizarDadosCroqui(
          novoPico: picoSemAssoc,
          novoCroqui: croquiBaseMaisSub,
        );
        expect(vmSoBase.resolverAberturaRegras(), isA<AbrirSubpaginaSecaoPico>());
        expect(
          vmSoBase.resolverAberturaComunidade(),
          isA<AbrirSubpaginaSecaoPico>(),
        );
      },
    );

    test(
      'supervisiona _inicializarClimaPico no construtor e ao ativar preferência experimental sem vazar erro na Zone',
      () async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;
        addTearDown(AppLogger.resetForTesting);

        final climaFalho = criarClimaRealTeste(
          armazenamento: ArmazenamentoClimaMemoriaFake(
            erroAoLer: StateError(
              'Falha inesperada na inicialização do clima do pico',
            ),
          ),
          fonteRemota: ClienteClimaAltimetriaFake(),
        );
        final srvFalho = climaFalho.servico;
        addTearDown(srvFalho.dispose);

        final errosZona = <Object>[];
        await runZonedGuarded(() async {
          final pref = ControladorExploracaoClimaBeta.criarIsolado(
            ativoInicial: true,
          );
          final vm = PicoViewModel(
            pico: pico,
            croqui: croqui,
            cragId: cragId,
            datasetRepo: repositorio,
            servicoClima: srvFalho,
            preferenciaBeta: pref,
          );
          addTearDown(vm.dispose);
          await Future<void>.delayed(const Duration(milliseconds: 35));

          await pref.definirAtivo(false);
          await pref.definirAtivo(true);
          await Future<void>.delayed(const Duration(milliseconds: 35));
        }, (erro, _) {
          errosZona.add(erro);
        });

        expect(errosZona, isEmpty);
        expect(mockLogger.recordedErrors.length, greaterThanOrEqualTo(2));

        final vmCompartilhamento = PicoViewModel(
          pico: pico,
          croqui: croqui..uid = 'uid_croqui_teste',
          cragId: cragId,
          datasetRepo: repositorio,
        );
        addTearDown(vmCompartilhamento.dispose);
        final dadosCartao = vmCompartilhamento.construirDadosCompartilhamento();
        expect(dadosCartao.idCroqui, equals(cragId));
        expect(dadosCartao.titulo, equals(pico.nome));
      },
    );
  });
}
