// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/notificacoes/gerenciador_notificacao_download.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fabrica_servicos_reais_teste.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RepositorioCadernetaLocal.instancia = null;
    ServicoAutenticacaoLocal.redefinirParaTestes();
    RepositorioInteracoesViaMemoria.redefinirParaTestes();
    ServicoClimaAltimetria.redefinirParaTestes();
    GerenciadorNotificacaoDownload.instancia = null;
  });

  group('fabrica_servicos_reais_teste', () {
    test('criarRemoteConfigRealTeste retorna RemoteConfigService real com FirebaseRemoteConfigFake', () {
      final (:servico, :sdkFake) = criarRemoteConfigRealTeste(
        softMinVersion: 12,
        hardMinVersion: 5,
        whatsappCommunityUrl: 'https://chat.whatsapp.com/teste',
      );
      expect(servico.softMinVersion, 12);
      expect(servico.hardMinVersion, 5);
      expect(servico.whatsappCommunityUrl, 'https://chat.whatsapp.com/teste');
      expect(sdkFake.getInt('soft_min_version'), 12);
    });

    test('criarSyncEDatasetReaisTeste monta SyncService e DatasetRepository reais em diretório temporário', () async {
      final ambiente = await criarSyncEDatasetReaisTeste(
        registrarComoInstanciaGlobal: false,
      );
      addTearDown(ambiente.limpar);

      expect(ambiente.dirTemp.existsSync(), isTrue);
      expect(ambiente.syncService.datasetRepository, same(ambiente.datasetRepo));
    });

    test('criarAutenticacaoRealTeste exercita ServicoAutenticacaoLocal real sobre BackendAuthHttpFake', () async {
      final auth = await criarAutenticacaoRealTeste();

      await auth.servico.solicitarCodigoOtpEmail(email: 'climb@aresta.cc');
      expect(auth.backend.totalEnviosOtp, 1);

      final perfil = await auth.servico.verificarCodigoOtpEmail(
        email: 'climb@aresta.cc',
        codigo: '123456',
      );
      expect(perfil.estaAutenticado, isTrue);
      expect(auth.servico.estaAutenticado, isTrue);
    });

    test('criarInteracoesViaRealTeste monta RepositorioInteracoesViaMemoria real sobre ClienteInteracoesComunidadeFake', () async {
      final comunidade = await criarInteracoesViaRealTeste();

      final alerta = await comunidade.repositorio.reportarAlerta(
        picoId: 'pico_1',
        escaladaUid: 'via_1234567890',
        categoria: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Colmeia na 3a costura',
      );
      expect(alerta.categoria, CategoriaAlertaSeguranca.fauna);
      expect(
        comunidade.repositorio
            .obterDadosEscalada('via_1234567890')
            .alertasAtivos,
        hasLength(1),
      );
    });

    test('criarClimaRealTeste, criarLocalizadorGpsRealTeste, criarNotificacaoDownloadRealTeste e criarMalhaViariaRealTeste retornam instâncias reais', () async {
      final clima = criarClimaRealTeste();
      expect(clima.servico.temSnapshotClima, isFalse);

      final gps = criarLocalizadorGpsRealTeste();
      expect(gps.geolocator, isNotNull);

      final notif = criarNotificacaoDownloadRealTeste();
      expect(await notif.gerenciador.inicializar(), isTrue);
      expect(notif.plugin.configuracoesInicializadas, isNotNull);

      final malha = criarMalhaViariaRealTeste();
      expect(await malha.fonteRemota.consultarVersaoRemota(), 'v-fake-1');
    });
  });
}
