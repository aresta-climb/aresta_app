// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/item_fila_interacao.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/idioma/delegado_localizacao_feedback.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/funcoes_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/pages/termos_de_uso.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/compartilhamento/servico_compartilhamento.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/midia/seletor_foto_perfil.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/temas.dart';
import 'package:frontend/widgets/portao_conta_exclusao_agendada.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../fakes/asset_bundle_fake.dart';
import '../fakes/backend_auth_http_fake.dart';
import '../fakes/cliente_clima_altimetria_fake.dart';
import '../fakes/cliente_http_fake.dart';
import '../fakes/google_maps_platform_fake.dart';
import '../fakes/seletor_foto_perfil_fake.dart';
import '../fakes/servico_compartilhamento_fake.dart';
import '../fakes/geolocator_platform_fake.dart';
import 'package:frontend/services/autenticacao/autenticador_nativo.dart';
import '../fakes/autenticador_nativo_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/cliente_cadenas_supabase_fake.dart';
import '../fakes/cliente_interacoes_comunidade_supabase_fake.dart';
import '../fakes/leitor_comunidade_dinamica_fake.dart';
import '../fakes/plataforma_lancador_url_fake.dart';
import 'motor_robo_caotico.dart';
import 'receita_crash_robo.dart';
import '../fakes/path_provider_platform_fake.dart';

/// Estrutura imutável com o estado inicial de catálogo, caderneta e interações comunitárias para o robô caótico.
class EstadoDatasetCaos {
  /// Conjunto de dados de croquis (baixados e disponíveis online) injetado no `DatasetRepository`.
  final ConjuntoDadosCroqui conjuntoDados;

  /// Lista inicial de cadenas para popular a Caderneta antes da exploração.
  final List<Cadena> cadenasIniciais;

  /// Eventos iniciais de `interacoes_comunidade` (alertas Waze, votos e comentários públicos).
  final List<ItemFilaInteracao> interacoesIniciais;

  /// Constrói o estado inicial do dataset de caos.
  const EstadoDatasetCaos({
    required this.conjuntoDados,
    required this.cadenasIniciais,
    this.interacoesIniciais = const [],
  });
}

/// Fábrica determinística de datasets de teste para o Robô Caótico.
///
/// Disponibiliza dois perfis com UIDs NanoID 14c Base62 válidos (`validarUid`):
/// - [TipoDatasetCaos.normal]: Catálogo realista com picos baixados e online, setores, vias, cadenas e interações.
/// - [TipoDatasetCaos.toxico]: Catálogo de estresse desenhado para expor falhas de layout (`RenderFlex overflow`),
///   acessos a listas vazias (`Bad state: No element`), markdown extremo, cadenas órfãs e alertas extremos.
abstract final class FabricaDatasetCaos {
  /// Identificador público NanoID 14c do perfil local simulado nas sessões do robô.
  static const String autorIdPublicoCaos = 'autCaosLoc0001';

  /// Identificador público NanoID 14c de um segundo escalador para testar confirmações (`+1`).
  static const String autorIdOutroCaos = 'autCaosOut0002';

  static final String _sha256PngMapaSintetico = sha256
      .convert(ServicoCompartilhamentoFake.pngMinimoValido)
      .toString();

  static Mapa _construirMapaSintetico({
    required String caminhoImagem,
    required String poiPoligonoUid,
    required String escaladaPoligonoUid,
    String? poiLinhaUid,
    String? escaladaLinhaUid,
  }) {
    final poiPoligono = Mapa_PontoDeInteresse(
      id: '1',
      uid: poiPoligonoUid,
      poligono: BoundingPoligono(
        coordenadas: <int>[220, 320, 300, 320, 300, 420, 220, 420],
      ),
    );
    final refPoligono = Mapa_Referencia()
      ..alvoUid = escaladaPoligonoUid
      ..pontosUids.add(poiPoligonoUid);

    final mapa = Mapa()
      ..caminhoImagemMapa = caminhoImagem
      ..larguraMapa = 1000
      ..alturaMapa = 1000
      ..pontosDeInteresse.add(poiPoligono)
      ..referencias.add(refPoligono);

    if (poiLinhaUid != null && escaladaLinhaUid != null) {
      final poiLinha = Mapa_PontoDeInteresse(
        id: '2',
        uid: poiLinhaUid,
        linha: LinhaTrajeto(
          estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
          compilado: DadosCompiladosLinha(
            caminhoSvg: 'M 520 750 L 560 280',
            caixaDelimitadora: BoundingRetangulo(
              x: 540,
              y: 515,
              comprimento: 80,
              largura: 470,
            ),
          ),
        ),
      );
      final refLinha = Mapa_Referencia()
        ..alvoUid = escaladaLinhaUid
        ..pontosUids.add(poiLinhaUid);
      mapa.pontosDeInteresse.add(poiLinha);
      mapa.referencias.add(refLinha);
    }
    return mapa;
  }

  /// Constrói o [EstadoDatasetCaos] correspondente ao [tipo] informado.
  static EstadoDatasetCaos construir(TipoDatasetCaos tipo) {
    switch (tipo) {
      case TipoDatasetCaos.normal:
        return _construirNormal();
      case TipoDatasetCaos.toxico:
        return _construirToxico();
    }
  }

