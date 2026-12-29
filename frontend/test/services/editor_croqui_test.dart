// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Suíte de testes do EditorDeCroqui.
/// Testa lógica de modos (oficial, editor, experimental), resolução híbrida de conexão e caminhos.
library;

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import '../fakes/path_provider_platform_fake.dart';
import '../fakes/cliente_http_fake.dart';

void main() {
  late EditorDeCroqui editor;

  setUp(() {
    editor = EditorDeCroqui();
  });

  // ---------------------------------------------------------------------------
  // activeBaseUrl
  // ---------------------------------------------------------------------------

  group('activeBaseUrl', () {
    test('deve retornar URL oficial quando sem editor ou experimental', () {
      expect(editor.activeBaseUrl, RemoteConfigService.instance.officialServerUrl);
    });

    test('deve retornar a URL do editor quando configurada', () {
      editor.isExperimentalMode.value = true;
      editor.editorUrl.value = 'http://meuservidor.local:8080';
      expect(editor.activeBaseUrl, 'http://meuservidor.local:8080');
    });



    test('deve normalizar URLs sem scheme adicionando https://', () {
      editor.isExperimentalMode.value = true;
      editor.editorUrl.value = 'aresta-climb.github.io/aresta_serving';
      expect(
        editor.activeBaseUrl,
        'https://aresta-climb.github.io/aresta_serving',
      );
    });
  });

  // ---------------------------------------------------------------------------
  // Normalização e Extração de Código de Sessão
  // ---------------------------------------------------------------------------

  group('Normalização e Extração de Código', () {
    test('deve normalizar códigos de 8 caracteres em minúsculas sem hifens', () {
      expect(EditorDeCroqui.normalizarCodigo('K9X2-P83A'), 'k9x2p83a');
      expect(EditorDeCroqui.normalizarCodigo('  k9x2-p83a  '), 'k9x2p83a');
      expect(EditorDeCroqui.normalizarCodigo('k9x2 p83a'), 'k9x2p83a');
      expect(EditorDeCroqui.normalizarCodigo('k9x2p83a'), 'k9x2p83a');
      expect(EditorDeCroqui.normalizarCodigo('ABCDEFGH'), 'abcdefgh');
      expect(EditorDeCroqui.normalizarCodigo('abcd-efgh'), 'abcdefgh');
    });

    test('deve formatar código adicionando hífen no meio', () {
      expect(EditorDeCroqui.formatarCodigo('k9x2p83a'), 'k9x2-p83a');
      expect(EditorDeCroqui.formatarCodigo('K9X2P83A'), 'k9x2-p83a');
      expect(EditorDeCroqui.formatarCodigo('k9x2-p83a'), 'k9x2-p83a');
      expect(EditorDeCroqui.formatarCodigo('abcdefgh'), 'abcd-efgh');
      expect(EditorDeCroqui.formatarCodigo('curto'), 'curto');
    });

    test('deve extrair código de URL canônica previa.arestaclimb.com (com e sem hífen)', () {
      // Formato contínuo: abcdefgh
      expect(
        EditorDeCroqui.extrairCodigoPrevia('https://previa.arestaclimb.com/k9x2p83a'),
        'k9x2p83a',
      );
      expect(
        EditorDeCroqui.extrairCodigoPrevia('https://previa.arestaclimb.com/abcdefgh'),
        'abcdefgh',
      );

      // Formato com hífen: abcd-efgh
      expect(
        EditorDeCroqui.extrairCodigoPrevia('https://previa.arestaclimb.com/k9x2-p83a'),
        'k9x2p83a',
      );
      expect(
        EditorDeCroqui.extrairCodigoPrevia('https://previa.arestaclimb.com/abcd-efgh'),
        'abcdefgh',
      );

      // Sem https://
      expect(
        EditorDeCroqui.extrairCodigoPrevia('previa.arestaclimb.com/k9x2-p83a'),
        'k9x2p83a',
      );
      expect(
        EditorDeCroqui.extrairCodigoPrevia('previa.arestaclimb.com/abcdefgh'),
        'abcdefgh',
      );
      expect(
        EditorDeCroqui.extrairCodigoPrevia('previa.arestaclimb.com/abcd-efgh'),
        'abcdefgh',
      );

      expect(
        EditorDeCroqui.extrairCodigoPrevia('aresta://previa/k9x2-p83a'),
        isNull,
      );

      // Código digitado diretamente
      expect(EditorDeCroqui.extrairCodigoPrevia('k9x2-p83a'), 'k9x2p83a');
      expect(EditorDeCroqui.extrairCodigoPrevia('k9x2p83a'), 'k9x2p83a');
      expect(EditorDeCroqui.extrairCodigoPrevia('abcd-efgh'), 'abcdefgh');
      expect(EditorDeCroqui.extrairCodigoPrevia('abcdefgh'), 'abcdefgh');
      expect(EditorDeCroqui.extrairCodigoPrevia('  ABCD-EFGH  '), 'abcdefgh');

      // URLs inválidas / não relacionadas
      expect(EditorDeCroqui.extrairCodigoPrevia('http://192.168.1.50:8421'), isNull);
      expect(EditorDeCroqui.extrairCodigoPrevia('https://outrodominio.com/k9x2p83a'), isNull);
      expect(EditorDeCroqui.extrairCodigoPrevia(''), isNull);
      expect(EditorDeCroqui.extrairCodigoPrevia('curto'), isNull);
      expect(EditorDeCroqui.extrairCodigoPrevia('codigo-muito-longo-invalido'), isNull);
      expect(EditorDeCroqui.extrairCodigoPrevia('k9x2!p83a'), isNull);
    });

    test('deve gerar URL canônica de prévia com hífen por padrão e sem hífen opcionalmente', () {
      expect(
        EditorDeCroqui.urlPreviaParaCodigo('k9x2p83a'),
        'https://previa.arestaclimb.com/k9x2-p83a',
      );
      expect(
        EditorDeCroqui.urlPreviaParaCodigo('k9x2-p83a'),
        'https://previa.arestaclimb.com/k9x2-p83a',
      );
      expect(
        EditorDeCroqui.urlPreviaParaCodigo('abcdefgh'),
        'https://previa.arestaclimb.com/abcd-efgh',
      );
      expect(
        EditorDeCroqui.urlPreviaParaCodigo('abcdefgh', comHifen: false),
        'https://previa.arestaclimb.com/abcdefgh',
      );
      // Códigos de Pull Request >= 8 caracteres (unbounded)
      expect(EditorDeCroqui.formatarCodigo('pr000042'), 'pr00-0042');
      expect(EditorDeCroqui.formatarCodigo('pr1234567'), 'pr12-34567');
      expect(EditorDeCroqui.extrairCodigoPrevia('pr00-0042'), 'pr000042');
      expect(EditorDeCroqui.extrairCodigoPrevia('pr12-34567'), 'pr1234567');
      expect(
        EditorDeCroqui.extrairCodigoPrevia('https://previa.arestaclimb.com/pr12-34567'),
        'pr1234567',
      );
      expect(
        EditorDeCroqui.extrairCodigoPrevia('https://previa.arestaclimb.com/resumo/pr00-0042'),
        isNull,
      );
      expect(EditorDeCroqui.ehCodigoPullRequest('pr00-0042'), isTrue);
      expect(EditorDeCroqui.ehCodigoPullRequest('https://previa.arestaclimb.com/pr12-34567'), isTrue);
      expect(EditorDeCroqui.ehCodigoPullRequest('k9x2-p83a'), isFalse);
      expect(
        EditorDeCroqui.extrairCodigoPreviaDeLink('aresta://previa/pr00-0042'),
        'pr000042',
      );
      expect(
        EditorDeCroqui.extrairCodigoPreviaDeLink('https://previa.arestaclimb.com/k9x2-p83a'),
        'k9x2p83a',
      );
    });
  });

  // ---------------------------------------------------------------------------
  // Resolução Híbrida de Conexão (Smart LAN-First)
  // ---------------------------------------------------------------------------

  group('Resolução Híbrida (Smart LAN-First)', () {
    test('deve resolver para LAN local quando o handshake local responder 200', () async {
      final mockClient = ClienteHttpFake.comRequisicao((request) async {
        if (request.url.path == '/k9x2p83a/meta') {
          return http.Response(
            jsonEncode({
              'codigo': 'k9x2p83a',
              'ipLocal': '192.168.1.50',
              'portaLocal': 8421,
              'urlLocal': 'http://192.168.1.50:8421',
              'editorConectado': true,
            }),
            200,
          );
        }
        if (request.url.host == '192.168.1.50' && request.url.path == '/handshake') {
          return http.Response(jsonEncode({'status': 'conectado'}), 200);
        }
        return http.Response('Not Found', 404);
      });

      final urlResolvida = await editor.resolverUrlHibrida(
        'k9x2-p83a',
        client: ClienteHttpAresta.paraTestes(mockClient),
      );

      expect(urlResolvida, 'http://192.168.1.50:8421');
    });

    test('deve derivar urlLocal de ipLocal e portaLocal RFC-1918 em GET /{codigo}/meta quando urlLocal vier nulo', () async {
      final mockClient = ClienteHttpFake.comRequisicao((request) async {
        if (request.url.path == '/k9x2p83a/meta') {
          return http.Response(
            jsonEncode({
              'codigo': 'k9x2p83a',
              'ipLocal': '172.20.10.4',
              'portaLocal': 8421,
            }),
            200,
          );
        }
        if (request.url.host == '172.20.10.4' && request.url.path == '/handshake') {
          return http.Response(jsonEncode({'status': 'conectado'}), 200);
        }
        return http.Response('Not Found', 404);
      });

      final urlResolvida = await editor.resolverUrlHibrida(
        'k9x2-p83a',
        client: ClienteHttpAresta.paraTestes(mockClient),
      );

      expect(urlResolvida, 'http://172.20.10.4:8421');
    });

    test('deve descartar urlLocal fora de RFC-1918 ou origem suja sem sondar /handshake e manter relay previa.arestaclimb.com', () async {
      final urlsMaliciosas = <String>[
        'http://127.0.0.1:8421',
        'http://169.254.169.254:8080',
        'http://8.8.8.8:8421',
        'http://172.32.0.1:8421',
        'http://192.168.1.50:80',
        'https://192.168.1.50:8421',
        'http://admin@192.168.1.50:8421',
        'http://192.168.1.50:8421/subrota',
        'http://192.168.1.50:8421?x=1',
      ];

      for (final urlSuspeita in urlsMaliciosas) {
        var sondouHandshake = false;
        final mockClient = ClienteHttpFake.comRequisicao((request) async {
          if (request.url.path == '/k9x2p83a/meta') {
            return http.Response(
              jsonEncode({
                'codigo': 'k9x2p83a',
                'urlLocal': urlSuspeita,
              }),
              200,
            );
          }
          if (request.url.path.contains('handshake')) {
            sondouHandshake = true;
            return http.Response(jsonEncode({'status': 'conectado'}), 200);
          }
          return http.Response('Not Found', 404);
        });

        final urlResolvida = await editor.resolverUrlHibrida(
          'k9x2-p83a',
          client: ClienteHttpAresta.paraTestes(mockClient),
        );

        expect(
          sondouHandshake,
          isFalse,
          reason: 'Não pode sondar /handshake para $urlSuspeita',
        );
        expect(urlResolvida, 'https://previa.arestaclimb.com/k9x2-p83a');
      }
    });

    test('deve rejeitar /handshake HTTP 200 de portal cativo sem JSON status conectado e cair para o relay', () async {
      final mockClient = ClienteHttpFake.comRequisicao((request) async {
        if (request.url.path == '/k9x2p83a/meta') {
          return http.Response(
            jsonEncode({
              'codigo': 'k9x2p83a',
              'urlLocal': 'http://10.0.0.25:8421',
            }),
            200,
          );
        }
        if (request.url.host == '10.0.0.25' && request.url.path == '/handshake') {
          return http.Response('<html>Portal Cativo</html>', 200);
        }
        return http.Response('Not Found', 404);
      });

      final urlResolvida = await editor.resolverUrlHibrida(
        'k9x2-p83a',
        client: ClienteHttpAresta.paraTestes(mockClient),
      );

      expect(urlResolvida, 'https://previa.arestaclimb.com/k9x2-p83a');
    });

    test('deve fazer fallback para Cloudflare Relay quando a LAN falhar ou der timeout', () async {
      final mockClient = ClienteHttpFake.comRequisicao((request) async {
        if (request.url.path == '/k9x2p83a/meta') {
          return http.Response(
            jsonEncode({
              'codigo': 'k9x2p83a',
              'urlLocal': 'http://192.168.1.50:8421',
            }),
            200,
          );
        }
        if (request.url.host == '192.168.1.50') {
          throw Exception('Timeout / Rede inalcançável');
        }
        return http.Response('Not Found', 404);
      });

      final urlResolvida = await editor.resolverUrlHibrida(
        'k9x2-p83a',
        client: ClienteHttpAresta.paraTestes(mockClient),
      );

      expect(urlResolvida, 'https://previa.arestaclimb.com/k9x2-p83a');
    });

    test('deve retornar URL direta quando não for código de prévia', () async {
      final urlResolvida = await editor.resolverUrlHibrida('http://192.168.1.100:9000');
      expect(urlResolvida, 'http://192.168.1.100:9000');
    });
  });

  // ---------------------------------------------------------------------------
  // isEditorActive
  // ---------------------------------------------------------------------------

  group('isEditorActive', () {
    test('deve ser falso no estado inicial', () {
      expect(editor.isEditorActive, isFalse);
    });

    test('deve ser verdadeiro quando modo experimental está ativo', () {
      editor.isExperimentalMode.value = true;
      expect(editor.isEditorActive, isTrue);
    });

    test('deve ser falso quando editorUrl é null e experimental é false', () {
      editor.editorUrl.value = null;
      editor.isExperimentalMode.value = false;
      expect(editor.isEditorActive, isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  // downloadsPath
  // ---------------------------------------------------------------------------

  group('downloadsPath', () {
    const docsPath = '/data/user/0/app/files';

    test('modo oficial: deve retornar caminho padrão de downloads', () {
      expect(editor.downloadsPath(docsPath), '$docsPath/downloads');
    });

    test('modo experimental: deve retornar caminho experimental', () {
      editor.isExperimentalMode.value = true;
      expect(
        editor.downloadsPath(docsPath),
        '$docsPath/editor/experimental/downloads',
      );
    });

    test('deve priorizar experimental sobre editorUrl quando ambos ativos', () {
      editor.editorUrl.value = 'http://editor.local';
      editor.isExperimentalMode.value = true;
      expect(
        editor.downloadsPath(docsPath),
        '$docsPath/editor/experimental/downloads',
      );
    });
  });

  // ---------------------------------------------------------------------------
  // indicePath
  // ---------------------------------------------------------------------------

  group('indicePath', () {
    const docsPath = '/data/user/0/app/files';

    test('modo oficial: deve retornar caminho padrão do índice', () {
      expect(editor.indicePath(docsPath), '$docsPath/indice.binarypb');
    });

    test('modo experimental: deve retornar caminho experimental do índice', () {
      editor.isExperimentalMode.value = true;
      expect(
        editor.indicePath(docsPath),
        '$docsPath/editor/experimental/indice.binarypb',
      );
    });
  });

  group('catalogoPath', () {
    const docsPath = '/data/user/0/app/files';

    test('modo oficial: deve retornar caminho padrão do catálogo', () {
      expect(editor.catalogoPath(docsPath), '$docsPath/catalogo.db');
    });

    test('modo experimental: deve retornar caminho experimental do catálogo', () {
      editor.isExperimentalMode.value = true;
      expect(
        editor.catalogoPath(docsPath),
        '$docsPath/editor/experimental/catalogo.db',
      );
    });
  });

  // ---------------------------------------------------------------------------
  // isExperimentalMode / editorUrl / isDevModeEnabled notificadores
  // ---------------------------------------------------------------------------

  group('Notificadores de estado', () {
    test('editorUrl deve notificar ouvintes quando alterado', () {
      bool notified = false;
      editor.editorUrl.addListener(() => notified = true);

      editor.editorUrl.value = 'http://novo.local';

      expect(notified, isTrue);
    });

    test('isExperimentalMode deve notificar ouvintes quando alterado', () {
      bool notified = false;
      editor.isExperimentalMode.addListener(() => notified = true);

      editor.isExperimentalMode.value = true;

      expect(notified, isTrue);
    });

    test('setDevMode deve atualizar isDevModeEnabled imediatamente', () async {
      expect(editor.isDevModeEnabled.value, isFalse);
      editor.isDevModeEnabled.value = true;
      expect(editor.isDevModeEnabled.value, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // WebSocket Live Reload Eventos
  // ---------------------------------------------------------------------------

  group('WebSocket Live Reload', () {
    test('LiveReloadEvent deve armazenar setorId e timestamp corretamente', () {
      final now = DateTime.now();
      final evento = LiveReloadEvent(setorId: 'setor_123', timestamp: now);
      expect(evento.setorId, 'setor_123');
      expect(evento.timestamp, now);
    });

    test('LiveReloadEvent.deMensagem deve decodificar payload valido de recarregamento', () {
      final evento = LiveReloadEvent.deMensagem('{"tipo": "recarregar", "setor": "setor_abc"}');
      expect(evento, isNotNull);
      expect(evento!.setorId, 'setor_abc');

      final invalido = LiveReloadEvent.deMensagem('mensagem_invalida');
      expect(invalido, isNull);
    });

    test('eventoLiveReload notificador deve disparar quando novo evento for emitido', () {
      LiveReloadEvent? recebido;
      editor.eventoLiveReload.addListener(() {
        recebido = editor.eventoLiveReload.value;
      });

      final now = DateTime.now();
      editor.eventoLiveReload.value = LiveReloadEvent(
        setorId: 'br_mg_ferros_setor1',
        timestamp: now,
      );

      expect(recebido, isNotNull);
      expect(recebido!.setorId, 'br_mg_ferros_setor1');
      expect(recebido!.timestamp, now);
    });

    test('iniciarEscutaLiveReload e encerrarEscutaLiveReload devem lidar com URLs invalidas e fechar conexao sem excecao', () {
      expect(() => editor.iniciarEscutaLiveReload('https://url-invalida-sem-codigo.com'), returnsNormally);
      expect(() => editor.iniciarEscutaLiveReload('https://previa.arestaclimb.com/k9x2-p83a'), returnsNormally);
      expect(() => editor.iniciarEscutaLiveReload('https://previa.arestaclimb.com/pr00-0042'), returnsNormally);
      expect(editor.isLiveReloadConectado, isFalse);
      expect(() => editor.encerrarEscutaLiveReload(), returnsNormally);
    });

    test('dispararPulsoRecarregamento deve incrementar notificadorGatilhoRecarregamento', () {
      expect(editor.notificadorGatilhoRecarregamento.value, 0);
      editor.dispararPulsoRecarregamento();
      expect(editor.notificadorGatilhoRecarregamento.value, 1);
    });

    test('notificarSessaoExperimentalExpirada deve incrementar notificadorSessaoExpirada', () {
      expect(editor.notificadorSessaoExpirada.value, 0);
      editor.notificarSessaoExperimentalExpirada();
      expect(editor.notificadorSessaoExpirada.value, 1);
    });
  });

  group('Detecção de URL Experimental (isUrlExperimental)', () {
    test('deve retornar true para URLs previa.arestaclimb.com', () {
      editor.isExperimentalMode.value = false;
      expect(
        EditorDeCroqui.isUrlExperimental('https://previa.arestaclimb.com/blo5-uw8c/indice.binarypb'),
        isTrue,
      );
      expect(
        EditorDeCroqui.isUrlExperimental('aresta://previa/blo5-uw8c'),
        isFalse,
      );
    });

    test('deve retornar true para IPs privados de LAN local', () {
      editor.isExperimentalMode.value = false;
      expect(
        EditorDeCroqui.isUrlExperimental('http://192.168.1.50:8421/indice.binarypb'),
        isTrue,
      );
      expect(
        EditorDeCroqui.isUrlExperimental('http://10.0.2.2:8156/indice.binarypb'),
        isTrue,
      );
      expect(
        EditorDeCroqui.isUrlExperimental('http://172.16.0.10:8080/indice.binarypb'),
        isTrue,
      );
    });

    test('deve retornar false para CDN oficial quando isExperimentalMode é false e true quando isExperimentalMode é true', () {
      editor.isExperimentalMode.value = false;
      expect(
        EditorDeCroqui.isUrlExperimental('https://serving.arestaclimb.com/v4/indice.binarypb'),
        isFalse,
      );
      expect(
        EditorDeCroqui.isUrlExperimental('http://127.0.0.1:8080/v3/indice.binarypb'),
        isFalse,
      );

      editor.isExperimentalMode.value = true;
      expect(
        EditorDeCroqui.isUrlExperimental('http://127.0.0.1:8080/v3/indice.binarypb'),
        isTrue,
      );
    });
  });

  group('nukeExperimentalData', () {
    test(
      'deve aguardar aoAntesDeLimparDadosExperimentais antes de excluir a pasta experimental',
      () async {
        final dirTemp =
            await Directory.systemTemp.createTemp('editor_nuke_test_');
        addTearDown(() async {
          if (dirTemp.existsSync()) {
            dirTemp.deleteSync(recursive: true);
          }
        });
        PathProviderPlatform.instance = PathProviderPlatformFake(dirTemp.path);

        final pastaExperimental =
            Directory('${dirTemp.path}/editor/experimental')
              ..createSync(recursive: true);
        final arquivoCatalogo = File('${pastaExperimental.path}/catalogo.db')
          ..writeAsBytesSync([1, 2, 3]);

        final ordemEventos = <String>[];
        var arquivoExistiaAoFechar = false;
        editor.aoAntesDeLimparDadosExperimentais = () async {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          arquivoExistiaAoFechar = arquivoCatalogo.existsSync();
          ordemEventos.add('fechou_catalogo');
        };
        editor.isExperimentalMode.addListener(() {
          if (!editor.isExperimentalMode.value) {
            ordemEventos.add('desativou_modo_experimental');
          }
        });

        editor.isExperimentalMode.value = true;
        await editor.nukeExperimentalData();

        expect(arquivoExistiaAoFechar, isTrue);
        expect(pastaExperimental.existsSync(), isFalse);
        expect(
          ordemEventos,
          equals(['fechou_catalogo', 'desativou_modo_experimental']),
        );
      },
    );

    test(
      'activateExperimental atualiza editorUrl e grava configuração em disco antes de notificar isExperimentalMode',
      () async {
        final dirTemp =
            await Directory.systemTemp.createTemp('editor_activate_order_');
        addTearDown(() async {
          editor.encerrarEscutaLiveReload();
          if (dirTemp.existsSync()) {
            dirTemp.deleteSync(recursive: true);
          }
        });
        PathProviderPlatform.instance = PathProviderPlatformFake(dirTemp.path);

        String? baseUrlObservadaNoListener;
        bool configJaPersistidaNoListener = false;
        editor.isExperimentalMode.addListener(() {
          if (editor.isExperimentalMode.value) {
            baseUrlObservadaNoListener = editor.activeBaseUrl;
            final arqConfig = File('${dirTemp.path}/editor_config.yaml');
            configJaPersistidaNoListener = arqConfig.existsSync() &&
                arqConfig.readAsStringSync().contains('isExperimental: true');
          }
        });

        await editor.activateExperimental(
          url: 'https://previa.arestaclimb.com/pr00-0042',
        );

        expect(
          baseUrlObservadaNoListener,
          equals('https://previa.arestaclimb.com/pr00-0042'),
        );
        expect(configJaPersistidaNoListener, isTrue);
      },
    );

    test(
      'ciclo completo de persistência YAML, migração de JSON legado, loadFromDisk, setDevMode, disconnect, hasExperimentalData, LiveReload WebSocket real e tratamento de erros de I/O',
      () async {
        final dirTemp =
            await Directory.systemTemp.createTemp('editor_full_lifecycle_');
        addTearDown(() async {
          editor.encerrarEscutaLiveReload();
          if (dirTemp.existsSync()) {
            dirTemp.deleteSync(recursive: true);
          }
        });
        PathProviderPlatform.instance = PathProviderPlatformFake(dirTemp.path);

        expect(EditorDeCroqui.instance, same(editor));
        expect(EditorDeCroqui.instanciaOuNula, same(editor));

        final clienteBrokerFora = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async => throw const SocketException('broker fora')),
        );
        expect(
          await editor.resolverUrlHibrida('k9x2-p83a', client: clienteBrokerFora),
          equals('https://previa.arestaclimb.com/k9x2-p83a'),
        );
        // Também exercita parâmetro client padrão
        expect(
          await editor.resolverUrlHibrida('k9x2-p83a'),
          equals('https://previa.arestaclimb.com/k9x2-p83a'),
        );
        expect(
          LiveReloadEvent.deMensagem(
            '{"evento": "recarregar", "dados": {"id_croqui": "pico_ws"}}',
          )?.setorId,
          equals('pico_ws'),
        );
        expect(LiveReloadEvent.deMensagem('{"tipo": "ignorar"}'), isNull);

        // 1. hasExperimentalData + limpeza de pasta edited/
        expect(await editor.hasExperimentalData(), isFalse);
        Directory('${dirTemp.path}/editor/experimental')
            .createSync(recursive: true);
        File('${dirTemp.path}/editor/experimental/indice.binarypb')
            .writeAsBytesSync([1, 2, 3]);
        Directory('${dirTemp.path}/edited').createSync(recursive: true);
        expect(await editor.hasExperimentalData(), isTrue);

        // 2. setDevMode + disconnect + loadFromDisk (com migração de editor_config.json antigo)
        File('${dirTemp.path}/editor_config.json').writeAsStringSync('{}');
        await editor.setDevMode(true);
        await editor.activateExperimental(url: '192.168.1.77:8421');
        expect(editor.editorUrl.value, equals('http://192.168.1.77:8421'));
        await editor.disconnect();
        expect(editor.isExperimentalMode.value, isFalse);

        final editorRecarregado = EditorDeCroqui(
          intervaloReconexaoLiveReload: const Duration(milliseconds: 20),
        );
        await editorRecarregado.loadFromDisk();
        expect(
          File('${dirTemp.path}/editor_config.json').existsSync(),
          isFalse,
        );
        expect(editorRecarregado.isDevModeEnabled.value, isTrue);
        expect(
          editorRecarregado.editorUrl.value,
          equals('http://192.168.1.77:8421'),
        );

        // 3. loadFromDisk com modo experimental ativo executa nukeExperimentalData compulsório
        await editorRecarregado.activateExperimental(url: '10.0.0.5:8421');
        final editorBoot = EditorDeCroqui(
          intervaloReconexaoLiveReload: const Duration(milliseconds: 20),
        );
        await editorBoot.loadFromDisk();
        expect(editorBoot.isExperimentalMode.value, isFalse);
        expect(Directory('${dirTemp.path}/edited').existsSync(), isFalse);

        // 4. YAML inválido ou vazio em _readConfig
        File('${dirTemp.path}/editor_config.yaml').writeAsStringSync('   ');
        await editorBoot.loadFromDisk();
        File('${dirTemp.path}/editor_config.yaml')
            .writeAsStringSync('::::yaml_corrompido[');
        await editorBoot.loadFromDisk();

        // 5. Servidor WebSocket real em localhost: conexão, evento Live Reload e reconexão automática após fechamento
        var conexoesWs = 0;
        final servidorWs =
            await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => servidorWs.close(force: true));
        servidorWs.listen((req) async {
          if (req.uri.path == '/events' &&
              WebSocketTransformer.isUpgradeRequest(req)) {
            conexoesWs++;
            final ws = await WebSocketTransformer.upgrade(req);
            ws.add('{"tipo":"recarregar","setor":"setor_real"}');
            await Future<void>.delayed(const Duration(milliseconds: 10));
            await ws.close();
          } else {
            req.response.statusCode = 404;
            await req.response.close();
          }
        });

        editorBoot.isExperimentalMode.value = true;
        editorBoot.iniciarEscutaLiveReload(
          'http://127.0.0.1:${servidorWs.port}',
        );
        await Future<void>.delayed(const Duration(milliseconds: 80));
        expect(editorBoot.eventoLiveReload.value?.setorId, equals('setor_real'));
        expect(conexoesWs, greaterThanOrEqualTo(2));
        editorBoot.encerrarEscutaLiveReload();

        // 6. Falha de I/O no PathProvider exercita blocos defensivos de leitura/escrita/limpeza
        PathProviderPlatform.instance = PathProviderPlatformFake(
          dirTemp.path,
          erroDocumentos: const FileSystemException('Falha simulada de disco'),
        );
        expect(await editorBoot.hasExperimentalData(), isFalse);
        await editorBoot.setDevMode(false);
        await editorBoot.loadFromDisk();
        await editorBoot.nukeExperimentalData();
      },
    );
  });

  group('Comportamento do Modo Experimental', () {
    late Directory dirExperimental;

    setUp(() async {
      dirExperimental = await Directory.systemTemp.createTemp(
        'editor_experimental_mode_',
      );
      PathProviderPlatform.instance = PathProviderPlatformFake(
        dirExperimental.path,
      );
    });

    tearDown(() async {
      final limpeza = EditorDeCroqui();
      await limpeza.nukeExperimentalData();
      excluirDiretorioTemporarioSeguro(dirExperimental);
    });

    test(
      'activateExperimental ativa isExperimentalMode e configura a URL sem expiração temporizada',
      () async {
        final editorExp = EditorDeCroqui();

        await editorExp.activateExperimental(url: 'https://test.local');

        expect(editorExp.isExperimentalMode.value, isTrue);
        expect(editorExp.editorUrl.value, 'https://test.local');

        await editorExp.disconnect();
        expect(editorExp.isExperimentalMode.value, isFalse);
        expect(editorExp.editorUrl.value, 'https://test.local');
      },
    );

    test(
      'loadFromDisk executa Nuke compulsório se isExperimental estiver salvo no boot (Sessão Volátil)',
      () async {
        final editorExp = EditorDeCroqui();
        await editorExp.activateExperimental(url: 'https://test.local');
        expect(editorExp.isExperimentalMode.value, isTrue);

        final novoEditor = EditorDeCroqui();
        await novoEditor.loadFromDisk();

        expect(novoEditor.isExperimentalMode.value, isFalse);
        expect(novoEditor.editorUrl.value, isNull);
      },
    );

    test(
      'disconnect desliga isExperimentalMode mas mantém a URL configurada',
      () async {
        final editorExp = EditorDeCroqui();
        await editorExp.activateExperimental(url: 'https://test.local');
        expect(editorExp.isExperimentalMode.value, isTrue);
        expect(editorExp.editorUrl.value, 'https://test.local');

        await editorExp.disconnect();
        expect(editorExp.isExperimentalMode.value, isFalse);
        expect(editorExp.editorUrl.value, 'https://test.local');
      },
    );

    test(
      'nukeExperimentalData limpa totalmente o estado e configurações',
      () async {
        final editorExp = EditorDeCroqui();
        await editorExp.activateExperimental(url: 'someUrl');
        expect(editorExp.isExperimentalMode.value, isTrue);
        expect(editorExp.editorUrl.value, isNotNull);

        await editorExp.nukeExperimentalData();

        expect(editorExp.isExperimentalMode.value, isFalse);
        expect(editorExp.editorUrl.value, isNull);
      },
    );

    test(
      'nukeExperimentalData desativa isExperimentalMode antes ou simultaneamente a anular editorUrl para evitar caminhos invalidos',
      () async {
        final editorExp = EditorDeCroqui();
        await editorExp.activateExperimental(url: 'http://test.local');

        bool? modoExperimentalQuandoUrlFicouNula;
        editorExp.editorUrl.addListener(() {
          if (editorExp.editorUrl.value == null) {
            modoExperimentalQuandoUrlFicouNula =
                editorExp.isExperimentalMode.value;
          }
        });

        await editorExp.nukeExperimentalData();
        expect(
          modoExperimentalQuandoUrlFicouNula,
          isFalse,
          reason:
              'isExperimentalMode deve ser desativado antes ou em conjunto com a limpeza de editorUrl',
        );
      },
    );

    test(
      'activateExperimental adiciona http:// se a URL não tiver esquema',
      () async {
        final editorExp = EditorDeCroqui();

        await editorExp.activateExperimental(url: '10.0.2.2:8156');
        expect(editorExp.editorUrl.value, 'http://10.0.2.2:8156');

        await editorExp.activateExperimental(url: 'http://192.168.1.5:8000');
        expect(editorExp.editorUrl.value, 'http://192.168.1.5:8000');

        await editorExp.activateExperimental(url: 'https://meuserver.com');
        expect(editorExp.editorUrl.value, 'https://meuserver.com');
      },
    );
  });
}
