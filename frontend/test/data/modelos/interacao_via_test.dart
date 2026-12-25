// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';

void main() {
  group('CategoriaAlertaSeguranca', () {
    test('mapeia códigos canônicos do banco de dados, emojis e rótulos em português', () {
      expect(CategoriaAlertaSeguranca.fauna.codigoBanco, 'FAUNA');
      expect(CategoriaAlertaSeguranca.fauna.emoji, '🐝');
      expect(CategoriaAlertaSeguranca.fauna.rotulo, 'Fauna');

      expect(
        CategoriaAlertaSeguranca.rochaAgarraInstavel.codigoBanco,
        'ROCHA_AGARRA_INSTAVEL',
      );
      expect(CategoriaAlertaSeguranca.rochaAgarraInstavel.emoji, '🪨');

      expect(
        CategoriaAlertaSeguranca.protecaoPrecaria.codigoBanco,
        'PROTECAO_PRECARIA',
      );
      expect(CategoriaAlertaSeguranca.protecaoPrecaria.emoji, '🔩');

      expect(
        CategoriaAlertaSeguranca.exposicaoE4Mais.codigoBanco,
        'EXPOSICAO_E4_MAIS',
      );
      expect(CategoriaAlertaSeguranca.exposicaoE4Mais.emoji, '⚠️');
      expect(CategoriaAlertaSeguranca.exposicaoE4Mais.rotulo, 'Exposição E4+');
      expect(CategoriaAlertaSeguranca.values, hasLength(4));

      for (final cat in CategoriaAlertaSeguranca.values) {
        expect(
          CategoriaAlertaSeguranca.deCodigoBanco(cat.codigoBanco),
          equals(cat),
        );
        expect(cat.descricaoCurta, isNotEmpty);
      }

      expect(
        () => CategoriaAlertaSeguranca.deCodigoBanco('VIA_MOLHADA'),
        throwsArgumentError,
      );
      expect(
        () => CategoriaAlertaSeguranca.deCodigoBanco('CODIGO_DESCONHECIDO'),
        throwsArgumentError,
      );
    });
  });

  group('AlertaSegurancaVia', () {
    test('cria alerta validando NanoID 14c, normaliza detalhe e suporta copyWith', () {
      final agora = DateTime.utc(2026, 11, 19, 12, 0);
      final alerta = AlertaSegurancaVia.criar(
        escaladaUid: 'x8siJek3FiG3aB',
        picoId: '  serra_cipo  ',
        categoria: CategoriaAlertaSeguranca.fauna,
        detalhe: '  Enxame próximo à terceira chapeleta  ',
        autorNomePublico: 'Mariana Silva',
        criadoEm: agora,
      );

      expect(alerta.uid.length, 14);
      expect(alerta.escaladaUid, 'x8siJek3FiG3aB');
      expect(alerta.picoId, 'serra_cipo');
      expect(alerta.categoria, CategoriaAlertaSeguranca.fauna);
      expect(alerta.detalhe, 'Enxame próximo à terceira chapeleta');
      expect(alerta.autorNomePublico, 'Mariana Silva');
      expect(alerta.criadoEm, agora);
      expect(alerta.confirmacoesAtivas, 1);

      final confirmado = alerta.copyWith(
        picoId: 'pedra_do_bau',
        confirmacoesAtivas: 3,
        detalhe: 'Atualizado',
      );
      expect(confirmado.uid, alerta.uid);
      expect(confirmado.picoId, 'pedra_do_bau');
      expect(confirmado.confirmacoesAtivas, 3);
      expect(confirmado.detalhe, 'Atualizado');

      final apenasDetalhe = confirmado.copyWith(detalhe: 'Novo detalhe');
      expect(apenasDetalhe.confirmacoesAtivas, 3);
      expect(apenasDetalhe.detalhe, 'Novo detalhe');

      final semDetalhe = AlertaSegurancaVia.criar(
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.exposicaoE4Mais,
        detalhe: '   ',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        confirmadoresUids: {'  confirmadorExtra1  ', ''},
      );
      expect(semDetalhe.detalhe, isNull);
      expect(semDetalhe.autorNomePublico, '');
      expect(semDetalhe.autorIdPublico, 'c3Lk9P1x4Vw8Mn');
      expect(semDetalhe.foiCriadoPor('c3Lk9P1x4Vw8Mn'), isTrue);
      expect(semDetalhe.foiCriadoPor('outroAutor0001'), isFalse);
      expect(semDetalhe.jaConfirmadoPor('c3Lk9P1x4Vw8Mn'), isTrue);
      expect(semDetalhe.jaConfirmadoPor(null), isFalse);

      expect(
        semDetalhe.resolverEstadoParaUsuario(
          estaAutenticado: false,
          autorIdPublicoUsuario: 'outroAutor0001',
        ),
        EstadoInteracaoAlertaUsuario.requerAutenticacao,
      );
      expect(
        semDetalhe.resolverEstadoParaUsuario(
          estaAutenticado: true,
          autorIdPublicoUsuario: 'c3Lk9P1x4Vw8Mn',
        ),
        EstadoInteracaoAlertaUsuario.criadoPorMim,
      );
      expect(
        semDetalhe.resolverEstadoParaUsuario(
          estaAutenticado: true,
          autorIdPublicoUsuario: 'outroAutor0001',
        ),
        EstadoInteracaoAlertaUsuario.podeConfirmar,
      );
      final comOutroConfirmador = semDetalhe.copyWith(
        confirmacoesAtivas: 2,
        confirmadoresUids: {'c3Lk9P1x4Vw8Mn', 'outroAutor0001'},
      );
      expect(
        comOutroConfirmador.resolverEstadoParaUsuario(
          estaAutenticado: true,
          autorIdPublicoUsuario: 'outroAutor0001',
        ),
        EstadoInteracaoAlertaUsuario.jaConfirmadoPorMim,
      );

      final contribuidoCriado = AlertaContribuidoCaderneta(
        alerta: comOutroConfirmador,
        papel: PapelContribuicaoAlerta.criadoPorMim,
        ativo: true,
        ultimaInteracaoEm: agora,
      );
      expect(contribuidoCriado.papel.rotuloSelo, 'CRIADO POR VOCÊ');
      expect(
        PapelContribuicaoAlerta.confirmadoPorMim.rotuloSelo,
        'CONFIRMADO (+1)',
      );
    });

    test('rejeita detalhe de alerta acima de 100 caracteres', () {
      expect(
        () => AlertaSegurancaVia.criar(
          escaladaUid: 'x8siJek3FiG3aB',
          categoria: CategoriaAlertaSeguranca.rochaAgarraInstavel,
          detalhe: 'a' * 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('ConsensoGrauVia', () {
    test('calcula resumo percentual dominante para deltas positivos, negativos e grau justo', () {
      const consensoMaisDificil = ConsensoGrauVia(
        grauSugerido: '7b',
        totalVotos: 20,
        distribuicaoDeltas: {-1: 1, 0: 4, 1: 15},
      );
      expect(consensoMaisDificil.possuiVotos, isTrue);
      expect(consensoMaisDificil.resumoTendencia, '75% sugerem +1');

      const consensoMaisFacil = ConsensoGrauVia(
        grauSugerido: '6ºsup',
        totalVotos: 10,
        distribuicaoDeltas: {-1: 6, 0: 4},
      );
      expect(consensoMaisFacil.resumoTendencia, '60% sugerem -1');

      const consensoJusto = ConsensoGrauVia(
        grauSugerido: '7a',
        totalVotos: 8,
        distribuicaoDeltas: {0: 6, 1: 2},
      );
      expect(consensoJusto.resumoTendencia, '75% confirmam o grau');

      const semVotos = ConsensoGrauVia.vazio();
      expect(semVotos.possuiVotos, isFalse);
      expect(semVotos.resumoTendencia, isNull);
    });
  });

  group('ComentarioComunidadeVia e DadosComunidadeVia', () {
    test('armazena metadados públicos imutáveis e agrega estado comunitário da via', () {
      final data = DateTime.utc(2026, 11, 18, 9, 30);
      final comentario = ComentarioComunidadeVia(
        uid: 'm8Kq2L1x9Y7zWq',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Carlos Lagartixa',
        autorAvatarUrl: '  https://cdn.aresta.cc/avatars/carlos.webp  ',
        criadoEm: data,
        estiloAscensao: TipoAscensao.flash,
        texto: 'Costura 4 fica tranquila se clipar da orelha à esquerda.',
      );

      expect(comentario.rotuloEstilo, 'FLASH ★');
      expect(comentario.autorAvatarUrl, 'https://cdn.aresta.cc/avatars/carlos.webp');

      final comentarioTrabalhado = ComentarioComunidadeVia(
        uid: 'n9Lr3M2y8Z6xVp',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Ana',
        criadoEm: data,
        estiloAscensao: TipoAscensao.trabalhado,
        texto: 'Crux técnico de pé.',
      );
      expect(comentarioTrabalhado.rotuloEstilo, 'TRABALHADO');

      final comentarioSemEstilo = ComentarioComunidadeVia(
        uid: 'p1Ms4N3z7A5wUo',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Pedro',
        criadoEm: data,
        texto: ' Boa sombra à tarde. ',
      );
      expect(comentarioSemEstilo.rotuloEstilo, isNull);
      expect(comentarioSemEstilo.texto, 'Boa sombra à tarde.');

      expect(
        () => ComentarioComunidadeVia(
          uid: 'p1Ms4N3z7A5wUo',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Pedro',
          criadoEm: data,
          texto: '   ',
        ),
        throwsArgumentError,
      );

      const vazio = DadosComunidadeVia.vazio();
      expect(vazio.alertasAtivos, isEmpty);
      expect(vazio.comentarios, isEmpty);
      expect(vazio.consensoGrau.possuiVotos, isFalse);

      final preenchido = vazio.copyWith(comentarios: [comentario]);
      expect(preenchido.comentarios, hasLength(1));
      expect(preenchido.consensoGrau.possuiVotos, isFalse);

      expect(comentario.foiCriadoPor('c3Lk9P1x4Vw8Mn'), isTrue);
      expect(comentario.foiCriadoPor('outroAutor0001'), isFalse);
      expect(comentario.foiCriadoPor(null), isFalse);
      expect(comentario.copyWith().texto, comentario.texto);
      final comentarioEditado = comentario.copyWith(
        texto: '  Costura 4 tranquila pela esquerda.  ',
      );
      expect(comentarioEditado.uid, comentario.uid);
      expect(comentarioEditado.texto, 'Costura 4 tranquila pela esquerda.');
      expect(() => comentario.copyWith(texto: '   '), throwsArgumentError);

      expect(
        () => vazio.comComentarioEditado(
          comentarioUid: 'inexistente',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Novo',
        ),
        throwsStateError,
      );
      expect(
        () => vazio.semComentarioDoAutor(
          comentarioUid: 'inexistente',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
        throwsStateError,
      );

      final aFauna = AlertaSegurancaVia.criar(
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.fauna,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
      );
      final aRocha = AlertaSegurancaVia.criar(
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.rochaAgarraInstavel,
        autorIdPublico: 'outroAutor0001',
      );
      final comDoisAlertas = DadosComunidadeVia(alertasAtivos: [aFauna, aRocha]);
      expect(
        () => comDoisAlertas.comAlertaEditado(
          alertaUid: 'inexistente',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novaCategoria: CategoriaAlertaSeguranca.fauna,
        ),
        throwsStateError,
      );
      expect(
        () => comDoisAlertas.comAlertaEditado(
          alertaUid: aFauna.uid,
          autorIdPublico: 'outroAutor0001',
          novaCategoria: CategoriaAlertaSeguranca.fauna,
        ),
        throwsStateError,
      );
      expect(
        () => comDoisAlertas.comAlertaEditado(
          alertaUid: aFauna.uid,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novaCategoria: CategoriaAlertaSeguranca.rochaAgarraInstavel,
        ),
        throwsStateError,
      );
      expect(
        () => comDoisAlertas.semAlertaDoAutor(
          alertaUid: 'inexistente',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
        throwsStateError,
      );
      expect(
        () => comDoisAlertas.semAlertaDoAutor(
          alertaUid: aFauna.uid,
          autorIdPublico: 'outroAutor0001',
        ),
        throwsStateError,
      );

      final alertaParaLimpar = AlertaSegurancaVia.criar(
        escaladaUid: 'x8siJek3FiG3aB',
        categoria: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Detalhe antigo',
      );
      final alertaEditado = alertaParaLimpar.copyWith(
        categoria: CategoriaAlertaSeguranca.protecaoPrecaria,
        limparDetalhe: true,
      );
      expect(alertaEditado.categoria, CategoriaAlertaSeguranca.protecaoPrecaria);
      expect(alertaEditado.detalhe, isNull);
      expect(
        () => alertaParaLimpar.copyWith(detalhe: 'z' * 101),
        throwsArgumentError,
      );

      final (comAlerta, alertaReportado, jaContribuira) =
          const DadosComunidadeVia.vazio().comAlertaReportado(
            escaladaUid: 'x8siJek3FiG3aB',
            picoId: 'serra_cipo',
            categoria: CategoriaAlertaSeguranca.fauna,
            autorIdPublico: 'c3Lk9P1x4Vw8Mn',
            autorNomePublico: 'Mariana',
            detalhe: 'Vespas',
          );
      expect(jaContribuira, isFalse);
      expect(alertaReportado.picoId, 'serra_cipo');
      expect(comAlerta.alertasAtivos.single.picoId, 'serra_cipo');

      expect(ConsensoGrauVia.minimoVotosParaExibicao, 3);
      expect(const ConsensoGrauVia.vazio().possuiConsensoMinimo, isFalse);
      expect(
        const ConsensoGrauVia(
          grauSugerido: '7a',
          totalVotos: 2,
          distribuicaoDeltas: {0: 2},
        ).possuiConsensoMinimo,
        isFalse,
      );
      expect(
        const ConsensoGrauVia(
          grauSugerido: '7a',
          totalVotos: 3,
          distribuicaoDeltas: {0: 3},
        ).possuiConsensoMinimo,
        isTrue,
      );
    });
  });
}
