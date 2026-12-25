// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/utils/formatador_data_exclusao.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
  });

  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  test('formata data UTC usando o idioma ativo padrão do aplicativo', () {
    final dataUtc = DateTime.utc(2026, 12, 31, 4, 15);
    final formatada = formatarDataHoraExclusaoLocal(dataUtc);
    expect(formatada, contains('2026'));
  });

  test('formata data UTC respeitando o idioma explicitamente informado', () {
    final dataUtc = DateTime.utc(2026, 12, 31, 4, 15);
    final emIngles = formatarDataHoraExclusaoLocal(
      dataUtc,
      idioma: IdiomaApp.ingles,
    );
    final emAlemao = formatarDataHoraExclusaoLocal(
      dataUtc,
      idioma: IdiomaApp.alemao,
    );
    expect(emIngles, contains('December'));
    expect(emAlemao, contains('Dezember'));
  });
}
