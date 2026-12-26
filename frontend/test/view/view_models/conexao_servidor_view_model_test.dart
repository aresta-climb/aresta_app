// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/conexao_servidor_view_model.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/cliente_http_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

class _PathConexaoFake extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String caminho;
  _PathConexaoFake(this.caminho);

  @override
  Future<String?> getApplicationDocumentsPath() async => caminho;

  @override
  Future<String?> getTemporaryPath() async => '$caminho/temp';
}

class _SyncConexaoControlado extends SyncService {
  _SyncConexaoControlado(DatasetRepository repo, ClienteHttpAresta client)
      : super(datasetRepository: repo, client: client);

  @override
  Future<List<String>> syncIndex({
    bool auto = true,
    bool forceBypassCache = false,
  }) async =>
      const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dirTemp;
  late TelemetriaServiceFake telemetria;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    telemetria = TelemetriaServiceFake();
    TelemetryService.instance = telemetria;
    AppLogger.instance = AppLoggerFake();
    dirTemp = Directory.systemTemp.createTempSync('conexao_servidor_vm_');
    PathProviderPlatform.instance = _PathConexaoFake(dirTemp.path);
  });

  tearDown(() {
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
    if (dirTemp.existsSync()) {
      dirTemp.deleteSync(recursive: true);
    }
  });

  test('normalizarUrlEditorDominio, conectarEditorDominio e ControleCartaoEditorViewModel cobrem fluxos de conexão e limpeza', () async {
    expect(normalizarUrlEditorDominio(''), isEmpty);
    expect(normalizarUrlEditorDominio('192.168.1.10:8000/'), 'http://192.168.1.10:8000');
    expect(normalizarUrlEditorDominio('previa.arestaclimb.com/'), 'https://previa.arestaclimb.com');

    final editor = EditorDeCroqui();
    final repo = DatasetRepository(editorDeCroqui: editor);
    addTearDown(() async => repo.repositorioCatalogo.fechar());

    final rVazio = await conectarEditorDominio(datasetRepoFonte: repo, url: '');
    expect(rVazio.sucesso, isFalse);
    expect(rVazio.mensagemErro, isNull);

    final cliente404 = ClienteHttpAresta.paraTestes(
      ClienteHttpFake(manipulador: (_) async => http.Response('Not found', 404)),
    );
    final r404 = await conectarEditorDominio(
      datasetRepoFonte: repo,
      url: 'http://127.0.0.1:8000',
      clientFonte: cliente404,
    );
    expect(r404.sucesso, isFalse);
    expect(r404.mensagemErro, contains('404'));

    final clienteErro = ClienteHttpAresta.paraTestes(
      ClienteHttpFake(
        manipulador: (_) async => throw const SocketException('Sem rede'),
      ),
    );
    final rErro = await conectarEditorDominio(
      datasetRepoFonte: repo,
      url: 'http://127.0.0.1:8000',
      clientFonte: clienteErro,
    );
    expect(rErro.sucesso, isFalse);
    expect(rErro.mensagemErro, isNotEmpty);

    final indiceBytes = Indice(croquis: const []).writeToBuffer();
    final cliente200 = ClienteHttpAresta.paraTestes(
      ClienteHttpFake(
        manipulador: (_) async => http.Response.bytes(indiceBytes, 200),
      ),
    );
    final sync = _SyncConexaoControlado(repo, cliente200);
    final r200 = await conectarEditorDominio(
      datasetRepoFonte: repo,
      url: 'http://127.0.0.1:8000',
      clientFonte: cliente200,
      syncServiceFonte: sync,
    );
    expect(r200.sucesso, isTrue);
    expect(obterIdCroquiUnicoAposConexao(repo), isNull);

    // Conexão sem syncService injetado e com 1 croqui único (caminhoRelativo vazio + checksum preenchido)
    final outroRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
    addTearDown(() async => outroRepo.repositorioCatalogo.fechar());
    SyncService(datasetRepository: outroRepo, client: cliente200);
    final indiceUnicoBytes = Indice(
      croquis: [
        ResumoCroqui(
          id: 'unico_auto',
          caminhoRelativo: '',
          checksumSha256Croqui: 'a' * 64,
        ),
      ],
    ).writeToBuffer();
    final clienteUnico = ClienteHttpAresta.paraTestes(
      ClienteHttpFake(
        manipulador: (req) async {
          if (req.url.path.endsWith('indice.binarypb')) {
            return http.Response.bytes(indiceUnicoBytes, 200);
          }
          return http.Response('indisponivel', 404);
        },
      ),
    );
    final rUnico = await conectarEditorDominio(
      datasetRepoFonte: repo,
      url: 'http://127.0.0.1:8000',
      clientFonte: clienteUnico,
    );
    expect(rUnico.sucesso, isTrue);

    repo.indiceData.value = Indice(croquis: [ResumoCroqui(id: 'unico_1')]);
    expect(obterIdCroquiUnicoAposConexao(repo), 'unico_1');

    final controle = ControleCartaoEditorViewModel.deFonte(repo);
    expect(controle.modoExperimental.value, isTrue);
    expect(controle.urlAtiva.value, 'http://127.0.0.1:8000');
    await controle.desconectar();
    expect(controle.modoExperimental.value, isFalse);
    await controle.temDadosExperimentais();
    await controle.reativar();
    await controle.limparDadosExperimentais();

    final nav = criarNavegadorDeepLinkPorFonte(
      datasetRepoFonte: repo,
      treeController: TreeNavigationController(),
      syncServiceFonte: sync,
    );
    expect(nav, isNotNull);

    registrarAcaoConfiguracoesUi('abrir_qr_scanner');
    expect(telemetria.recordedEvents, contains('acao_configuracoes'));
  });
}
