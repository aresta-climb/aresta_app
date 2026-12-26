// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/widgets/mapa_interativo/resolvedor_contexto_mapa.dart';

void main() {
  test(
    'MapHelper.resolveMapaAndContext localiza mapas gerais, de grupo, setor e via (diretos e em grupos) e agrega entidades contextuais',
    () {
      final viaComMapa = Escalada(
        viaMultiplasEnfiadas: ViaMultiplasEnfiadas(nome: 'Paredão'),
        mapas: [Mapa(caminhoImagemMapa: 'mapas/via.webp')],
      );
      final viaComMapaNoGrupo = Escalada(
        viaMultiplasEnfiadas: ViaMultiplasEnfiadas(nome: 'Paredão Norte'),
        mapas: [Mapa(caminhoImagemMapa: 'mapas/via_grupo.webp')],
      );
      final viaSemMapa = Escalada(viaEsportiva: ViaEsportiva(nome: 'Via 1'));
      final viaSolta = Escalada(viaEsportiva: ViaEsportiva(nome: 'Via Solta'));
      final setorDireto = Setor(
        nome: 'Setor Direto',
        mapas: [Mapa(caminhoImagemMapa: 'mapas/setor_direto.webp')],
        escaladas: [viaComMapa],
      );
      final setorDiretoSemMapa = Setor(
        nome: 'Setor Sem Mapa',
        escaladas: [viaSolta],
      );
      final setorEmGrupoSemMapa = Setor(
        nome: 'Setor Interno',
        escaladas: [viaSemMapa, viaComMapaNoGrupo],
      );
      final setorEmGrupoComMapa = Setor(
        nome: 'Setor Interno Com Mapa',
        mapas: [Mapa(caminhoImagemMapa: 'mapas/setor_no_grupo.webp')],
      );
      final grupo = Grupo(
        nome: 'Grupo Norte',
        mapas: [Mapa(caminhoImagemMapa: 'mapas/grupo.webp')],
        setores: [
          ArquivoSetor(conteudo: setorEmGrupoSemMapa),
          ArquivoSetor(conteudo: setorEmGrupoComMapa),
        ],
      );
      final grupoSemMapa = Grupo(
        nome: 'Grupo Sul Sem Mapa',
        setores: [
          ArquivoSetor(
            conteudo: Setor(
              nome: 'Setor Sul',
              escaladas: [Escalada(viaEsportiva: ViaEsportiva(nome: 'Sul 1'))],
            ),
          ),
        ],
      );
      final pico = Pico(
        nome: 'Serra do Cipó',
        mapasGerais: ArquivoMapas(
          conteudo: ColecaoDeMapas(
            mapas: [Mapa(caminhoImagemMapa: 'mapas/geral.webp')],
          ),
        ),
        setoresOuGrupos: [
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setorDireto)),
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setorDiretoSemMapa)),
          SetorOuGrupo(grupo: ArquivoGrupo(conteudo: grupo)),
          SetorOuGrupo(grupo: ArquivoGrupo(conteudo: grupoSemMapa)),
        ],
      );

      final rGeral = MapHelper.resolveMapaAndContext(
        pico: pico,
        mapaCaminhoImagem: 'mapas/geral.webp',
      );
      expect(rGeral.mapa.caminhoImagemMapa, 'mapas/geral.webp');
      expect(rGeral.setores, hasLength(2));
      expect(rGeral.escaladas, contains(viaSolta));

      final rSetor = MapHelper.resolveMapaAndContext(
        pico: pico,
        mapaCaminhoImagem: 'mapas/setor_direto.webp',
        setorContextNome: 'Setor Direto',
      );
      expect(rSetor.mapa.caminhoImagemMapa, 'mapas/setor_direto.webp');
      expect(rSetor.escaladas, hasLength(1));

      final rSetorNoGrupo = MapHelper.resolveMapaAndContext(
        pico: pico,
        mapaCaminhoImagem: 'mapas/setor_no_grupo.webp',
        setorContextNome: 'Setor Interno Com Mapa',
      );
      expect(
        rSetorNoGrupo.mapa.caminhoImagemMapa,
        'mapas/setor_no_grupo.webp',
      );

      final rGrupo = MapHelper.resolveMapaAndContext(
        pico: pico,
        mapaCaminhoImagem: 'mapas/grupo.webp',
        grupoContextNome: 'Grupo Norte',
      );
      expect(rGrupo.mapa.caminhoImagemMapa, 'mapas/grupo.webp');
      expect(rGrupo.escaladas, contains(viaSemMapa));

      final rVia = MapHelper.resolveMapaAndContext(
        pico: pico,
        mapaCaminhoImagem: 'mapas/via.webp',
        setorContextNome: 'Setor Interno',
      );
      expect(rVia.mapa.caminhoImagemMapa, 'mapas/via.webp');

      final rViaGrupo = MapHelper.resolveMapaAndContext(
        pico: pico,
        mapaCaminhoImagem: 'mapas/via_grupo.webp',
        setorContextNome: 'Setor Interno',
      );
      expect(rViaGrupo.mapa.caminhoImagemMapa, 'mapas/via_grupo.webp');

      final rAusente = MapHelper.resolveMapaAndContext(
        pico: pico,
        mapaCaminhoImagem: 'mapas/nao_existe.webp',
      );
      expect(rAusente.mapa.caminhoImagemMapa, isEmpty);
    },
  );
}
