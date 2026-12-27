// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/clima.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/clima_dinamico.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/identidade_perfil.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/interacoes_comunidade.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/midia_perfil.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/perfil.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/clima/decodificador_indice_dinamico.dart';

/// Micro-servidor HTTP local vinculado exclusivamente ao loopback (`127.0.0.1`)
/// para orquestrar OTP, OIDC `id_token` com `nonce` SHA-256, Refresh Token, Supabase PostgREST (`perfis`,
/// `cadenas`, `interacoes_comunidade`), catálogo Protobuf v5, índice dinâmico (`previsao.binarypb` e
/// `comunidade.binarypb`) e coleta de evidências do Smoke Test no CI.
class ServidorSmokeCi {
  /// Identificador determinístico do croqui Protobuf servido localmente durante o smoke test.
  static const String idCroquiSmoke = 'serra_smoke_ci';

  /// UID determinístico de 14 caracteres Base62 da via esportiva do croqui de smoke.
  static const String uidEscaladaSmoke = 'viaSmokeCi0001';

  /// Código OTP numérico de 6 dígitos aceito por `/auth/v1/verify` no smoke test.
  static const String codigoOtpSmoke = '654321';

  /// UID determinístico do alerta inicial criado por terceiro em [uidEscaladaSmoke].
  static const String uidAlertaInicialSmoke = 'altFaunaSmk001';

  /// Identificador público do terceiro autor do alerta semeado inicialmente.
  static const String autorIdOutroSmoke = 'autOutroSmk001';

  /// Caminho relativo da imagem PNG sintética do mapa do setor no croqui de smoke.
  static const String caminhoImagemMapaSmoke = 'mapas/setor_smoke.png';

