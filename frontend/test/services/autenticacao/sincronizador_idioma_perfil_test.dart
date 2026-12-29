// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/autenticacao/sincronizador_idioma_perfil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/backend_auth_http_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<
    ({
      BackendAuthHttpFake backend,
      ValueNotifier<IdiomaApp> notificadorIdioma,
      SincronizadorIdiomaPerfil sincronizador,
    })
  >
  criarCenario() async {
    SharedPreferences.setMockInitialValues({});
    final auth = await criarAutenticacaoRealTeste();
    await auth.servico.entrarComGoogle();
    final notificadorIdioma = ValueNotifier<IdiomaApp>(IdiomaApp.portugues);
    final sincronizador = SincronizadorIdiomaPerfil(
      notificadorIdioma: notificadorIdioma,
      servicoAutenticacao: auth.servico,
      debounce: const Duration(milliseconds: 20),
    );
    return (
      backend: auth.backend,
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
      expect(cenario.backend.idiomasSincronizados, equals(['fr']));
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
      expect(cenario.backend.idiomasSincronizados, isEmpty);
    },
  );
}