  static EstadoDatasetCaos _construirNormal() {
    final via1 = ViaEsportiva()
      ..nome = 'Aresta do Sol'
      ..dificuldade = GrauVia_GrauVia.BR_6SUP
      ..destaque = true
      ..extensao = 25
      ..descricao = 'Via clássica em diedro bem protegido.'
      ..conquistadores.add('Renato');

    final via2 = ViaEsportiva()
      ..nome = 'Fenda Invisível'
      ..dificuldade = GrauVia_GrauVia.BR_8A
      ..destaque = false
      ..extensao = 18
      ..descricao = 'Crux técnico na saída do teto.';

    final boulder1 = Boulder()
      ..nome = 'Bloco da Nascente'
      ..dificuldade = GrauBoulder_GrauBoulder.V4
      ..destaque = true
      ..descricao = 'Saída sentado em regletes.';

    const caminhoMapaNormal = 'mapas/setor_principal.png';
    final mapaNormal = _construirMapaSintetico(
      caminhoImagem: caminhoMapaNormal,
      poiPoligonoUid: 'poiNormVia0001',
      escaladaPoligonoUid: 'viaNormCaos001',
      poiLinhaUid: 'poiNormVia0002',
      escaladaLinhaUid: 'viaNormCaos002',
    );

    final setorPrincipal = Setor()
      ..uid = 'setNormCaos001'
      ..nome = 'Setor Principal'
      ..descricao = 'Acesso por trilha de 10 minutos.'
      ..mapas.add(mapaNormal)
      ..escaladas.addAll([
        Escalada()
          ..uid = 'viaNormCaos001'
          ..viaEsportiva = via1,
        Escalada()
          ..uid = 'viaNormCaos002'
          ..viaEsportiva = via2,
        Escalada()
          ..uid = 'bldNormCaos003'
          ..boulder = boulder1,
      ]);

    final picoBaixado = Pico()
      ..nome = 'Serra do Cipó'
      ..descricao = 'Calcário clássico com dezenas de setores.'
      ..estado = 'MG'
      ..cidade = 'Santana do Riacho'
      ..setoresOuGrupos.add(
        SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setorPrincipal),
      );

    final croquiBaixado = Croqui()
      ..id = 'serra_do_cipo'
      ..uid = 'crqNormCaos001'
      ..arquivosExternos.add(
        ArquivoExterno()
          ..caminho = caminhoMapaNormal
          ..checksumSha256 = _sha256PngMapaSintetico,
      )
      ..picos.add(picoBaixado);

    final resumoBaixado = ResumoPico(
      id: 'serra_do_cipo',
      nome: 'Serra do Cipó',
      local: 'Santana do Riacho, MG',
      descricao: picoBaixado.descricao,
      isDownloaded: true,
      latitude: -19.3456,
      longitude: -43.6123,
      estatisticas: const EstatisticasPico(
        totalSetores: 1,
        totalVias: 3,
        totalEsportivas: 2,
        totalBoulders: 1,
      ),
      pico: picoBaixado,
      croqui: croquiBaixado,
    );

    final resumoOnline = const ResumoPico(
      id: 'pedra_bela',
      nome: 'Pedra Bela',
      local: 'Pedra Bela, SP',
      descricao: 'Granito tradicional do interior paulista.',
      isDownloaded: false,
      tamanhoBytes: 1048576,
      tamanhoFormatado: '1.0 MB',
      latitude: -22.7911,
      longitude: -46.4422,
      estatisticas: EstatisticasPico(
        totalSetores: 3,
        totalVias: 15,
        totalEsportivas: 15,
      ),
    );

    final cadenas = <Cadena>[
      Cadena(
        id: '11111111-1111-4111-8111-111111111111',
        escaladaUid: 'viaNormCaos001',
        dataAscensao: DateTime.utc(2026, 5, 10),
        tipoAscensao: TipoAscensao.aVista,
        tipoEscalada: TipoEscalada.guiado,
        tentativas: 1,
        notasPrivadas: 'Ótima aderência no calcário.',
      ),
    ];

    final interacoes = <ItemFilaInteracao>[
      ItemFilaInteracao.alertaSeguranca(
        picoId: 'serra_do_cipo',
        autorIdPublico: autorIdOutroCaos,
        autorNomePublico: 'Clara Rocha',
        escaladaUid: 'viaNormCaos001',
        alertaAlvoUid: 'altNormFaun001',
        categoriaAlerta: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Ninho de marimbondo no 3º grampo.',
        criadoEm: DateTime.utc(2026, 6, 1, 10),
      ),
      ItemFilaInteracao.alertaSeguranca(
        picoId: 'serra_do_cipo',
        autorIdPublico: autorIdPublicoCaos,
        autorNomePublico: 'Escalador Caos',
        escaladaUid: 'viaNormCaos002',
        alertaAlvoUid: 'altNormProt002',
        categoriaAlerta: CategoriaAlertaSeguranca.protecaoPrecaria,
        detalhe: 'Chapeleta da parada girando.',
        criadoEm: DateTime.utc(2026, 6, 2, 11),
      ),
      ItemFilaInteracao.votoGrau(
        picoId: 'serra_do_cipo',
        autorIdPublico: autorIdOutroCaos,
        autorNomePublico: 'Clara Rocha',
        escaladaUid: 'viaNormCaos001',
        deltaGrau: 1,
        tipoAscensao: TipoAscensao.flash,
        criadoEm: DateTime.utc(2026, 6, 3, 12),
      ),
      ItemFilaInteracao.comentario(
        id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
        picoId: 'serra_do_cipo',
        autorIdPublico: autorIdOutroCaos,
        autorNomePublico: 'Clara Rocha',
        autorAvatarUrl: SeletorFotoPerfilFake.dataUriWebpPadrao,
        escaladaUid: 'viaNormCaos001',
        textoComentario: 'Levar costura longa para o teto.',
        tipoAscensao: TipoAscensao.flash,
        criadoEm: DateTime.utc(2026, 6, 3, 13),
      ),
      ItemFilaInteracao.comentario(
        id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2',
        picoId: 'serra_do_cipo',
        autorIdPublico: autorIdPublicoCaos,
        autorNomePublico: 'Escalador Caos',
        autorAvatarUrl: SeletorFotoPerfilFake.dataUriWebpPadrao,
        escaladaUid: 'viaNormCaos001',
        textoComentario: 'Crux bem protegido com peça média.',
        tipoAscensao: TipoAscensao.aVista,
        criadoEm: DateTime.utc(2026, 6, 4, 14),
      ),
    ];

