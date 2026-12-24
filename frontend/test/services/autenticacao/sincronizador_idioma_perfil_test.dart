// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/autenticacao/sincronizador_idioma_perfil.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'servico_autenticacao_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<
    ({
      ServicoAutenticacaoFake authFake,
      ValueNotifier<IdiomaApp> notificadorIdioma,
      SincronizadorIdiomaPerfil sincronizador,
    })
  >
  criarCenario() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = RepositorioCadernetaLocal(preferencias: prefs);
    await repo.inicializar();
    final authFake = ServicoAutenticacaoFake(repositorio: repo);
    await authFake.entrarComGoogle();
    final notificadorIdioma = ValueNotifier<IdiomaApp>(IdiomaApp.portugues);
    final sincronizador = SincronizadorIdiomaPerfil(
      notificadorIdioma: notificadorIdioma,
      servicoAutenticacao: authFake,
      debounce: const Duration(milliseconds: 20),
    );
    return (
      authFake: authFake,
      notificadorIdioma: notificadorIdioma,
      sincronizador: sincronizador,
    );
  }

  test(
    'coalesce trocas rápidas de idioma aplicando debounce com última-escrita-vence',
    () async {
      final cenario = await criarCenario();
      addTearDown(() {
        cenario.sincronizador.dispose();
        cenario.notificadorIdioma.dispose();
      });

      cenario.notificadorIdioma.value = IdiomaApp.ingles;
      cenario.notificadorIdioma.value = IdiomaApp.espanhol;
      cenario.notificadorIdioma.value = IdiomaApp.frances;

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(cenario.authFake.idiomasSincronizados, equals(['fr']));
    },
  );

  test(
    'interrompe escuta e não sincroniza mudanças de idioma após dispose',
    () async {
      final cenario = await criarCenario();
      addTearDown(cenario.notificadorIdioma.dispose);

      cenario.sincronizador.dispose();
      cenario.notificadorIdioma.value = IdiomaApp.alemao;

      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(cenario.authFake.idiomasSincronizados, isEmpty);
    },
  );
}
