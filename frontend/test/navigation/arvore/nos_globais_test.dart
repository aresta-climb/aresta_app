// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/navigation/arvore/nos_globais.dart';

void main() {
  group('Nós Globais de Navegação (nos_globais.dart)', () {
    test('HomeNode possui propriedades canônicas e raiz sem pai', () {
      const home = HomeNode();

      expect(home.parent, isNull);
      expect(home.rotuloAmigavel, 'Início');
      expect(home.obterCaminhoCurto(), 'Início');
      expect(home.toString(), 'HomeNode');

      final copiado = home.copyWithMergedAncestor(const HomeNode());
      expect(copiado, isA<HomeNode>());
      expect(copiado.parent, isNull);
    });

    test('BrowseNode preserva hierarquia e metadados', () {
      const home = HomeNode();
      final browse = BrowseNode(home);

      expect(browse.parent, same(home));
      expect(browse.rotuloAmigavel, 'Buscar');
      expect(browse.obterCaminhoCurto(), 'Início -> Buscar');
      expect(browse.toString(), 'BrowseNode');

      const outroPai = HomeNode();
      final copiado = browse.copyWithMergedAncestor(const BrowseNode(outroPai));
      expect(copiado, isA<BrowseNode>());
      expect(copiado.parent, same(outroPai));
    });

    test('MapaGlobalNode armazena picoIds tipados e mescla estado ao encontrar ancestral', () {
      const home = HomeNode();
      const browse = BrowseNode(home);
      const mapaVazio = MapaGlobalNode(parent: browse);

      expect(mapaVazio.parent, same(browse));
      expect(mapaVazio.picoIds, isEmpty);
      expect(mapaVazio.rotuloAmigavel, 'Mapa Global');
      expect(mapaVazio.obterCaminhoCurto(), 'Início -> Mapa Global');
      expect(mapaVazio.toString(), 'MapaGlobalNode(0 picos)');

      const mapaComPicos = MapaGlobalNode(
        picoIds: ['bau', 'cipo'],
        parent: browse,
      );
      expect(mapaComPicos.toString(), 'MapaGlobalNode(2 picos)');

      final mescladoComNovos = mapaComPicos.copyWithMergedAncestor(mapaVazio);
      expect(mescladoComNovos, isA<MapaGlobalNode>());
      expect((mescladoComNovos as MapaGlobalNode).picoIds, ['bau', 'cipo']);
      expect(mescladoComNovos.parent, same(browse));

      final mescladoMantendoAncestral =
          mapaVazio.copyWithMergedAncestor(mapaComPicos) as MapaGlobalNode;
      expect(mescladoMantendoAncestral.picoIds, ['bau', 'cipo']);
    });

    test('SettingsNode possui caminho, rótulo e cópia de ancestral corretos', () {
      const home = HomeNode();
      final settings = SettingsNode(home);

      expect(settings.parent, same(home));
      expect(settings.rotuloAmigavel, 'Configurações');
      expect(settings.obterCaminhoCurto(), 'Início -> Configurações');
      expect(settings.toString(), 'SettingsNode');

      const outroPai = HomeNode();
      final copiado = settings.copyWithMergedAncestor(const SettingsNode(outroPai));
      expect(copiado, isA<SettingsNode>());
      expect(copiado.parent, same(outroPai));
    });

    test('ComunidadeNode possui metadados e comportamento de cópia de ancestral', () {
      const home = HomeNode();
      final comunidade = ComunidadeNode(home);

      expect(comunidade.parent, same(home));
      expect(comunidade.rotuloAmigavel, 'Comunidade');
      expect(comunidade.obterCaminhoCurto(), 'Início -> Comunidade');
      expect(comunidade.toString(), 'ComunidadeNode');

      const outroPai = HomeNode();
      final copiado = comunidade.copyWithMergedAncestor(const ComunidadeNode(outroPai));
      expect(copiado, isA<ComunidadeNode>());
      expect(copiado.parent, same(outroPai));
    });

    test('SobreTimeNode possui metadados e comportamento de cópia de ancestral', () {
      const home = HomeNode();
      final sobreTime = SobreTimeNode(home);

      expect(sobreTime.parent, same(home));
      expect(sobreTime.rotuloAmigavel, 'Sobre o Time');
      expect(sobreTime.obterCaminhoCurto(), 'Início -> Sobre o Time');
      expect(sobreTime.toString(), 'SobreTimeNode');

      const outroPai = HomeNode();
      final copiado = sobreTime.copyWithMergedAncestor(const SobreTimeNode(outroPai));
      expect(copiado, isA<SobreTimeNode>());
      expect(copiado.parent, same(outroPai));
    });

    test('EstatisticasClimaNode possui metadados e comportamento de cópia de ancestral', () {
      const home = HomeNode();
      const browse = BrowseNode(home);
      const estat = EstatisticasClimaNode(browse);

      expect(estat.parent, same(browse));
      expect(estat.rotuloAmigavel, 'Estatísticas do Clima');
      expect(estat.obterCaminhoCurto(), 'Início -> Buscar -> Estatísticas do Clima');
      expect(estat.toString(), 'EstatisticasClimaNode');

      const outroPai = HomeNode();
      final copiado = estat.copyWithMergedAncestor(const EstatisticasClimaNode(outroPai));
      expect(copiado, isA<EstatisticasClimaNode>());
      expect(copiado.parent, same(outroPai));
    });

    test('MeusCroquisNode possui metadados e comportamento de cópia de ancestral', () {
      const home = HomeNode();
      final meusCroquis = MeusCroquisNode(home);

      expect(meusCroquis.parent, same(home));
      expect(meusCroquis.rotuloAmigavel, 'Meus Croquis');
      expect(meusCroquis.obterCaminhoCurto(), 'Início -> Meus Croquis');
      expect(meusCroquis.toString(), 'MeusCroquisNode');

      const outroPai = HomeNode();
      final copiado = meusCroquis.copyWithMergedAncestor(const MeusCroquisNode(outroPai));
      expect(copiado, isA<MeusCroquisNode>());
      expect(copiado.parent, same(outroPai));
    });

    test('LoginNode possui metadados, caminho e cópia de ancestral adequados', () {
      const home = HomeNode();
      const login = LoginNode(home);

      expect(login.parent, same(home));
      expect(login.rotuloAmigavel, 'Entrar');
      expect(login.obterCaminhoCurto(), 'Início -> Entrar');
      expect(login.toString(), 'LoginNode');

      const outroPai = HomeNode();
      final copiado = login.copyWithMergedAncestor(const LoginNode(outroPai));
      expect(copiado, isA<LoginNode>());
      expect(copiado.parent, same(outroPai));
    });

    test('PerfilNode possui metadados, caminho e cópia de ancestral adequados', () {
      const home = HomeNode();
      final perfil = PerfilNode(home);

      expect(perfil.parent, same(home));
      expect(perfil.rotuloAmigavel, 'Perfil');
      expect(perfil.obterCaminhoCurto(), 'Início -> Perfil');
      expect(perfil.toString(), 'PerfilNode');

      const outroPai = HomeNode();
      final copiado = perfil.copyWithMergedAncestor(const PerfilNode(outroPai));
      expect(copiado, isA<PerfilNode>());
      expect(copiado.parent, same(outroPai));
    });

    test('CadernetaNode possui metadados, caminho e cópia de ancestral adequados', () {
      const home = HomeNode();
      final perfil = PerfilNode(home);
      final caderneta = CadernetaNode(perfil);

      expect(caderneta.parent, same(perfil));
      expect(caderneta.rotuloAmigavel, 'Minha Caderneta');
      expect(caderneta.obterCaminhoCurto(), 'Início -> Perfil -> Minha Caderneta');
      expect(caderneta.toString(), 'CadernetaNode');

      final outroPai = PerfilNode(const HomeNode());
      final copiado = caderneta.copyWithMergedAncestor(CadernetaNode(outroPai));
      expect(copiado, isA<CadernetaNode>());
      expect(copiado.parent, same(outroPai));
    });

    test('isSameNode diferencia nós globais de tipos distintos e unifica nós iguais', () {
      const home = HomeNode();
      final perfil1 = PerfilNode(home);
      final perfil2 = PerfilNode(const HomeNode());
      final caderneta = CadernetaNode(perfil1);
      final settings = SettingsNode(home);
      const login = LoginNode(home);

      expect(perfil1.isSameNode(perfil2), isTrue);
      expect(perfil1.isSameNode(caderneta), isFalse);
      expect(caderneta.isSameNode(settings), isFalse);
      expect(perfil1.isSameNode(home), isFalse);
      expect(login.isSameNode(perfil1), isFalse);
    });

    test('caminho hierárquico encadeia a rota completa de Home a Caderneta', () {
      const home = HomeNode();
      final perfil = PerfilNode(home);
      final caderneta = CadernetaNode(perfil);

      final caminho = caderneta.caminho;
      expect(caminho.length, 3);
      expect(caminho[0], isA<HomeNode>());
      expect(caminho[1], isA<PerfilNode>());
      expect(caminho[2], isA<CadernetaNode>());
    });
  });
}