    return EstadoDatasetCaos(
      conjuntoDados: ConjuntoDadosCroqui(
        picosBaixados: [resumoBaixado],
        picosDisponiveis: [resumoBaixado, resumoOnline],
      ),
      cadenasIniciais: cadenas,
      interacoesIniciais: interacoes,
    );
  }

  static EstadoDatasetCaos _construirToxico() {
    // 1. Pico completamente vazio (0 setores, 0 vias, sem coordenadas)
    final picoVazio = Pico()
      ..nome = 'Pico Vazio Degenerado'
      ..descricao = '';
    final croquiVazio = Croqui()
      ..id = 'pico_toxico_vazio'
      ..uid = 'crqToxVazio000'
      ..picos.add(picoVazio);
    final resumoVazio = ResumoPico(
      id: 'pico_toxico_vazio',
      nome: picoVazio.nome,
      local: '',
      descricao: '',
      isDownloaded: true,
      estatisticas: const EstatisticasPico(totalSetores: 0, totalVias: 0),
      pico: picoVazio,
      croqui: croquiVazio,
    );

    // 2. Pico com textos extremos (300+ caracteres sem espaços, emojis, Markdown e <small> aninhado)
    final nomeGigante =
        '🧗‍♂️🔥PicoSuperExtremoSemEspacosParaTestarOverflowDeLayoutNaAppBarECards_' *
        5;
    final descricaoMarkdownLimite =
        '# Título Gigante $nomeGigante\n\n'
        '<small>Nota pequena com **negrito** e tag incompleta <small> dentro</small>\n'
        '| Coluna A | Coluna B | Coluna C |\n'
        '|---|---|---|\n'
        '| Valor 1 | Valor 2 com texto enorme $nomeGigante | 🚀 |\n'
        '[Link quebrado](htp://url invalida com espacos)';

    final setorSemVias = Setor()
      ..uid = 'setToxVazio001'
      ..nome = 'Setor Fantasma Sem Escaladas'
      ..descricao = 'Setor sem nenhuma via nem imagem de croqui.';

    final viaTextoExtremo = ViaEsportiva()
      ..nome = 'Via_${'X' * 310}_🧗‍♀️'
      ..dificuldade = GrauVia_GrauVia.values.first
      ..extensao = 9999
      ..descricao = descricaoMarkdownLimite;

    const caminhoMapaToxico = 'mapas/setor_toxico.png';
    final mapaToxico = _construirMapaSintetico(
      caminhoImagem: caminhoMapaToxico,
      poiPoligonoUid: 'poiToxVia00001',
      escaladaPoligonoUid: 'viaToxTexto001',
    );

    final setorTextoExtremo = Setor()
      ..uid = 'setToxTexto001'
      ..nome = 'Setor_${'Z' * 250}'
      ..descricao = descricaoMarkdownLimite
      ..mapas.add(mapaToxico)
      ..escaladas.add(
        Escalada()
          ..uid = 'viaToxTexto001'
          ..viaEsportiva = viaTextoExtremo,
      );

    final picoTextoExtremo = Pico()
      ..nome = nomeGigante
      ..descricao = descricaoMarkdownLimite
      ..estado = 'UF_MUITO_LONGA_12345'
      ..cidade = 'Cidade_${'W' * 120}'
      ..setoresOuGrupos.addAll([
        SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setorSemVias),
        SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setorTextoExtremo),
      ]);

    final croquiTextoExtremo = Croqui()
      ..id = 'pico_toxico_texto_extremo'
      ..uid = 'crqToxTexto001'
      ..arquivosExternos.add(
        ArquivoExterno()
          ..caminho = caminhoMapaToxico
          ..checksumSha256 = _sha256PngMapaSintetico,
      )
      ..picos.add(picoTextoExtremo);

    final resumoTextoExtremo = ResumoPico(
      id: 'pico_toxico_texto_extremo',
      nome: nomeGigante,
      local: '${picoTextoExtremo.cidade}, ${picoTextoExtremo.estado}',
      descricao: descricaoMarkdownLimite,
      isDownloaded: true,
      latitude: 0.0,
      longitude: 0.0,
      estatisticas: const EstatisticasPico(
        totalSetores: 2,
        totalVias: 1,
        totalEsportivas: 1,
      ),
      pico: picoTextoExtremo,
      croqui: croquiTextoExtremo,
    );

    // 3. Pico de alto volume (60 vias misturando todos os graus e modalidades)
    final escaladasVolume = <Escalada>[];
    final todosGrausVia = GrauVia_GrauVia.values;
    final todosGrausBoulder = GrauBoulder_GrauBoulder.values;

    for (var i = 0; i < 60; i++) {
      final sufixo = i.toString().padLeft(2, '0');
      if (i % 3 == 0) {
        final grauBoulder = todosGrausBoulder[i % todosGrausBoulder.length];
        escaladasVolume.add(
          Escalada()
            ..uid = 'bldToxVolum0$sufixo'
            ..boulder = (Boulder()
              ..nome = i == 0 ? '' : 'Boulder Caótico #$i'
              ..dificuldade = grauBoulder
              ..destaque = (i % 2 == 0)),
        );
      } else {
        final grauVia = todosGrausVia[i % todosGrausVia.length];
        escaladasVolume.add(
          Escalada()
            ..uid = 'viaToxVolum0$sufixo'
            ..viaEsportiva = (ViaEsportiva()
              ..nome = 'Via Volume #$i (${grauVia.name})'
              ..dificuldade = grauVia
              ..destaque = (i % 5 == 0)
              ..extensao = (i * 7) % 150),
        );
      }
    }

    final setorVolume = Setor()
      ..uid = 'setToxVolum001'
      ..nome = 'Setor Maratona 60 Vias'
      ..escaladas.addAll(escaladasVolume);

    final picoVolume = Pico()
      ..nome = 'Pico Alto Volume'
      ..descricao = 'Pico para estressar listas, filtros e pirâmide de graus.'
      ..setoresOuGrupos.add(
        SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setorVolume),
      );

    final croquiVolume = Croqui()
      ..id = 'pico_toxico_alto_volume'
      ..uid = 'crqToxVolum001'
      ..picos.add(picoVolume);

    final resumoVolume = ResumoPico(
      id: 'pico_toxico_alto_volume',
      nome: picoVolume.nome,
      local: 'Serra Extrema, BR',
      descricao: picoVolume.descricao,
      isDownloaded: true,
      latitude: -23.5505,
      longitude: -46.6333,
      estatisticas: const EstatisticasPico(
        totalSetores: 1,
        totalVias: 60,
        totalEsportivas: 40,
        totalBoulders: 20,
      ),
      pico: picoVolume,
      croqui: croquiVolume,
    );

    // 4. Pico apenas online (não baixado) com tamanho zero
    final resumoOnlineToxico = const ResumoPico(
      id: 'pico_toxico_online_sem_cache',
      nome: 'Pico Online Sem Cache 🌩️',
      local: 'Remoto, AM',
      descricao: 'Pico nunca baixado localmente.',
      isDownloaded: false,
      tamanhoBytes: 0,
      tamanhoFormatado: '0 B',
    );

    // 5. Cadenas tóxicas (incluindo cadena órfã legada, órfã NanoID 14c e datas limites)
    final cadenasToxicas = <Cadena>[
      Cadena(
        id: '22222222-2222-4222-8222-222222222222',
        escaladaUid: 'uid_orfao_4040',
        dataAscensao: DateTime.utc(1970, 1, 1),
        tipoAscensao: TipoAscensao.tentativa,
        tipoEscalada: TipoEscalada.solo,
        tentativas: 999,
        notasPrivadas: 'Nota máxima ' * 25,
      ),
      Cadena(
        id: '33333333-3333-4333-8333-333333333333',
        escaladaUid: 'viaToxTexto001',
        dataAscensao: DateTime.utc(2099, 12, 31),
        tipoAscensao: TipoAscensao.flash,
        tipoEscalada: TipoEscalada.boulder,
        tentativas: 1,
        notasPrivadas: '🧗‍♂️🔥',
      ),
      Cadena(
        id: '44444444-4444-4444-8444-444444444444',
        escaladaUid: 'viaOrfaCaos404',
        dataAscensao: DateTime.utc(2026, 8, 15),
        tipoAscensao: TipoAscensao.trabalhado,
        tipoEscalada: TipoEscalada.guiado,
        tentativas: 4,
        notasPrivadas: 'Via removida do catálogo.',
      ),
    ];

    final detalheLimite = '⚠️${'A' * 98}';
    final comentarioLimite = '🧗${'B' * 278}';
    final interacoesToxicas = <ItemFilaInteracao>[
      ItemFilaInteracao.alertaSeguranca(
        picoId: 'pico_toxico_texto_extremo',
        autorIdPublico: autorIdOutroCaos,
        autorNomePublico: 'Escalador Extremo',
        escaladaUid: 'viaToxTexto001',
        alertaAlvoUid: 'altToxFauna001',
        categoriaAlerta: CategoriaAlertaSeguranca.fauna,
        detalhe: detalheLimite,
        criadoEm: DateTime.utc(2026, 7, 1, 9),
      ),
      ItemFilaInteracao.alertaSeguranca(
        picoId: 'pico_toxico_texto_extremo',
        autorIdPublico: autorIdPublicoCaos,
        autorNomePublico: 'Escalador Caos',
        escaladaUid: 'viaToxTexto001',
        alertaAlvoUid: 'altToxRocha002',
        categoriaAlerta: CategoriaAlertaSeguranca.rochaAgarraInstavel,
        detalhe: 'Laca gigante 🪨',
        criadoEm: DateTime.utc(2026, 7, 1, 10),
      ),
      ItemFilaInteracao.alertaSeguranca(
        picoId: 'pico_toxico_texto_extremo',
        autorIdPublico: autorIdOutroCaos,
        autorNomePublico: 'Escalador Extremo',
        escaladaUid: 'viaToxTexto001',
        alertaAlvoUid: 'altToxProte003',
        categoriaAlerta: CategoriaAlertaSeguranca.protecaoPrecaria,
        criadoEm: DateTime.utc(2026, 7, 1, 11),
      ),
      ItemFilaInteracao.alertaSeguranca(
        picoId: 'pico_toxico_texto_extremo',
        autorIdPublico: autorIdPublicoCaos,
        autorNomePublico: 'Escalador Caos',
        escaladaUid: 'viaToxTexto001',
        alertaAlvoUid: 'altToxExpos004',
        categoriaAlerta: CategoriaAlertaSeguranca.exposicaoE4Mais,
        detalhe: 'Queda no platô E5',
        criadoEm: DateTime.utc(2026, 7, 1, 12),
      ),
      ItemFilaInteracao.alertaSeguranca(
        picoId: 'pico_toxico_texto_extremo',
        autorIdPublico: autorIdPublicoCaos,
        autorNomePublico: 'Escalador Caos',
        escaladaUid: 'viaOrfaCaos404',
        alertaAlvoUid: 'altToxOrfao005',
        categoriaAlerta: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Alerta em via órfã',
        criadoEm: DateTime.utc(2026, 7, 1, 13),
      ),
      ItemFilaInteracao.votoGrau(
        picoId: 'pico_toxico_texto_extremo',
        autorIdPublico: autorIdOutroCaos,
        autorNomePublico: 'Escalador Extremo',
        escaladaUid: 'viaToxTexto001',
        deltaGrau: 2,
        tipoAscensao: TipoAscensao.aVista,
        criadoEm: DateTime.utc(2026, 7, 1, 14),
      ),
      ItemFilaInteracao.votoGrau(
        picoId: 'pico_toxico_texto_extremo',
        autorIdPublico: autorIdPublicoCaos,
        autorNomePublico: 'Escalador Caos',
        escaladaUid: 'viaToxTexto001',
        deltaGrau: -2,
        tipoAscensao: TipoAscensao.trabalhado,
        criadoEm: DateTime.utc(2026, 7, 1, 15),
      ),
      ItemFilaInteracao.comentario(
        id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1',
        picoId: 'pico_toxico_texto_extremo',
        autorIdPublico: autorIdPublicoCaos,
        autorNomePublico: 'Escalador Caos',
        autorAvatarUrl: SeletorFotoPerfilFake.dataUriWebpPadrao,
        escaladaUid: 'viaToxTexto001',
        textoComentario: comentarioLimite,
        tipoAscensao: TipoAscensao.flash,
        criadoEm: DateTime.utc(2026, 7, 1, 16),
      ),
    ];

    return EstadoDatasetCaos(
      conjuntoDados: ConjuntoDadosCroqui(
        picosBaixados: [resumoVazio, resumoTextoExtremo, resumoVolume],
        picosDisponiveis: [
          resumoVazio,
          resumoTextoExtremo,
          resumoVolume,
          resumoOnlineToxico,
        ],
      ),
      cadenasIniciais: cadenasToxicas,
      interacoesIniciais: interacoesToxicas,
    );
  }
}
/// Ambiente que monta a árvore real de navegação do aplicativo (`TreeNavigationWrapper`)
/// alimentada pelos datasets da [FabricaDatasetCaos] para execução do [MotorRoboCaotico].
class AmbienteAppCaos {
  /// Diretório temporário isolado usado pelos serviços de armazenamento durante a sessão.
  final Directory diretorioTemporario;
  final UrlLauncherPlatform _urlLauncherOriginal;
  final GoogleMapsFlutterPlatform _mapaPlataformaOriginal;

