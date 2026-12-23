// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/armazenamento_clima_local.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/clima/servico_elevacao_offline.dart';
import 'package:frontend/services/clima/servico_malha_viaria_offline.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/view/view_models/cena_globo_explorar_view_model.dart';
import 'package:frontend/widgets/explorar/componentes_marcador_globo.dart';
import 'package:frontend/widgets/explorar/controlador_camera_globo.dart';
import 'package:frontend/widgets/explorar/malha_relevo_lod.dart';

import '../../fakes/cliente_clima_altimetria_fake.dart';
import '../../mocks/mock_app_logger.dart';

class _RodoviaFalhaEmIsolate extends RodoviaRegionalMapa {
  const _RodoviaFalhaEmIsolate()
      : super(ehPrincipal: true, codigo: 'BR-ERR', verticesLonLat: const []);

  @override
  List<ui.Offset> get verticesLonLat =>
      throw StateError('Falha simulada dentro do Isolate de rede viária');
}

class _ServicoMalhaViariaSyncExplosivo extends ServicoMalhaViariaOffline {
  @override
  Future<bool> sincronizarSeDisponivel({
    bool forcar = false,
    String? versaoSementeEmbarcada,
  }) async {
    throw StateError('Falha inesperada ao sincronizar malha viária');
  }
}

class _FonteMalhaViariaDeterministica implements FonteRemotaMalhaViaria {
  String? versaoRemota;
  SnapshotMalhaViariaOffline? snapshotRemoto;

  @override
  Future<String?> consultarVersaoRemota() async => versaoRemota;

  @override
  Future<SnapshotMalhaViariaOffline> buscarSnapshotRemoto() async {
    final snap = snapshotRemoto;
    if (snap == null) throw const HttpException('Sem snapshot');
    return snap;
  }
}

