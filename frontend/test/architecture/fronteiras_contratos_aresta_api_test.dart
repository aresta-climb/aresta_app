// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Suíte arquitetural que garante o cumprimento do Princípio XIII:
/// 1. Ausência total de infraestrutura `supabase/`, `cloudflare/` ou `docs/arquitetura/sql/` em `aresta_app`.
/// 2. Ausência de contratos `.proto` locais fora do submódulo `lib/aresta_api/`.
/// 3. Proibição de URLs de servidores ou rotas REST próprias do ecossistema hardcoded em `lib/`
///    fora dos artefatos compilados em `lib/aresta_api/openapi/generated/dart/`.
void main() {
  Directory resolverRaizFrontend() {
    final atual = Directory.current;
    if (File('${atual.path}/pubspec.yaml').existsSync()) {
      return atual;
    }
    final sub = Directory('${atual.path}/frontend');
    if (sub.existsSync()) {
      return sub;
    }
    return atual;
  }

  bool ehLinhaDeComentario(String linha) {
    final limpa = linha.trimLeft();
    return limpa.startsWith('//') ||
        limpa.startsWith('/*') ||
        limpa.startsWith('*');
  }

  const trechosProibidosForaDeArestaApi = <String>[
    '.supabase.co',
    'catalogo.arestaclimb.com',
    'previa.arestaclimb.com',
    'feedback.arestaclimb.com',
    'dinamico.arestaclimb.com',
    'perfil.arestaclimb.com',
    'serving.arestaclimb.com/perfil/',
    '/rest/v1/',
    '/functions/v1/',
    '/auth/v1/',
    '/storage/v1/',
    '/api/v1/perfil/',
    '/v1/indice.binarypb',
    '/v1/sem_wn3/',
    '/v1/picos/',
    '/v2/consenso/',
    '/v2/meta/',
    '/LICENCA.txt',
  ];

  group('Fronteiras de Repositório e Contratos Canônicos (aresta_api)', () {
    test(
      'Repositório aresta_app não deve conter pastas supabase/, cloudflare/ ou docs/arquitetura/sql/',
      () {
        final raizFrontend = resolverRaizFrontend();
        final raizRepo = raizFrontend.parent;

        final caminhosProibidos = <Directory>[
          Directory('${raizRepo.path}/supabase'),
          Directory('${raizRepo.path}/cloudflare'),
          Directory('${raizRepo.path}/docs/arquitetura/sql'),
          Directory('${raizFrontend.path}/supabase'),
          Directory('${raizFrontend.path}/cloudflare'),
        ];

        final encontrados = caminhosProibidos
            .where((dir) => dir.existsSync())
            .map((dir) => dir.path.replaceAll('\\', '/'))
            .toList();

        expect(
          encontrados,
          isEmpty,
          reason:
              'Infraestrutura Supabase/Cloudflare e migrations SQL devem residir exclusivamente em aresta_backend:\n'
              '${encontrados.join('\n')}',
        );
      },
    );

    test(
      'Nenhum arquivo .proto deve existir fora do submódulo lib/aresta_api/',
      () {
        final raizFrontend = resolverRaizFrontend();
        final raizRepo = raizFrontend.parent;
        final protosForaDeArestaApi = <String>[];

        for (final entidade in raizRepo.listSync(recursive: true, followLinks: false)) {
          if (entidade is! File || !entidade.path.endsWith('.proto')) {
            continue;
          }
          final caminho = entidade.path.replaceAll('\\', '/');
          if (caminho.contains('/.git/') ||
              caminho.contains('/build/') ||
              caminho.contains('/.dart_tool/') ||
              caminho.contains('/frontend/legal/repo/') ||
              caminho.contains('/frontend/lib/aresta_api/')) {
            continue;
          }
          protosForaDeArestaApi.add(caminho);
        }

        expect(
          protosForaDeArestaApi,
          isEmpty,
          reason:
              'Todos os esquemas .proto devem residir exclusivamente no submódulo aresta_api:\n'
              '${protosForaDeArestaApi.join('\n')}',
        );
      },
    );

    test(
      'Nenhum arquivo em lib/ (fora de lib/aresta_api/) deve hardcodar hosts ou rotas REST próprios do ecossistema',
      () {
        final raizFrontend = resolverRaizFrontend();
        final pastaLib = Directory('${raizFrontend.path}/lib');
        final violacoes = <String>[];

        final arquivosDart = pastaLib
            .listSync(recursive: true, followLinks: false)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));

        for (final arquivo in arquivosDart) {
          final caminhoNormalizado = arquivo.path.replaceAll('\\', '/');
          if (caminhoNormalizado.contains('/lib/aresta_api/')) {
            continue;
          }

          final linhas = arquivo.readAsLinesSync();
          for (var i = 0; i < linhas.length; i++) {
            final linha = linhas[i];
            if (ehLinhaDeComentario(linha)) {
              continue;
            }
            for (final trecho in trechosProibidosForaDeArestaApi) {
              if (linha.contains(trecho)) {
                violacoes.add(
                  '$caminhoNormalizado:${i + 1} [$trecho]: ${linha.trim()}',
                );
              }
            }
          }
        }

        expect(
          violacoes,
          isEmpty,
          reason:
              'Hosts e rotas próprios do ecossistema não podem ser hardcoded em lib/; '
              'importe as constantes e DTOs gerados em lib/aresta_api/openapi/generated/dart/:\n'
              '${violacoes.join('\n')}',
        );
      },
    );
  });
}
