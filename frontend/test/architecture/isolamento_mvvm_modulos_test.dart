// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final regexImport = RegExp(r'''import\s+['"]([^'"]+)['"]''');
  final regexStaticMutavel = RegExp(
    r'^\s*static\s+(?!const\b|final\b)(?:[A-Za-z0-9_<>,?]+\s+(?:Function\([^)]*\)\??\s+)?)[A-Za-z_]\w*\s*[;=]',
    multiLine: true,
  );
  final regexHerancaMock = RegExp(r'\b(?:extends|implements|with)\s+Mock\b');

  List<File> listarArquivosDart(String caminhoRelativo) {
    final entidade = FileSystemEntity.typeSync(caminhoRelativo);
    if (entidade == FileSystemEntityType.file) {
      return [File(caminhoRelativo)];
    }
    final dir = Directory(caminhoRelativo);
    if (!dir.existsSync()) return const [];
    return dir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
  }

  String removerComentariosLinha(File arquivo) {
    return arquivo
        .readAsLinesSync()
        .where((l) => !l.trimLeft().startsWith('//'))
        .join('\n');
  }

  bool ehArtefatoGeradoExternamente(String caminhoRelativoLib) {
    return caminhoRelativoLib.startsWith('aresta_api/') ||
        caminhoRelativoLib.endsWith('.g.dart') ||
        caminhoRelativoLib == 'firebase_options.dart';
  }

  test(
    '100% da camada Dumb UI (pages, widgets e function_library) não importa services/ nem mantém estado estático mutável',
    () {
      const alvosUiModular = <String>[
        'lib/pages',
        'lib/widgets',
        'lib/view/function_library',
      ];

      final violacoesImport = <String>[];
      final violacoesStatic = <String>[];

      for (final alvo in alvosUiModular) {
        for (final arquivo in listarArquivosDart(alvo)) {
          final caminho = arquivo.path.replaceAll('\\', '/');
          final codigoSemComentarios = removerComentariosLinha(arquivo);
          for (final match in regexImport.allMatches(codigoSemComentarios)) {
            final importado = match.group(1)!;
            if (importado.contains('services/')) {
              violacoesImport.add('$caminho -> $importado');
            }
          }
          for (final match in regexStaticMutavel.allMatches(
            codigoSemComentarios,
          )) {
            violacoesStatic.add('$caminho -> ${match.group(0)!.trim()}');
          }
        }
      }

      expect(
        violacoesImport,
        isEmpty,
        reason:
            'Páginas, widgets e bibliotecas auxiliares Dumb UI devem delegar '
            'acesso a serviços exclusivamente aos seus ViewModels:\n'
            '${violacoesImport.join('\n')}',
      );
      expect(
        violacoesStatic,
        isEmpty,
        reason:
            'Componentes e auxiliares Dumb UI não podem manter estado estático mutável:\n'
            '${violacoesStatic.join('\n')}',
      );
    },
  );

  test(
    '100% dos modelos de domínio em lib/data/modelos e utilitários puros permanecem sem acoplamento com serviços ou UI',
    () {
      const escoposPuros = <String>[
        'lib/data/modelos',
        'lib/utils/codificador_malha_binaria.dart',
        'lib/utils/construtor_rede_viaria_aresta.dart',
        'lib/utils/extrator_curvas_nivel_mundo.dart',
        'lib/utils/geometria_clipping_mapa.dart',
        'lib/utils/matematica_layout_segura.dart',
        'lib/utils/modelos_apresentacao_via.dart',
        'lib/utils/extrator_detalhes_tecnicos_via.dart',
      ];
      final violacoes = <String>[];
      for (final escopo in escoposPuros) {
        for (final arquivo in listarArquivosDart(escopo)) {
          final caminho = arquivo.path.replaceAll('\\', '/');
          final conteudo = removerComentariosLinha(arquivo);
          for (final match in regexImport.allMatches(conteudo)) {
            final importado = match.group(1)!;
            if (importado.contains('services/') ||
                importado.contains('view/') ||
                importado.contains('widgets/') ||
                importado.contains('pages/')) {
              violacoes.add('$caminho -> $importado');
            }
          }
        }
      }

      expect(
        violacoes,
        isEmpty,
        reason:
            'Modelos e algoritmos puros não podem depender de serviços ou UI:\n'
            '${violacoes.join('\n')}',
      );
    },
  );

  test(
    '100% dos ViewModels em lib/view/view_models e controladores de preferência permanecem puros (sem material/widgets/cupertino nem BuildContext)',
    () {
      final arquivosPuros = <File>[
        ...listarArquivosDart('lib/view/view_models'),
        ...listarArquivosDart('lib/services/preferencias'),
      ];
      final violacoes = <String>[];
      for (final arquivo in arquivosPuros) {
        final caminho = arquivo.path.replaceAll('\\', '/');
        final linhasCodigo = removerComentariosLinha(arquivo);
        for (final match in regexImport.allMatches(linhasCodigo)) {
          final importado = match.group(1)!;
          if (importado == 'package:flutter/material.dart' ||
              importado == 'package:flutter/widgets.dart' ||
              importado == 'package:flutter/cupertino.dart') {
            violacoes.add('$caminho importa $importado');
          }
        }
        if (RegExp(r'\bBuildContext\b').hasMatch(linhasCodigo)) {
          violacoes.add('$caminho referencia BuildContext');
        }
      }
      expect(
        violacoes,
        isEmpty,
        reason:
            'ViewModels devem operar sem acoplamento à árvore de widgets:\n'
            '${violacoes.join('\n')}',
      );
    },
  );

  test(
    '100% dos arquivos Dart não gerados em lib/ possuem <= 650 linhas, espelhamento 1:1 em test/ e zero testes duplicados órfãos',
    () {
      final semTeste = <String>[];
      final monolitos = <String>[];

      for (final arquivo in listarArquivosDart('lib')) {
        final caminhoLib = arquivo.path.replaceAll('\\', '/');
        final relativo = caminhoLib.substring('lib/'.length);
        if (ehArtefatoGeradoExternamente(relativo)) {
          continue;
        }

        final caminhoTeste =
            'test/${relativo.substring(0, relativo.length - 5)}_test.dart';
        if (!File(caminhoTeste).existsSync()) {
          semTeste.add('$caminhoLib (esperado: $caminhoTeste)');
        }

        final totalLinhas = arquivo.readAsLinesSync().length;
        if (totalLinhas > 650) {
          monolitos.add('$caminhoLib ($totalLinhas linhas)');
        }
      }

      final testesPorNome = <String, List<String>>{};
      for (final arquivoTeste in listarArquivosDart('test')) {
        final caminhoTeste = arquivoTeste.path.replaceAll('\\', '/');
        if (!caminhoTeste.endsWith('_test.dart')) {
          continue;
        }
        final nomeArquivo = caminhoTeste.split('/').last;
        testesPorNome
            .putIfAbsent(nomeArquivo, () => <String>[])
            .add(caminhoTeste);
      }

      final duplicatasNaoEspelhadas = <String>[];
      testesPorNome.forEach((nome, caminhos) {
        if (caminhos.length <= 1) {
          return;
        }
        final todosEspelhamModuloReal = caminhos.every((caminhoTeste) {
          final relativoTeste = caminhoTeste.substring('test/'.length);
          final caminhoLibCorrespondente =
              'lib/${relativoTeste.substring(0, relativoTeste.length - '_test.dart'.length)}.dart';
          return File(caminhoLibCorrespondente).existsSync();
        });
        if (!todosEspelhamModuloReal) {
          duplicatasNaoEspelhadas.add('$nome -> ${caminhos.join(', ')}');
        }
      });

      const diretoriosTransversaisPermitidos = <String>{
        'architecture',
        'fakes',
        'caos',
        'integration',
        'smoke_ci',
        'tool',
        'legal',
        'protobuf',
      };
      final testesOrfaos = <String>[];
      for (final arquivoTeste in listarArquivosDart('test')) {
        final caminhoTeste = arquivoTeste.path.replaceAll('\\', '/');
        if (!caminhoTeste.endsWith('_test.dart')) {
          continue;
        }
        final relativoTeste = caminhoTeste.substring('test/'.length);
        final pastaRaiz = relativoTeste.contains('/')
            ? relativoTeste.split('/').first
            : '';
        if (diretoriosTransversaisPermitidos.contains(pastaRaiz)) {
          continue;
        }
        final caminhoLibCorrespondente =
            'lib/${relativoTeste.substring(0, relativoTeste.length - '_test.dart'.length)}.dart';
        if (!File(caminhoLibCorrespondente).existsSync()) {
          testesOrfaos.add(
            '$caminhoTeste (sem módulo correspondente em $caminhoLibCorrespondente)',
          );
        }
      }

      expect(
        semTeste,
        isEmpty,
        reason: 'Espelhamento 1:1 obrigatório violado:\n${semTeste.join('\n')}',
      );
      expect(
        monolitos,
        isEmpty,
        reason:
            'Arquivos excedendo limite modular de 650 linhas:\n'
            '${monolitos.join('\n')}',
      );
      expect(
        duplicatasNaoEspelhadas,
        isEmpty,
        reason:
            'Arquivos *_test.dart duplicados fora do caminho espelhado 1:1:\n'
            '${duplicatasNaoEspelhadas.join('\n')}',
      );
      expect(
        testesOrfaos,
        isEmpty,
        reason:
            'Arquivos *_test.dart órfãos fora dos diretórios transversais canônicos '
            '($diretoriosTransversaisPermitidos):\n${testesOrfaos.join('\n')}',
      );
    },
  );

  test(
    'Manifesto e suíte de testes proíbem mocktail/mockito/extends Mock/MockClient/noSuchMethod, confinam extends Fake e *_fake.dart a test/fakes/ e vedam subclasses inline de fronteiras ou serviços internos',
    () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(
        RegExp(r'^\s*(?:mocktail|mockito)\s*:', multiLine: true).hasMatch(
          pubspec,
        ),
        isFalse,
        reason: 'pubspec.yaml não pode declarar mocktail ou mockito.',
      );
      expect(
        Directory('test/mocks').existsSync(),
        isFalse,
        reason: 'O diretório legado test/mocks/ não deve existir.',
      );

      final regexMockClient = RegExp(r'\bMockClient\b');
      final regexNoSuchMethod = RegExp(r'\bnoSuchMethod\b');
      final regexExtendsFake = RegExp(r'\bextends\s+Fake\b');
      final regexMockPlatformMixin = RegExp(r'\bMockPlatformInterfaceMixin\b');
      final regexDeclaracaoClasseLib = RegExp(
        r'^\s*(?:abstract\s+(?:base\s+|final\s+|sealed\s+)?|base\s+|final\s+|sealed\s+)?class\s+([A-Z]\w*)\b',
        multiLine: true,
      );
      final regexInterfaceClasseLib = RegExp(
        r'^\s*abstract\s+interface\s+class\s+([A-Z]\w*)\b',
        multiLine: true,
      );

      // Coleta dinamicamente todos os serviços internos concretos/abstratos (exceto portas `abstract interface class` e exceções).
      final classesServicosInternos = <String>{
        'SyncService',
        'DatasetRepository',
        'RemoteConfigService',
        'ServicoAutenticacao',
        'ServicoAutenticacaoLocal',
        'RepositorioInteracoesVia',
        'RepositorioInteracoesViaMemoria',
        'LocalizadorGpsUsuario',
        'ServicoClimaAltimetria',
        'GerenciadorNotificacaoDownload',
        'RepositorioCatalogo',
        'EditorDeCroqui',
        'SyncStorage',
        'ServicoMalhaViariaOffline',
        'ServicoCroquiOnline',
        'SubmitFeedbackUseCase',
      };
      final portasFronteiraAbstratas = <String>{};
      for (final raiz in const ['lib/services', 'lib/application_managers']) {
        for (final arquivoLib in listarArquivosDart(raiz)) {
          final codigoLib = removerComentariosLinha(arquivoLib);
          for (final m in regexInterfaceClasseLib.allMatches(codigoLib)) {
            final nome = m.group(1)!;
            if (!nome.startsWith('Excecao')) {
              portasFronteiraAbstratas.add(nome);
            }
          }
          for (final m in regexDeclaracaoClasseLib.allMatches(codigoLib)) {
            final nome = m.group(1)!;
            if (!nome.startsWith('Excecao')) {
              classesServicosInternos.add(nome);
            }
          }
        }
      }

      const servicosInternosProibidosMesmoEmFakes = <String>{
        'SyncService',
        'DatasetRepository',
        'RemoteConfigService',
        'ServicoAutenticacao',
        'ServicoAutenticacaoLocal',
        'RepositorioInteracoesVia',
        'RepositorioInteracoesViaMemoria',
        'LocalizadorGpsUsuario',
        'ServicoClimaAltimetria',
        'GerenciadorNotificacaoDownload',
        'RepositorioCatalogo',
        'EditorDeCroqui',
        'SyncStorage',
        'ServicoMalhaViariaOffline',
        'ServicoCroquiOnline',
        'SubmitFeedbackUseCase',
      };

      final regexDeclaracaoClasseTeste = RegExp(
        r'^\s*(?:abstract\s+|base\s+|final\s+)?class\s+\w+(?:<[^>]+>)?\s+(?:extends|with|implements)\s+([^{]+)\{',
        multiLine: true,
      );
      final regexIdentificadorTipo = RegExp(r'\b[A-Z]\w*\b');

      final regexStubFronteiraInline = RegExp(
        r'^\s*(?:abstract\s+|base\s+|final\s+)?class\s+\w+[^{]*\b(?:'
        r'PathProviderPlatform|UrlLauncherPlatform|AssetBundle|CachingAssetBundle|'
        r'http\.BaseClient|FirebaseAnalytics|FirebaseCrashlytics|FirebasePerformance|'
        r'Trace|FirebaseRemoteConfig|FirebaseAppCheck|Workmanager|AppLinks|'
        r'AppLinksPlatform|FlutterSecureStoragePlatform|AutenticadorNativo|Canvas|'
        r'GeolocatorPlatform|GoogleMapsFlutterPlatform|FlutterLocalNotificationsPlugin|'
        r'SharedPreferencesStorePlatform|ImageProvider'
        r')\b[^{]*\{',
        multiLine: true,
      );

      final violacoesMock = <String>[];
      final fakesForaDaPasta = <String>[];
      final fakesSemTeste = <String>[];
      final stubsFronteiraInline = <String>[];
      final subclassesServicosInternos = <String>[];

      for (final arquivo in listarArquivosDart('test')) {
        final caminho = arquivo.path.replaceAll('\\', '/');
        final ehBibliotecaFake =
            caminho.startsWith('test/fakes/') && caminho.endsWith('_fake.dart');

        if (caminho.endsWith('_fake.dart')) {
          if (!caminho.startsWith('test/fakes/')) {
            fakesForaDaPasta.add(caminho);
          }
          final caminhoTesteFake =
              '${caminho.substring(0, caminho.length - '_fake.dart'.length)}_fake_test.dart';
          if (!File(caminhoTesteFake).existsSync()) {
            fakesSemTeste.add('$caminho (esperado: $caminhoTesteFake)');
          }
        }

        if (caminho == 'test/architecture/isolamento_mvvm_modulos_test.dart') {
          continue;
        }

        final codigo = removerComentariosLinha(arquivo);
        for (final match in regexImport.allMatches(codigo)) {
          final importado = match.group(1)!;
          if (importado.startsWith('package:mocktail/') ||
              importado.startsWith('package:mockito/') ||
              importado == 'package:http/testing.dart') {
            violacoesMock.add('$caminho importa $importado');
          }
        }
        if (regexHerancaMock.hasMatch(codigo)) {
          violacoesMock.add('$caminho declara classe Mock dinâmica');
        }
        if (regexMockClient.hasMatch(codigo)) {
          violacoesMock.add('$caminho referencia MockClient');
        }
        if (regexNoSuchMethod.hasMatch(codigo)) {
          violacoesMock.add('$caminho declara noSuchMethod dinâmico');
        }
        if (!ehBibliotecaFake && regexExtendsFake.hasMatch(codigo)) {
          violacoesMock.add(
            '$caminho usa `extends Fake` fora de test/fakes/*_fake.dart',
          );
        }
        if (!ehBibliotecaFake && regexMockPlatformMixin.hasMatch(codigo)) {
          stubsFronteiraInline.add(
            '$caminho usa MockPlatformInterfaceMixin fora de test/fakes/*_fake.dart',
          );
        }
        if (!ehBibliotecaFake) {
          for (final m in regexStubFronteiraInline.allMatches(codigo)) {
            stubsFronteiraInline.add(
              '$caminho declara stub ad-hoc de fronteira externa: ${m.group(0)!.trim()}',
            );
          }
        }

        for (final m in regexDeclaracaoClasseTeste.allMatches(codigo)) {
          final clausulaHeranca = m.group(1)!;
          final tipos = regexIdentificadorTipo
              .allMatches(clausulaHeranca)
              .map((t) => t.group(0)!);
          for (final tipo in tipos) {
            if (servicosInternosProibidosMesmoEmFakes.contains(tipo)) {
              subclassesServicosInternos.add(
                '$caminho estende/implementa serviço interno proibido ($tipo): ${m.group(0)!.trim()}',
              );
            } else if (!ehBibliotecaFake &&
                (classesServicosInternos.contains(tipo) ||
                    portasFronteiraAbstratas.contains(tipo))) {
              subclassesServicosInternos.add(
                '$caminho declara subclasse/implementação inline de serviço/porta interna ($tipo): ${m.group(0)!.trim()}',
              );
            }
          }
        }
      }

      expect(
        violacoesMock,
        isEmpty,
        reason:
            'Proibido uso de frameworks de mock, MockClient, noSuchMethod ou extends Fake fora de test/fakes/*_fake.dart:\n'
            '${violacoesMock.join('\n')}',
      );
      expect(
        fakesForaDaPasta,
        isEmpty,
        reason:
            'Todos os arquivos *_fake.dart devem residir exclusivamente em test/fakes/:\n'
            '${fakesForaDaPasta.join('\n')}',
      );
      expect(
        fakesSemTeste,
        isEmpty,
        reason:
            'Toda biblioteca *_fake.dart deve possuir seu *_fake_test.dart espelhado:\n'
            '${fakesSemTeste.join('\n')}',
      );
      expect(
        stubsFronteiraInline,
        isEmpty,
        reason:
            'Fronteiras externas devem usar exclusivamente bibliotecas determinísticas em test/fakes/*_fake.dart:\n'
            '${stubsFronteiraInline.join('\n')}',
      );
      expect(
        subclassesServicosInternos,
        isEmpty,
        reason:
            'Serviços internos devem ser exercitados com instâncias reais (via fabrica_servicos_reais_teste.dart) sem subclasses/implementações falsas:\n'
            '${subclassesServicosInternos.join('\n')}',
      );
    },
  );

  test(
    'Proíbe diretivas coverage:ignore em lib/ não gerado, blocos catch (...) {} vazios em test/ e exige gate --minimo=100 no workflow de PR',
    () {
      final violacoesCoverageIgnore = <String>[];
      for (final arquivo in listarArquivosDart('lib')) {
        final caminhoLib = arquivo.path.replaceAll('\\', '/');
        final relativo = caminhoLib.substring('lib/'.length);
        if (ehArtefatoGeradoExternamente(relativo)) {
          continue;
        }
        final conteudoBruto = arquivo.readAsStringSync();
        if (conteudoBruto.contains('coverage:ignore')) {
          violacoesCoverageIgnore.add(caminhoLib);
        }
      }

      final regexCatchVazio = RegExp(r'catch\s*\([^)]*\)\s*\{\s*\}');
      final violacoesCatchVazio = <String>[];
      for (final arquivoTeste in listarArquivosDart('test')) {
        final caminhoTeste = arquivoTeste.path.replaceAll('\\', '/');
        if (caminhoTeste == 'test/architecture/isolamento_mvvm_modulos_test.dart') {
          continue;
        }
        final codigoSemComentarios = removerComentariosLinha(arquivoTeste);
        if (regexCatchVazio.hasMatch(codigoSemComentarios)) {
          violacoesCatchVazio.add(caminhoTeste);
        }
      }

      final workflowPr = File('../.github/workflows/pr-code-validator.yml');
      expect(
        workflowPr.existsSync(),
        isTrue,
        reason: 'Workflow pr-code-validator.yml deve existir na raiz do repositório.',
      );
      final yamlPr = workflowPr.readAsStringSync();

      expect(
        violacoesCoverageIgnore,
        isEmpty,
        reason:
            'Proibido uso de diretivas coverage:ignore em código de produção não gerado (AGENTS.md Princípio IV):\n'
            '${violacoesCoverageIgnore.join('\n')}',
      );
      expect(
        violacoesCatchVazio,
        isEmpty,
        reason:
            'Proibido bloco catch (...) {} vazio em arquivos de teste (use excluirDiretorioTemporarioSeguro ou asserções explícitas):\n'
            '${violacoesCatchVazio.join('\n')}',
      );
      expect(
        yamlPr,
        contains('flutter test --coverage'),
        reason: 'pr-code-validator.yml deve coletar cobertura em toda Pull Request.',
      );
      expect(
        yamlPr,
        contains('dart run tool/coverage_report.dart --minimo=100'),
        reason: 'pr-code-validator.yml deve executar o gate bloqueante --minimo=100.',
      );
    },
  );
}