  DatasetRepository? _repoAtual;
  SyncService? _syncAtual;
  RepositorioCadernetaLocal? _cadernetaAtual;
  RepositorioInteracoesViaMemoria? _interacoesAtual;
  ClienteCadenasFake? _clienteCadenasAtual;
  ClienteInteracoesComunidadeFake? _clienteFilaAtual;
  BackendAuthHttpFake? _backendAuthAtual;

  AmbienteAppCaos._(
    this.diretorioTemporario,
    this._urlLauncherOriginal,
    this._mapaPlataformaOriginal,
  );

  /// Inicializa os fakes de fronteira de plataforma (`PathProvider`, `Geolocator`, `UrlLauncher`, `GoogleMaps`, `ServicoCompartilhamento`, `SharedPreferences`).
  static Future<AmbienteAppCaos> inicializar() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FeedbackOrchestrator.debugIsConfiguredOverride = false;
    final servicoCompartilhamentoFake = ServicoCompartilhamentoFake();
    ServicoCompartilhamento.instancia = servicoCompartilhamentoFake;
    ServicoCompartilhamento.capturadorPadrao =
        servicoCompartilhamentoFake.capturarCartaoFake;
    final tempDir = Directory.systemTemp.createTempSync('aresta_caos_app_');
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    GeolocatorPlatform.instance = GeolocatorPlatformFake();
    final urlLauncherAnterior = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = PlataformaLancadorUrlFake();
    final mapaAnterior = GoogleMapsFlutterPlatform.instance;
    GoogleMapsFlutterPlatform.instance = GoogleMapsPlatformFake();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (chamada) async => chamada.method == 'check' ? ['wifi'] : null,
        );
    return AmbienteAppCaos._(tempDir, urlLauncherAnterior, mapaAnterior);
  }

  /// Constrói um [MotorRoboCaotico] conectado à árvore real do aplicativo (`TreeNavigationWrapper`).
  MotorRoboCaotico criarMotor({
    required WidgetTester tester,
    Directory? diretorioSaidaReceitas,
    bool reportarAoSentry = false,
  }) {
    return MotorRoboCaotico(
      tester: tester,
      diretorioSaidaReceitas: diretorioSaidaReceitas,
      reportarAoSentry: reportarAoSentry,
      montarCenarioComSeed: (dataset, seed) async {
        final estado = FabricaDatasetCaos.construir(dataset);
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();

        final idiomaAlvo = IdiomaApp.values[seed.abs() % IdiomaApp.values.length];
        await ControladorIdiomaApp.instancia.definirIdioma(
          idiomaAlvo,
          prefsInjetado: prefs,
        );

        final modoInicial = seed.abs() % 10;
        final iniciaEmTermos = seed != 0 && seed.abs() % 13 == 0;
        final iniciaEmCarencia =
            !iniciaEmTermos && seed != 0 && seed.abs() % 11 == 0;
        final ativarGloboBeta = (seed.abs() % 4 == 0) && modoInicial != 8;
        await ControladorExploracaoClimaBeta.instancia.definirAtivo(
          ativarGloboBeta,
          prefsInjetado: prefs,
        );

        SeletorFotoPerfilNativo.instancia = SeletorFotoPerfilFake(
          cancelarProximaSelecao: seed % 7 == 0,
          cancelarApenasUmaVez: true,
        );

        ServicoClimaAltimetria.instancia = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaMemoriaFake(),
          fonteRemota: ClienteClimaAltimetriaFake(
            snapshotInicial: SnapshotClimaAltimetria(
              geradoEm: seed.isEven
                  ? DateTime.now().toUtc()
                  : DateTime.utc(2026, 11, 25),
              bolhasChuva: const [],
              altimetriaPorPico: const {},
            ),
          ),
        );

        final clienteCadenas = ClienteCadenasFake();
        final repoCaderneta = RepositorioCadernetaLocal(
          preferencias: prefs,
          clienteCadenas: clienteCadenas,
        );
        await repoCaderneta.inicializar();

        final iniciaAutenticado =
            iniciaEmCarencia || seed % 3 == 0 || modoInicial == 6;
        final exclusaoAgendadaEm = iniciaEmCarencia
            ? DateTime.utc(2027, 1, 15, 18)
            : null;
        await repoCaderneta.salvarPerfil(
          PerfilEscalador(
            autorIdPublico: FabricaDatasetCaos.autorIdPublicoCaos,
            autorNomePublico: 'Escalador Caos',
            fotoUrl: iniciaAutenticado
                ? SeletorFotoPerfilFake.dataUriWebpPadrao
                : null,
            userId: iniciaAutenticado ? 'usr_caos_$seed' : null,
            accessToken: iniciaAutenticado ? 'jwt_caos_$seed' : null,
            refreshToken: iniciaAutenticado ? 'refresh_caos_$seed' : null,
            perfilRemotoConfirmado: iniciaAutenticado,
            exclusaoAgendadaEm: exclusaoAgendadaEm,
          ),
        );
        for (final cadena in estado.cadenasIniciais) {
          await repoCaderneta.salvarCadena(cadena);
        }
        RepositorioCadernetaLocal.instancia = repoCaderneta;

        var cancelarProximoLogin = seed % 5 == 0;
        final autenticadorBase = AutenticadorNativoFake.jwtDeterministico();
        CredencialNativaOAuth? gerarComCancelamentoOpcional(
          String rawNonce,
          CredencialNativaOAuth? Function(String)? base,
        ) {
          if (cancelarProximoLogin) {
            cancelarProximoLogin = false;
            return const CredencialNativaOAuth(cancelado: true);
          }
          return base?.call(rawNonce);
        }
        final autenticadorCaos = AutenticadorNativoFake(
          geradorGoogle: (n) =>
              gerarComCancelamentoOpcional(n, autenticadorBase.geradorGoogle),
          geradorApple: (n) =>
              gerarComCancelamentoOpcional(n, autenticadorBase.geradorApple),
        );
        final authCaos = await criarAutenticacaoRealTeste(
          repositorio: repoCaderneta,
          autenticadorNativo: autenticadorCaos,
          instalarComoInstanciaGlobal: true,
        );
        final servicoAuth = authCaos.servico;
        _backendAuthAtual = authCaos.backend;

        final clienteFila = ClienteInteracoesComunidadeFake()
          ..semearItens(estado.interacoesIniciais);
        final leitorComunidade = LeitorComunidadeDinamicaFake(
          indiceInicial: IndiceDinamico(geradoEm: '2026-07-02T00:00:00Z'),
          pacotesIniciais: _construirPacotesComunidade(
            estado.interacoesIniciais,
          ),
        );
        final repoInteracoes = RepositorioInteracoesViaMemoria(
          repositorioCaderneta: repoCaderneta,
          servicoAutenticacao: servicoAuth,
          clienteFila: clienteFila,
          leitorComunidade: leitorComunidade,
          preferencias: prefs,
        );
        RepositorioInteracoesViaMemoria.instancia = repoInteracoes;
        servicoAuth.configurarLimpadorInteracoesLocais(
          repoInteracoes.limparDadosContaLocal,
        );

        final uidsPorPico = <String, Set<String>>{};
        for (final item in estado.interacoesIniciais) {
          uidsPorPico
              .putIfAbsent(item.picoId, () => <String>{})
              .add(item.escaladaUid);
        }
        for (final entrada in uidsPorPico.entries) {
          await repoInteracoes.sincronizarEscaladasEmLote(
            entrada.value,
            picoId: entrada.key,
          );
        }
        await repoInteracoes.sincronizarMeusAlertasContribuidos();

        final editor = EditorDeCroqui();
        final raizDownloads = editor.downloadsPath(diretorioTemporario.path);
        final repo = DatasetRepository(editorDeCroqui: editor);
        for (final resumo in estado.conjuntoDados.picosBaixados) {
          final croqui = resumo.croqui;
          if (croqui == null) continue;
          for (final ext in croqui.arquivosExternos) {
            final arqImg = File('$raizDownloads/${resumo.id}/${ext.caminho}');
            if (!arqImg.existsSync()) {
              arqImg.parent.createSync(recursive: true);
              arqImg.writeAsBytesSync(
                ServicoCompartilhamentoFake.pngMinimoValido,
              );
            }
          }
          repo.indexarMidiasDoCroqui(resumo.id, croqui);
        }
        repo.activeDataset.value = estado.conjuntoDados;

        final clienteHttpCaos = ClienteHttpAresta.paraTestes(
          ClienteHttpFake(erroPadrao: const SocketException('Caos offline')),
        );
        final syncService = SyncService(
          datasetRepository: repo,
          client: clienteHttpCaos,
          network: SyncNetwork(clienteHttpCaos, Duration.zero),
        );
        syncService.syncStatus.value = SyncStatus.updated;

        _repoAtual = repo;
        _syncAtual = syncService;
        _cadernetaAtual = repoCaderneta;
        _interacoesAtual = repoInteracoes;
        _clienteCadenasAtual = clienteCadenas;
        _clienteFilaAtual = clienteFila;

        final plataformaAlvo = seed.isOdd
            ? TargetPlatform.iOS
            : TargetPlatform.android;
        final navKeyCaos = GlobalKey<NavigatorState>();
        final termosAceitos = ValueNotifier<bool>(!iniciaEmTermos);
        final assetBundleTermos = AssetBundleFake(
          textoPadrao:
              '# Termos de Uso Caos\nLeia a [Política de Privacidade](#privacy-policy).',
        );

        await tester.pumpWidget(
          TranslationProvider(
            child: ValueListenableBuilder<IdiomaApp>(
              valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
              builder: (context, idiomaAtual, _) {
                return BetterFeedback(
                  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                    DelegadoLocalizacaoFeedback.instancia,
                  ],
                  localeOverride: idiomaAtual.locale,
                  child: MaterialApp(
                    navigatorKey: navKeyCaos,
                    locale: idiomaAtual.locale,
                    supportedLocales: AppLocaleUtils.supportedLocales,
                    localizationsDelegates:
                        GlobalMaterialLocalizations.delegates,
                    themeMode: ThemeMode.dark,
                    theme: construirTemaClaro().copyWith(
                      platform: plataformaAlvo,
                    ),
                    darkTheme: construirTemaEscuro().copyWith(
                      platform: plataformaAlvo,
                    ),
                    home: ValueListenableBuilder<bool>(
                      valueListenable: termosAceitos,
                      builder: (context, aceitouTermos, _) {
                        if (!aceitouTermos) {
                          return TermsOfUsePage(
                            onAccepted: () => termosAceitos.value = true,
                            isUpdatingTerms: seed.isEven,
                            assetBundle: assetBundleTermos,
                          );
                        }
                        return PortaoContaExclusaoAgendada(
                          navigatorKey: navKeyCaos,
                          servicoAutenticacao: servicoAuth,
                          child: TreeNavigationWrapper(
                            key: TreeNavigationWrapper.navKey,
                            datasetRepo: repo,
                            syncService: syncService,
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();
        if (iniciaEmTermos) {
          await tester.pump(const Duration(milliseconds: 80));
        } else if (!iniciaEmCarencia) {
          await _aplicarPontoDePartidaPorSeed(
            tester: tester,
            estado: estado,
            seed: seed,
          );
        } else {
          await tester.pump(const Duration(milliseconds: 80));
        }
      },
      aoDispararEventoSync: () async {
        final sync = _syncAtual;
        final repo = _repoAtual;
        if (sync != null && repo != null) {
          sync.syncStatus.value = SyncStatus.updating;
          await tester.pump(const Duration(milliseconds: 16));
          repo.activeDataset.value = repo.activeDataset.value;
          sync.syncStatus.value = SyncStatus.justUpdated;
        }
      },
      aoAlternarConectividade: () async {
        final sync = _syncAtual;
        if (sync == null) return;
        final ficandoOffline = sync.syncStatus.value != SyncStatus.offline;
        sync.syncStatus.value = ficandoOffline
            ? SyncStatus.offline
            : SyncStatus.updated;
        if (ficandoOffline) {
          _clienteFilaAtual?.erroSimulado = const SocketException(
            'Caos offline',
          );
          _clienteCadenasAtual?.erroSimulado = const SocketException(
            'Caos offline',
          );
          _backendAuthAtual?.erroAoCancelarExclusaoConta =
              const SocketException('Caos offline');
          _backendAuthAtual?.erroAoAgendarExclusaoConta = const SocketException(
            'Caos offline',
          );
        } else {
          _clienteFilaAtual?.erroSimulado = null;
          _clienteCadenasAtual?.erroSimulado = null;
          _backendAuthAtual?.erroAoCancelarExclusaoConta = null;
          _backendAuthAtual?.erroAoAgendarExclusaoConta = null;
          await _cadernetaAtual?.sincronizarComNuvem();
          await _interacoesAtual?.sincronizarMeusAlertasContribuidos();
        }
      },
    );
  }

  static Future<void> _aplicarPontoDePartidaPorSeed({
    required WidgetTester tester,
    required EstadoDatasetCaos estado,
    required int seed,
  }) async {
    final ctx = TreeNavigationWrapper.navKey.currentContext;
    if (ctx == null || !ctx.mounted) return;

    final modoInicial = seed.abs() % 10;
    switch (modoInicial) {
      case 1:
        AppNav.toLogin(ctx);
      case 2:
        final alvo = _primeiroSetorComEscalada(estado);
        if (alvo != null) {
          AppNav.toPico(
            ctx,
            pico: alvo.pico,
            croqui: alvo.croqui,
            cragId: alvo.id,
          );
          await tester.pump();
          final ctxPico = TreeNavigationWrapper.navKey.currentContext;
          if (ctxPico != null && ctxPico.mounted) {
            AppNav.toSetor(ctxPico, setor: alvo.setor, cragId: alvo.id);
            await tester.pump();
            final ctxSetor = TreeNavigationWrapper.navKey.currentContext;
            if (ctxSetor != null && ctxSetor.mounted) {
              AppNav.toVia(
                ctxSetor,
                escalada: alvo.setor.escaladas.first,
                setor: alvo.setor,
                cragId: alvo.id,
              );
            }
          }
        }
      case 3:
        final alvoMapa = _primeiroSetorComMapa(estado);
        if (alvoMapa != null) {
          AppNav.toPico(
            ctx,
            pico: alvoMapa.pico,
            croqui: alvoMapa.croqui,
            cragId: alvoMapa.id,
          );
          await tester.pump();
          final ctxPico = TreeNavigationWrapper.navKey.currentContext;
          if (ctxPico != null && ctxPico.mounted) {
            final mapa = alvoMapa.setor.mapas.first;
            AppNav.toMapas(
              ctxPico,
              cragId: alvoMapa.id,
              mapas: <CarrosselItemData>[
                CarrosselItemData(
                  mapaCaminhoImagem: mapa.caminhoImagemMapa,
                  setorContextNome: alvoMapa.setor.nome,
                ),
              ],
            );
          }
        }
      case 4:
        AppNav.toCaderneta(ctx);
      case 5:
        TreeNavigationWrapper.switchTab(1);
      case 6:
        AppNav.toPerfil(ctx);
      case 7:
        AppNav.toSettings(ctx);
      case 8:
        AppNav.toMapaGlobal(
          ctx,
          picoIds: [
            for (final p in estado.conjuntoDados.picosDisponiveis) p.id,
          ],
        );
      default:
        return;
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
  }

  static ({String id, Pico pico, Croqui croqui, Setor setor})?
  _primeiroSetorComEscalada(EstadoDatasetCaos estado) {
    for (final r in estado.conjuntoDados.picosBaixados) {
      final pico = r.pico;
      final croqui = r.croqui;
      if (pico == null || croqui == null) continue;
      for (final sg in pico.setoresOuGrupos) {
        if (sg.hasSetor() && sg.setor.conteudo.escaladas.isNotEmpty) {
          return (
            id: r.id,
            pico: pico,
            croqui: croqui,
            setor: sg.setor.conteudo,
          );
        }
      }
    }
    return null;
  }

  static ({String id, Pico pico, Croqui croqui, Setor setor})?
  _primeiroSetorComMapa(EstadoDatasetCaos estado) {
    for (final r in estado.conjuntoDados.picosBaixados) {
      final pico = r.pico;
      final croqui = r.croqui;
      if (pico == null || croqui == null) continue;
      for (final sg in pico.setoresOuGrupos) {
        if (sg.hasSetor() && sg.setor.conteudo.mapas.isNotEmpty) {
          return (
            id: r.id,
            pico: pico,
            croqui: croqui,
            setor: sg.setor.conteudo,
          );
        }
      }
    }
    return null;
  }

  static Map<String, ComunidadePico> _construirPacotesComunidade(
    List<ItemFilaInteracao> itens,
  ) {
    final porPico = <String, Map<String, List<ItemFilaInteracao>>>{};
    for (final item in itens) {
      porPico
          .putIfAbsent(item.picoId, () => <String, List<ItemFilaInteracao>>{})
          .putIfAbsent(item.escaladaUid, () => <ItemFilaInteracao>[])
          .add(item);
    }

    TipoAscensaoComunidade_Enum mapearAscensao(TipoAscensao? tipo) =>
        switch (tipo) {
          TipoAscensao.aVista => TipoAscensaoComunidade_Enum.A_VISTA,
          TipoAscensao.flash => TipoAscensaoComunidade_Enum.FLASH,
          TipoAscensao.trabalhado => TipoAscensaoComunidade_Enum.TRABALHADO,
          TipoAscensao.tentativa => TipoAscensaoComunidade_Enum.TENTATIVA,
          null => TipoAscensaoComunidade_Enum.INDEFINIDO,
        };

    CategoriaAlertaComunidade_Enum mapearCategoria(
      CategoriaAlertaSeguranca cat,
    ) => switch (cat) {
      CategoriaAlertaSeguranca.fauna => CategoriaAlertaComunidade_Enum.FAUNA,
      CategoriaAlertaSeguranca.rochaAgarraInstavel =>
        CategoriaAlertaComunidade_Enum.ROCHA_AGARRA_INSTAVEL,
      CategoriaAlertaSeguranca.protecaoPrecaria =>
        CategoriaAlertaComunidade_Enum.PROTECAO_PRECARIA,
      CategoriaAlertaSeguranca.exposicaoE4Mais =>
        CategoriaAlertaComunidade_Enum.EXPOSICAO_E4_MAIS,
    };

    final pacotes = <String, ComunidadePico>{};
    for (final picoEntry in porPico.entries) {
      final escaladas = <ComunidadeEscalada>[];
      for (final escEntry in picoEntry.value.entries) {
        final votos = <VotoGrauComunidade>[];
        final comentarios = <ComentarioComunidade>[];
        final alertas = <AlertaAtivoComunidade>[];
        for (final item in escEntry.value) {
          switch (item.tipo) {
            case TipoFilaInteracao.votoGrau:
              final voto = VotoGrauComunidade(
                autorIdPublico: item.autorIdPublico,
                tipoAscensao: mapearAscensao(item.tipoAscensao),
                criadoEm: item.criadoEm.toIso8601String(),
              );
              if (item.deltaGrau != null) voto.deltaGrau = item.deltaGrau!;
              if (item.grauSugerido != null) {
                voto.grauSugerido = item.grauSugerido!;
              }
              votos.add(voto);
            case TipoFilaInteracao.comentario:
              comentarios.add(
                ComentarioComunidade(
                  uid: item.id,
                  autorIdPublico: item.autorIdPublico,
                  autorNomePublico: item.autorNomePublico,
                  autorAvatarUrl: item.autorAvatarUrl ?? '',
                  tipoAscensao: mapearAscensao(item.tipoAscensao),
                  texto: item.textoComentario ?? '',
                  criadoEm: item.criadoEm.toIso8601String(),
                ),
              );
            case TipoFilaInteracao.alertaSeguranca:
              alertas.add(
                AlertaAtivoComunidade(
                  uid: item.alertaAlvoUid!,
                  categoria: mapearCategoria(item.categoriaAlerta!),
                  detalhe: item.textoComentario ?? '',
                  autorIdPublico: item.autorIdPublico,
                  autorNomePublico: item.autorNomePublico,
                  criadoEm: item.criadoEm.toIso8601String(),
                  confirmadoresUids: [item.autorIdPublico],
                ),
              );
            case TipoFilaInteracao.confirmacaoAlerta:
              break;
          }
        }
        escaladas.add(
          ComunidadeEscalada(
            escaladaUid: escEntry.key,
            votosGrau: votos,
            comentarios: comentarios,
            alertasAtivos: alertas,
          ),
        );
      }
      pacotes[picoEntry.key] = ComunidadePico(
        picoId: picoEntry.key,
        geradoEm: '2026-07-02T00:00:00Z',
        escaladas: escaladas,
      );
    }
    return pacotes;
  }

  /// Remove o diretório temporário criado e restaura singletons globais após a sessão.
  Future<void> limpar() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          null,
        );
    FeedbackOrchestrator.debugIsConfiguredOverride = null;
    ServicoCompartilhamento.restaurarPadrao();
    UrlLauncherPlatform.instance = _urlLauncherOriginal;
    GoogleMapsFlutterPlatform.instance = _mapaPlataformaOriginal;
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
    SeletorFotoPerfilNativo.redefinirParaTestes();
    ServicoClimaAltimetria.redefinirParaTestes();
    ServicoAutenticacaoLocal.redefinirParaTestes();
    RepositorioInteracoesViaMemoria.redefinirParaTestes();
    RepositorioCadernetaLocal.instancia = null;
    if (diretorioTemporario.existsSync()) {
      try {
        diretorioTemporario.deleteSync(recursive: true);
      } on FileSystemException {
        // Ignora bloqueio transitório de handle do Windows durante limpeza de diretório temporário.
      }
    }
  }
}
