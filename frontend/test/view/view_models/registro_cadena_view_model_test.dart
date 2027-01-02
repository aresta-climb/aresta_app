// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pbenum.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/view/view_models/registro_cadena_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/canal_avaliacao_loja_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RepositorioCadernetaLocal repositorio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repositorio = RepositorioCadernetaLocal(preferencias: prefs);
    await repositorio.inicializar();
  });

  group('RegistroCadenaViewModel', () {
    test('inicializa com valores padrão seguros', () {
      final vm = RegistroCadenaViewModel(
        escaladaUid: 'via-001',
        nomeEscalada: 'Fenda da Ilusão',
        repositorio: repositorio,
      );

      expect(vm.escaladaUid, 'via-001');
      expect(vm.nomeEscalada, 'Fenda da Ilusão');
      expect(vm.tipoEscalada, TipoEscalada.guiado);
      expect(vm.tipoAscensao, TipoAscensao.trabalhado);
      expect(vm.tentativas, 1);
      expect(vm.podeDecrementarTentativas, isFalse);
      expect(vm.notasPrivadas, isEmpty);
      expect(vm.contadorNotasTexto, '0/200');
      expect(vm.atingiuLimiteNotas, isFalse);
      expect(vm.dataAscensaoFormatada, isNotEmpty);
    });

    test('respeita valores iniciais customizados fornecidos no construtor e trunca notas iniciais acima do limite', () {
      RepositorioCadernetaLocal.instancia = repositorio;
      final data = DateTime(2026, 5, 20);
      final vm = RegistroCadenaViewModel(
        escaladaUid: 'boulder-002',
        nomeEscalada: 'Dinamite Pura',
        tipoEscaladaPadrao: TipoEscalada.boulder,
        tipoAscensaoPadrao: TipoAscensao.flash,
        tentativasIniciais: 3,
        dataAscensaoInicial: data,
        notasIniciais: 'Passada de calcanhar',
        grauSugerido: 4,
      );

      expect(vm.tipoEscalada, TipoEscalada.boulder);
      expect(vm.tipoAscensao, TipoAscensao.flash);
      expect(vm.tentativas, 3);
      expect(vm.podeDecrementarTentativas, isTrue);
      expect(vm.dataAscensao, equals(data));
      expect(vm.dataAscensaoFormatada, '20/05/2026');
      expect(vm.notasPrivadas, 'Passada de calcanhar');
      expect(vm.grauSugerido, 4);
      expect(vm.repositorio, same(repositorio));

      final vmNotasLongas = RegistroCadenaViewModel(
        escaladaUid: 'boulder-003',
        nomeEscalada: 'Bloco Longo',
        tentativasIniciais: 0,
        notasIniciais: 'X' * 250,
      );
      expect(vmNotasLongas.tentativas, 1);
      expect(vmNotasLongas.notasPrivadas.length, 200);
    });

    test('incrementa e decrementa tentativas notificando ouvintes', () {
      final vm = RegistroCadenaViewModel(
        escaladaUid: 'via-001',
        nomeEscalada: 'Via Teste',
        repositorio: repositorio,
      );

      int notificacoes = 0;
      vm.addListener(() => notificacoes++);

      vm.incrementarTentativas();
      expect(vm.tentativas, 2);
      expect(vm.podeDecrementarTentativas, isTrue);
      expect(notificacoes, 1);

      vm.decrementarTentativas();
      expect(vm.tentativas, 1);
      expect(vm.podeDecrementarTentativas, isFalse);
      expect(notificacoes, 2);

      // Não deve decrementar abaixo de 1 nem disparar notificação desnecessária
      vm.decrementarTentativas();
      expect(vm.tentativas, 1);
      expect(notificacoes, 2);
    });

    test('atualiza estilo esportivo e modalidade', () {
      final vm = RegistroCadenaViewModel(
        escaladaUid: 'via-001',
        nomeEscalada: 'Via Teste',
        repositorio: repositorio,
      );

      int notificacoes = 0;
      vm.addListener(() => notificacoes++);

      vm.definirTipoAscensao(TipoAscensao.aVista);
      expect(vm.tipoAscensao, TipoAscensao.aVista);
      expect(notificacoes, 1);

      // Reatribuir mesmo valor não notifica
      vm.definirTipoAscensao(TipoAscensao.aVista);
      expect(notificacoes, 1);

      vm.definirTipoEscalada(TipoEscalada.topRope);
      expect(vm.tipoEscalada, TipoEscalada.topRope);
      expect(notificacoes, 2);
    });

    test('atualiza data da ascensão e formatação', () {
      final vm = RegistroCadenaViewModel(
        escaladaUid: 'via-001',
        nomeEscalada: 'Via Teste',
        repositorio: repositorio,
      );

      vm.definirDataAscensao(DateTime(2026, 12, 5));
      expect(vm.dataAscensaoFormatada, '05/12/2026');
    });

    test('atualiza notas privadas truncando a 200 caracteres', () {
      final vm = RegistroCadenaViewModel(
        escaladaUid: 'via-001',
        nomeEscalada: 'Via Teste',
        repositorio: repositorio,
      );

      vm.definirNotasPrivadas('Crux no 2º grampo');
      expect(vm.notasPrivadas, 'Crux no 2º grampo');
      expect(vm.contadorNotasTexto, '17/200');
      expect(vm.atingiuLimiteNotas, isFalse);

      final textoLongo = 'A' * 250;
      vm.definirNotasPrivadas(textoLongo);
      expect(vm.notasPrivadas.length, 200);
      expect(vm.contadorNotasTexto, '200/200');
      expect(vm.atingiuLimiteNotas, isTrue);
    });

    test('salvar persiste a ascensão no repositório com dados consistentes', () async {
      final vm = RegistroCadenaViewModel(
        escaladaUid: 'via-salvar-123',
        nomeEscalada: 'Via de Fenda',
        tipoEscaladaPadrao: TipoEscalada.guiado,
        tipoAscensaoPadrao: TipoAscensao.flash,
        tentativasIniciais: 1,
        notasIniciais: 'Excelente linha',
        repositorio: repositorio,
      );

      final cadena = await vm.salvar();

      expect(cadena.escaladaUid, 'via-salvar-123');
      expect(cadena.tipoAscensao, TipoAscensao.flash);
      expect(cadena.tipoEscalada, TipoEscalada.guiado);
      expect(cadena.notasPrivadas, 'Excelente linha');
      expect(cadena.tentativas, 1);
      expect(cadena.isCadena, isTrue);

      final salvas = repositorio.obterCadenasPorEscalada('via-salvar-123');
      expect(salvas.length, 1);
      expect(salvas.first.id, cadena.id);
    });

    test(
      'paraEdicao carrega dados da cadena existente e atualiza mantendo id e criadoEm',
      () async {
        final original = Cadena(
          id: 'id-original-fixo',
          escaladaUid: 'via-edicao-01',
          dataAscensao: DateTime(2026, 6, 10),
          tipoAscensao: TipoAscensao.tentativa,
          tipoEscalada: TipoEscalada.guiado,
          tentativas: 2,
          grauSugerido: 10,
          notasPrivadas: 'Nota antiga',
          criadoEm: DateTime(2026, 6, 10, 12, 0),
        );
        await repositorio.salvarCadena(original);

        final vm = RegistroCadenaViewModel.paraEdicao(
          cadena: original,
          nomeEscalada: 'Via da Evolução',
          repositorio: repositorio,
        );

        expect(vm.editando, isTrue);
        expect(vm.tituloModal, 'Editar Ascensão');
        expect(vm.rotuloBotaoSalvar, 'Salvar Alterações');
        expect(vm.escaladaUid, 'via-edicao-01');
        expect(vm.nomeEscalada, 'Via da Evolução');
        expect(vm.tipoAscensao, TipoAscensao.tentativa);
        expect(vm.tentativas, 2);
        expect(vm.notasPrivadas, 'Nota antiga');

        vm.definirTipoAscensao(TipoAscensao.trabalhado);
        vm.incrementarTentativas();
        vm.definirNotasPrivadas('Encadenada na 3ª pega!');

        final atualizada = await vm.salvar();

        expect(atualizada.id, 'id-original-fixo');
        expect(atualizada.criadoEm, DateTime(2026, 6, 10, 12, 0));
        expect(atualizada.tipoAscensao, TipoAscensao.trabalhado);
        expect(atualizada.tentativas, 3);
        expect(atualizada.notasPrivadas, 'Encadenada na 3ª pega!');

        final salvas = repositorio.obterCadenasPorEscalada('via-edicao-01');
        expect(salvas.length, 1);
        expect(salvas.first.id, 'id-original-fixo');
        expect(salvas.first.tipoAscensao, TipoAscensao.trabalhado);
      },
    );

    test(
      'gerencia delta de grau (-2..+2), comentário público e envia contribuição quando autenticado',
      () async {
        final comunidade = await criarInteracoesViaRealTeste(
          repositorioCaderneta: repositorio,
        );
        final interacoes = comunidade.repositorio;
        await repositorio.salvarPerfil(
          PerfilEscalador(
            autorIdPublico: 'c3Lk9P1x4Vw8Mn',
            autorNomePublico: 'Mariana Silva',
            userId: 'uuid-mariana',
            accessToken: 'jwt-mariana',
          ),
        );

        final vm = RegistroCadenaViewModel(
          picoId: 'serra_do_cipo',
          escaladaUid: 'x8siJek3FiG3aB',
          nomeEscalada: 'Via Deslize',
          grauSugerido: GrauVia_GrauVia.BR_7A.value,
          codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
          deltaGrauInicial: -1,
          exibirContribuicaoPublica: true,
          repositorio: repositorio,
          repositorioInteracoes: interacoes,
        );

        expect(vm.deltaGrau, -1);
        expect(vm.grauSugerido, GrauVia_GrauVia.BR_6SUP.value);
        expect(vm.opcoesDeltaGrau, hasLength(5));
        expect(
          vm.opcoesDeltaGrau.firstWhere((o) => o.delta == -1).selecionado,
          isTrue,
        );
        expect(
          vm.opcoesDeltaGrau.firstWhere((o) => o.delta == 1).rotulo,
          '+1 (7b)',
        );
        expect(vm.estaAutenticadoParaComunidade, isTrue);
        expect(vm.rotuloBotaoSalvar, 'Salvar Cadena & Contribuir');
        expect(vm.contadorComentarioPublicoTexto, '0/280');
        expect(vm.atingiuLimiteComentarioPublico, isFalse);

        vm.definirDeltaGrau(1);
        expect(vm.deltaGrau, 1);
        expect(vm.grauSugerido, GrauVia_GrauVia.BR_7B.value);
        // Reatribuir mesmo delta ou fora de [-2..2] limita com segurança
        vm.definirDeltaGrau(1);
        vm.definirDeltaGrau(9);
        expect(vm.deltaGrau, 2);
        vm.definirDeltaGrau(-9);
        expect(vm.deltaGrau, -2);
        vm.definirDeltaGrau(1);

        vm.definirComentarioPublico('Z' * 310);
        expect(vm.comentarioPublico.length, 280);
        expect(vm.atingiuLimiteComentarioPublico, isTrue);
        expect(vm.contadorComentarioPublicoTexto, '280/280');

        vm.definirComentarioPublico('Chapeleta 3 longa, levar fita.');
        vm.definirTipoAscensao(TipoAscensao.flash);

        final salva = await vm.salvar();
        expect(salva.grauSugerido, GrauVia_GrauVia.BR_7B.value);

        final dadosVia = interacoes.obterDadosEscalada('x8siJek3FiG3aB');
        expect(dadosVia.consensoGrau.grauSugerido, '7b');
        expect(dadosVia.comentarios, hasLength(1));
        expect(dadosVia.comentarios.single.texto, 'Chapeleta 3 longa, levar fita.');
        expect(
          comunidade.clienteRemoto.itensInseridos.any(
            (i) => i.picoId == 'serra_do_cipo',
          ),
          isTrue,
        );

        // Falha rápido (StateError) se tentar publicar contribuição comunitária sem picoId
        final vmSemPico = RegistroCadenaViewModel(
          escaladaUid: 'x8siJek3FiG3aB',
          nomeEscalada: 'Via Sem Pico',
          exibirContribuicaoPublica: true,
          repositorio: repositorio,
          repositorioInteracoes: interacoes,
        );
        await expectLater(vmSemPico.salvar, throwsStateError);
        vmSemPico.dispose();
      },
    );

    test(
      'bloqueia voto de grau quando estilo é Tentativa, permitindo apenas nota privada e beta opcional',
      () async {
        final comunidade = await criarInteracoesViaRealTeste(
          repositorioCaderneta: repositorio,
        );
        final interacoesFake = comunidade.repositorio;
        await repositorio.salvarPerfil(
          PerfilEscalador(
            autorIdPublico: 'c3Lk9P1x4Vw8Mn',
            autorNomePublico: 'Mariana Silva',
            userId: 'uuid-mariana',
            accessToken: 'jwt-mariana',
          ),
        );

        final vm = RegistroCadenaViewModel(
          picoId: 'serra_do_cipo',
          escaladaUid: 'viaTentativa01',
          nomeEscalada: 'Projeto Duro',
          codigoGrauOficial: GrauVia_GrauVia.BR_8A.value,
          deltaGrauInicial: 1,
          exibirContribuicaoPublica: true,
          repositorio: repositorio,
          repositorioInteracoes: interacoesFake,
        );

        expect(vm.permiteVotarGrau, isTrue);
        expect(vm.grauSugerido, GrauVia_GrauVia.BR_8B.value);

        // Ao alternar para Tentativa, desabilita voto de grau, zera grauSugerido e ajusta rótulo do botão sem contribuição pública vazia
        vm.definirTipoAscensao(TipoAscensao.tentativa);
        expect(vm.permiteVotarGrau, isFalse);
        expect(vm.deltaGrau, 0);
        expect(vm.grauSugerido, isNull);
        expect(vm.rotuloBotaoSalvar, 'Salvar na Caderneta');

        // Ignora tentativas de alterar deltaGrau enquanto for Tentativa
        vm.definirDeltaGrau(2);
        expect(vm.deltaGrau, 0);
        expect(vm.grauSugerido, isNull);

        // Salvar Tentativa sem comentário público não registra voto nem comentário comunitário
        final tentativaSemBeta = await vm.salvar();
        expect(tentativaSemBeta.grauSugerido, isNull);
        expect(
          interacoesFake.obterDadosEscalada('viaTentativa01').consensoGrau.totalVotos,
          0,
        );
        expect(
          interacoesFake.obterDadosEscalada('viaTentativa01').comentarios,
          isEmpty,
        );

        // Salvar Tentativa COM comentário público registra apenas o beta textual, sem voto de grau
        final vmComBeta = RegistroCadenaViewModel(
          picoId: 'serra_do_cipo',
          escaladaUid: 'viaTentativa01',
          nomeEscalada: 'Projeto Duro',
          tipoAscensaoPadrao: TipoAscensao.tentativa,
          codigoGrauOficial: GrauVia_GrauVia.BR_8A.value,
          exibirContribuicaoPublica: true,
          repositorio: repositorio,
          repositorioInteracoes: interacoesFake,
        );
        expect(vmComBeta.permiteVotarGrau, isFalse);
        expect(vmComBeta.grauSugerido, isNull);
        expect(vmComBeta.rotuloBotaoSalvar, 'Salvar na Caderneta');
        vmComBeta.definirComentarioPublico('   ');
        expect(vmComBeta.rotuloBotaoSalvar, 'Salvar na Caderneta');
        vmComBeta.definirComentarioPublico('Crux úmido hoje.');
        expect(vmComBeta.rotuloBotaoSalvar, 'Salvar Cadena & Contribuir');
        await vmComBeta.salvar();

        final dados = interacoesFake.obterDadosEscalada('viaTentativa01');
        expect(dados.consensoGrau.totalVotos, 0);
        expect(dados.comentarios.single.texto, 'Crux úmido hoje.');

        // Ao voltar de Tentativa para Trabalhado, restaura capacidade de votar e grau oficial base
        vmComBeta.definirComentarioPublico('');
        vmComBeta.definirTipoAscensao(TipoAscensao.trabalhado);
        expect(vmComBeta.permiteVotarGrau, isTrue);
        expect(vmComBeta.grauSugerido, GrauVia_GrauVia.BR_8A.value);
        expect(vmComBeta.rotuloBotaoSalvar, 'Salvar Cadena & Contribuir');
      },
    );

    test(
      'desloca graus de boulder na escala V e respeita fronteiras mínima e máxima sem estourar índice',
      () {
        final vmBoulder = RegistroCadenaViewModel(
          escaladaUid: 'boulderV0Uid01',
          nomeEscalada: 'Saída Baixa',
          tipoEscaladaPadrao: TipoEscalada.boulder,
          ehBoulder: true,
          codigoGrauOficial: GrauBoulder_GrauBoulder.V0.value,
          exibirContribuicaoPublica: true,
          repositorio: repositorio,
        );

        expect(vmBoulder.grauSugerido, GrauBoulder_GrauBoulder.V0.value);
        expect(
          vmBoulder.opcoesDeltaGrau.firstWhere((o) => o.delta == 0).rotulo,
          'Justo (v0)',
        );
        expect(
          vmBoulder.opcoesDeltaGrau.firstWhere((o) => o.delta == 2).rotulo,
          '+2 (v2)',
        );

        // Delta negativo no menor grau da escala mantém o piso V_B / limite inferior válido
        vmBoulder.definirDeltaGrau(-2);
        expect(vmBoulder.grauSugerido, isNotNull);

        vmBoulder.definirDeltaGrau(2);
        expect(vmBoulder.grauSugerido, GrauBoulder_GrauBoulder.V2.value);
      },
    );

    test(
      'incrementa contagem de avaliação apenas para nova cadena concluída (ignora tentativa e edição) e dispara gatilho cadena',
      () async {
        var dia = DateTime(2026, 12, 10, 9, 0);
        final armazenamento = ArmazenamentoAvaliacaoLoja(
          relogioLocal: () => dia,
        );
        final canalFake = CanalAvaliacaoLojaFake();
        final rc = criarRemoteConfigRealTeste().servico;
        final orq = OrquestradorAvaliacaoLoja(
          armazenamento: armazenamento,
          remoteConfig: rc,
          telemetria: TelemetriaServiceFake(),
          canal: canalFake,
          verificarOnline: () async => true,
          obterVersaoApp: () async => '0.8.0',
          relogioLocal: () => dia,
          relogioUtc: () => dia.toUtc(),
          ehIosOverride: false,
          emAmbienteTesteOverride: false,
        );
        await orq.registrarDiaUsoApp();
        dia = DateTime(2026, 12, 11, 10, 0);
        await orq.registrarDiaUsoApp();

        // 1. Tentativa nova NÃO incrementa cadenas
        final vmTentativa = RegistroCadenaViewModel(
          escaladaUid: 'via-t1',
          nomeEscalada: 'Via Tentativa',
          tipoAscensaoPadrao: TipoAscensao.tentativa,
          repositorio: repositorio,
          orquestradorAvaliacao: orq,
        );
        await vmTentativa.salvar();
        expect((await armazenamento.carregarEstado()).totalCadenas, 0);

        // 2. 1ª nova cadena incrementa para 1
        final vmCadena1 = RegistroCadenaViewModel(
          escaladaUid: 'via-c1',
          nomeEscalada: 'Via Cadena 1',
          tipoAscensaoPadrao: TipoAscensao.trabalhado,
          repositorio: repositorio,
          orquestradorAvaliacao: orq,
        );
        final salva1 = await vmCadena1.salvar();
        expect((await armazenamento.carregarEstado()).totalCadenas, 1);

        // 3. Edição da cadena existente NÃO incrementa
        final vmEdicao = RegistroCadenaViewModel.paraEdicao(
          cadena: salva1,
          nomeEscalada: 'Via Cadena 1',
          repositorio: repositorio,
          orquestradorAvaliacao: orq,
        );
        await vmEdicao.salvar();
        expect((await armazenamento.carregarEstado()).totalCadenas, 1);

        // 4. 2ª nova cadena incrementa para 2 e libera disparo pelo gatilho cadena
        final vmCadena2 = RegistroCadenaViewModel(
          escaladaUid: 'via-c2',
          nomeEscalada: 'Via Cadena 2',
          tipoAscensaoPadrao: TipoAscensao.flash,
          repositorio: repositorio,
          orquestradorAvaliacao: orq,
        );
        await vmCadena2.salvar();
        expect((await armazenamento.carregarEstado()).totalCadenas, 2);
        expect(await vmCadena2.avaliarConviteLojaPosNovaCadena(), isTrue);
        expect(canalFake.chamadasSolicitar, 1);
      },
    );
  });
}