Future<ui.Image> _criarImagem1x1() async {
  final pixels = Uint8List.fromList([30, 80, 140, 255]);
  final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
  final desc = ui.ImageDescriptor.raw(
    buffer,
    width: 1,
    height: 1,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await desc.instantiateCodec();
  final frame = await codec.getNextFrame();
  codec.dispose();
  desc.dispose();
  buffer.dispose();
  return frame.image;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const malhaSintetica = MalhaGeograficaGlobo(
    continentes: [],
    brasil: [],
    estados: [],
    localidadesProximas: [
      LocalidadeRegionalMapa(
        nome: 'Belo Horizonte',
        ehCidade: true,
        nivel: 1,
        longitude: -43.9386,
        latitude: -19.9191,
      ),
    ],
    rodoviasProximas: [
      RodoviaRegionalMapa(
        ehPrincipal: true,
        codigo: 'MG-010',
        verticesLonLat: [
          ui.Offset(-43.9386, -19.9191),
          ui.Offset(-43.6135, -19.3156),
        ],
      ),
    ],
  );

  const picosReferencia = <PicoRelevoReferencia>[
    PicoRelevoReferencia(
      id: 'cipo',
      latitude: -19.3156,
      longitude: -43.6135,
      altitudeBaseMetros: 820,
      altitudePicoMetros: 1310,
    ),
  ];

  group('CenaGloboExplorarViewModel', () {
    test('hidrata assets assincronamente, ignora retorno pós-dispose e memoiza RedeViariaArestaGlobo por instância', () async {
      final img = await _criarImagem1x1();
      addTearDown(img.dispose);

      final completerMalha = Completer<MalhaGeograficaGlobo>();
      final completerTextura = Completer<ui.Image>();

      final servicoElevacao = ServicoElevacaoOffline();
      addTearDown(servicoElevacao.dispose);

      final tempViario = await Directory.systemTemp.createTemp('cena_vm_viario_');
      addTearDown(() => tempViario.delete(recursive: true));
      final fonteViaria = _FonteMalhaViariaDeterministica();
      final servicoViario = ServicoMalhaViariaOffline(
        armazenamento: ArmazenamentoMalhaViariaLocal(
          provedorDiretorioBase: () async => tempViario.path,
        ),
        fonteRemota: fonteViaria,
      );
      addTearDown(servicoViario.dispose);

      final vm = CenaGloboExplorarViewModel(
        lodInicialCamera: 2.0,
        carregarMalha: () => completerMalha.future,
        carregarTextura: () => completerTextura.future,
        servicoElevacao: servicoElevacao,
        servicoMalhaViaria: servicoViario,
      );
      addTearDown(vm.dispose);

      // Como iniciou em LOD >= limiarAtivacaoLuzViaria, a luz viária já começa acesa
      expect(vm.alvoLuzViaria, equals(1.0));
      expect(vm.progressoLuzViaria, equals(1.0));
      expect(vm.animacoesAmbienteAtivas, isTrue);
      expect(vm.obterRedeViaria(picosReferencia), isNull);

      var notificacoes = 0;
      vm.addListener(() => notificacoes++);

      final futuroInit = vm.inicializarAssetsSeNecessario();
      completerMalha.complete(malhaSintetica);
      completerTextura.complete(img);
      await futuroInit;

      expect(notificacoes, equals(1));
      expect(vm.malha, same(malhaSintetica));
      expect(vm.texturaNasa, same(img));

      // Segunda chamada com assets carregados é no-op imediato
      await vm.inicializarAssetsSeNecessario();
      expect(notificacoes, equals(1));

      final rede1 = vm.obterRedeViaria(picosReferencia);
      final rede2 = vm.obterRedeViaria(picosReferencia);
      expect(rede1, isNotNull);
      expect(rede2, same(rede1));

      final redeOutraLista = vm.obterRedeViaria(const []);
      expect(redeOutraLista, isNot(same(rede1)));

      // Quando o serviço offline-first sincroniza nova versão viária no Supabase, atualiza a malha reativamente
      fonteViaria.versaoRemota = 'osm-v2-atualizada';
      fonteViaria.snapshotRemoto = SnapshotMalhaViariaOffline(
        geradoEm: DateTime.utc(2026, 11, 27, 16, 0),
        versaoHash: 'osm-v2-atualizada',
        rodovias: [
          RodoviaRegionalMapa.comLimites(
            ehPrincipal: true,
            nivelViario: 1,
            codigo: 'BR-040',
            verticesLonLat: const [
              ui.Offset(-43.9386, -19.9191),
              ui.Offset(-43.8000, -20.2000),
            ],
          ),
        ],
      );
      expect(await servicoViario.sincronizarSeDisponivel(forcar: true), isTrue);
      expect(vm.malha?.versaoMalhaViaria, equals('osm-v2-atualizada'));
      expect(vm.malha?.rodoviasProximas.single.codigo, equals('BR-040'));

      // Memoização O(1) das curvas de nível em coordenadas fixas do mundo durante o movimento da câmera
      final ctrlCurvas = ControladorCameraGlobo(
        latitudeInicial: -19.3156,
        longitudeInicial: -43.6135,
        lodInicial: 1.20,
      );
      addTearDown(ctrlCurvas.dispose);
      expect(
        vm.obterCurvasNivelVisiveis(
          controlador: ctrlCurvas,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: picosReferencia,
        ),
        isNull,
      );
      ctrlCurvas.definirLod(3.10);
      final curvas1 = vm.obterCurvasNivelVisiveis(
        controlador: ctrlCurvas,
        tamanhoTela: const ui.Size(400, 800),
        picosReferencia: picosReferencia,
      );
      final curvasMesmoBloco = vm.obterCurvasNivelVisiveis(
        controlador: ctrlCurvas,
        tamanhoTela: const ui.Size(400, 800),
        picosReferencia: picosReferencia,
      );
      expect(curvas1, isNotNull);
      expect(curvasMesmoBloco, same(curvas1));

      // Exercita camada fina (LOD >= 3.50), reuso de tiles no zoom e evicção LRU de tiles de curvas em pan longo
      ctrlCurvas.definirLod(3.65);
      final curvasFinas = vm.obterCurvasNivelVisiveis(
        controlador: ctrlCurvas,
        tamanhoTela: const ui.Size(400, 800),
        picosReferencia: picosReferencia,
      );
      expect(curvasFinas, isNotNull);
      for (var passoPan = 0; passoPan < 16; passoPan++) {
        ctrlCurvas.aplicarArrasto(
          dxPx: -480.0,
          dyPx: 380.0,
          tamanhoTela: const ui.Size(400, 800),
        );
        ctrlCurvas.definirLod(2.85);
        vm.obterCurvasNivelVisiveis(
          controlador: ctrlCurvas,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: picosReferencia,
        );
      }

      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(vm.amostrarElevacaoReal(-19.3156, -43.6135), isNotNull);

      // Garante segurança se descartado antes de concluir hidratação assíncrona
      final completerLento = Completer<MalhaGeograficaGlobo>();
      final vmDescartado = CenaGloboExplorarViewModel(
        lodInicialCamera: 0.2,
        carregarMalha: () => completerLento.future,
        carregarTextura: () async => img,
        servicoMalhaViaria: servicoViario,
      );
      final futuroCancelado = vmDescartado.inicializarAssetsSeNecessario();
      vmDescartado.dispose();
      completerLento.complete(malhaSintetica);
      await futuroCancelado;
      expect(vmDescartado.malha, isNull);
    });

    test('coordena avanço e retração reversa da luz viária, timer de estrelas, clima, sonar e acessibilidade', () async {
      final ctrl = ControladorCameraGlobo(
        latitudeInicial: -19.92,
        longitudeInicial: -43.94,
        lodInicial: 0.25,
      );
      addTearDown(ctrl.dispose);

      final vm = CenaGloboExplorarViewModel(
        lodInicialCamera: ctrl.lod,
        carregarMalha: () async => malhaSintetica,
        carregarTextura: _criarImagem1x1,
      );
      addTearDown(vm.dispose);

      // Ativa timer esparso de estrelas em 3D quando o ticker principal está parado
      vm.sincronizarEstadoCena(controlador: ctrl, tickerAtivo: false);
      final faseAntes = vm.faseEstrelasSegundos.value;
      await Future<void>.delayed(const Duration(milliseconds: 220));
      expect(vm.faseEstrelasSegundos.value, greaterThan(faseAntes));

      // Ao entrar em 2D, cancela o timer de estrelas
      ctrl.definirModo3D(false);
      vm.sincronizarEstadoCena(controlador: ctrl, tickerAtivo: false);
      ctrl.definirModo3D(true);

      // Zoom-in acima do limiar dispara ida progressiva da luz viária (0 -> 1 em 1.60s)
      ctrl.definirLod(1.90);
      vm.sincronizarEstadoCena(controlador: ctrl, tickerAtivo: true);
      expect(vm.alvoLuzViaria, equals(1.0));
      expect(
        vm.precisaAnimarQuadro(controlador: ctrl, temFenomenoAoVivo: false),
        isTrue,
      );

      vm.avancarQuadro(
        dtSegundos: 0.80,
        controlador: ctrl,
        temFenomenoAoVivo: true,
      );
      expect(vm.progressoLuzViaria, closeTo(0.50, 0.05));
      expect(vm.faseTempestadeSegundos, greaterThan(0.0));

      vm.avancarQuadro(
        dtSegundos: 1.00,
        controlador: ctrl,
        temFenomenoAoVivo: false,
      );
      expect(vm.progressoLuzViaria, equals(1.0));

      // Zoom-out abaixo do limiar dispara retração reversa (1 -> 0 em 1.35s)
      ctrl.definirLod(1.00);
      vm.avancarQuadro(
        dtSegundos: 0.675,
        controlador: ctrl,
        temFenomenoAoVivo: false,
      );
      expect(vm.alvoLuzViaria, equals(0.0));
      expect(vm.progressoLuzViaria, closeTo(0.50, 0.05));

      vm.avancarQuadro(
        dtSegundos: 0.80,
        controlador: ctrl,
        temFenomenoAoVivo: false,
      );
      expect(vm.progressoLuzViaria, equals(0.0));

      // Com animações desativadas (acessibilidade), transições acontecem instantaneamente
      vm.atualizarPreferenciaAnimacoesAmbiente(false);
      ctrl.definirLod(1.95);
      vm.sincronizarEstadoCena(controlador: ctrl, tickerAtivo: false);
      expect(vm.progressoLuzViaria, equals(1.0));
      ctrl.definirLod(0.95);
      vm.sincronizarEstadoCena(controlador: ctrl, tickerAtivo: false);
      expect(vm.progressoLuzViaria, equals(0.0));
    });

    test('resolve pico focado, escalona LODs de seleção, executa duplo-toque 2D/3D e reseta visão orbital', () {
      final ctrl = ControladorCameraGlobo(
        latitudeInicial: -20.05,
        longitudeInicial: -44.30,
        lodInicial: 0.50,
      );
      addTearDown(ctrl.dispose);

      final vm = CenaGloboExplorarViewModel(
        lodInicialCamera: ctrl.lod,
        carregarMalha: () async => malhaSintetica,
        carregarTextura: _criarImagem1x1,
      );
      addTearDown(vm.dispose);

      const pico = MarcadorPicoGlobo(
        id: 'igarape',
        nome: 'Pedra Grande',
        uf: 'MG',
        latitude: -20.07,
        longitude: -44.32,
        altitudeBaseMetros: 980,
        altitudePicoMetros: 1430,
        umidade: EstadoUmidadePico(
          nivel: NivelUmidadePico.possivelmenteUmido,
          diasParaSecar: 3,
          bolhaIdAssociada: 'b_mg',
        ),
      );

      expect(
        vm.resolverPicoFocado(
          picos: const [],
          picoSelecionadoId: null,
          controlador: ctrl,
        ),
        isNull,
      );
      expect(
        vm.resolverPicoFocado(
          picos: const [pico],
          picoSelecionadoId: 'igarape',
          controlador: ctrl,
        )?.id,
        equals('igarape'),
      );
      expect(
        vm.resolverPicoFocado(
          picos: const [pico],
          picoSelecionadoId: null,
          controlador: ctrl,
        )?.id,
        equals('igarape'),
      );

      // Escalonamento de LODs não selecionado (<1.35, <2.65, >=2.65) e já selecionado (<2.75, <3.90, >=3.90) + explícito
      vm.selecionarPicoNoMapa(
        pico: pico,
        picoSelecionadoAtualId: null,
        controlador: ctrl,
      );
      expect(vm.sonarPicoId, equals('igarape'));
      expect(vm.sonarBolhaId, equals('b_mg'));
      expect(vm.progressoSonar, equals(0.0));
      vm.avancarQuadro(
        dtSegundos: 0.5,
        controlador: ctrl,
        temFenomenoAoVivo: false,
      );
      expect(vm.progressoSonar, equals(1.0));

      ctrl.definirLod(1.80);
      vm.selecionarPicoNoMapa(
        pico: pico,
        picoSelecionadoAtualId: null,
        controlador: ctrl,
      );
      ctrl.definirLod(3.00);
      vm.selecionarPicoNoMapa(
        pico: pico,
        picoSelecionadoAtualId: null,
        controlador: ctrl,
      );

      ctrl.definirLod(2.10);
      vm.selecionarPicoNoMapa(
        pico: pico,
        picoSelecionadoAtualId: 'igarape',
        controlador: ctrl,
      );
      ctrl.definirLod(3.50);
      vm.selecionarPicoNoMapa(
        pico: pico,
        picoSelecionadoAtualId: 'igarape',
        controlador: ctrl,
      );
      ctrl.definirLod(4.10);
      vm.selecionarPicoNoMapa(
        pico: pico,
        picoSelecionadoAtualId: 'igarape',
        controlador: ctrl,
      );
      vm.selecionarPicoNoMapa(
        pico: pico,
        picoSelecionadoAtualId: 'igarape',
        controlador: ctrl,
        lodExplicito: 1.18,
      );

      // Duplo-toque 3D e 2D + resetar visão do globo
      vm.executarDuploToqueMapa(
        tamanhoTela: const ui.Size(400, 800),
        posicaoToque: const ui.Offset(200, 400),
        picoFocado: pico,
        controlador: ctrl,
      );
      ctrl.definirModo3D(false);
      vm.executarDuploToqueMapa(
        tamanhoTela: const ui.Size(400, 800),
        posicaoToque: const ui.Offset(120, 260),
        picoFocado: null,
        controlador: ctrl,
      );
      vm.resetarVisaoGlobo(ctrl);
      expect(ctrl.temAnimacaoAtiva, isTrue);
    });

    test('retrai rapidamente todas as linhas para o ponto 0 e acende rota única Usuário -> Pico quando próximo às rodovias', () async {
      final ctrl = ControladorCameraGlobo(
        latitudeInicial: -19.92,
        longitudeInicial: -43.94,
        lodInicial: 2.10,
      );
      addTearDown(ctrl.dispose);

      final vm = CenaGloboExplorarViewModel(
        lodInicialCamera: ctrl.lod,
        carregarMalha: () async => malhaSintetica,
        carregarTextura: _criarImagem1x1,
      );
      addTearDown(vm.dispose);

      // Sem malha hidratada retorna false
      expect(
        vm.acionarRotaViariaUsuarioAtePico(
          origemUsuarioLonLat: const ui.Offset(-43.9386, -19.9191),
          picoId: 'cipo',
          destinoPicoLonLat: const ui.Offset(-43.6135, -19.3156),
          picosCatalogo: picosReferencia,
        ),
        isFalse,
      );

      await vm.inicializarAssetsSeNecessario();
      final redeRegional = vm.obterRedeViaria(picosReferencia)!;
      expect(vm.progressoLuzViaria, equals(1.0));

      // Etapa A: retração rápida (0.28s) mantendo a rede regional até chegar em 0.0
      expect(
        vm.acionarRotaViariaUsuarioAtePico(
          origemUsuarioLonLat: const ui.Offset(-43.9386, -19.9191),
          picoId: 'cipo',
          destinoPicoLonLat: const ui.Offset(-43.6135, -19.3156),
          picosCatalogo: picosReferencia,
        ),
        isTrue,
      );
      expect(vm.retraindoRapidoParaRotaUsuario, isTrue);
      expect(vm.modoRotaUsuarioAtivo, isFalse);
      expect(vm.obterRedeViaria(picosReferencia), same(redeRegional));
      expect(
        vm.precisaAnimarQuadro(controlador: ctrl, temFenomenoAoVivo: false),
        isTrue,
      );

      vm.avancarQuadro(
        dtSegundos: 0.14,
        controlador: ctrl,
        temFenomenoAoVivo: false,
      );
      expect(vm.progressoLuzViaria, closeTo(0.50, 0.05));
      expect(vm.retraindoRapidoParaRotaUsuario, isTrue);

      // Conclui Etapa A -> comuta para Etapa B (rota única Usuário -> Pico)
      vm.avancarQuadro(
        dtSegundos: 0.16,
        controlador: ctrl,
        temFenomenoAoVivo: false,
      );
      expect(vm.retraindoRapidoParaRotaUsuario, isFalse);
      expect(vm.modoRotaUsuarioAtivo, isTrue);
      expect(vm.progressoLuzViaria, equals(0.0));
      final redeRotaUnica = vm.obterRedeViaria(picosReferencia)!;
      expect(redeRotaUnica, isNot(same(redeRegional)));

      vm.avancarQuadro(
        dtSegundos: 1.00,
        controlador: ctrl,
        temFenomenoAoVivo: false,
      );
      expect(vm.progressoLuzViaria, equals(1.0));

      // Segunda busca consecutiva retrai a rota anterior antes de disparar a nova
      expect(
        vm.acionarRotaViariaUsuarioAtePico(
          origemUsuarioLonLat: const ui.Offset(-43.9386, -19.9191),
          picoId: 'cipo',
          destinoPicoLonLat: const ui.Offset(-43.6135, -19.3156),
          picosCatalogo: picosReferencia,
        ),
        isTrue,
      );
      expect(vm.obterRedeViaria(picosReferencia), same(redeRotaUnica));

      // Usuário em outro estado distante (> 45 km de qualquer BR do sistema): não executa a animação
      expect(
        vm.acionarRotaViariaUsuarioAtePico(
          origemUsuarioLonLat: const ui.Offset(-38.5014, -12.9714),
          picoId: 'cipo',
          destinoPicoLonLat: const ui.Offset(-43.6135, -19.3156),
          picosCatalogo: picosReferencia,
        ),
        isFalse,
      );
      expect(vm.modoRotaUsuarioAtivo, isFalse);

      // Partindo de progressoLuzViaria == 0.0 entra direto na Etapa B; zoom-out e deseleção restauram malha
      ctrl.definirLod(0.90);
      vm.avancarQuadro(
        dtSegundos: 2.0,
        controlador: ctrl,
        temFenomenoAoVivo: false,
      );
      expect(vm.progressoLuzViaria, equals(0.0));
      expect(
        vm.acionarRotaViariaUsuarioAtePico(
          origemUsuarioLonLat: const ui.Offset(-43.9386, -19.9191),
          picoId: 'cipo',
          destinoPicoLonLat: const ui.Offset(-43.6135, -19.3156),
          picosCatalogo: picosReferencia,
        ),
        isTrue,
      );
      expect(vm.retraindoRapidoParaRotaUsuario, isFalse);
      expect(vm.modoRotaUsuarioAtivo, isTrue);

      vm.sincronizarSelecaoPicoAtivo(null);
      expect(vm.modoRotaUsuarioAtivo, isFalse);

      // Modo acessibilidade (disableAnimations) aplica rota instantaneamente, e selecionar outro pino limpa rota
      vm.atualizarPreferenciaAnimacoesAmbiente(false);
      expect(
        vm.acionarRotaViariaUsuarioAtePico(
          origemUsuarioLonLat: const ui.Offset(-43.9386, -19.9191),
          picoId: 'cipo',
          destinoPicoLonLat: const ui.Offset(-43.6135, -19.3156),
          picosCatalogo: picosReferencia,
        ),
        isTrue,
      );
      expect(vm.modoRotaUsuarioAtivo, isTrue);
      expect(vm.progressoLuzViaria, equals(1.0));
      vm.selecionarPicoNoMapa(
        pico: const MarcadorPicoGlobo(
          id: 'outro',
          nome: 'Outro',
          uf: 'MG',
          latitude: -20.0,
          longitude: -44.0,
          altitudeBaseMetros: 800,
          altitudePicoMetros: 1200,
        ),
        picoSelecionadoAtualId: 'cipo',
        controlador: ctrl,
      );
      expect(vm.modoRotaUsuarioAtivo, isFalse);

      final vmPadrao = CenaGloboExplorarViewModel(lodInicialCamera: 0.0);
      vmPadrao.dispose();
    });

    test(
      'obterCurvasNivelVisiveis permanece puro sem disparar notifyListeners quando cota DEM 30m ja esta em memoria (Issue #42)',
      () async {
        final dirTemp = await Directory.systemTemp.createTemp('cena_elev_42_');
        addTearDown(() => dirTemp.delete(recursive: true));

        final servicoClima = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaLocal(
            provedorDiretorioBase: () async => dirTemp.path,
          ),
          fonteRemota: ClienteClimaAltimetriaFake(
            snapshotInicial: SnapshotClimaAltimetria(
              geradoEm: DateTime.utc(2026, 12, 1, 12, 30),
              bolhasChuva: const [],
              altimetriaPorPico: {
                'igarape': CotaAltimetricaPico(
                  altitudeBaseMetros: 980,
                  altitudePicoMetros: 1430,
                  altitudePontoMetros: 1410,
                  dimensaoGradeDem: 3,
                  raioGradeDemGraus: 0.024,
                  gradeDemMetros: List<int>.filled(9, 1410),
                ),
              },
            ),
          ),
        );
        addTearDown(servicoClima.dispose);
        await servicoClima.sincronizarSeNecessario(
          forcar: true,
          idsPicosCatalogo: const ['igarape'],
        );

        final servicoElevacao = ServicoElevacaoOffline(
          servicoClima: servicoClima,
        );
        addTearDown(servicoElevacao.dispose);

        final vm = CenaGloboExplorarViewModel(
          lodInicialCamera: 3.10,
          servicoElevacao: servicoElevacao,
        );
        addTearDown(vm.dispose);

        var notificacoesDuranteConsulta = 0;
        vm.addListener(() => notificacoesDuranteConsulta++);

        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -20.07,
          longitudeInicial: -44.32,
          lodInicial: 3.10,
        );
        addTearDown(ctrl.dispose);

        final curvas = vm.obterCurvasNivelVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: const [
            PicoRelevoReferencia(
              id: 'igarape',
              latitude: -20.07,
              longitude: -44.32,
              altitudeBaseMetros: 980,
              altitudePicoMetros: 1430,
            ),
          ],
        );

        expect(curvas, isNotNull);
        expect(notificacoesDuranteConsulta, equals(0));

        // Após o Isolate.run concluir fora do build, notifica uma vez e entrega as curvas extraídas
        for (var tentativa = 0;
            tentativa < 40 && notificacoesDuranteConsulta == 0;
            tentativa++) {
          await Future<void>.delayed(const Duration(milliseconds: 30));
        }
        expect(notificacoesDuranteConsulta, equals(1));
        final curvasProntas = vm.obterCurvasNivelVisiveis(
          controlador: ctrl,
          tamanhoTela: const ui.Size(400, 800),
          picosReferencia: const [
            PicoRelevoReferencia(
              id: 'igarape',
              latitude: -20.07,
              longitude: -44.32,
              altitudeBaseMetros: 980,
              altitudePicoMetros: 1430,
            ),
          ],
        );
        expect(curvasProntas, isNotNull);
        expect(curvasProntas!.chaveBloco, isNot(equals(0)));
      },
    );

    test(
      'delega construcao de malhas densas (> 64 polilinhas) para Isolate.run sem bloquear o frame de pintura e notifica ao concluir',
      () async {
        final img = await _criarImagem1x1();
        addTearDown(img.dispose);

        final rodoviasDensas = List<RodoviaRegionalMapa>.generate(
          80,
          (i) => RodoviaRegionalMapa(
            ehPrincipal: true,
            codigo: 'BR-040',
            verticesLonLat: [
              ui.Offset(-43.9386, -19.9191 - i * 0.002),
              ui.Offset(-43.6135, -19.3156),
            ],
          ),
        );
        final malhaDensa = MalhaGeograficaGlobo(
          continentes: const [],
          brasil: const [],
          estados: const [],
          rodoviasProximas: rodoviasDensas,
        );

        final servicoElevacao = ServicoElevacaoOffline();
        addTearDown(servicoElevacao.dispose);
        final tempViario =
            await Directory.systemTemp.createTemp('cena_vm_bg_viario_');
        addTearDown(() => tempViario.delete(recursive: true));
        final servicoViario = ServicoMalhaViariaOffline(
          armazenamento: ArmazenamentoMalhaViariaLocal(
            provedorDiretorioBase: () async => tempViario.path,
          ),
          fonteRemota: _FonteMalhaViariaDeterministica(),
        );
        addTearDown(servicoViario.dispose);

        final vm = CenaGloboExplorarViewModel(
          lodInicialCamera: 2.2,
          carregarMalha: () async => malhaDensa,
          carregarTextura: () async => img,
          servicoElevacao: servicoElevacao,
          servicoMalhaViaria: servicoViario,
        );
        addTearDown(vm.dispose);
        await vm.inicializarAssetsSeNecessario();

        final concluido = Completer<void>();
        vm.addListener(() {
          if (!concluido.isCompleted &&
              vm.obterRedeViaria(picosReferencia) != null) {
            concluido.complete();
          }
        });

        // Primeira chamada durante paint() não bloqueia o UI Isolate: agenda em background e retorna null
        expect(vm.obterRedeViaria(picosReferencia), isNull);
        // Chamada repetida enquanto Isolate está em voo não duplica trabalho
        expect(vm.obterRedeViaria(picosReferencia), isNull);

        await concluido.future.timeout(const Duration(seconds: 5));
        final redePronta = vm.obterRedeViaria(picosReferencia);
        expect(redePronta, isNotNull);
        expect(redePronta!.trechosCorredorAresta, isNotEmpty);

        // Se uma nova instância for descartada enquanto o Isolate.run ainda está em voo,
        // o retorno tardio é ignorado sem lançar erro pós-dispose
        final vmDescartadoEmVoo = CenaGloboExplorarViewModel(
          lodInicialCamera: 2.2,
          carregarMalha: () async => malhaDensa,
          carregarTextura: () async => img,
          servicoElevacao: servicoElevacao,
          servicoMalhaViaria: servicoViario,
        );
        await vmDescartadoEmVoo.inicializarAssetsSeNecessario();
        var notificouAposDispose = false;
        vmDescartadoEmVoo.addListener(() => notificouAposDispose = true);
        expect(vmDescartadoEmVoo.obterRedeViaria(picosReferencia), isNull);
        vmDescartadoEmVoo.dispose();
        await Future<void>.delayed(const Duration(milliseconds: 180));
        expect(notificouAposDispose, isFalse);
      },
    );

    test(
      'supervisiona falhas assíncronas em inicializarAssetsSeNecessario, sincronização viária e Isolate de malha destravando _malhaEmConstrucaoBg',
      () async {
        final mockLogger = MockAppLogger();
        AppLogger.instance = mockLogger;
        addTearDown(AppLogger.resetForTesting);

        final img = await _criarImagem1x1();
        addTearDown(img.dispose);

        final errosNaoCapturados = <Object>[];

        await runZonedGuarded(() async {
          // 1. Falha ao carregar malha quando disparado via unawaited() não vaza para a Zone e reporta ao AppLogger
          final vmFalhaAsset = CenaGloboExplorarViewModel(
            lodInicialCamera: 1.0,
            carregarMalha: () async =>
                throw StateError('Asset de malha corrompido'),
            carregarTextura: () async => img,
          );
          addTearDown(vmFalhaAsset.dispose);
          unawaited(vmFalhaAsset.inicializarAssetsSeNecessario());
          await Future<void>.delayed(const Duration(milliseconds: 40));

          // 2. Falha em sincronizarSeDisponivel e no Isolate de rede viária: reporta ao AppLogger e destrava nova tentativa
          final servicoViarioExplosivo = _ServicoMalhaViariaSyncExplosivo();
          addTearDown(servicoViarioExplosivo.dispose);
          final rodoviasMutaveis = List<RodoviaRegionalMapa>.generate(
            70,
            (i) => i == 0
                ? const _RodoviaFalhaEmIsolate()
                : RodoviaRegionalMapa(
                    ehPrincipal: true,
                    codigo: 'BR-040',
                    verticesLonLat: [
                      ui.Offset(-43.9386, -19.9191 - i * 0.002),
                      ui.Offset(-43.6135, -19.3156),
                    ],
                  ),
          );
          final malhaRecuperavel = MalhaGeograficaGlobo(
            continentes: const [],
            brasil: const [],
            estados: const [],
            rodoviasProximas: rodoviasMutaveis,
          );

          final vmIsolate = CenaGloboExplorarViewModel(
            lodInicialCamera: 2.2,
            carregarMalha: () async => malhaRecuperavel,
            carregarTextura: () async => img,
            servicoMalhaViaria: servicoViarioExplosivo,
          );
          addTearDown(vmIsolate.dispose);
          await vmIsolate.inicializarAssetsSeNecessario();
          await Future<void>.delayed(const Duration(milliseconds: 40));

          expect(vmIsolate.obterRedeViaria(picosReferencia), isNull);
          await Future<void>.delayed(const Duration(milliseconds: 220));

          // Substitui a rodovia defeituosa mantendo a MESMA instância malhaRecuperavel:
          // só reconstrói se _malhaEmConstrucaoBg tiver sido destravado no catchError!
          rodoviasMutaveis[0] = const RodoviaRegionalMapa(
            ehPrincipal: true,
            codigo: 'BR-040',
            verticesLonLat: [
              ui.Offset(-43.9386, -19.9191),
              ui.Offset(-43.6135, -19.3156),
            ],
          );
          expect(vmIsolate.obterRedeViaria(picosReferencia), isNull);
          for (var i = 0;
              i < 30 && vmIsolate.obterRedeViaria(picosReferencia) == null;
              i++) {
            await Future<void>.delayed(const Duration(milliseconds: 40));
          }
          expect(vmIsolate.obterRedeViaria(picosReferencia), isNotNull);
        }, (erro, _) {
          errosNaoCapturados.add(erro);
        });

        expect(errosNaoCapturados, isEmpty);
        expect(mockLogger.recordedErrors.length, greaterThanOrEqualTo(3));
      },
    );
  });
}
