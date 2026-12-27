// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/registro_primeira_visita.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/busca_global_view_model.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

class _PathBuscaVmFake extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String caminho;
  _PathBuscaVmFake(this.caminho);

  @override
  Future<String?> getApplicationDocumentsPath() async => caminho;

  @override
  Future<String?> getTemporaryPath() async => '$caminho/temp';
}

void main() {
  sqfliteFfiInit();
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dirTemp;
  late TelemetriaServiceFake telemetria;
  late AppLoggerFake logger;
  late DatasetRepository repo;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RegistroPrimeiraVisita.resetForTesting();
    telemetria = TelemetriaServiceFake();
    logger = AppLoggerFake();
    TelemetryService.instance = telemetria;
    AppLogger.instance = logger;
    dirTemp = Directory.systemTemp.createTempSync('busca_global_vm_');
    PathProviderPlatform.instance = _PathBuscaVmFake(dirTemp.path);
    repo = DatasetRepository(
      editorDeCroqui: EditorDeCroqui(),
      repositorioCatalogo: RepositorioCatalogo(
        provedorCaminhoBanco: () async => '${dirTemp.path}/catalogo.db',
        fabricaBanco: databaseFactoryFfi,
      ),
    );
  });

  tearDown(() async {
    await repo.repositorioCatalogo.fechar();
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
    if (dirTemp.existsSync()) {
      try {
        dirTemp.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  test('coleta sessão online e resumos, filtra com Fuzzy por modalidade, alterna expansão e registra telemetria', () async {
    repo.gerenciadorSessaoOnline.registrarCroquiOnline(
      'cipo',
      Croqui(
        id: 'cipo',
        uid: 'uid_cipo',
        nome: 'Serra do Cipó',
        picos: [
          Pico(
            nome: 'Serra do Cipó',
            estado: 'MG',
            setoresOuGrupos: [
              SetorOuGrupo(
                setor: ArquivoSetor(
                  conteudo: Setor(
                    uid: 'uid_s1',
                    nome: 'Farofa',
                    escaladas: [
                      Escalada(
                        uid: 'uid_b1',
                        boulder: Boulder(nome: 'Cristal'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final vm = BuscaGlobalViewModel(
      datasetRepo: repo,
      downloadedPicos: const [
        ResumoPico(id: 'local_1', nome: 'Pedra Local', local: 'MG'),
      ],
      expandirInicialmente: false,
    );
    addTearDown(vm.dispose);

    expect(vm.expandido, isFalse);
    vm.alternarExpansao();
    expect(vm.expandido, isTrue);
    await vm.carregarTodosDados();
    expect(vm.dadosCarregados, isTrue);

    vm.atualizarConsulta('Cristal');
    expect(vm.resultadosFiltrados, isNotEmpty);
    expect(vm.resultadosFiltrados.first.tipoIcone, TipoIconeBuscaGlobal.boulder);

    vm.atualizarFiltro('Boulders');
    expect(vm.resultadosFiltrados, hasLength(1));

    vm.limparConsulta();
    expect(vm.resultadosFiltrados, isEmpty);

    vm.registrarToqueResultado('Cristal');
    vm.registrarBloqueioSemConexao(
      'uid_x',
      const ItemCatalogoBusca(
        uid: 'uid_x',
        tipo: 'escalada',
        croquiUid: 'c1',
        idSlug: 'slug_x',
        nome: 'Via X',
        picoNome: 'Pico X',
      ),
    );
    expect(logger.recordedWarnings, isNotEmpty);

    final diag = await vm.localizarDestinoPorUid(
      uid: 'uid_b1',
      idSlug: 'cipo',
      titulo: 'Cristal',
      estaBaixado: false,
      ehEscalada: true,
    );
    expect(diag.destino, isNotNull);

    await vm.localizarDestinoPorUid(
      uid: 'uid_cipo',
      idSlug: 'cipo',
      titulo: 'Serra do Cipó',
      estaBaixado: false,
      ehEscalada: false,
    );
    await vm.tentarLocalizarNovamente('uid_b1');
    vm.supervisionarAberturaPico(Future<void>.value());

    await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.ingles);
    addTearDown(ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria);

    vm.atualizarFontes(
      datasetRepo: repo,
      downloadedPicos: const [],
    );
    vm.alternarExpansao();
    expect(vm.expandido, isFalse);
  });
}
