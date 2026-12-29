// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'path_provider_platform_fake.dart';

void main() {
  group('PathProviderPlatformFake', () {
    test('retorna caminhoBase e caminhoTemporario configurados', () async {
      final dir = Directory.systemTemp.createTempSync('path_provider_fake_');
      addTearDown(() => excluirDiretorioTemporarioSeguro(dir));

      final fakePadrao = PathProviderPlatformFake.deDiretorio(dir);
      expect(await fakePadrao.getApplicationDocumentsPath(), dir.path);
      expect(await fakePadrao.getApplicationSupportPath(), dir.path);
      expect(await fakePadrao.getLibraryPath(), dir.path);
      expect(await fakePadrao.getTemporaryPath(), dir.path);
      expect(await fakePadrao.getApplicationCachePath(), dir.path);

      final subTemp = '${dir.path}/temp';
      final fakeCustom = PathProviderPlatformFake(
        dir.path,
        caminhoDocumentos: '${dir.path}/docs',
        caminhoSuporte: '${dir.path}/support',
        caminhoBiblioteca: '${dir.path}/lib',
        caminhoTemporario: subTemp,
      );
      expect(await fakeCustom.getApplicationDocumentsPath(), '${dir.path}/docs');
      expect(await fakeCustom.getApplicationSupportPath(), '${dir.path}/support');
      expect(await fakeCustom.getLibraryPath(), '${dir.path}/lib');
      expect(await fakeCustom.getTemporaryPath(), subTemp);
      expect(await fakeCustom.getApplicationCachePath(), subTemp);
    });

    test('propaga falhas determinísticas por método e erro padrão', () async {
      final erroDoc = Exception('erro documentos');
      final erroSup = Exception('erro suporte');
      final erroLib = Exception('erro biblioteca');
      final erroTmp = Exception('erro temporario');

      final fakeEspecifico = PathProviderPlatformFake(
        '/base',
        erroDocumentos: erroDoc,
        erroSuporte: erroSup,
        erroBiblioteca: erroLib,
        erroTemporario: erroTmp,
      );
      await expectLater(
        fakeEspecifico.getApplicationDocumentsPath(),
        throwsA(same(erroDoc)),
      );
      await expectLater(
        fakeEspecifico.getApplicationSupportPath(),
        throwsA(same(erroSup)),
      );
      await expectLater(
        fakeEspecifico.getLibraryPath(),
        throwsA(same(erroLib)),
      );
      await expectLater(
        fakeEspecifico.getTemporaryPath(),
        throwsA(same(erroTmp)),
      );
      await expectLater(
        fakeEspecifico.getApplicationCachePath(),
        throwsA(same(erroTmp)),
      );

      final erroGeral = StateError('falha geral');
      final fakeGeral = PathProviderPlatformFake.comErro(erroGeral);
      await expectLater(
        fakeGeral.getApplicationDocumentsPath(),
        throwsA(same(erroGeral)),
      );

      final bloqueador = Completer<void>();
      final fakeBloqueado = PathProviderPlatformFake('/base')
        ..bloqueadorDocumentos = bloqueador;
      var concluiu = false;
      final futuro = fakeBloqueado.getApplicationDocumentsPath().then((v) {
        concluiu = true;
        return v;
      });
      await Future<void>.delayed(Duration.zero);
      expect(fakeBloqueado.totalChamadasDocumentos, 1);
      expect(concluiu, isFalse);
      bloqueador.complete();
      expect(await futuro, '/base');
      expect(concluiu, isTrue);
    });

    test('excluirDiretorioTemporarioSeguro remove pasta existente e ignora pasta ausente', () {
      final dir = Directory.systemTemp.createTempSync('path_cleanup_fake_');
      File('${dir.path}/arquivo.txt').writeAsStringSync('ok');
      expect(dir.existsSync(), isTrue);

      excluirDiretorioTemporarioSeguro(dir);
      expect(dir.existsSync(), isFalse);

      // Chamada idempotente em diretório já removido não lança exceção.
      excluirDiretorioTemporarioSeguro(dir);
    });
  });
}
