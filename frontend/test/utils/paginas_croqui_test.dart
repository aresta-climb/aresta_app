// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/utils/paginas_croqui.dart';

void main() {
  group('resolverUrlGoogleMapsPico', () {
    test('prioriza urlGoogleMaps quando preenchida mesmo com coordenadas válidas', () {
      final pico = Pico()
        ..urlGoogleMaps = '  https://maps.app.goo.gl/exemplo123  '
        ..localizacao = (Coordenada()
          ..latitude = -198960870
          ..longitude = -436547850);

      expect(
        resolverUrlGoogleMapsPico(pico),
        equals('https://maps.app.goo.gl/exemplo123'),
      );
    });

    test('constrói URL universal com coordenadas E7 quando urlGoogleMaps está vazia', () {
      final pico = Pico()
        ..localizacao = (Coordenada()
          ..latitude = -198960870
          ..longitude = -436547850);

      expect(
        resolverUrlGoogleMapsPico(pico),
        equals('https://www.google.com/maps/search/?api=1&query=-19.896087,-43.654785'),
      );
    });

    test('retorna null quando não há URL nem coordenadas válidas', () {
      expect(resolverUrlGoogleMapsPico(Pico()), isNull);

      final picoZerado = Pico()
        ..localizacao = (Coordenada()
          ..latitude = 0
          ..longitude = 0);
      expect(resolverUrlGoogleMapsPico(picoZerado), isNull);

      final picoEspacos = Pico()..urlGoogleMaps = '   ';
      expect(resolverUrlGoogleMapsPico(picoEspacos), isNull);
    });
  });

  group('Leitura declarativa de Croqui.paginas', () {
    test('retorna listas vazias e capa ausente quando Croqui.paginas não está definido', () {
      final croqui = Croqui();

      expect(temCapaCroqui(croqui), isFalse);
      expect(obterPaginasRegras(croqui), isEmpty);
      expect(obterPaginasExplorar(croqui), isEmpty);
      expect(obterPaginasComunidade(croqui), isEmpty);
      expect(listarTodasPaginasTexto(croqui), isEmpty);
      expect(temConteudoRegras(croqui), isFalse);
    });

    test('identifica capa apenas quando possui conteúdo não vazio', () {
      final croquiCapaEspacos = Croqui()
        ..paginas = (PaginasCroqui()
          ..capa = (ArquivoMarkdown()..conteudo = '   \n\t  '));
      expect(temCapaCroqui(croquiCapaEspacos), isFalse);

      final croquiComCapa = Croqui()
        ..paginas = (PaginasCroqui()
          ..capa = (ArquivoMarkdown()..conteudo = '# Bem-vindo'));
      expect(temCapaCroqui(croquiComCapa), isTrue);
    });

    test('preserva a ordem declarada no Protobuf para regras, explorar e comunidade', () {
      final r1 = PaginaTexto(uid: 'r1', titulo: 'Regra 1');
      final r2 = PaginaTexto(uid: 'r2', titulo: 'Regra 2');
      final e1 = PaginaTexto(uid: 'e1', titulo: 'Como chegar');
      final e2 = PaginaTexto(uid: 'e2', titulo: 'História');
      final c1 = PaginaTexto(uid: 'c1', titulo: 'Créditos');
      final c2 = PaginaTexto(uid: 'c2', titulo: 'Parceiros');

      final croqui = Croqui()
        ..paginas = (PaginasCroqui()
          ..regras.addAll([r1, r2])
          ..explorar.addAll([e1, e2])
          ..comunidade.addAll([c1, c2]));

      expect(obterPaginasRegras(croqui), equals([r1, r2]));
      expect(obterPaginasExplorar(croqui), equals([e1, e2]));
      expect(obterPaginasComunidade(croqui), equals([c1, c2]));
      expect(
        listarTodasPaginasTexto(croqui).toList(),
        equals([r1, r2, e1, e2, c1, c2]),
      );
      expect(temConteudoRegras(croqui), isTrue);
    });
  });

  group('Predicados de visibilidade de seções do Hub do Pico', () {
    test('temConteudoExplorarLocal considera capa, páginas explorar, descrição do pico e Google Maps', () {
      final croquiVazio = Croqui();
      final picoVazio = Pico();
      expect(temConteudoExplorarLocal(croquiVazio, picoVazio), isFalse);

      final croquiComCapa = Croqui()
        ..paginas = (PaginasCroqui()
          ..capa = (ArquivoMarkdown()..conteudo = 'Capa'));
      expect(temConteudoExplorarLocal(croquiComCapa, picoVazio), isTrue);

      final croquiComPagina = Croqui()
        ..paginas = (PaginasCroqui()
          ..explorar.add(PaginaTexto(titulo: 'Acesso')));
      expect(temConteudoExplorarLocal(croquiComPagina, picoVazio), isTrue);

      final picoComDescricao = Pico()..descricao = 'Descrição geral';
      expect(temConteudoExplorarLocal(croquiVazio, picoComDescricao), isTrue);

      final picoComMaps = Pico()..urlGoogleMaps = 'https://maps.app.goo.gl/xyz';
      expect(temConteudoExplorarLocal(croquiVazio, picoComMaps), isTrue);

      final picoComCoord = Pico()
        ..localizacao = (Coordenada()
          ..latitude = -200000000
          ..longitude = -440000000);
      expect(temConteudoExplorarLocal(croquiVazio, picoComCoord), isTrue);
    });

    test('temAssociacaoLocal exige nome e URL preenchidos', () {
      expect(temAssociacaoLocal(Pico()), isFalse);
      expect(temAssociacaoLocal(Pico()..nomeAssociacao = 'AMEC'), isFalse);
      expect(
        temAssociacaoLocal(Pico()..urlFiliacaoAssociacao = 'https://amec.org.br'),
        isFalse,
      );
      expect(
        temAssociacaoLocal(
          Pico()
            ..nomeAssociacao = 'AMEC'
            ..urlFiliacaoAssociacao = 'https://amec.org.br',
        ),
        isTrue,
      );
    });

    test('temConteudoComunidade considera páginas de comunidade e associação local', () {
      final croquiVazio = Croqui();
      final picoVazio = Pico();
      expect(temConteudoComunidade(croquiVazio, picoVazio), isFalse);

      final croquiComPagina = Croqui()
        ..paginas = (PaginasCroqui()
          ..comunidade.add(PaginaTexto(titulo: 'Créditos')));
      expect(temConteudoComunidade(croquiComPagina, picoVazio), isTrue);

      final picoComAssociacao = Pico()
        ..nomeAssociacao = 'FEMEMG'
        ..urlFiliacaoAssociacao = 'https://fememg.org.br';
      expect(temConteudoComunidade(croquiVazio, picoComAssociacao), isTrue);
    });
  });
}
