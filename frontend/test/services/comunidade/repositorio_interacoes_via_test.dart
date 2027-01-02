// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pbenum.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/comunidade/cliente_interacoes_comunidade_supabase.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/leitor_comunidade_dinamica_fake.dart';
import '../../fakes/cliente_interacoes_comunidade_supabase_fake.dart';

/// Aguarda deterministicamente [condicao] observando [listenable], sem esperas fixas de relógio.
Future<void> _aguardarAlteracao(
  ValueListenable<int> listenable,
  bool Function() condicao,
) async {
  if (condicao()) return;
  final concluido = Completer<void>();
  void aoAlterar() {
    if (!concluido.isCompleted && condicao()) {
      concluido.complete();
    }
  }

  listenable.addListener(aoAlterar);
  try {
    await concluido.future;
  } finally {
    listenable.removeListener(aoAlterar);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const picoPadrao = 'serra_do_cipo';

  setUp(() {
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({});
    RepositorioInteracoesViaMemoria.redefinirParaTestes();
  });

  tearDown(RepositorioInteracoesViaMemoria.redefinirParaTestes);

  test(
    'instancia singleton pode ser configurada com leitor, substituída e redefinida para testes',
    () {
      final original =
          RepositorioInteracoesViaMemoria.instancia
              as RepositorioInteracoesViaMemoria;
      final leitorFake = LeitorComunidadeDinamicaFake();
      original.configurarLeitorComunidade(leitorFake);

      final custom = RepositorioInteracoesViaMemoria();
      RepositorioInteracoesViaMemoria.instancia = custom;
      expect(RepositorioInteracoesViaMemoria.instancia, same(custom));

      RepositorioInteracoesViaMemoria.redefinirParaTestes();
      expect(RepositorioInteracoesViaMemoria.instancia, isNot(same(custom)));
      expect(RepositorioInteracoesViaMemoria.instancia, isNot(same(original)));
    },
  );

  test(
    'reportarAlerta cria alerta ativo com picoId e apelido do perfil e notifica ouvintes',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      await repoCaderneta.salvarPerfil(
        PerfilEscalador.criarPadrao().copyWith(
          autorNomePublico: 'Camila Rocha',
        ),
      );

      final repo = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCaderneta,
      );
      var notificacoes = 0;
      repo.alteracoesListenable.addListener(() => notificacoes++);

      expect(
        repo.obterDadosEscalada('x8siJek3FiG3aB').alertasAtivos,
        isEmpty,
      );

      final alerta = await repo.reportarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Colmeia no crux',
      );

      expect(notificacoes, 1);
      expect(alerta.autorNomePublico, 'Camila Rocha');
      expect(alerta.picoId, picoPadrao);
      final dados = repo.obterDadosEscalada('x8siJek3FiG3aB');
      expect(dados.alertasAtivos, hasLength(1));
      expect(dados.alertasAtivos.first.uid, alerta.uid);
    },
  );

  test(
    'reportarAlerta na mesma categoria incrementa apenas para novo perfil e deduplica o mesmo autor',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'autorUm0000001',
          autorNomePublico: 'Ana',
        ),
      );
      final repo = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCaderneta,
        preferencias: prefs,
      );
      await repo.reportarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.exposicaoE4Mais,
      );
      final mesmoAutor = await repo.reportarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.exposicaoE4Mais,
        detalhe: 'Ainda escorrendo água',
      );
      expect(mesmoAutor.confirmacoesAtivas, 1);
      expect(mesmoAutor.detalhe, 'Ainda escorrendo água');

      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'autorDois00002',
          autorNomePublico: 'Bruno',
        ),
      );
      final segundoAutor = await repo.reportarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.exposicaoE4Mais,
      );
      final alertas = repo.obterDadosEscalada('x8siJek3FiG3aB').alertasAtivos;
      expect(alertas, hasLength(1));
      expect(segundoAutor.confirmacoesAtivas, 2);
      expect(segundoAutor.detalhe, 'Ainda escorrendo água');
    },
  );

  test(
    'confirmarAlerta permite no máximo 1 +1 por perfil, sincroniza Meus Alertas hidratando alerta de terceiro via borda e remove ao resolver',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'autorCriador01',
          autorNomePublico: 'Criador',
          userId: 'uuid-criador',
          accessToken: 'jwt-criador',
        ),
      );
      final clienteFake = ClienteInteracoesComunidadeFake();
      final leitorFake = LeitorComunidadeDinamicaFake();
      final repo = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCaderneta,
        clienteFila: clienteFake,
        leitorComunidade: leitorFake,
        preferencias: prefs,
        relogio: () => DateTime.utc(2026, 12, 24, 10, 2, 0),
      );
      final alerta = await repo.reportarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.protecaoPrecaria,
      );

      // Publica o alerta no snapshot da borda
      leitorFake.definirComunidadePico(
        picoPadrao,
        ComunidadePico(
          picoId: picoPadrao,
          geradoEm: '2026-12-24T10:00:00Z',
          escaladas: [
            ComunidadeEscalada(
              escaladaUid: 'x8siJek3FiG3aB',
              alertasAtivos: [
                AlertaAtivoComunidade(
                  uid: alerta.uid,
                  categoria: CategoriaAlertaComunidade_Enum.PROTECAO_PRECARIA,
                  autorIdPublico: 'autorCriador01',
                  autorNomePublico: 'Criador',
                  criadoEm: alerta.criadoEm.toIso8601String(),
                  confirmadoresUids: ['autorCriador01'],
                ),
              ],
            ),
          ],
        ),
        notificar: false,
      );

      await repo.confirmarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        alertaUid: alerta.uid,
        aindaEstaLa: true,
      );
      expect(
        repo
            .obterDadosEscalada('x8siJek3FiG3aB')
            .alertasAtivos
            .single
            .confirmacoesAtivas,
        1,
      );

      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'autorConfirm02',
          autorNomePublico: 'Confirmador',
          userId: 'uuid-confirmador',
          accessToken: 'jwt-confirmador',
        ),
      );
      clienteFake.autorAutenticadoRls = 'autorConfirm02';
      await repo.confirmarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        alertaUid: alerta.uid,
        aindaEstaLa: true,
      );
      await repo.confirmarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        alertaUid: alerta.uid,
        aindaEstaLa: true,
      );
      expect(
        repo
            .obterDadosEscalada('x8siJek3FiG3aB')
            .alertasAtivos
            .single
            .confirmacoesAtivas,
        2,
      );

      await repo.sincronizarMeusAlertasContribuidos();
      expect(repo.obterMeusAlertasContribuidos(), hasLength(1));
      expect(
        repo.obterMeusAlertasContribuidos().single.papel,
        PapelContribuicaoAlerta.confirmadoPorMim,
      );
      clienteFake.erroSimulado = const HttpException('Falha sync caderneta');
      await repo.sincronizarMeusAlertasContribuidos();
      clienteFake.erroSimulado = null;

      final repoRehidratadoOffline = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCaderneta,
        preferencias: prefs,
      );
      await repoRehidratadoOffline.sincronizarMeusAlertasContribuidos();
      expect(
        repoRehidratadoOffline.obterMeusAlertasContribuidos(),
        hasLength(1),
      );

      await repo.confirmarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        alertaUid: 'inexistente0001',
        aindaEstaLa: true,
      );
      expect(
        repo.obterDadosEscalada('x8siJek3FiG3aB').alertasAtivos,
        hasLength(1),
      );

      await repo.confirmarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        alertaUid: alerta.uid,
        aindaEstaLa: false,
      );
      expect(repo.obterDadosEscalada('x8siJek3FiG3aB').alertasAtivos, isEmpty);
      await repo.sincronizarEscalada('x8siJek3FiG3aB', picoId: picoPadrao);
      expect(repo.obterDadosEscalada('x8siJek3FiG3aB').alertasAtivos, isEmpty);
    },
  );

  test(
    'rejeita escaladaUid vazio e picoId inválido sob filosofia Fail-Fast',
    () async {
      final repo = RepositorioInteracoesViaMemoria();
      await expectLater(
        () => repo.reportarAlerta(
          picoId: picoPadrao,
          escaladaUid: '  ',
          categoria: CategoriaAlertaSeguranca.exposicaoE4Mais,
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => repo.reportarAlerta(
          picoId: 'pico invalido!',
          escaladaUid: 'x8siJek3FiG3aB',
          categoria: CategoriaAlertaSeguranca.exposicaoE4Mais,
        ),
        throwsFormatException,
      );
      await expectLater(
        () => repo.registrarAvaliacaoAscensao(
          picoId: picoPadrao,
          escaladaUid: '  ',
          deltaGrau: 0,
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => repo.registrarAvaliacaoAscensao(
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          deltaGrau: 3,
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => repo.editarComentario(
          picoId: picoPadrao,
          escaladaUid: ' ',
          comentarioUid: 'id',
          novoTexto: 'ok',
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => repo.excluirComentario(
          picoId: picoPadrao,
          escaladaUid: ' ',
          comentarioUid: 'id',
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => repo.editarAlerta(
          picoId: picoPadrao,
          escaladaUid: ' ',
          alertaUid: 'id',
          novaCategoria: CategoriaAlertaSeguranca.fauna,
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => repo.excluirAlerta(
          picoId: picoPadrao,
          escaladaUid: ' ',
          alertaUid: 'id',
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'edita e exclui comentários e alertas próprios online, offline e na reabertura a frio da Caderneta',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          fotoUrl: 'https://cdn.aresta.cc/avatars/mariana.webp',
          userId: 'uuid-mariana',
          accessToken: 'jwt-mariana',
        ),
      );
      final clienteFake = ClienteInteracoesComunidadeFake();
      final repo = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCaderneta,
        clienteFila: clienteFake,
        preferencias: prefs,
      );

      await repo.registrarAvaliacaoAscensao(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 0,
        comentarioPublico: 'Texto original',
      );
      final comentarioUid =
          repo.obterDadosEscalada('x8siJek3FiG3aB').comentarios.single.uid;

      await repo.editarComentario(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        comentarioUid: comentarioUid,
        novoTexto: 'Texto atualizado pela autora',
      );
      expect(
        repo.obterDadosEscalada('x8siJek3FiG3aB').comentarios.single.texto,
        'Texto atualizado pela autora',
      );
      expect(
        clienteFake.itensInseridos
            .firstWhere((i) => i.id == comentarioUid)
            .textoComentario,
        'Texto atualizado pela autora',
      );

      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'd4Ml0Q2y5Wx9No',
          autorNomePublico: 'Pedro',
          userId: 'uuid-pedro',
          accessToken: 'jwt-pedro',
        ),
      );
      await expectLater(
        () => repo.editarComentario(
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          comentarioUid: comentarioUid,
          novoTexto: 'Invasão',
        ),
        throwsStateError,
      );
      await expectLater(
        () => repo.excluirComentario(
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          comentarioUid: comentarioUid,
        ),
        throwsStateError,
      );

      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          fotoUrl: 'https://cdn.aresta.cc/avatars/mariana.webp',
          userId: 'uuid-mariana',
          accessToken: 'jwt-mariana',
        ),
      );
      await repo.excluirComentario(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        comentarioUid: comentarioUid,
      );
      expect(repo.obterDadosEscalada('x8siJek3FiG3aB').comentarios, isEmpty);
      expect(
        clienteFake.itensInseridos.any((i) => i.id == comentarioUid),
        isFalse,
      );

      final alerta = await repo.reportarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'z9tjKfl4GjH4bC',
        categoria: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Vespas no diedro',
      );
      final repoFrio = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCaderneta,
        clienteFila: clienteFake,
        preferencias: prefs,
      );
      final alertaEditado = await repoFrio.editarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'z9tjKfl4GjH4bC',
        alertaUid: alerta.uid,
        novaCategoria: CategoriaAlertaSeguranca.protecaoPrecaria,
        detalhe: 'Grampo 4 solto',
      );
      expect(
        alertaEditado.categoria,
        CategoriaAlertaSeguranca.protecaoPrecaria,
      );
      expect(
        repoFrio.obterMeusAlertasContribuidos().single.alerta.detalhe,
        'Grampo 4 solto',
      );

      final repoFrioExclusao = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCaderneta,
        clienteFila: clienteFake,
        preferencias: prefs,
      );
      await repoFrioExclusao.excluirAlerta(
        picoId: picoPadrao,
        escaladaUid: 'z9tjKfl4GjH4bC',
        alertaUid: alerta.uid,
      );
      expect(repoFrioExclusao.obterMeusAlertasContribuidos(), isEmpty);
      expect(
        clienteFake.itensInseridos.any((i) => i.alertaAlvoUid == alerta.uid),
        isFalse,
      );
    },
  );

  test(
    'integra SyncDinamicoService real (HttpServer loopback + Isolate.run) com RepositorioInteracoesViaMemoria, re-projeta reativamente e limpa quando pico zera no índice',
    () async {
      final dirDocs = await Directory.systemTemp.createTemp('aresta_repo_docs_');
      final dirTemp = await Directory.systemTemp.createTemp('aresta_repo_tmp_');
      addTearDown(() async {
        if (await dirDocs.exists()) await dirDocs.delete(recursive: true);
        if (await dirTemp.exists()) await dirTemp.delete(recursive: true);
      });

      var comunidadeBytes = ComunidadePico(
        picoId: picoPadrao,
        geradoEm: '2026-12-24T10:00:00Z',
        escaladas: [
          ComunidadeEscalada(
            escaladaUid: 'x8siJek3FiG3aB',
            votosGrau: [
              VotoGrauComunidade(
                autorIdPublico: 'd4Ml0Q2y5Wx9No',
                deltaGrau: 1,
                grauSugerido: GrauVia_GrauVia.BR_7B.value,
                criadoEm: '2026-12-24T09:50:00Z',
              ),
            ],
            alertasAtivos: [
              AlertaAtivoComunidade(
                uid: 'alertaPedro001',
                categoria: CategoriaAlertaComunidade_Enum.EXPOSICAO_E4_MAIS,
                detalhe: 'Trecho exposto',
                autorIdPublico: 'd4Ml0Q2y5Wx9No',
                autorNomePublico: 'Pedro',
                criadoEm: '2026-12-24T09:50:00Z',
                confirmadoresUids: ['d4Ml0Q2y5Wx9No'],
              ),
            ],
          ),
        ],
      ).writeToBuffer();
      var incluirComunidadeNoIndice = true;
      var geradoEmIndice = '2026-12-24T10:00:00Z';

      final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(servidor.close);
      servidor.listen((req) {
        if (req.uri.path == '/v1/indice.binarypb') {
          final sha = sha256.convert(comunidadeBytes).toString();
          final indice = IndiceDinamico(
            geradoEm: geradoEmIndice,
            resumosPicos: [
              ResumoDinamicoPico(
                picoId: picoPadrao,
                atualizadoEm: geradoEmIndice,
                alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
                arquivos: incluirComunidadeNoIndice
                    ? [
                        ArtefatoDinamicoPico(
                          tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
                          caminhoRelativo:
                              'v1/picos/$picoPadrao/comunidade.binarypb',
                          checksumSha256: sha,
                        ),
                      ]
                    : const [],
              ),
            ],
          );
          req.response
            ..statusCode = 200
            ..add(indice.writeToBuffer())
            ..close();
        } else if (req.uri.path == '/v1/picos/$picoPadrao/comunidade.binarypb') {
          req.response
            ..statusCode = 200
            ..add(comunidadeBytes)
            ..close();
        } else {
          req.response
            ..statusCode = 404
            ..close();
        }
      });

      final prefs = await SharedPreferences.getInstance();
      final repoCad = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCad.inicializar();
      await repoCad.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana Silva',
          fotoUrl: 'https://cdn.aresta.cc/avatars/mariana.webp',
          userId: 'uuid-auth-mariana',
          accessToken: 'jwt-mariana',
        ),
      );

      final syncDinamico = SyncDinamicoService(
        uriBase: Uri.parse('http://127.0.0.1:${servidor.port}'),
        obterDiretorioDocumentos: () async => dirDocs,
        obterDiretorioTemporario: () async => dirTemp,
      );
      await syncDinamico.inicializar();
      await syncDinamico.sincronizar(forcar: true);

      final clienteFake = ClienteInteracoesComunidadeFake();
      final repo = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCad,
        clienteFila: clienteFake,
        leitorComunidade: syncDinamico,
        preferencias: prefs,
        relogio: () => DateTime.utc(2026, 12, 24, 10, 2, 0),
      );

      // 1. Leitura pública 100% via SyncDinamicoService real (Isolate.run + HttpServer)
      await repo.sincronizarEscalada(
        'x8siJek3FiG3aB',
        picoId: picoPadrao,
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
      );
      expect(
        repo.obterDadosEscalada('x8siJek3FiG3aB').consensoGrau.grauSugerido,
        '7b',
      );
      expect(
        repo.obterDadosEscalada('x8siJek3FiG3aB').consensoGrau.totalVotos,
        1,
      );

      // 2. Sem sinal na falésia: voto + comentário + alertas vão para fila offline em disco
      clienteFake.erroSimulado = const SocketException('Sem rede na falésia');
      await repo.registrarAvaliacaoAscensao(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 1,
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        estiloAscensao: TipoAscensao.flash,
        comentarioPublico: 'Chapeleta 3 longa, levar costura extensível.',
      );
      await repo.reportarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Enxame na base',
      );
      await repo.confirmarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        alertaUid: 'alertaPedro001',
        aindaEstaLa: true,
      );

      final dadosOffline = repo.obterDadosEscalada('x8siJek3FiG3aB');
      expect(dadosOffline.consensoGrau.totalVotos, 2);
      expect(dadosOffline.comentarios, hasLength(1));
      expect(dadosOffline.comentarios.single.rotuloEstilo, 'FLASH ★');
      expect(
        dadosOffline.comentarios.single.autorAvatarUrl,
        'https://cdn.aresta.cc/avatars/mariana.webp',
      );
      expect(
        dadosOffline.alertasAtivos
            .firstWhere((a) => a.uid == 'alertaPedro001')
            .confirmacoesAtivas,
        2,
      );
      expect(clienteFake.itensInseridos, isEmpty);

      // 3. Reabertura a frio drena fila para o Supabase e mantém overlay otimista até R2 atualizar
      clienteFake.erroSimulado = null;
      final repoReaberto = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCad,
        clienteFila: clienteFake,
        leitorComunidade: syncDinamico,
        preferencias: prefs,
        relogio: () => DateTime.utc(2026, 12, 24, 10, 2, 0),
      );
      await repoReaberto.sincronizarEscalada(
        'x8siJek3FiG3aB',
        picoId: picoPadrao,
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
      );
      expect(clienteFake.itensInseridos, hasLength(4));
      expect(
        repoReaberto.obterDadosEscalada('x8siJek3FiG3aB').comentarios,
        hasLength(1),
      );

      // 4. Novo snapshot do R2 (10:10) atualiza consenso -> re-projeção reativa preserva codigoGrauOficial!
      comunidadeBytes = ComunidadePico(
        picoId: picoPadrao,
        geradoEm: '2026-12-24T10:10:00Z',
        escaladas: [
          ComunidadeEscalada(
            escaladaUid: 'x8siJek3FiG3aB',
            votosGrau: [
              VotoGrauComunidade(
                autorIdPublico: 'd4Ml0Q2y5Wx9No',
                deltaGrau: 0,
                criadoEm: '2026-12-24T10:09:00Z',
              ),
            ],
          ),
        ],
      ).writeToBuffer();
      geradoEmIndice = '2026-12-24T10:10:00Z';
      await syncDinamico.sincronizar(forcar: true);
      await _aguardarAlteracao(
        repoReaberto.alteracoesListenable,
        () =>
            repoReaberto
                    .obterDadosEscalada('x8siJek3FiG3aB')
                    .consensoGrau
                    .grauSugerido ==
                '7a' &&
            repoReaberto
                    .obterDadosEscalada('x8siJek3FiG3aB')
                    .consensoGrau
                    .totalVotos ==
                1,
      );
      expect(
        repoReaberto
            .obterDadosEscalada('x8siJek3FiG3aB')
            .consensoGrau
            .grauSugerido,
        '7a',
      );
      expect(
        repoReaberto
            .obterDadosEscalada('x8siJek3FiG3aB')
            .consensoGrau
            .totalVotos,
        1,
      );

      // 5. Índice omite COMUNIDADE (10:20) -> re-projeção reativa limpa dados e votos antigos!
      incluirComunidadeNoIndice = false;
      geradoEmIndice = '2026-12-24T10:20:00Z';
      await syncDinamico.sincronizar(forcar: true);
      await _aguardarAlteracao(
        repoReaberto.alteracoesListenable,
        () =>
            repoReaberto
                    .obterDadosEscalada('x8siJek3FiG3aB')
                    .consensoGrau
                    .totalVotos ==
                0 &&
            repoReaberto.obterDadosEscalada('x8siJek3FiG3aB').alertasAtivos.isEmpty,
      );
      expect(
        repoReaberto
            .obterDadosEscalada('x8siJek3FiG3aB')
            .consensoGrau
            .totalVotos,
        0,
      );
      expect(
        repoReaberto.obterDadosEscalada('x8siJek3FiG3aB').alertasAtivos,
        isEmpty,
      );

      // UID rascunho não-NanoID ignora rede sem erro
      await repoReaberto.sincronizarEscalada(
        'rascunho_local',
        picoId: picoPadrao,
      );
    },
  );

  test(
    'garante votação confiável (renovação 401, reconciliação RLS 403, deduplicação e sincronização em lote via borda)',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana Silva',
          userId: 'uuid-mariana',
          refreshToken: 'refresh-mariana',
        ),
      );

      final auth = await criarAutenticacaoRealTeste(
        repositorio: repoCaderneta,
      );
      final clienteFake = ClienteInteracoesComunidadeFake();
      final leitorFake = LeitorComunidadeDinamicaFake();
      final repo = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCaderneta,
        servicoAutenticacao: auth.servico,
        clienteFila: clienteFake,
        leitorComunidade: leitorFake,
        preferencias: prefs,
      );

      auth.backend.erroAoRenovarToken = const SocketException(
        'Sem rede inicial',
      );
      clienteFake.filaErrosInsercao.add(
        const SocketException('Sem rede inicial'),
      );
      await repo.registrarAvaliacaoAscensao(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 1,
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
      );
      expect(
        repo.obterDadosEscalada('x8siJek3FiG3aB').consensoGrau.grauSugerido,
        '7b',
      );
      expect(
        repo.obterDadosEscalada('x8siJek3FiG3aB').consensoGrau.totalVotos,
        1,
      );

      auth.backend.erroAoRenovarToken = null;
      await repo.registrarAvaliacaoAscensao(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 0,
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
      );
      expect(
        repo.obterDadosEscalada('x8siJek3FiG3aB').consensoGrau.grauSugerido,
        '7a',
      );
      expect(clienteFake.itensInseridos, hasLength(1));
      expect(clienteFake.ultimoAccessTokenInsercao, 'jwt_renovado_1');

      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 401,
          message: 'JWT expired',
        ),
      );
      await repo.registrarAvaliacaoAscensao(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: -1,
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
      );
      expect(auth.backend.totalRenovacoesToken, 2);
      expect(clienteFake.ultimoAccessTokenInsercao, 'jwt_renovado_2');
      expect(clienteFake.itensInseridos.last.deltaGrau, -1);

      auth.backend.autorIdPublicoRemoto = 'z9Yx8Wv7Ut6Sr5';
      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 403,
          message: 'new row violates row-level security policy',
        ),
      );
      await repo.registrarAvaliacaoAscensao(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 2,
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
      );
      expect(clienteFake.itensInseridos.last.autorIdPublico, 'z9Yx8Wv7Ut6Sr5');
      expect(clienteFake.itensInseridos.last.deltaGrau, 2);

      clienteFake.filaErrosInsercao.addAll([
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 401,
          message: 'JWT expired',
        ),
        const SocketException('Queda durante retentativa'),
      ]);
      await repo.registrarAvaliacaoAscensao(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 1,
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
      );
      expect(repo.usuarioEstaAutenticado, isTrue);
      expect(repo.obterDeltaVotoUsuario('x8siJek3FiG3aB'), 1);
      expect(repo.obterDeltaVotoUsuario('outraViaNaoVotada'), isNull);

      await repo.registrarAvaliacaoAscensao(
        picoId: picoPadrao,
        escaladaUid: 'outraViaNaoVotada',
        deltaGrau: 1,
        estiloAscensao: TipoAscensao.tentativa,
      );
      expect(
        repo.obterDadosEscalada('outraViaNaoVotada').consensoGrau.totalVotos,
        0,
      );
      await repo.registrarAvaliacaoAscensao(
        picoId: picoPadrao,
        escaladaUid: 'outraViaNaoVotada',
        estiloAscensao: TipoAscensao.tentativa,
        comentarioPublico: 'Beta de tentativa sem voto',
      );
      expect(
        repo.obterDadosEscalada('outraViaNaoVotada').comentarios.single.texto,
        'Beta de tentativa sem voto',
      );

      // Lote lê ComunidadePico e carrega alertas para outro usuário no mapa interativo
      leitorFake.definirComunidadePico(
        picoPadrao,
        ComunidadePico(
          picoId: picoPadrao,
          geradoEm: '2026-12-24T10:00:00Z',
          escaladas: [
            ComunidadeEscalada(
              escaladaUid: 'y9tjKfl4GjH4bC',
              alertasAtivos: [
                AlertaAtivoComunidade(
                  uid: 'alertaBloco001',
                  categoria:
                      CategoriaAlertaComunidade_Enum.ROCHA_AGARRA_INSTAVEL,
                  detalhe: 'Bloco solto na saída',
                  autorIdPublico: 'z9Yx8Wv7Ut6Sr5',
                  autorNomePublico: 'Mariana Silva',
                  criadoEm: '2026-12-24T09:55:00Z',
                  confirmadoresUids: ['z9Yx8Wv7Ut6Sr5'],
                ),
              ],
            ),
          ],
        ),
        notificar: false,
      );

      await repo.sincronizarEscaladasEmLote(['   '], picoId: picoPadrao);
      await repo.sincronizarEscaladasEmLote(
        ['x8siJek3FiG3aB', 'y9tjKfl4GjH4bC', 'rascunho_invalido'],
        picoId: picoPadrao,
      );
      expect(
        repo.obterDadosEscalada('y9tjKfl4GjH4bC').alertasAtivos.single.detalhe,
        'Bloco solto na saída',
      );
    },
  );

  test(
    'sincronizarEscalada ignora votos remotos de tentativa na hidratação local e respeita quórum mínimo de 3 autores distintos',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'a1Tentativa999',
          autorNomePublico: 'Autor Tentativa',
          userId: 'uuid-tentativa',
          accessToken: 'jwt-tentativa',
        ),
      );

      final leitorFake = LeitorComunidadeDinamicaFake();
      leitorFake.definirComunidadePico(
        picoPadrao,
        ComunidadePico(
          picoId: picoPadrao,
          geradoEm: '2026-12-24T10:00:00Z',
          escaladas: [
            ComunidadeEscalada(
              escaladaUid: 'v3QuorumCadena',
              votosGrau: [
                VotoGrauComunidade(
                  autorIdPublico: 'a1Tentativa999',
                  deltaGrau: 2,
                  grauSugerido: GrauVia_GrauVia.BR_8A.value,
                  tipoAscensao: TipoAscensaoComunidade_Enum.TENTATIVA,
                  criadoEm: '2026-12-24T09:50:00Z',
                ),
              ],
            ),
          ],
        ),
        notificar: false,
      );

      final repo = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCaderneta,
        clienteFila: ClienteInteracoesComunidadeFake(),
        leitorComunidade: leitorFake,
        preferencias: prefs,
      );
      await repo.sincronizarEscalada(
        'v3QuorumCadena',
        picoId: picoPadrao,
        codigoGrauOficial: GrauVia_GrauVia.BR_7B.value,
      );

      expect(
        repo.obterDadosEscalada('v3QuorumCadena').consensoGrau.totalVotos,
        0,
      );
      expect(
        repo
            .obterDadosEscalada('v3QuorumCadena')
            .consensoGrau
            .possuiConsensoMinimo,
        isFalse,
      );
      expect(repo.obterDeltaVotoUsuario('v3QuorumCadena'), isNull);

      final autores = [
        ('b2CadenaAutor1', 'Escalador 1', 1),
        ('c3CadenaAutor2', 'Escalador 2', 1),
        ('d4CadenaAutor3', 'Escalador 3', 0),
      ];
      for (var idx = 0; idx < autores.length; idx++) {
        final (autorId, nome, delta) = autores[idx];
        await repoCaderneta.salvarPerfil(
          PerfilEscalador(
            autorIdPublico: autorId,
            autorNomePublico: nome,
            userId: 'uuid-$idx',
            accessToken: 'jwt-$idx',
          ),
        );
        await repo.registrarAvaliacaoAscensao(
          picoId: picoPadrao,
          escaladaUid: 'v3QuorumCadena',
          deltaGrau: delta,
          codigoGrauOficial: GrauVia_GrauVia.BR_7B.value,
          estiloAscensao: TipoAscensao.trabalhado,
        );
        final consenso = repo.obterDadosEscalada('v3QuorumCadena').consensoGrau;
        expect(consenso.totalVotos, idx + 1);
        expect(consenso.possuiConsensoMinimo, (idx + 1) >= 3);
      }

      final consensoFinal =
          repo.obterDadosEscalada('v3QuorumCadena').consensoGrau;
      expect(consensoFinal.totalVotos, 3);
      expect(consensoFinal.possuiConsensoMinimo, isTrue);
      expect(consensoFinal.grauSugerido, '7c');
    },
  );

  test(
    'limparDadosContaLocal zera caches em memória, metadados consultados, outbox, overlay, alertas persistidos e notifica ouvintes',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          userId: 'uuid-limpar-interacoes',
          accessToken: 'jwt-limpar',
        ),
      );
      final clienteOffline = ClienteInteracoesComunidadeFake()
        ..erroSimulado = const SocketException('Sem sinal');
      final leitorFake = LeitorComunidadeDinamicaFake();
      final repo = RepositorioInteracoesViaMemoria(
        repositorioCaderneta: repoCaderneta,
        clienteFila: clienteOffline,
        leitorComunidade: leitorFake,
        preferencias: prefs,
      );

      await repo.sincronizarEscalada(
        'x8siJek3FiG3aB',
        picoId: picoPadrao,
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
      );
      await repo.registrarAvaliacaoAscensao(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 1,
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        comentarioPublico: 'Beta pendente',
      );
      await repo.reportarAlerta(
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.fauna,
      );

      var notificacoes = 0;
      repo.alteracoesListenable.addListener(() => notificacoes++);

      await repo.limparDadosContaLocal();

      expect(notificacoes, 1);
      expect(repo.obterDadosEscalada('x8siJek3FiG3aB').comentarios, isEmpty);
      expect(repo.obterDadosEscalada('x8siJek3FiG3aB').alertasAtivos, isEmpty);
      expect(repo.obterDeltaVotoUsuario('x8siJek3FiG3aB'), isNull);
      expect(repo.obterMeusAlertasContribuidos(), isEmpty);
      expect(
        prefs.getString(RepositorioInteracoesViaMemoria.chaveFilaPendente),
        isNull,
      );

      // Notificação subsequente do leitor após limpeza não re-projeta vias descartadas
      leitorFake.consultas.clear();
      leitorFake.definirIndice(
        IndiceDinamico(geradoEm: '2026-12-24T11:00:00Z'),
      );
      await pumpEventQueue();
      expect(leitorFake.consultas, isEmpty);
    },
  );
}