  /// PNG 1x1 válido decodificável pelo codec gráfico nativo usado em croqui e fallback de avatar.
  static final Uint8List bytesPngMapaSmoke = Uint8List.fromList(const <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  static const String _caminhoRelativoCroqui =
      'croquis/serra_smoke_ci/compilado.binarypb';
  static const String _caminhoRelativoImagemMapa =
      'croquis/serra_smoke_ci/$caminhoImagemMapaSmoke';
  static final String _caminhoRelativoPrevisao = rotaObterPrevisaoPico
      .replaceFirst(RegExp(r'^/+'), '')
      .replaceAll('{pico_id}', idCroquiSmoke);
  static final String _caminhoRelativoComunidade = rotaObterComunidadePico
      .replaceFirst(RegExp(r'^/+'), '')
      .replaceAll('{pico_id}', idCroquiSmoke);

  final HttpServer _servidor;

  /// Token efêmero exigido para aceitar o relatório final em `/__smoke__/relatorio`.
  final String tokenEsperado;

  /// Atraso sintético opcional aplicado em `PUT /api/v1/perfil/midia/avatar.webp` para
  /// validar comportamento assíncrono de upload e timeout de invariantes em testes locais.
  final Duration atrasoUploadAvatar;

  final Uint8List _bytesCroqui;
  final Uint8List _bytesIndice;
  final Uint8List _bytesPrevisaoSmoke;
  final String _checksumPrevisaoSmoke;

  final Completer<Map<String, dynamic>> _completerRelatorio =
      Completer<Map<String, dynamic>>();

  bool _possuiPerfilRemoto = false;
  String _nomePerfilAtual = 'Escalador Smoke CI';
  String _autorIdPublicoAtual = 'autSmokeCi0001';
  String? _avatarUrlAtual;
  String? _clubeAssociacaoAtual;
  DateTime? _exclusaoAgendadaEm;
  String _idiomaPreferidoAtual = 'pt-BR';
  bool _modoOffline = false;
  final List<String> _scopesLogoutRecebidos = <String>[];
  int _escritasBloqueadasCarenciaPerfis = 0;
  int _escritasBloqueadasCarenciaCadenas = 0;
  int _escritasBloqueadasCarenciaInteracoes = 0;
  int _requisicoesBloqueadasOffline = 0;
  final Map<String, Uint8List> _avataresPorCaminho = <String, Uint8List>{};
  final Map<String, Map<String, dynamic>> _cadenasPorId =
      <String, Map<String, dynamic>>{};
  final List<Map<String, dynamic>> _interacoesComunidade =
      <Map<String, dynamic>>[];
  final Set<String> _emailsOtpSolicitados = <String>{};

  int _versaoComunidade = 1;
  DateTime _comunidadeGeradaEmUtc = DateTime.now().toUtc();
  Uint8List? _bytesComunidadeSmokeCache;
  String? _checksumComunidadeSmokeCache;
  late Uint8List _bytesIndiceDinamicoCache;
  late String _etagDinamicoAtual;

  int _contadorRenovacoes = 0;
  int _contadorFilaIds = 10;
  int _falhasEscritaFilaRestantes = 0;

  ServidorSmokeCi._(
    this._servidor,
    this.tokenEsperado,
    this._bytesCroqui,
    this._bytesIndice,
    this._bytesPrevisaoSmoke,
    this._checksumPrevisaoSmoke, {
    this.atrasoUploadAvatar = Duration.zero,
  }) {
    _interacoesComunidade.add(<String, dynamic>{
      'id': '00000000-0000-4000-8000-000000000001',
      'autor_id_publico': autorIdOutroSmoke,
      'autor_nome_publico': 'Escaladora Local',
      'pico_id': idCroquiSmoke,
      'escalada_uid': uidEscaladaSmoke,
      'tipo': 'ALERTA_SEGURANCA',
      'alerta_alvo_uid': uidAlertaInicialSmoke,
      'categoria_alerta': 'FAUNA',
      'texto_comentario': 'Marimbondos no crux',
      'criado_em': '2026-11-20T10:00:00.000Z',
    });
    _reconstruirSnapshotDinamico();
  }

  static CategoriaAlertaComunidade_Enum _categoriaAlertaProto(String? codigo) {
    return switch (codigo) {
      'FAUNA' => CategoriaAlertaComunidade_Enum.FAUNA,
      'ROCHA_AGARRA_INSTAVEL' =>
        CategoriaAlertaComunidade_Enum.ROCHA_AGARRA_INSTAVEL,
      'PROTECAO_PRECARIA' => CategoriaAlertaComunidade_Enum.PROTECAO_PRECARIA,
      'EXPOSICAO_E4_MAIS' => CategoriaAlertaComunidade_Enum.EXPOSICAO_E4_MAIS,
      _ => CategoriaAlertaComunidade_Enum.INDEFINIDO,
    };
  }

  void _reconstruirSnapshotDinamico({bool avancarVersao = false}) {
    if (avancarVersao) {
      _versaoComunidade++;
      final agora = DateTime.now().toUtc();
      final minimo = _comunidadeGeradaEmUtc.add(const Duration(seconds: 1));
      _comunidadeGeradaEmUtc = agora.isAfter(minimo) ? agora : minimo;
    }

    final visiveis = _interacoesComunidade
        .where((i) {
          if (i['pico_id'] != idCroquiSmoke) return false;
          if (_exclusaoAgendadaEm != null &&
              i['autor_id_publico'] == _autorIdPublicoAtual) {
            return false;
          }
          return true;
        })
        .toList(growable: false)
      ..sort(
        (a, b) => (a['criado_em'] as String).compareTo(
          b['criado_em'] as String,
        ),
      );

    final porEscalada = <String, List<Map<String, dynamic>>>{};
    for (final item in visiveis) {
      final uidVia = (item['escalada_uid'] as String?)?.trim() ?? '';
      if (uidVia.isEmpty) continue;
      porEscalada.putIfAbsent(uidVia, () => <Map<String, dynamic>>[]).add(item);
    }

    final escaladasProto = <ComunidadeEscalada>[];
    final uidsOrdenados = porEscalada.keys.toList()..sort();
    for (final uidVia in uidsOrdenados) {
      final itensVia = porEscalada[uidVia]!;
      final votosPorAutor = <String, VotoGrauComunidade>{};
      final comentarios = <ComentarioComunidade>[];
      final alertasBase = <String, Map<String, dynamic>>{};
      final ativoPorAlerta = <String, bool>{};
      final confirmadoresPorAlerta = <String, List<String>>{};

      for (final item in itensVia) {
        final tipo = item['tipo'] as String?;
        final autor = (item['autor_id_publico'] as String?)?.trim() ?? '';
        final criadoEm = (item['criado_em'] as String?)?.trim() ??
            _comunidadeGeradaEmUtc.toIso8601String();
        if (tipo == 'VOTO_GRAU') {
          final voto = VotoGrauComunidade(
            autorIdPublico: autor,
            criadoEm: criadoEm,
          );
          if (item['delta_grau'] is num) {
            voto.deltaGrau = (item['delta_grau'] as num).toInt();
          }
          if (item['grau_sugerido'] is num) {
            voto.grauSugerido = (item['grau_sugerido'] as num).toInt();
          }
          votosPorAutor[autor] = voto;
        } else if (tipo == 'COMENTARIO') {
          final texto = (item['texto_comentario'] as String?)?.trim() ?? '';
          if (texto.isEmpty) continue;
          final comentario = ComentarioComunidade(
            uid: (item['id'] as String).trim(),
            autorIdPublico: autor,
            autorNomePublico: autor == _autorIdPublicoAtual
                ? _nomePerfilAtual
                : ((item['autor_nome_publico'] as String?)?.trim() ?? ''),
            texto: texto,
            criadoEm: criadoEm,
          );
          final avatar = autor == _autorIdPublicoAtual
              ? _avatarUrlAtual
              : item['autor_avatar_url'] as String?;
          if (avatar != null && avatar.trim().isNotEmpty) {
            comentario.autorAvatarUrl = avatar.trim();
          }
          if (item['tipo_ascensao'] is num) {
            final estilo = TipoAscensaoComunidade_Enum.valueOf(
              (item['tipo_ascensao'] as num).toInt(),
            );
            if (estilo != null) {
              comentario.tipoAscensao = estilo;
            }
          }
          comentarios.add(comentario);
        } else if (tipo == 'ALERTA_SEGURANCA') {
          final alvoUid =
              ((item['alerta_alvo_uid'] as String?)?.trim().isNotEmpty ?? false)
                  ? (item['alerta_alvo_uid'] as String).trim()
                  : (item['id'] as String).trim();
          alertasBase[alvoUid] = item;
          ativoPorAlerta[alvoUid] = true;
          confirmadoresPorAlerta.putIfAbsent(alvoUid, () => <String>[]);
        } else if (tipo == 'CONFIRMACAO_ALERTA') {
          final alvoUid = (item['alerta_alvo_uid'] as String?)?.trim() ?? '';
          if (!alertasBase.containsKey(alvoUid)) continue;
          if (item['alerta_ativo'] == false) {
            ativoPorAlerta[alvoUid] = false;
          } else {
            ativoPorAlerta[alvoUid] = true;
            final autorCriador =
                (alertasBase[alvoUid]!['autor_id_publico'] as String?)?.trim();
            final lista = confirmadoresPorAlerta[alvoUid]!;
            if (autor.isNotEmpty &&
                autor != autorCriador &&
                !lista.contains(autor)) {
              lista.add(autor);
            }
          }
        }
      }

      final alertasAtivos = <AlertaAtivoComunidade>[];
      for (final entrada in alertasBase.entries) {
        if (ativoPorAlerta[entrada.key] != true) continue;
        final base = entrada.value;
        final autor = (base['autor_id_publico'] as String?)?.trim() ?? '';
        final alerta = AlertaAtivoComunidade(
          uid: entrada.key,
          categoria: _categoriaAlertaProto(base['categoria_alerta'] as String?),
          autorIdPublico: autor,
          autorNomePublico: autor == _autorIdPublicoAtual
              ? _nomePerfilAtual
              : ((base['autor_nome_publico'] as String?)?.trim() ?? ''),
          criadoEm: (base['criado_em'] as String?)?.trim() ??
              _comunidadeGeradaEmUtc.toIso8601String(),
          confirmadoresUids: confirmadoresPorAlerta[entrada.key] ?? const [],
        );
        final detalhe = (base['texto_comentario'] as String?)?.trim();
        if (detalhe != null && detalhe.isNotEmpty) {
          alerta.detalhe = detalhe;
        }
        alertasAtivos.add(alerta);
      }

      if (votosPorAutor.isNotEmpty ||
          comentarios.isNotEmpty ||
          alertasAtivos.isNotEmpty) {
        escaladasProto.add(
          ComunidadeEscalada(
            escaladaUid: uidVia,
            votosGrau: votosPorAutor.values,
            comentarios: comentarios,
            alertasAtivos: alertasAtivos,
          ),
        );
      }
    }

    if (escaladasProto.isNotEmpty) {
      final comunidade = ComunidadePico(
        picoId: idCroquiSmoke,
        geradoEm: _comunidadeGeradaEmUtc.toIso8601String(),
        escaladas: escaladasProto,
      );
      _bytesComunidadeSmokeCache = Uint8List.fromList(
        comunidade.writeToBuffer(),
      );
      _checksumComunidadeSmokeCache = sha256
          .convert(_bytesComunidadeSmokeCache!)
          .toString();
    } else {
      _bytesComunidadeSmokeCache = null;
      _checksumComunidadeSmokeCache = null;
    }

    final arquivosDinamicos = <ArtefatoDinamicoPico>[
      ArtefatoDinamicoPico(
        tipo: TipoArtefatoDinamico_Enum.PREVISAO,
        caminhoRelativo: _caminhoRelativoPrevisao,
        checksumSha256: _checksumPrevisaoSmoke,
      ),
      if (_checksumComunidadeSmokeCache != null)
        ArtefatoDinamicoPico(
          tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
          caminhoRelativo: _caminhoRelativoComunidade,
          checksumSha256: _checksumComunidadeSmokeCache!,
        ),
    ];

    final indiceDinamico = IndiceDinamico(
      geradoEm: _comunidadeGeradaEmUtc.toIso8601String(),
      resumosPicos: [
        ResumoDinamicoPico(
          picoId: idCroquiSmoke,
          atualizadoEm: '2026-12-19T14:00:00Z',
          alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
          arquivos: arquivosDinamicos,
        ),
      ],
    );
    _bytesIndiceDinamicoCache = Uint8List.fromList(
      indiceDinamico.writeToBuffer(),
    );
    final hashIndice = sha256
        .convert(_bytesIndiceDinamicoCache)
        .toString()
        .substring(0, 12);
    _etagDinamicoAtual = '"etag-dinamico-smoke-ci-v$_versaoComunidade-$hashIndice"';
  }

  /// Porta TCP efêmera alocada em `127.0.0.1`.
  int get porta => _servidor.port;

  /// URI base acessível no próprio host ou iOS Simulator (`http://127.0.0.1:<porta>`).
  Uri get uriLocalHost => Uri.parse('http://127.0.0.1:$porta');

  /// URI base acessível a partir do Android Emulator (`http://10.0.2.2:<porta>`).
  Uri get uriEmuladorAndroid => Uri.parse('http://10.0.2.2:$porta');

  static (Uint8List, Uint8List, Uint8List, String) _gerarArtefatosProtobufSmoke() {
    final via = ViaEsportiva()
      ..nome = 'Aresta da Vitória'
      ..dificuldade = GrauVia_GrauVia.BR_7A
      ..destaque = true
      ..extensao = 22
      ..descricao = 'Via esportiva determinística para validação de smoke pós-build.';

    final poiVia = Mapa_PontoDeInteresse(
      id: '1',
      uid: 'poiSmokeVia001',
      poligono: BoundingPoligono(
        coordenadas: <int>[300, 350, 420, 350, 420, 480, 300, 480],
      ),
    );
    final refVia = Mapa_Referencia()
      ..alvoUid = uidEscaladaSmoke
      ..pontosUids.add('poiSmokeVia001');
    final mapaSetor = Mapa()
      ..caminhoImagemMapa = caminhoImagemMapaSmoke
      ..larguraMapa = 1000
      ..alturaMapa = 1000
      ..pontosDeInteresse.add(poiVia)
      ..referencias.add(refVia);

    final setor = Setor()
      ..uid = 'setSmokeCi0001'
      ..nome = 'Setor Principal Smoke'
      ..descricao = 'Trilha plana de 5 minutos.'
      ..mapas.add(mapaSetor)
      ..escaladas.add(
        Escalada()
          ..uid = uidEscaladaSmoke
          ..viaEsportiva = via,
      );

    final pico = Pico()
      ..nome = 'Serra do Smoke'
      ..descricao = 'Pico determinístico do servidor local de CI.'
      ..estado = 'MG'
      ..cidade = 'Santana do Riacho'
      ..setoresOuGrupos.add(
        SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setor),
      );

    final checksumMapa = sha256.convert(bytesPngMapaSmoke).toString();
    final croqui = Croqui()
      ..id = idCroquiSmoke
      ..uid = 'crqSmokeCi0001'
      ..nome = 'Serra do Smoke'
      ..arquivosExternos.add(
        ArquivoExterno()
          ..caminho = caminhoImagemMapaSmoke
          ..checksumSha256 = checksumMapa,
      )
      ..picos.add(pico);

    final bytesCroqui = croqui.writeToBuffer();
    final checksumCroqui = sha256.convert(bytesCroqui).toString();

    final resumo = ResumoCroqui()
      ..id = idCroquiSmoke
      ..nome = 'Serra do Smoke'
      ..caminhoRelativo = _caminhoRelativoCroqui
      ..checksumSha256Croqui = checksumCroqui
      ..precomputados = (PrecomputadosResumoCroqui()
        ..totalSetores = 1
        ..totalEscaladas = 1
        ..totalEsportivas = 1);

    final indice = Indice()..croquis.add(resumo);
    final previsao = PrevisaoPicoDetalhada(
      picoId: idCroquiSmoke,
      geradoEm: '2026-12-19T14:00:00Z',
      series: [
        SeriePrevisaoFonte(
          fonteId: 'open_meteo_ecmwf',
          nomeFonte: 'ECMWF IFS',
          coletadoEm: '2026-12-19T14:00:00Z',
          rodadaModeloUtc: '2026-12-19T12:00:00Z',
          inicioUtc: '2026-12-19T12:00:00Z',
          passoHoras: 1,
          horizonteHoras: 24,
          resolucaoNativaHoras: 1,
          tempC: [23.5, 22.0],
          chuvaMm: [0.0, 0.2],
          codigoWmo: [0, 1],
        ),
      ],
    );
    final bytesPrevisao = Uint8List.fromList(previsao.writeToBuffer());
    final checksumPrevisao = sha256.convert(bytesPrevisao).toString();
    return (bytesCroqui, indice.writeToBuffer(), bytesPrevisao, checksumPrevisao);
  }

