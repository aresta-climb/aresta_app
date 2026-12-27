// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/catalogo.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/coletor_itens_busca_global.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dirTemp;
  late DatasetRepository repo;

  setUp(() {
    dirTemp = Directory.systemTemp.createTempSync('coletor_busca_global_');
    repo = DatasetRepository(
      editorDeCroqui: EditorDeCroqui(),
      repositorioCatalogo: RepositorioCatalogo(
        provedorCaminhoBanco: () async => '${dirTemp.path}/catalogo.db',
        fabricaBanco: databaseFactoryFfi,
      ),
    );
  });

  tearDown(() async {
    await repo.repositorioCatalogo.fechar();
    if (dirTemp.existsSync()) {
      try {
        dirTemp.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  test('coleta e mescla catalogo.db, sessão online Protobuf (grupo, setor, modalidades) e resumos sem duplicar slugs', () async {
    await repo.repositorioCatalogo.aplicarDelta(
      const RespostaSyncCatalogo(
        acao: 'apply_delta',
        versaoAtual: 'v1',
        versaoDestino: 'v1',
        upserts: UpsertsSyncCatalogo(
          croquis: [
            CatalogoCroqui(
              croquiUid: 'uid_cat_1',
              idSlug: 'pico_catalogo',
              nome: 'Pico Catálogo',
              cidade: 'Belo Horizonte',
              estado: 'MG',
            ),
            CatalogoCroqui(
              croquiUid: 'uid_cat_sem_local',
              idSlug: 'pico_sem_local',
              nome: 'Pico Sem Local',
            ),
          ],
          entidades: [
            CatalogoEntidade(
              uid: 'uid_g_cat',
              tipo: 'grupo',
              croquiUid: 'uid_cat_1',
              nome: 'Grupo Sul',
            ),
            CatalogoEntidade(
              uid: 'uid_s_cat',
              tipo: 'setor',
              croquiUid: 'uid_cat_1',
              grupoUid: 'uid_g_cat',
              nome: 'Setor Cristal',
            ),
            CatalogoEntidade(
              uid: 'uid_v_trad',
              tipo: 'escalada',
              croquiUid: 'uid_cat_1',
              setorUid: 'uid_s_cat',
              nome: 'Chaminé Clássica',
              escaladaTipo: 'tradicional',
              escaladaGrau: '5sup',
            ),
            CatalogoEntidade(
              uid: 'uid_v_high',
              tipo: 'escalada',
              croquiUid: 'uid_cat_1',
              setorUid: 'uid_s_cat',
              nome: 'Linha Aérea',
              escaladaTipo: 'highline',
              escaladaGrau: '45m',
            ),
            CatalogoEntidade(
              uid: 'uid_v_multi',
              tipo: 'escalada',
              croquiUid: 'uid_cat_1',
              setorUid: 'uid_s_cat',
              nome: 'Paredão Norte',
              escaladaTipo: 'multienfiada',
              escaladaGrau: '6sup',
            ),
          ],
        ),
      ),
    );

    repo.gerenciadorSessaoOnline.registrarCroquiOnline(
      'pico_mem',
      Croqui(
        id: 'pico_mem',
        uid: 'uid_mem',
        nome: 'Pico Memória',
        picos: [
          Pico(
            nome: 'Pico Memória',
            estado: 'RJ',
            setoresOuGrupos: [
              SetorOuGrupo(
                grupo: ArquivoGrupo(
                  conteudo: Grupo(
                    uid: 'uid_gm',
                    nome: 'Grupo Mar',
                    setores: [
                      ArquivoSetor(
                        conteudo: Setor(
                          uid: 'uid_sm',
                          nome: 'Setor Praia',
                          escaladas: [
                            Escalada(
                              uid: 'uid_mov',
                              viaMovel: ViaMovel(nome: 'Fenda Mar'),
                            ),
                            Escalada(
                              uid: 'uid_hl',
                              highline: Highline(nome: 'Fita Mar', distancia: 30),
                            ),
                            Escalada(uid: 'uid_vazia'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    repo.gerenciadorSessaoOnline.registrarCroquiOnline(
      'pico_sem_uf',
      Croqui(
        id: 'pico_sem_uf',
        uid: 'uid_sem_uf',
        nome: 'Pico Sem UF',
        picos: [Pico(nome: 'Pico Sem UF')],
      ),
    );
    repo.activeDataset.value = TopoDataset(
      availablePicos: const [
        ResumoPico(id: 'pico_disp', nome: 'Pico Disponível', local: 'SP'),
      ],
      downloadedPicos: const [],
    );

    final itens = await ColetorItensBuscaGlobal.coletar(
      datasetRepo: repo,
      picosBaixados: const [
        ResumoPico(id: 'pico_catalogo', nome: 'Pico Catálogo', local: 'MG'),
        ResumoPico(id: 'pico_sem_local', nome: 'Pico Sem Local', local: ''),
        ResumoPico(id: 'pico_local_extra', nome: 'Pico Local Extra', local: 'ES'),
      ],
    );

    expect(normalizarTextoBuscaGlobal('São Thomé'), equals('sao thome'));
    expect(itens.any((i) => i.titulo == 'Pico Catálogo' && i.estaBaixado), isTrue);
    expect(itens.any((i) => i.titulo == 'Chaminé Clássica' && i.categoriaFiltro == 'Móveis'), isTrue);
    expect(itens.any((i) => i.titulo == 'Linha Aérea' && i.tipoIcone == TipoIconeBuscaGlobal.highline), isTrue);
    expect(itens.any((i) => i.titulo == 'Fita Mar'), isTrue);
    expect(itens.any((i) => i.titulo == 'Pico Local Extra'), isTrue);
    expect(itens.any((i) => i.titulo == 'Pico Disponível' && !i.estaBaixado), isTrue);
  });
}
