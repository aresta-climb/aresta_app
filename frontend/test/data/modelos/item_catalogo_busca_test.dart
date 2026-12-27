// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/item_catalogo_busca.dart';

void main() {
  test('ItemCatalogoBusca preserva campos explícitos e mapeia linha SQLite completa ou parcial', () {
    const direto = ItemCatalogoBusca(
      uid: 'uid_via_1',
      tipo: 'escalada',
      croquiUid: 'uid_croqui_1',
      idSlug: 'serra_do_cipo',
      nome: 'Fenda Cristal',
      escaladaGrau: '7a',
      escaladaTipo: 'esportiva',
      setorUid: 'uid_setor_1',
      setorNome: 'Farofa',
      grupoUid: 'uid_grupo_1',
      grupoNome: 'Grande Grupo',
      picoNome: 'Serra do Cipó',
      cidade: 'Santana do Riacho',
      estado: 'MG',
    );
    expect(direto.uid, 'uid_via_1');
    expect(direto.escaladaGrau, '7a');
    expect(direto.grupoNome, 'Grande Grupo');

    final deMapaCompleto = ItemCatalogoBusca.deMapa({
      'uid': 'uid_2',
      'tipo': 'setor',
      'croqui_uid': 'croqui_2',
      'id_slug': 'igarape',
      'nome': 'Vale dos Ossos',
      'escalada_grau': null,
      'escalada_tipo': null,
      'setor_uid': null,
      'setor_nome': null,
      'grupo_uid': 'g1',
      'grupo_nome': 'Norte',
      'pico_nome': 'Pedra Grande',
      'cidade': 'Igarapé',
      'estado': 'MG',
    });
    expect(deMapaCompleto.uid, 'uid_2');
    expect(deMapaCompleto.tipo, 'setor');
    expect(deMapaCompleto.idSlug, 'igarape');
    expect(deMapaCompleto.grupoNome, 'Norte');
    expect(deMapaCompleto.cidade, 'Igarapé');
    expect(deMapaCompleto.estado, 'MG');

    final deMapaVazio = ItemCatalogoBusca.deMapa(const {});
    expect(deMapaVazio.uid, isEmpty);
    expect(deMapaVazio.tipo, isEmpty);
    expect(deMapaVazio.croquiUid, isEmpty);
    expect(deMapaVazio.idSlug, isEmpty);
    expect(deMapaVazio.nome, isEmpty);
    expect(deMapaVazio.picoNome, isEmpty);
    expect(deMapaVazio.escaladaGrau, isNull);
  });
}