  /// Inicia o servidor em `127.0.0.1` (porta `0` efêmera por padrão).
  static Future<ServidorSmokeCi> iniciar({
    required String tokenEsperado,
    int porta = 0,
    Duration atrasoUploadAvatar = Duration.zero,
  }) async {
    final httpServer = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      porta,
    );
    final (bytesCroqui, bytesIndice, bytesPrevisao, checksumPrevisao) =
        _gerarArtefatosProtobufSmoke();
    final instancia = ServidorSmokeCi._(
      httpServer,
      tokenEsperado.trim(),
      bytesCroqui,
      bytesIndice,
      bytesPrevisao,
      checksumPrevisao,
      atrasoUploadAvatar: atrasoUploadAvatar,
    );
    httpServer.listen(instancia._tratarRequisicao);
    return instancia;
  }

  /// Aguarda a chegada do relatório estruturado enviado pelo aplicativo sob teste.
  Future<Map<String, dynamic>> aguardarRelatorio({
    Duration timeout = const Duration(seconds: 120),
  }) {
    return _completerRelatorio.future.timeout(timeout);
  }

  /// Encerra imediatamente o socket de escuta HTTP.
  Future<void> encerrar() async {
    await _servidor.close(force: true);
  }

  static String _codificarBase64UrlSemPadding(Map<String, dynamic> jsonMap) {
    return base64Url
        .encode(utf8.encode(jsonEncode(jsonMap)))
        .replaceAll('=', '');
  }

  Future<Map<String, dynamic>> _lerJsonCorpo(HttpRequest req) async {
    final texto = await utf8.decoder.bind(req).join();
    if (texto.trim().isEmpty) {
      return <String, dynamic>{};
    }
    final decodificado = jsonDecode(texto);
    if (decodificado is Map<String, dynamic>) {
      return decodificado;
    }
    return <String, dynamic>{};
  }

  Future<void> _responderJson(
    HttpResponse res,
    int statusCode,
    Object corpo,
  ) async {
    res.statusCode = statusCode;
    res.headers.contentType = ContentType.json;
    res.write(jsonEncode(corpo));
    await res.close();
  }

  Map<String, dynamic> _montarPayloadSessao({
    required String accessToken,
    required String refreshToken,
    String email = 'smoke-ci@arestaclimb.com',
  }) {
    return <String, dynamic>{
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'token_type': 'bearer',
      'expires_in': 3600,
      'user': <String, dynamic>{
        'id': 'usr_smoke_ci',
        'email': email,
        'user_metadata': _possuiPerfilRemoto
            ? <String, dynamic>{
                'autor_id_publico': _autorIdPublicoAtual,
                'autor_nome_publico': _nomePerfilAtual,
                'full_name': _nomePerfilAtual,
                if (_avatarUrlAtual != null) 'avatar_url': _avatarUrlAtual,
                if (_clubeAssociacaoAtual != null)
                  'clube_associacao': _clubeAssociacaoAtual,
              }
            : const <String, dynamic>{},
      },
    };
  }

  static bool _itemCasaComFiltrosPostgrest(
    Map<String, dynamic> item,
    Map<String, String> query,
  ) {
    for (final entrada in query.entries) {
      final campo = entrada.key;
      if (campo == 'order' || campo == 'select' || campo == 'on_conflict') {
        continue;
      }
      final condicao = entrada.value;
      final valorItem = item[campo]?.toString();
      if (condicao.startsWith('eq.')) {
        if (valorItem != condicao.substring(3)) return false;
      } else if (condicao.startsWith('in.(') && condicao.endsWith(')')) {
        final lista = condicao
            .substring(4, condicao.length - 1)
            .split(',')
            .map((e) => e.trim())
            .toSet();
        if (valorItem == null || !lista.contains(valorItem)) return false;
      }
    }
    return true;
  }

  static bool _possuiBearerValido(HttpRequest req) {
    final auth = req.headers.value(HttpHeaders.authorizationHeader) ?? '';
    return auth.startsWith('Bearer ') && auth.trim().length > 7;
  }

  Future<void> _tratarRequisicao(HttpRequest req) async {
    final caminho = req.uri.path;
    try {
      if (req.method == 'POST' && caminho == '/__smoke__/configurar-offline') {
        final corpo = await _lerJsonCorpo(req);
        _modoOffline = corpo['offline'] == true;
        await _responderJson(req.response, 200, <String, dynamic>{
          'offline': _modoOffline,
        });
        return;
      }

      if (req.method == 'GET' && caminho == '/__smoke__/estado-exclusao') {
        await req.drain<void>();
        await _responderJson(req.response, 200, <String, dynamic>{
          'em_carencia': _exclusaoAgendadaEm != null,
          'exclusao_agendada_em':
              _exclusaoAgendadaEm?.toUtc().toIso8601String(),
          'idioma_preferido': _idiomaPreferidoAtual,
          'scopes_logout': List<String>.from(_scopesLogoutRecebidos),
          'escritas_bloqueadas_carencia': <String, int>{
            'perfis': _escritasBloqueadasCarenciaPerfis,
            'cadenas': _escritasBloqueadasCarenciaCadenas,
            'interacoes_comunidade': _escritasBloqueadasCarenciaInteracoes,
          },
          'requisicoes_bloqueadas_offline': _requisicoesBloqueadasOffline,
        });
        return;
      }

      if (_modoOffline && !caminho.startsWith('/__smoke__/')) {
        _requisicoesBloqueadasOffline++;
        final socket = await req.response.detachSocket(writeHeaders: false);
        socket.destroy();
        return;
      }

      if (req.method == 'GET' && caminho == '/indice.binarypb') {
        await req.drain<void>();
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType.binary;
        req.response.headers.set('etag', '"etag-smoke-ci-v1"');
        req.response.add(_bytesIndice);
        await req.response.close();
        return;
      }

      if (req.method == 'GET' && caminho == '/$_caminhoRelativoCroqui') {
        await req.drain<void>();
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType.binary;
        req.response.add(_bytesCroqui);
        await req.response.close();
        return;
      }

      if (req.method == 'GET' && caminho == '/$_caminhoRelativoImagemMapa') {
        await req.drain<void>();
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType('image', 'png');
        req.response.add(bytesPngMapaSmoke);
        await req.response.close();
        return;
      }

      if (req.method == 'PUT' && caminho == rotaEnviarAvatarMidiaPerfil) {
        if (atrasoUploadAvatar > Duration.zero) {
          await Future<void>.delayed(atrasoUploadAvatar);
        }
        if (_exclusaoAgendadaEm != null) {
          await req.drain<void>();
          await _responderJson(req.response, 403, <String, dynamic>{
            'erro': 'conta_em_carencia',
            'mensagem': 'Conta em carência de exclusão.',
          });
          return;
        }
        final bytes = await req.fold<List<int>>(
          <int>[],
          (acc, c) => acc..addAll(c),
        );
        final dados = Uint8List.fromList(bytes);
        final hashHex = sha256.convert(dados).toString();
        final chaveR2 = construirChaveR2MidiaPerfil(_autorIdPublicoAtual);
        _avataresPorCaminho[chaveR2] = dados;
        final hostReq =
            req.headers.value(HttpHeaders.hostHeader) ?? '127.0.0.1:$porta';
        final urlPublica = construirUrlPublicaMidiaPerfil(
          _autorIdPublicoAtual,
          hashHex,
          baseUrl: 'http://$hostReq',
        );
        await _responderJson(req.response, 200, <String, dynamic>{
          'autor_id_publico': _autorIdPublicoAtual,
          'avatar_url': urlPublica,
          'sha256': hashHex,
          'tamanho_bytes': dados.length,
        });
        return;
      }

      if (req.method == 'DELETE' && caminho == rotaRemoverMidiaPerfil) {
        await req.drain<void>();
        if (_exclusaoAgendadaEm != null) {
          await _responderJson(req.response, 403, <String, dynamic>{
            'erro': 'conta_em_carencia',
            'mensagem': 'Conta em carência de exclusão.',
          });
          return;
        }
        final prefixo = construirPrefixoR2MidiaPerfil(_autorIdPublicoAtual);
        final chaves = _avataresPorCaminho.keys
            .where((k) => k.startsWith(prefixo))
            .toList();
        for (final k in chaves) {
          _avataresPorCaminho.remove(k);
        }
        await _responderJson(req.response, 200, <String, dynamic>{
          'autor_id_publico': _autorIdPublicoAtual,
          'arquivos_removidos': chaves.length,
        });
        return;
      }

      if (req.method == 'GET' && caminho.startsWith('/perfil/')) {
        await req.drain<void>();
        final chaveRelativa = caminho.substring(1);
        final bytes = _avataresPorCaminho[chaveRelativa] ?? bytesPngMapaSmoke;
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType('image', 'webp');
        req.response.add(bytes);
        await req.response.close();
        return;
      }

      if (req.method == 'GET' && caminho == rotaObterIndiceDinamico) {
        await req.drain<void>();
        if (req.headers.value(HttpHeaders.ifNoneMatchHeader)?.trim() ==
            _etagDinamicoAtual) {
          req.response.statusCode = HttpStatus.notModified;
          req.response.headers.set('etag', _etagDinamicoAtual);
          await req.response.close();
          return;
        }
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.set('content-type', 'application/x-protobuf');
        req.response.headers.set('etag', _etagDinamicoAtual);
        req.response.add(_bytesIndiceDinamicoCache);
        await req.response.close();
        return;
      }

      if (req.method == 'GET' && caminho == '/$_caminhoRelativoPrevisao') {
        await req.drain<void>();
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.set('content-type', 'application/x-protobuf');
        req.response.add(_bytesPrevisaoSmoke);
        await req.response.close();
        return;
      }

      if (req.method == 'GET' && caminho == '/$_caminhoRelativoComunidade') {
        await req.drain<void>();
        final bytesComunidade = _bytesComunidadeSmokeCache;
        if (bytesComunidade == null) {
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
          return;
        }
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.set('content-type', 'application/x-protobuf');
        req.response.add(bytesComunidade);
        await req.response.close();
        return;
      }

      if (req.method == 'GET' && caminho == rotaConsultarHistoricoChuvaPicos) {
        await req.drain<void>();
        await _responderJson(req.response, 200, const <dynamic>[]);
        return;
      }

      if (req.method == 'GET' &&
          caminho == rotaConsultarSnapshotsAltimetriaPicos) {
        await req.drain<void>();
        await _responderJson(req.response, 200, <Map<String, dynamic>>[
          <String, dynamic>{
            'slot': 'atual',
            'gerado_em': DateTime.now().toUtc().toIso8601String(),
            'altimetria_por_pico': <String, dynamic>{
              idCroquiSmoke: const <String, int>{
                'altitude_base_m': 820,
                'altitude_pico_m': 1150,
              },
            },
          },
        ]);
        return;
      }

      if (req.method == 'POST' && caminho == '/__smoke__/oidc-token') {
        final corpo = await _lerJsonCorpo(req);
        final rawNonce = (corpo['rawNonce'] as String?)?.trim() ?? 'smoke-nonce';
        var nonceHash = (corpo['nonceHash'] as String?)?.trim() ?? '';
        if (nonceHash.isEmpty) {
          nonceHash = sha256.convert(utf8.encode(rawNonce)).toString();
        }
        final agoraSeg = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final headerB64 = _codificarBase64UrlSemPadding(<String, dynamic>{
          'alg': 'HS256',
          'typ': 'JWT',
        });
        final payloadB64 = _codificarBase64UrlSemPadding(<String, dynamic>{
          'iss': 'https://accounts.google.com',
          'sub': 'google-smoke-uid-001',
          'aud': (corpo['webClientId'] as String?) ?? 'smoke-client-id',
          'email': 'smoke-ci@arestaclimb.com',
          'email_verified': true,
          'name': _nomePerfilAtual,
          'nonce': nonceHash,
          'iat': agoraSeg,
          'exp': agoraSeg + 3600,
        });
        final assinaturaB64 = base64Url
            .encode(sha256.convert(utf8.encode('$headerB64.$payloadB64')).bytes)
            .replaceAll('=', '');
        final jwt = '$headerB64.$payloadB64.$assinaturaB64';
        await _responderJson(req.response, 200, <String, dynamic>{
          'idToken': jwt,
          'nonce': rawNonce,
          'email': 'smoke-ci@arestaclimb.com',
          'nomeExibicao': _nomePerfilAtual,
          'cancelado': false,
        });
        return;
      }

      if (req.method == 'POST' &&
          caminho == '/__smoke__/falhar-proxima-escrita-fila') {
        final corpo = await _lerJsonCorpo(req);
        final qtd = (corpo['quantidade'] as num?)?.toInt() ?? 1;
        _falhasEscritaFilaRestantes += qtd > 0 ? qtd : 1;
        await _responderJson(req.response, 200, <String, dynamic>{
          'falhasArmadas': _falhasEscritaFilaRestantes,
        });
        return;
      }

      if (req.method == 'POST' && caminho == '/auth/v1/otp') {
        final corpo = await _lerJsonCorpo(req);
        final email = (corpo['email'] as String?)?.trim() ?? '';
        if (email.isEmpty || !email.contains('@')) {
          await _responderJson(req.response, 400, <String, dynamic>{
            'error_code': 'validation_failed',
            'msg': 'Unable to validate email address: invalid format',
          });
          return;
        }
        _emailsOtpSolicitados.add(email);
        await _responderJson(req.response, 200, const <String, dynamic>{});
        return;
      }

      if (req.method == 'POST' && caminho == '/auth/v1/verify') {
        final corpo = await _lerJsonCorpo(req);
        final tipo = (corpo['type'] as String?)?.trim() ?? '';
        final email = (corpo['email'] as String?)?.trim() ?? '';
        final token = (corpo['token'] as String?)?.trim() ?? '';
        if (tipo != 'email' || token != codigoOtpSmoke || email.isEmpty) {
          await _responderJson(req.response, 401, <String, dynamic>{
            'error_code': 'otp_expired',
            'msg': 'Token has expired or is invalid',
          });
          return;
        }
        await _responderJson(
          req.response,
          200,
          _montarPayloadSessao(
            accessToken: 'jwt-supabase-smoke-otp',
            refreshToken: 'refresh-smoke-otp-001',
            email: email,
          ),
        );
        return;
      }

      if (req.method == 'POST' && caminho == '/auth/v1/token') {
        final grantType = req.uri.queryParameters['grant_type'] ?? 'id_token';
        final corpo = await _lerJsonCorpo(req);

        if (grantType == 'refresh_token') {
          final refresh = (corpo['refresh_token'] as String?)?.trim() ?? '';
          if (refresh.isEmpty) {
            await _responderJson(req.response, 401, <String, dynamic>{
              'error_code': 'refresh_token_not_found',
              'msg': 'Invalid Refresh Token',
            });
            return;
          }
          await _responderJson(
            req.response,
            200,
            _montarPayloadSessao(
              accessToken: 'jwt-supabase-smoke-renovado-${++_contadorRenovacoes}',
              refreshToken: 'refresh-smoke-renovado-$_contadorRenovacoes',
            ),
          );
          return;
        }

        if (grantType != 'id_token') {
          await _responderJson(req.response, 400, <String, dynamic>{
            'error_code': 'unsupported_grant_type',
            'msg': 'Grant type não suportado: $grantType',
          });
          return;
        }

        final idToken = (corpo['id_token'] as String?)?.trim() ?? '';
        final rawNonce = (corpo['nonce'] as String?)?.trim() ?? '';
        final partes = idToken.split('.');
        if (partes.length != 3) {
          await _responderJson(req.response, 401, <String, dynamic>{
            'error_code': 'bad_jwt',
            'msg': 'Formato de id_token inválido.',
          });
          return;
        }
        final payload = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(partes[1]))),
        ) as Map<String, dynamic>;
        final nonceClaim = (payload['nonce'] as String?) ?? '';
        if (rawNonce.isEmpty || nonceClaim.isEmpty) {
          await _responderJson(req.response, 401, <String, dynamic>{
            'error_code': 'bad_jwt',
            'msg': 'Nonce obrigatório ausente na validação de id_token.',
          });
          return;
        }
        final hashEsperado = sha256.convert(utf8.encode(rawNonce)).toString();
        if (nonceClaim != rawNonce && nonceClaim != hashEsperado) {
          await _responderJson(req.response, 401, <String, dynamic>{
            'error_code': 'bad_jwt',
            'msg': 'Vínculo criptográfico de nonce inválido.',
          });
          return;
        }

        await _responderJson(
          req.response,
          200,
          _montarPayloadSessao(
            accessToken: 'jwt-supabase-smoke-sessao',
            refreshToken: 'refresh-smoke-oidc-001',
          ),
        );
        return;
      }

      if (req.method == 'POST' && caminho == rotaEncerrarSessaoAuth) {
        await req.drain<void>();
        if (!_possuiBearerValido(req)) {
          await _responderJson(req.response, 401, <String, dynamic>{
            'msg': 'JWT ausente para encerramento de sessão.',
          });
          return;
        }
        final escopo = (req.uri.queryParameters['scope'] ?? 'local').trim();
        _scopesLogoutRecebidos.add(escopo.isEmpty ? 'local' : escopo);
        req.response.statusCode = 204;
        await req.response.close();
        return;
      }

      if (caminho == rotaConsultarPerfis) {
        if (req.method == 'GET') {
          await req.drain<void>();
          if (!_possuiPerfilRemoto) {
            await _responderJson(req.response, 200, const <dynamic>[]);
            return;
          }
          await _responderJson(req.response, 200, <Map<String, dynamic>>[
            <String, dynamic>{
              'user_id': 'usr_smoke_ci',
              'autor_id_publico': _autorIdPublicoAtual,
              'autor_nome_publico': _nomePerfilAtual,
              'avatar_url': _avatarUrlAtual,
              'clube_associacao': _clubeAssociacaoAtual,
              'exclusao_agendada_em':
                  _exclusaoAgendadaEm?.toUtc().toIso8601String(),
              'idioma_preferido': _idiomaPreferidoAtual,
            },
          ]);
          return;
        }
        if (_exclusaoAgendadaEm != null) {
          await req.drain<void>();
          _escritasBloqueadasCarenciaPerfis++;
          await _responderJson(req.response, 403, <String, dynamic>{
            'code': '42501',
            'message': 'Conta em carência de exclusão.',
          });
          return;
        }
        final corpo = await _lerJsonCorpo(req);
        final novoNome = (corpo['autor_nome_publico'] as String?)?.trim();
        final novoAutorId = (corpo['autor_id_publico'] as String?)?.trim();
        if (novoNome != null && novoNome.isNotEmpty) {
          _nomePerfilAtual = novoNome;
          _possuiPerfilRemoto = true;
        }
        if (novoAutorId != null && novoAutorId.isNotEmpty) {
          _autorIdPublicoAtual = novoAutorId;
        }
        if (corpo.containsKey('avatar_url')) {
          final novoAvatar = (corpo['avatar_url'] as String?)?.trim();
          _avatarUrlAtual =
              (novoAvatar != null && novoAvatar.isNotEmpty) ? novoAvatar : null;
        }
        if (corpo.containsKey('clube_associacao')) {
          final novoClube = (corpo['clube_associacao'] as String?)?.trim();
          _clubeAssociacaoAtual =
              (novoClube != null && novoClube.isNotEmpty) ? novoClube : null;
        }
        if (corpo.containsKey('idioma_preferido')) {
          final novoIdioma = (corpo['idioma_preferido'] as String?)?.trim();
          if (novoIdioma != null && novoIdioma.isNotEmpty) {
            _idiomaPreferidoAtual = novoIdioma;
          }
        }
        await _responderJson(req.response, 200, <dynamic>[]);
        return;
      }

      if (caminho == '/rest/v1/cadenas') {
        if (req.method == 'GET') {
          await req.drain<void>();
          await _responderJson(
            req.response,
            200,
            _cadenasPorId.values.toList(growable: false),
          );
          return;
        }
        if (_exclusaoAgendadaEm != null) {
          await req.drain<void>();
          _escritasBloqueadasCarenciaCadenas++;
          await _responderJson(req.response, 403, <String, dynamic>{
            'code': '42501',
            'message': 'Conta em carência de exclusão.',
          });
          return;
        }
        if (req.method == 'POST') {
          final texto = await utf8.decoder.bind(req).join();
          if (texto.trim().isNotEmpty) {
            final decodificado = jsonDecode(texto);
            final itens = decodificado is List<dynamic>
                ? decodificado
                : <dynamic>[decodificado];
            for (final item in itens.whereType<Map<String, dynamic>>()) {
              final id = (item['id'] as String?)?.trim() ?? '';
              if (id.isNotEmpty) {
                _cadenasPorId[id] = Map<String, dynamic>.from(item);
              }
            }
          }
          await _responderJson(req.response, 201, const <dynamic>[]);
          return;
        }
        if (req.method == 'DELETE') {
          await req.drain<void>();
          final filtroId = req.uri.queryParameters['id'] ?? '';
          if (filtroId.startsWith('eq.')) {
            _cadenasPorId.remove(filtroId.substring(3));
          }
          req.response.statusCode = 204;
          await req.response.close();
          return;
        }
      }

      if (caminho == rotaListarInteracoesComunidade) {
        if (req.method == 'GET') {
          await req.drain<void>();
          if (!_possuiBearerValido(req)) {
            await _responderJson(req.response, 401, <String, dynamic>{
              'msg': 'JWT ausente para consulta autenticada de interacoes_comunidade.',
            });
            return;
          }
          final meusAlertasUids = _interacoesComunidade
              .where(
                (i) =>
                    i['tipo'] == 'ALERTA_SEGURANCA' &&
                    i['autor_id_publico'] == _autorIdPublicoAtual,
              )
              .map((i) => (i['alerta_alvo_uid'] ?? i['id']).toString())
              .toSet();
          final filtrados = _interacoesComunidade
              .where((i) {
                final ehDoAutor =
                    i['autor_id_publico'] == _autorIdPublicoAtual;
                final ehConfirmacaoEmAlertaDoAutor =
                    i['tipo'] == 'CONFIRMACAO_ALERTA' &&
                    meusAlertasUids.contains(i['alerta_alvo_uid']?.toString());
                if (!ehDoAutor && !ehConfirmacaoEmAlertaDoAutor) {
                  return false;
                }
                return _itemCasaComFiltrosPostgrest(i, req.uri.queryParameters);
              })
              .toList(growable: false)
            ..sort(
              (a, b) => (a['criado_em'] as String).compareTo(
                b['criado_em'] as String,
              ),
            );
          await _responderJson(req.response, 200, filtrados);
          return;
        }

        if (_exclusaoAgendadaEm != null) {
          await req.drain<void>();
          _escritasBloqueadasCarenciaInteracoes++;
          await _responderJson(req.response, 403, <String, dynamic>{
            'code': '42501',
            'message': 'Conta em carência de exclusão.',
          });
          return;
        }

        if (_falhasEscritaFilaRestantes > 0) {
          _falhasEscritaFilaRestantes--;
          await req.drain<void>();
          await _responderJson(req.response, 503, <String, dynamic>{
            'erro': 'Indisponibilidade transitória simulada pelo Smoke CI',
          });
          return;
        }

        if (req.method == 'POST') {
          final texto = await utf8.decoder.bind(req).join();
          if (texto.trim().isNotEmpty) {
            final decodificado = jsonDecode(texto);
            final itens = decodificado is List<dynamic>
                ? decodificado
                : <dynamic>[decodificado];
            final validados = <Map<String, dynamic>>[];
            for (final bruto in itens.whereType<Map<String, dynamic>>()) {
              if (bruto.containsKey('status')) {
                await _responderJson(req.response, 400, <String, dynamic>{
                  'code': 'PGRST204',
                  'message': 'Coluna legada status não existe em interacoes_comunidade.',
                });
                return;
              }
              final picoId = (bruto['pico_id'] as String?)?.trim() ?? '';
              if (!DecodificadorIndiceDinamico.regexPicoIdValido.hasMatch(
                picoId,
              )) {
                await _responderJson(req.response, 400, <String, dynamic>{
                  'code': '23502',
                  'message': 'pico_id obrigatório ou inválido em interacoes_comunidade.',
                });
                return;
              }
              final mapa = Map<String, dynamic>.from(bruto);
              final id = (mapa['id'] as String?)?.trim() ?? '';
              if (id.isEmpty) {
                mapa['id'] =
                    '00000000-0000-4000-8000-${(++_contadorFilaIds).toString().padLeft(12, '0')}';
              }
              mapa['pico_id'] = picoId;
              mapa['criado_em'] ??= DateTime.now().toUtc().toIso8601String();
              validados.add(mapa);
            }
            _interacoesComunidade.addAll(validados);
            _reconstruirSnapshotDinamico(avancarVersao: true);
          }
          await _responderJson(req.response, 201, const <dynamic>[]);
          return;
        }

        if (req.method == 'PATCH') {
          final corpo = await _lerJsonCorpo(req);
          if (corpo.containsKey('status')) {
            await _responderJson(req.response, 400, <String, dynamic>{
              'code': 'PGRST204',
              'message': 'Coluna legada status não existe em interacoes_comunidade.',
            });
            return;
          }
          for (final item in _interacoesComunidade) {
            if (_itemCasaComFiltrosPostgrest(item, req.uri.queryParameters)) {
              for (final entry in corpo.entries) {
                if (entry.value == null) {
                  item.remove(entry.key);
                } else {
                  item[entry.key] = entry.value;
                }
              }
            }
          }
          _reconstruirSnapshotDinamico(avancarVersao: true);
          req.response.statusCode = 204;
          await req.response.close();
          return;
        }

        if (req.method == 'DELETE') {
          await req.drain<void>();
          _interacoesComunidade.removeWhere(
            (i) => _itemCasaComFiltrosPostgrest(i, req.uri.queryParameters),
          );
          _reconstruirSnapshotDinamico(avancarVersao: true);
          req.response.statusCode = 204;
          await req.response.close();
          return;
        }
      }

      if (req.method == 'POST' && caminho == rotaAgendarExclusaoMinhaConta) {
        await req.drain<void>();
        if (!_possuiBearerValido(req)) {
          await _responderJson(req.response, 401, <String, dynamic>{
            'msg': 'JWT ausente para agendamento de exclusão.',
          });
          return;
        }
        if (!_possuiPerfilRemoto) {
          await _responderJson(req.response, 404, <String, dynamic>{
            'code': 'PT404',
            'message': 'Perfil não encontrado para agendamento de exclusão.',
          });
          return;
        }
        _exclusaoAgendadaEm ??= DateTime.now().toUtc().add(
          const Duration(days: 7),
        );
        _reconstruirSnapshotDinamico(avancarVersao: true);
        await _responderJson(req.response, 200, <String, dynamic>{
          'exclusao_agendada_em': _exclusaoAgendadaEm!.toIso8601String(),
        });
        return;
      }

      if (req.method == 'POST' && caminho == rotaCancelarExclusaoMinhaConta) {
        await req.drain<void>();
        if (!_possuiBearerValido(req)) {
          await _responderJson(req.response, 401, <String, dynamic>{
            'msg': 'JWT ausente para cancelamento de exclusão.',
          });
          return;
        }
        if (!_possuiPerfilRemoto) {
          await _responderJson(req.response, 404, <String, dynamic>{
            'code': 'PT404',
            'message': 'Perfil não encontrado para cancelamento de exclusão.',
          });
          return;
        }
        _exclusaoAgendadaEm = null;
        _reconstruirSnapshotDinamico(avancarVersao: true);
        req.response.statusCode = 204;
        await req.response.close();
        return;
      }

      if (caminho == '/auth/v1/user') {
        final corpo = await _lerJsonCorpo(req);
        final data = corpo['data'];
        if (data is Map<String, dynamic>) {
          final nome = (data['autor_nome_publico'] as String?)?.trim();
          final autorId = (data['autor_id_publico'] as String?)?.trim();
          final avatar = (data['avatar_url'] as String?)?.trim();
          if (nome != null && nome.isNotEmpty) {
            _nomePerfilAtual = nome;
          }
          if (autorId != null && autorId.isNotEmpty) {
            _autorIdPublicoAtual = autorId;
          }
          if (avatar != null && avatar.isNotEmpty) {
            _avatarUrlAtual = avatar;
          }
        }
        await _responderJson(req.response, 200, <String, dynamic>{
          'id': 'usr_smoke_ci',
        });
        return;
      }

      if (req.method == 'POST' && caminho == '/__smoke__/relatorio') {
        final corpo = await _lerJsonCorpo(req);
        if (corpo['token'] != tokenEsperado) {
          await _responderJson(req.response, 403, <String, dynamic>{
            'erro': 'Token de smoke inválido.',
          });
          return;
        }
        await _responderJson(req.response, 200, <String, dynamic>{'ok': true});
        if (!_completerRelatorio.isCompleted) {
          _completerRelatorio.complete(corpo);
        }
        return;
      }

      await req.drain<void>();
      await _responderJson(req.response, 200, <String, dynamic>{'ok': true});
    } catch (e) {
      await _responderJson(req.response, 500, <String, dynamic>{
        'erro': e.toString(),
      });
    }
  }
}
