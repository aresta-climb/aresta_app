// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pbenum.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/item_fila_interacao.dart';
import 'package:frontend/data/modelos/mutacao_fila_interacao.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/comunidade/armazenamento_fila_interacoes.dart';
import 'package:frontend/services/comunidade/cliente_interacoes_comunidade_supabase.dart';
import 'package:frontend/services/comunidade/despachante_fila_interacoes.dart';
import 'package:frontend/services/comunidade/sincronizador_leitura_interacoes.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/backend_auth_http_fake.dart';
import '../../fakes/cliente_interacoes_comunidade_supabase_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/leitor_comunidade_dinamica_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const picoPadrao = 'serra_do_cipo';
  const uidVia = 'v1a2b3c4d5e6f7';
  const uidVia2 = 'w2b3c4d5e6f7g8';
  const uidAutor = 'a1b2c3d4e5f6g7';
  const uidTerceiro = 'b2c3d4e5f6g7h8';
  const uidOutroConfirmador = 'c3d4e5f6g7h8i9';

  Future<
    ({
      RepositorioCadernetaLocal repoCad,
      ServicoAutenticacaoLocal auth,
      BackendAuthHttpFake backend,
      ArmazenamentoFilaInteracoes armazenamento,
      DespachanteFilaInteracoes despachante,
      SincronizadorLeituraInteracoes sincronizador,
      LeitorComunidadeDinamicaFake leitorFake,
      ClienteInteracoesComunidadeFake clienteFake,
    })
  >
  criarCenario({
    PerfilEscalador? perfil,
    DateTime Function()? relogio,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repoCad = RepositorioCadernetaLocal(preferencias: prefs);
    await repoCad.inicializar();
    if (perfil != null) {
      await repoCad.salvarPerfil(perfil);
    }
    final authBundle = await criarAutenticacaoRealTeste(repositorio: repoCad);
    final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
    final despachante = DespachanteFilaInteracoes(
      repositorioCaderneta: repoCad,
      servicoAutenticacao: authBundle.servico,
      armazenamentoFila: armazenamento,
      relogio: relogio,
    );
    final sincronizador = SincronizadorLeituraInteracoes(
      armazenamentoFila: armazenamento,
      despachante: despachante,
      repositorioCaderneta: repoCad,
      servicoAutenticacao: authBundle.servico,
    );
    return (
      repoCad: repoCad,
      auth: authBundle.servico,
      backend: authBundle.backend,
      armazenamento: armazenamento,
      despachante: despachante,
      sincronizador: sincronizador,
      leitorFake: LeitorComunidadeDinamicaFake(),
      clienteFake: ClienteInteracoesComunidadeFake(),
    );
  }

  test(
    'sincronizarMeusAlertasContribuidos aborta sem rede quando desautenticado ou em carência de exclusão',
    () async {
      final c = await criarCenario();
      c.clienteFake.erroSimulado = StateError('Não deveria chamar rede');

      expect(
        await c.sincronizador.sincronizarMeusAlertasContribuidos(
          cliente: c.clienteFake,
          leitorComunidade: c.leitorFake,
        ),
        isFalse,
      );

      await c.repoCad.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          userId: 'uuid-ana',
          accessToken: 'jwt-ana',
          exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
        ),
      );
      expect(
        await c.sincronizador.sincronizarMeusAlertasContribuidos(
          cliente: c.clienteFake,
          leitorComunidade: c.leitorFake,
        ),
        isFalse,
      );
    },
  );

  test(
    'sincronizarMeusAlertasContribuidos prepara sessão, renova 401 e hidrata alerta de terceiro confirmado (+1) via LeitorComunidadeDinamica preservando todos confirmadoresUids',
    () async {
      final c = await criarCenario(
        perfil: PerfilEscalador(
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          userId: 'uuid-ana',
          refreshToken: 'refresh-ana',
        ),
      );

      // Falha ao preparar token inicial retorna false
      c.backend.erroAoRenovarToken = const SocketException('Sem sinal');
      expect(
        await c.sincronizador.sincronizarMeusAlertasContribuidos(
          cliente: c.clienteFake,
          leitorComunidade: c.leitorFake,
        ),
        isFalse,
      );
      c.backend.erroAoRenovarToken = null;

      // PostgREST sob RLS retorna apenas a confirmação da própria Ana em um alerta criado por terceiro (uidTerceiro),
      // além de um alerta próprio e um segundo alerta de terceiro já encerrado presente apenas no cache anterior.
      c.clienteFake.autorAutenticadoRls = uidAutor;
      c.clienteFake.semearItens([
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia2,
          alertaAlvoUid: 'alertaProprio3',
          categoriaAlerta: CategoriaAlertaSeguranca.protecaoPrecaria,
          detalhe: 'Parada oxidada',
          criadoEm: DateTime.utc(2026, 12, 24, 9, 45),
        ),
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: uidTerceiro,
          autorNomePublico: 'Pedro',
          escaladaUid: uidVia,
          alertaAlvoUid: 'alertaPedro001',
          categoriaAlerta: CategoriaAlertaSeguranca.fauna,
          detalhe: 'Vespas no crux',
          criadoEm: DateTime.utc(2026, 12, 24, 8, 0),
        ),
        ItemFilaInteracao.confirmacaoAlerta(
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          alertaAlvoUid: 'alertaPedro001',
          alertaAtivo: true,
          criadoEm: DateTime.utc(2026, 12, 24, 9, 0),
        ),
        ItemFilaInteracao.confirmacaoAlerta(
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia2,
          alertaAlvoUid: 'alertaResolv02',
          alertaAtivo: true,
          criadoEm: DateTime.utc(2026, 12, 24, 8, 30),
        ),
        ItemFilaInteracao.confirmacaoAlerta(
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia2,
          alertaAlvoUid: 'alertaResolv02',
          alertaAtivo: false,
          criadoEm: DateTime.utc(2026, 12, 24, 9, 30),
        ),
      ]);

      // Cache local prévio preserva metadados do alerta já encerrado (ausente no ComunidadePico)
      await c.armazenamento.adicionarEventoAlerta(
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: uidTerceiro,
          autorNomePublico: 'Pedro',
          escaladaUid: uidVia2,
          alertaAlvoUid: 'alertaResolv02',
          categoriaAlerta: CategoriaAlertaSeguranca.rochaAgarraInstavel,
          detalhe: 'Agarra removida',
          criadoEm: DateTime.utc(2026, 12, 24, 7, 0),
        ),
      );

      // Pacote comunitário na borda tem o alerta ativo de Pedro com 3 confirmadores (Pedro, Ana e terceiro)
      c.leitorFake.definirComunidadePico(
        picoPadrao,
        ComunidadePico(
          picoId: picoPadrao,
          geradoEm: '2026-12-24T10:00:00Z',
          escaladas: [
            ComunidadeEscalada(
              escaladaUid: uidVia,
              alertasAtivos: [
                AlertaAtivoComunidade(
                  uid: 'alertaPedro001',
                  categoria: CategoriaAlertaComunidade_Enum.FAUNA,
                  detalhe: 'Vespas no crux',
                  autorIdPublico: uidTerceiro,
                  autorNomePublico: 'Pedro',
                  criadoEm: '2026-12-24T08:00:00Z',
                  confirmadoresUids: [
                    uidTerceiro,
                    uidAutor,
                    uidOutroConfirmador,
                  ],
                ),
              ],
            ),
          ],
        ),
        notificar: false,
      );

      // Primeira leitura falha com 401 -> renova JWT automaticamente e sucede
      c.clienteFake.filaErrosLeitura.add(
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 401,
          message: 'JWT expirado',
        ),
      );

      expect(
        await c.sincronizador.sincronizarMeusAlertasContribuidos(
          cliente: c.clienteFake,
          leitorComunidade: c.leitorFake,
        ),
        isTrue,
      );

      final alertasAna = consolidarAlertasContribuidosPeloAutor(
        [
          for (final lista in c.armazenamento.eventosAlertasPorVia.values)
            ...lista,
        ],
        autorIdPublico: uidAutor,
      );
      expect(alertasAna, hasLength(3));
      final ativo = alertasAna.firstWhere((a) => a.alerta.uid == 'alertaPedro001');
      expect(ativo.ativo, isTrue);
      expect(ativo.papel, PapelContribuicaoAlerta.confirmadoPorMim);
      expect(ativo.alerta.picoId, picoPadrao);
      expect(ativo.alerta.categoria, CategoriaAlertaSeguranca.fauna);
      expect(ativo.alerta.detalhe, 'Vespas no crux');
      expect(ativo.alerta.autorNomePublico, 'Pedro');
      expect(ativo.alerta.confirmacoesAtivas, 3);
      expect(
        ativo.alerta.confirmadoresUids,
        containsAll([uidTerceiro, uidAutor, uidOutroConfirmador]),
      );

      final resolvido = alertasAna.firstWhere(
        (a) => a.alerta.uid == 'alertaResolv02',
      );
      expect(resolvido.ativo, isFalse);

      // Erro no leitor de borda não derruba sincronização dos alertas do autor
      c.leitorFake.erroSimulado = const SocketException('Sem borda');
      expect(
        await c.sincronizador.sincronizarMeusAlertasContribuidos(
          cliente: c.clienteFake,
          leitorComunidade: c.leitorFake,
        ),
        isTrue,
      );
      c.leitorFake.erroSimulado = null;

      // Erro 401 seguido de reconciliação descobrindo carência retorna false sem retentar
      c.clienteFake.filaErrosLeitura.add(
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 401,
          message: '401',
        ),
      );
      c.backend.exclusaoAgendadaEm = DateTime.utc(2026, 12, 31, 4, 15);
      expect(
        await c.sincronizador.sincronizarMeusAlertasContribuidos(
          cliente: c.clienteFake,
          leitorComunidade: c.leitorFake,
        ),
        isFalse,
      );

      // Erro de rede no PostgREST retorna false
      await c.repoCad.salvarPerfil(
        c.repoCad.obterPerfil().copyWith(limparExclusaoAgendadaEm: true),
      );
      c.backend.exclusaoAgendadaEm = null;
      c.clienteFake.erroSimulado = const SocketException('Sem sinal');
      expect(
        await c.sincronizador.sincronizarMeusAlertasContribuidos(
          cliente: c.clienteFake,
          leitorComunidade: c.leitorFake,
        ),
        isFalse,
      );
    },
  );

  test(
    'sincronizarEscalada projeta ComunidadePico com precedência estrutural outbox > overlayOtimista > base imune a clock skew e preserva delta_grau = 0 e confirmadoresUids',
    () async {
      var agora = DateTime.utc(2026, 12, 24, 10, 2, 0);
      final c = await criarCenario(
        perfil: PerfilEscalador(
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          userId: 'uuid-ana',
          accessToken: 'jwt-ana',
        ),
        relogio: () => agora,
      );

      // Servidor com clock adiantado (10:05:00Z > relógio do celular 10:02:00Z!)
      c.leitorFake.definirComunidadePico(
        picoPadrao,
        ComunidadePico(
          picoId: picoPadrao,
          geradoEm: '2026-12-24T10:00:00Z',
          escaladas: [
            ComunidadeEscalada(
              escaladaUid: uidVia,
              votosGrau: [
                // Voto sem delta_grau mas com grau_sugerido explícito
                VotoGrauComunidade(
                  autorIdPublico: uidTerceiro,
                  grauSugerido: GrauVia_GrauVia.BR_7B.value,
                  tipoAscensao: TipoAscensaoComunidade_Enum.A_VISTA,
                  criadoEm: '2026-12-24T10:05:00Z',
                ),
                // Voto de tentativa deve ser ignorado no consenso
                VotoGrauComunidade(
                  autorIdPublico: uidOutroConfirmador,
                  deltaGrau: 2,
                  tipoAscensao: TipoAscensaoComunidade_Enum.TENTATIVA,
                  criadoEm: '2026-12-24T10:05:00Z',
                ),
                // Voto anterior da própria Ana na base (será sobrescrito pelo overlay/outbox mesmo com relógio atrasado!)
                VotoGrauComunidade(
                  autorIdPublico: uidAutor,
                  deltaGrau: 2,
                  grauSugerido: GrauVia_GrauVia.BR_7C.value,
                  tipoAscensao: TipoAscensaoComunidade_Enum.FLASH,
                  criadoEm: '2026-12-24T10:05:00Z',
                ),
              ],
              comentarios: [
                ComentarioComunidade(
                  uid: '11111111-1111-4111-8111-111111111111',
                  autorIdPublico: uidAutor,
                  autorNomePublico: 'Ana',
                  autorAvatarUrl: 'https://cdn.aresta.cc/ana.webp',
                  tipoAscensao: TipoAscensaoComunidade_Enum.FLASH,
                  texto: 'Texto antigo na base',
                  criadoEm: '2026-12-24T10:05:00Z',
                ),
              ],
              alertasAtivos: [
                AlertaAtivoComunidade(
                  uid: 'alertaBase0001',
                  categoria: CategoriaAlertaComunidade_Enum.PROTECAO_PRECARIA,
                  detalhe: 'Chapeleta 2 solta',
                  autorIdPublico: uidTerceiro,
                  autorNomePublico: 'Pedro',
                  criadoEm: '2026-12-24T10:05:00Z',
                  confirmadoresUids: [uidTerceiro, uidOutroConfirmador],
                ),
                AlertaAtivoComunidade(
                  uid: 'alertaResol002',
                  categoria: CategoriaAlertaComunidade_Enum.EXPOSICAO_E4_MAIS,
                  autorIdPublico: uidAutor,
                  autorNomePublico: 'Ana',
                  criadoEm: '2026-12-24T10:05:00Z',
                  confirmadoresUids: [uidAutor],
                ),
              ],
            ),
          ],
        ),
        notificar: false,
      );

      // Camada 2 (overlay otimista confirmado às 10:02):
      // - Ana alterou voto para delta=0 (grau justo)
      // - Ana editou comentário base
      // - Ana resolveu alertaResol002 mesmo com relógio 10:02 < 10:05 da base!
      // - Ana reforçou alertaBase0001 (+1)
      await c.despachante.enfileirarEDespachar(c.clienteFake, [
        ItemFilaInteracao.votoGrau(
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          deltaGrau: 0,
          grauSugerido: GrauVia_GrauVia.BR_7A.value,
          tipoAscensao: TipoAscensao.trabalhado,
          criadoEm: DateTime.utc(2026, 12, 24, 10, 2),
        ),
        ItemFilaInteracao.confirmacaoAlerta(
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          alertaAlvoUid: 'alertaBase0001',
          alertaAtivo: true,
          criadoEm: DateTime.utc(2026, 12, 24, 10, 2),
        ),
        ItemFilaInteracao.confirmacaoAlerta(
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          alertaAlvoUid: 'alertaResol002',
          alertaAtivo: false,
          criadoEm: DateTime.utc(2026, 12, 24, 10, 2),
        ),
      ]);
      await c.despachante.registrarMutacao(
        c.clienteFake,
        MutacaoFilaInteracao.editarComentario(
          alvoUid: '11111111-1111-4111-8111-111111111111',
          picoId: picoPadrao,
          escaladaUid: uidVia,
          autorIdPublico: uidAutor,
          novoTexto: 'Texto editado no overlay',
        ),
      );

      // Camada 3 (outbox pendente offline às 10:01 — ainda mais antigo no relógio local, mas vence overlay!):
      c.clienteFake.erroSimulado = const SocketException('Sem sinal');
      await c.despachante.enfileirarEDespachar(c.clienteFake, [
        ItemFilaInteracao.votoGrau(
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          deltaGrau: -1,
          grauSugerido: GrauVia_GrauVia.BR_6SUP.value,
          criadoEm: DateTime.utc(2026, 12, 24, 10, 1),
        ),
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          alertaAlvoUid: 'alertaNovo0003',
          categoriaAlerta: CategoriaAlertaSeguranca.fauna,
          detalhe: 'Abelha',
          criadoEm: DateTime.utc(2026, 12, 24, 10, 1),
        ),
      ]);

      final res = await c.sincronizador.sincronizarEscalada(
        cliente: c.clienteFake,
        leitorComunidade: c.leitorFake,
        picoId: picoPadrao,
        uidVia: uidVia,
        jaPossuiEstadoEmMemoria: false,
        avataresPorAutor: const {},
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
      );

      expect(res, isNotNull);
      // Outbox (-1) venceu overlay (0) e base (+2), e voto de terceiro sem delta preservou grauSugerido
      expect(res!.votosPorAutor[uidAutor]?.deltaGrau, -1);
      expect(res.votosPorAutor[uidTerceiro]?.deltaGrau, isNull);
      expect(
        res.votosPorAutor[uidTerceiro]?.grauSugerido,
        GrauVia_GrauVia.BR_7B.value,
      );
      expect(res.votosPorAutor.containsKey(uidOutroConfirmador), isFalse);
      // Comentário refletiu a mutação do overlay
      expect(res.dados.comentarios.single.texto, 'Texto editado no overlay');
      // Alerta alertaResol002 foi removido mesmo com relógio local atrasado; alertaBase0001 tem 3 confirmadores; alertaNovo0003 apareceu
      expect(res.dados.alertasAtivos.map((a) => a.uid), containsAll(['alertaBase0001', 'alertaNovo0003']));
      expect(res.dados.alertasAtivos.any((a) => a.uid == 'alertaResol002'), isFalse);
      final alertaBase = res.dados.alertasAtivos.firstWhere((a) => a.uid == 'alertaBase0001');
      expect(alertaBase.confirmacoesAtivas, 3);
      expect(
        alertaBase.confirmadoresUids,
        containsAll([uidTerceiro, uidOutroConfirmador, uidAutor]),
      );

      // Quando o snapshot R2 avança para 10:10:00Z (>= enviadoEm 10:02), o overlay é expurgado!
      c.leitorFake.definirComunidadePico(
        picoPadrao,
        ComunidadePico(
          picoId: picoPadrao,
          geradoEm: '2026-12-24T10:10:00Z',
          escaladas: const [],
        ),
        notificar: false,
      );
      await c.sincronizador.sincronizarEscalada(
        cliente: null,
        leitorComunidade: c.leitorFake,
        picoId: picoPadrao,
        uidVia: uidVia,
        jaPossuiEstadoEmMemoria: true,
        avataresPorAutor: const {},
      );
      expect(c.despachante.itensOtimistasConfirmados, isEmpty);
      expect(c.despachante.mutacoesOtimistasConfirmadas, isEmpty);
    },
  );

  test(
    'distingue pico zerado no índice carregado (limpa dados e expurga overlay) de offline sem índice (preserva memória) e erro',
    () async {
      final t1001 = DateTime.utc(2026, 12, 24, 10, 1, 0);
      final c = await criarCenario(
        perfil: PerfilEscalador(
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          userId: 'uuid-ana',
          accessToken: 'jwt-ana',
        ),
        relogio: () => t1001,
      );

      // Envia um comentário ao overlay otimista (10:01)
      await c.despachante.enfileirarEDespachar(c.clienteFake, [
        ItemFilaInteracao.comentario(
          id: '22222222-2222-4222-8222-222222222222',
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          textoComentario: 'Beta otimista',
        ),
      ]);

      // 1. Offline sem índice (indiceAtual == null) com estado prévio em memória -> retorna null preservando overlay e memória
      final semIndiceComMemoria = await c.sincronizador.sincronizarEscalada(
        cliente: null,
        leitorComunidade: c.leitorFake,
        picoId: picoPadrao,
        uidVia: uidVia,
        jaPossuiEstadoEmMemoria: true,
        avataresPorAutor: const {},
      );
      expect(semIndiceComMemoria, isNull);
      expect(c.despachante.itensOtimistasConfirmados, hasLength(1));

      // 2. Offline sem índice e sem estado prévio -> projeta apenas overlay/outbox local
      final semIndiceSemMemoria = await c.sincronizador.sincronizarEscalada(
        cliente: null,
        leitorComunidade: c.leitorFake,
        picoId: picoPadrao,
        uidVia: uidVia,
        jaPossuiEstadoEmMemoria: false,
        avataresPorAutor: const {},
      );
      expect(semIndiceSemMemoria?.dados.comentarios, hasLength(1));
      expect(c.despachante.itensOtimistasConfirmados, hasLength(1));

      // Sem índice, sem memória e sem itens locais -> retorna null
      final viaVaziaSemIndice = await c.sincronizador.sincronizarEscalada(
        cliente: null,
        leitorComunidade: c.leitorFake,
        picoId: picoPadrao,
        uidVia: uidVia2,
        jaPossuiEstadoEmMemoria: false,
        avataresPorAutor: const {},
      );
      expect(viaVaziaSemIndice, isNull);

      // 3. Índice carregado às 10:10 omitindo COMUNIDADE do pico -> confirma pico zerado, expurga overlay e devolve estado vazio
      c.leitorFake.definirIndice(
        IndiceDinamico(geradoEm: '2026-12-24T10:10:00Z'),
        notificar: false,
      );
      final picoZerado = await c.sincronizador.sincronizarEscalada(
        cliente: null,
        leitorComunidade: c.leitorFake,
        picoId: picoPadrao,
        uidVia: uidVia,
        jaPossuiEstadoEmMemoria: true,
        avataresPorAutor: const {},
      );
      expect(picoZerado, isNotNull);
      expect(picoZerado!.dados.comentarios, isEmpty);
      expect(picoZerado.votosPorAutor, isEmpty);
      expect(c.despachante.itensOtimistasConfirmados, isEmpty);

      // 4. Erro de leitura ou categoria proto inválida -> registra erro e retorna null preservando estado
      c.leitorFake.erroSimulado = const SocketException('Sem rede');
      expect(
        await c.sincronizador.sincronizarEscalada(
          cliente: null,
          leitorComunidade: c.leitorFake,
          picoId: picoPadrao,
          uidVia: uidVia,
          jaPossuiEstadoEmMemoria: true,
          avataresPorAutor: const {},
        ),
        isNull,
      );
      c.leitorFake.erroSimulado = null;
      c.leitorFake.definirComunidadePico(
        picoPadrao,
        ComunidadePico(
          picoId: picoPadrao,
          geradoEm: '2026-12-24T10:20:00Z',
          escaladas: [
            ComunidadeEscalada(
              escaladaUid: uidVia,
              alertasAtivos: [
                AlertaAtivoComunidade(
                  uid: 'alertaInval001',
                  categoria: CategoriaAlertaComunidade_Enum.INDEFINIDO,
                  autorIdPublico: uidAutor,
                  criadoEm: '2026-12-24T10:00:00Z',
                ),
              ],
            ),
          ],
        ),
        notificar: false,
      );
      expect(
        await c.sincronizador.sincronizarEscalada(
          cliente: null,
          leitorComunidade: c.leitorFake,
          picoId: picoPadrao,
          uidVia: uidVia,
          jaPossuiEstadoEmMemoria: true,
          avataresPorAutor: const {},
        ),
        isNull,
      );
    },
  );

  test(
    'sincronizarEscaladasEmLote projeta múltiplas vias em uma única leitura de pico e aplica camadas de alerta/edição/exclusão',
    () async {
      final c = await criarCenario(
        perfil: PerfilEscalador(
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          userId: 'uuid-ana',
          accessToken: 'jwt-ana',
        ),
      );

      expect(
        await c.sincronizador.sincronizarEscaladasEmLote(
          cliente: c.clienteFake,
          leitorComunidade: c.leitorFake,
          picoId: picoPadrao,
          escaladaUids: const ['invalido'],
          metadadosPorEscalada: const {},
          escaladasComEstadoEmMemoria: const {},
          avataresPorAutor: const {},
        ),
        isNull,
      );

      c.leitorFake.definirComunidadePico(
        picoPadrao,
        ComunidadePico(
          picoId: picoPadrao,
          geradoEm: '2026-12-24T10:00:00Z',
          escaladas: [
            ComunidadeEscalada(
              escaladaUid: uidVia,
              comentarios: [
                ComentarioComunidade(
                  uid: '33333333-3333-4333-8333-333333333333',
                  autorIdPublico: uidAutor,
                  autorNomePublico: 'Ana',
                  texto: 'Vai ser excluído',
                  criadoEm: '2026-12-24T09:00:00Z',
                ),
              ],
              alertasAtivos: [
                AlertaAtivoComunidade(
                  uid: 'alertaVia10001',
                  categoria: CategoriaAlertaComunidade_Enum.FAUNA,
                  detalhe: 'Vespa',
                  autorIdPublico: uidAutor,
                  autorNomePublico: 'Ana',
                  criadoEm: '2026-12-24T09:00:00Z',
                  confirmadoresUids: [uidAutor],
                ),
                AlertaAtivoComunidade(
                  uid: 'alertaVia10002',
                  categoria:
                      CategoriaAlertaComunidade_Enum.ROCHA_AGARRA_INSTAVEL,
                  autorIdPublico: uidAutor,
                  autorNomePublico: 'Ana',
                  criadoEm: '2026-12-24T09:05:00Z',
                  confirmadoresUids: [uidAutor],
                ),
              ],
            ),
          ],
        ),
        notificar: false,
      );

      // Mutações offline pendentes sobre comentários e alertas + reforço na mesma categoria
      c.clienteFake.erroSimulado = const SocketException('Sem sinal');
      await c.despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.excluirComentario(
          alvoUid: '33333333-3333-4333-8333-333333333333',
          picoId: picoPadrao,
          escaladaUid: uidVia,
          autorIdPublico: uidAutor,
        ),
      );
      await c.despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.editarAlerta(
          alvoUid: 'alertaVia10001',
          picoId: picoPadrao,
          escaladaUid: uidVia,
          autorIdPublico: uidAutor,
          novaCategoria: CategoriaAlertaSeguranca.protecaoPrecaria,
          detalhe: 'Grampo frouxo',
        ),
      );
      await c.despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaVia10002',
          picoId: picoPadrao,
          escaladaUid: uidVia,
          autorIdPublico: uidAutor,
        ),
      );
      // Reforço por outro escalador (desautenticado -> preserva autor do item na fila)
      await c.repoCad.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: uidTerceiro,
          autorNomePublico: 'Pedro',
        ),
      );
      await c.despachante.enfileirarEDespachar(c.clienteFake, [
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: uidTerceiro,
          autorNomePublico: 'Pedro',
          escaladaUid: uidVia,
          alertaAlvoUid: 'alertaVia10001',
          categoriaAlerta: CategoriaAlertaSeguranca.fauna,
          detalhe: 'Vespas na P2',
        ),
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: uidOutroConfirmador,
          autorNomePublico: 'Bruno',
          escaladaUid: uidVia,
          alertaAlvoUid: 'alertaCatDup01',
          categoriaAlerta: CategoriaAlertaSeguranca.fauna,
        ),
      ]);

      final lote = await c.sincronizador.sincronizarEscaladasEmLote(
        cliente: c.clienteFake,
        leitorComunidade: c.leitorFake,
        picoId: picoPadrao,
        escaladaUids: const [uidVia, uidVia2],
        metadadosPorEscalada: const {
          uidVia: (codigoGrauOficial: 40, ehBoulder: false),
        },
        escaladasComEstadoEmMemoria: const {},
        avataresPorAutor: const {},
      );
      expect(lote, isNotNull);
      expect(c.leitorFake.consultas, [picoPadrao]);
      expect(lote![uidVia]!.dados.comentarios, isEmpty);
      expect(lote[uidVia]!.dados.alertasAtivos, hasLength(1));
      final alertaFinal = lote[uidVia]!.dados.alertasAtivos.single;
      expect(alertaFinal.categoria, CategoriaAlertaSeguranca.protecaoPrecaria);
      expect(alertaFinal.detalhe, 'Grampo frouxo');
      expect(alertaFinal.confirmacoesAtivas, 3);
      expect(lote[uidVia2]!.dados.alertasAtivos, isEmpty);

      // Lote offline sem índice: projeta local apenas para vias sem estado em memória; se todas têm estado, retorna null
      final leitorOffline = LeitorComunidadeDinamicaFake();
      final loteOfflineSemMemoria = await c.sincronizador.sincronizarEscaladasEmLote(
        cliente: null,
        leitorComunidade: leitorOffline,
        picoId: picoPadrao,
        escaladaUids: const [uidVia, uidVia2],
        metadadosPorEscalada: const {},
        escaladasComEstadoEmMemoria: const {},
        avataresPorAutor: const {},
      );
      expect(loteOfflineSemMemoria?.containsKey(uidVia), isTrue);
      expect(loteOfflineSemMemoria?.containsKey(uidVia2), isFalse);

      final loteOfflineComMemoria = await c.sincronizador.sincronizarEscaladasEmLote(
        cliente: null,
        leitorComunidade: leitorOffline,
        picoId: picoPadrao,
        escaladaUids: const [uidVia],
        metadadosPorEscalada: const {},
        escaladasComEstadoEmMemoria: const {uidVia},
        avataresPorAutor: const {},
      );
      expect(loteOfflineComMemoria, isNull);

      // Erro no leitor em lote retorna null
      c.leitorFake.erroSimulado = const SocketException('Sem rede no lote');
      expect(
        await c.sincronizador.sincronizarEscaladasEmLote(
          cliente: null,
          leitorComunidade: c.leitorFake,
          picoId: picoPadrao,
          escaladaUids: const [uidVia],
          metadadosPorEscalada: const {},
          escaladasComEstadoEmMemoria: const {},
          avataresPorAutor: const {},
        ),
        isNull,
      );
    },
  );

  test(
    'hidrata dados da via a partir do cache local de alertas combinando overlay e fila pendente',
    () async {
      final c = await criarCenario();
      expect(
        c.sincronizador.hidratarDadosViaAPartirCacheAlertas(
          uidVia: uidVia,
          avataresPorAutor: const {},
        ),
        isNull,
      );

      await c.armazenamento.adicionarEventoAlerta(
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          alertaAlvoUid: 'al123456789012',
          categoriaAlerta: CategoriaAlertaSeguranca.rochaAgarraInstavel,
        ),
      );
      c.clienteFake.erroSimulado = const SocketException('Sem sinal');
      await c.despachante.enfileirarEDespachar(c.clienteFake, [
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          alertaAlvoUid: 'alPend12345678',
          categoriaAlerta: CategoriaAlertaSeguranca.fauna,
        ),
      ]);
      final hidratado = c.sincronizador.hidratarDadosViaAPartirCacheAlertas(
        uidVia: uidVia,
        avataresPorAutor: const {},
      );
      expect(hidratado?.alertasAtivos, hasLength(2));
    },
  );
}
