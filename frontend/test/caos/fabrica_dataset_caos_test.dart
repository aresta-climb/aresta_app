// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/pages/caderneta.dart';
import 'package:frontend/pages/configuracoes.dart';
import 'package:frontend/pages/conta_exclusao_agendada.dart';
import 'package:frontend/pages/explorar.dart';
import 'package:frontend/pages/home.dart';
import 'package:frontend/pages/hub_perfil_caderneta.dart';
import 'package:frontend/pages/login.dart';
import 'package:frontend/pages/mapa_global.dart';
import 'package:frontend/pages/mapa_interativo.dart';
import 'package:frontend/pages/termos_de_uso.dart';
import 'package:frontend/pages/via.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/compartilhamento/servico_compartilhamento.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/midia/seletor_foto_perfil.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:frontend/utils/gerador_uid.dart';
import 'package:frontend/widgets/portao_conta_exclusao_agendada.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../fakes/seletor_foto_perfil_fake.dart';
import '../fakes/servico_compartilhamento_fake.dart';
import '../fakes/plataforma_lancador_url_fake.dart';
import 'fabrica_dataset_caos.dart';
import 'receita_crash_robo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FabricaDatasetCaos', () {
    test(
      'Constrói estado determinístico para TipoDatasetCaos.normal com UIDs NanoID 14c válidos, cadenas e interações comunitárias',
      () {
        final estado = FabricaDatasetCaos.construir(TipoDatasetCaos.normal);

        expect(estado.conjuntoDados.picosBaixados, isNotEmpty);
        expect(estado.conjuntoDados.picosDisponiveis, isNotEmpty);
        expect(estado.cadenasIniciais, isNotEmpty);
        expect(estado.interacoesIniciais, isNotEmpty);

        final primeiroPico = estado.conjuntoDados.picosBaixados.first;
        expect(primeiroPico.pico, isNotNull);
        expect(primeiroPico.croqui, isNotNull);
        expect(validarUid(primeiroPico.croqui!.uid), isTrue);
        expect(primeiroPico.pico!.setoresOuGrupos, isNotEmpty);
        final setor = primeiroPico.pico!.setoresOuGrupos.first.setor.conteudo;
        expect(validarUid(setor.uid), isTrue);
        expect(setor.escaladas.every((e) => validarUid(e.uid)), isTrue);
        expect(setor.mapas, isNotEmpty);
        final mapaNormal = setor.mapas.first;
        expect(mapaNormal.pontosDeInteresse, isNotEmpty);
        expect(mapaNormal.referencias, isNotEmpty);
        expect(primeiroPico.croqui!.arquivosExternos, isNotEmpty);
        expect(
          estado.interacoesIniciais.any((i) => i.autorAvatarUrl != null),
          isTrue,
        );
      },
    );

    test(
      'Constrói estado de estresse para TipoDatasetCaos.toxico com picos vazios, textos de 300+ caracteres, Markdown limite, alto volume de vias, cadenas órfãs e alertas extremos',
      () {
        final estado = FabricaDatasetCaos.construir(TipoDatasetCaos.toxico);

        final todosPicos = [
          ...estado.conjuntoDados.picosBaixados,
          ...estado.conjuntoDados.picosDisponiveis,
        ];
        expect(todosPicos.length, greaterThanOrEqualTo(4));

        // 1. Pico degenerado sem setores e sem vias
        final picoVazio = todosPicos.firstWhere(
          (p) => p.id == 'pico_toxico_vazio',
        );
        expect(picoVazio.pico!.setoresOuGrupos, isEmpty);

        // 2. Pico com textos gigantes (300+ caracteres), emojis e tags <small>
        final picoTextoExtremo = todosPicos.firstWhere(
          (p) => p.id == 'pico_toxico_texto_extremo',
        );
        expect(picoTextoExtremo.nome.length, greaterThanOrEqualTo(300));
        expect(picoTextoExtremo.descricao, contains('<small>'));

        // 3. Pico de alto volume com dezenas de vias e graus exóticos/vazios
        final picoVolume = todosPicos.firstWhere(
          (p) => p.id == 'pico_toxico_alto_volume',
        );
        final setorVolume =
            picoVolume.pico!.setoresOuGrupos.first.setor.conteudo;
        expect(setorVolume.escaladas.length, greaterThanOrEqualTo(50));
        expect(setorVolume.escaladas.every((e) => validarUid(e.uid)), isTrue);

        // 4. Cadenas órfãs apontando para UID inexistente no catálogo
        expect(
          estado.cadenasIniciais.any(
            (c) => c.escaladaUid == 'uid_orfao_4040',
          ),
          isTrue,
        );

        // 5. Interações tóxicas cobrindo todas as categorias de alerta
        final categoriasPresentes = estado.interacoesIniciais
            .map((i) => i.categoriaAlerta)
            .whereType<CategoriaAlertaSeguranca>()
            .toSet();
        expect(
          categoriasPresentes,
          containsAll(CategoriaAlertaSeguranca.values),
        );
        final setorTextoExtremo = picoTextoExtremo
            .pico!
            .setoresOuGrupos
            .last
            .setor
            .conteudo;
        expect(setorTextoExtremo.mapas, isNotEmpty);
      },
    );

    testWidgets(
      'AmbienteAppCaos injeta cadenas/interações, isola estado entre seeds e alterna plataforma Android/iOS expondo botão Apple',
      (tester) async {
        final ambiente = await AmbienteAppCaos.inicializar();
        addTearDown(ambiente.limpar);

        final motor = ambiente.criarMotor(tester: tester);

        // Seed par (2): Android, desautenticado (2 % 3 != 0)
        final resAndroid = await motor.executarSessao(
          seed: 2,
          dataset: TipoDatasetCaos.normal,
          maxPassos: 0,
        );
        expect(resAndroid.teveFalha, isFalse);
        expect(RepositorioCadernetaLocal.instancia.cadenasNotifier.value, isNotEmpty);
        expect(
          RepositorioInteracoesViaMemoria.instancia
              .obterDadosEscalada('viaNormCaos001')
              .alertasAtivos,
          isNotEmpty,
        );
        expect(ServicoAutenticacaoLocal.instancia.estaAutenticado, isFalse);

        final temaAndroid = Theme.of(
          tester.element(find.byType(Scaffold).first),
        );
        expect(temaAndroid.platform, equals(TargetPlatform.android));

        // Autentica artificialmente na seed 2 para comprovar que a seed 3 reseta o estado
        await ServicoAutenticacaoLocal.instancia.entrarComGoogle();
        expect(ServicoAutenticacaoLocal.instancia.estaAutenticado, isTrue);

        // Seed ímpar (1): iOS, desautenticado (1 % 3 != 0)
        final resIos = await motor.executarSessao(
          seed: 1,
          dataset: TipoDatasetCaos.normal,
          maxPassos: 0,
        );
        expect(resIos.teveFalha, isFalse);
        expect(ServicoAutenticacaoLocal.instancia.estaAutenticado, isFalse);
        final temaIos = Theme.of(
          tester.element(find.byType(Scaffold).first),
        );
        expect(temaIos.platform, equals(TargetPlatform.iOS));

        // Seed múltipla de 3 (3): iOS e já inicia autenticada
        final resAutenticada = await motor.executarSessao(
          seed: 3,
          dataset: TipoDatasetCaos.normal,
          maxPassos: 0,
        );
        expect(resAutenticada.teveFalha, isFalse);
        expect(ServicoAutenticacaoLocal.instancia.estaAutenticado, isTrue);
      },
    );

    testWidgets(
      'AmbienteAppCaos isola SeletorFotoPerfilFake, Clima, UrlLauncher e envolve em TranslationProvider ciclando os 9 idiomas por seed',
      (tester) async {
        final ambiente = await AmbienteAppCaos.inicializar();
        addTearDown(ambiente.limpar);

        expect(
          UrlLauncherPlatform.instance,
          isA<PlataformaLancadorUrlFake>(),
        );

        final motor = ambiente.criarMotor(tester: tester);
        final idiomasObservados = <IdiomaApp>{};

        for (var seed = 0; seed < IdiomaApp.values.length; seed++) {
          final res = await motor.executarSessao(
            seed: seed + 1,
            dataset: TipoDatasetCaos.normal,
            maxPassos: 0,
          );
          expect(res.teveFalha, isFalse);

          final elemento = tester.element(find.byType(Scaffold).first);
          expect(
            elemento.dependOnInheritedWidgetOfExactType<
                InheritedLocaleData<AppLocale, Translations>>(),
            isNotNull,
          );
          idiomasObservados.add(elemento.idiomaApp);
        }

        expect(idiomasObservados, containsAll(IdiomaApp.values));
        expect(SeletorFotoPerfilNativo.instancia, isA<SeletorFotoPerfilFake>());
        expect(
          await ServicoClimaAltimetria.instancia.sincronizarSeNecessario(
            forcar: true,
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'AmbienteAppCaos varia deterministicamente a tela inicial por seed (Home, Login, Via, MapaInterativo, Caderneta e Explorar) com imagens e bolhas válidas',
      (tester) async {
        final ambiente = await AmbienteAppCaos.inicializar();
        addTearDown(ambiente.limpar);

        final motor = ambiente.criarMotor(tester: tester);
        var viuHome = false;
        var viuLogin = false;
        var viuVia = false;
        var viuMapa = false;
        var viuCaderneta = false;
        var viuExplorar = false;
        var viuHubPerfil = false;
        var viuConfiguracoes = false;
        var viuMapaGlobal = false;
        var viuCarencia = false;
        var viuTermos = false;
        var viuGloboBetaAtivo = false;
        var viuGloboBetaInativo = false;

        for (var seed = 1; seed <= 14; seed++) {
          final res = await motor.executarSessao(
            seed: seed,
            dataset: TipoDatasetCaos.normal,
            maxPassos: 0,
          );
          expect(res.teveFalha, isFalse, reason: 'Falha na montagem da seed $seed: ${res.excecao}');
          await tester.pump(const Duration(milliseconds: 50));

          if (ControladorExploracaoClimaBeta.instancia.ativo) {
            viuGloboBetaAtivo = true;
          } else {
            viuGloboBetaInativo = true;
          }

          if (find.byType(TermsOfUsePage, skipOffstage: true).evaluate().isNotEmpty) {
            viuTermos = true;
          } else if (find.byType(PaginaContaExclusaoAgendada, skipOffstage: true).evaluate().isNotEmpty) {
            viuCarencia = true;
            expect(find.byType(PortaoContaExclusaoAgendada), findsOneWidget);
          } else if (find.byType(ViaPage, skipOffstage: true).evaluate().isNotEmpty) {
            viuVia = true;
          } else if (find.byType(MapaInterativoPage, skipOffstage: true).evaluate().isNotEmpty) {
            viuMapa = true;
          } else if (find.byType(LoginPage, skipOffstage: true).evaluate().isNotEmpty) {
            viuLogin = true;
          } else if (find.byType(CadernetaPage, skipOffstage: true).evaluate().isNotEmpty) {
            viuCaderneta = true;
          } else if (find.byType(HubPerfilCadernetaPage, skipOffstage: true).evaluate().isNotEmpty) {
            viuHubPerfil = true;
          } else if (find.byType(SettingsPage, skipOffstage: true).evaluate().isNotEmpty) {
            viuConfiguracoes = true;
          } else if (find.byType(MapaGlobalPage, skipOffstage: true).evaluate().isNotEmpty) {
            viuMapaGlobal = true;
          } else if (find.byType(ExplorarPage, skipOffstage: true).evaluate().isNotEmpty) {
            viuExplorar = true;
          } else if (find.byType(HomePage, skipOffstage: true).evaluate().isNotEmpty) {
            viuHome = true;
          }
        }

        expect(viuHome, isTrue);
        expect(viuLogin, isTrue);
        expect(viuVia, isTrue);
        expect(viuMapa, isTrue);
        expect(viuCaderneta, isTrue);
        expect(viuExplorar, isTrue);
        expect(viuHubPerfil, isTrue);
        expect(viuConfiguracoes, isTrue);
        expect(viuMapaGlobal, isTrue);
        expect(viuCarencia, isTrue);
        expect(viuTermos, isTrue);
        expect(viuGloboBetaAtivo, isTrue);
        expect(viuGloboBetaInativo, isTrue);
      },
    );

    testWidgets(
      'AmbienteAppCaos isola ServicoCompartilhamentoFake e SyncService sem acesso real à rede nem MissingPluginException',
      (tester) async {
        final ambiente = await AmbienteAppCaos.inicializar();
        expect(
          ServicoCompartilhamento.instancia,
          isA<ServicoCompartilhamentoFake>(),
        );

        final motor = ambiente.criarMotor(tester: tester);
        final res = await motor.executarSessao(
          seed: 2,
          dataset: TipoDatasetCaos.normal,
          maxPassos: 0,
        );
        expect(res.teveFalha, isFalse);

        final sync = SyncService.instance;
        expect(sync, isNotNull);
        await tester.runAsync(() => sync!.syncIndex(auto: false));
        expect(sync!.syncStatus.value, equals(SyncStatus.offline));

        await ambiente.limpar();
        expect(
          ServicoCompartilhamento.instancia,
          isNot(isA<ServicoCompartilhamentoFake>()),
        );
      },
    );
  });
}
