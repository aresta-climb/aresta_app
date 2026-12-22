// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/construtor_view_arvore.dart';
import 'package:frontend/pages/grupo.dart';
import 'package:frontend/pages/pico_subpages/comunidade_pico_page.dart';
import 'package:frontend/pages/pico_subpages/explorar_local_page.dart';
import 'package:frontend/pages/pico_subpages/regras_pico_page.dart';
import 'package:frontend/pages/setor.dart';
import 'package:frontend/pages/via.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/temas.dart';
import 'package:frontend/view/view_models/via_view_model.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../mocks/mock_telemetria.dart';
import '../../services/autenticacao/servico_autenticacao_fake.dart';
import '../../services/caderneta/cliente_cadenas_supabase_fake.dart';
import '../../services/comunidade/cliente_fila_interacoes_supabase_fake.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String caminho;
  _FakePathProvider(this.caminho);

  @override
  Future<String?> getApplicationDocumentsPath() async => caminho;
  @override
  Future<String?> getTemporaryPath() async => caminho;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DatasetRepository repo;
  late Croqui croqui;
  late Pico pico;
  late Grupo grupo;
  late Setor setor;
  late Escalada multiEnfiada;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TelemetryService.instance = MockTelemetryService();
    tempDir = await Directory.systemTemp.createTemp('integracao_trad_croqui_');
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
    final prefs = await SharedPreferences.getInstance();
    final caderneta = RepositorioCadernetaLocal(
      preferencias: prefs,
      clienteCadenas: ClienteCadenasFake(),
    );
    await caderneta.inicializar();
    RepositorioCadernetaLocal.instancia = caderneta;
    final auth = ServicoAutenticacaoFake(repositorio: caderneta);
    RepositorioInteracoesViaMemoria.instancia = RepositorioInteracoesViaMemoria(
      repositorioCaderneta: caderneta,
      servicoAutenticacao: auth,
      clienteFila: ClienteFilaInteracoesFake(),
      preferencias: prefs,
    );

    final pacoteEn = PacoteTraducaoCroqui(
      croquiUid: 'CrqInt00000001',
      idioma: 'en',
      idiomaOriginal: 'pt-BR',
    )
      ..entidades['CrqInt00000001'] = (TraducaoEntidade()
        ..campos['resumo'] = CampoTraduzido(
          texto: 'Classic granite crag summary in English.',
          origem: OrigemTraducao_Enum.IA,
        )
        ..campos['paginas.explorar.conteudo'] = CampoTraduzido(
          texto: 'Access trail starts at the main gate.',
          origem: OrigemTraducao_Enum.IA,
        )
        ..campos['paginas.regras.conteudo'] = CampoTraduzido(
          texto: 'Pack out all trash and respect nesting areas.',
          origem: OrigemTraducao_Enum.IA,
        )
        ..campos['paginas.comunidade.conteudo'] = CampoTraduzido(
          texto: 'Local climbing association maintains the bolts.',
          origem: OrigemTraducao_Enum.IA,
        ))
      ..entidades['PagInt00000001'] = (TraducaoEntidade()
        ..campos['titulo'] = CampoTraduzido(
          texto: 'Access Guide',
          origem: OrigemTraducao_Enum.IA,
        )
        ..campos['subtitulo'] = CampoTraduzido(
          texto: 'Gate hours and parking',
          origem: OrigemTraducao_Enum.IA,
        )
        ..campos['conteudo'] = CampoTraduzido(
          texto: 'Gate opens daily at 7am.',
          origem: OrigemTraducao_Enum.IA,
        ))
      ..entidades['GrpInt00000001'] = (TraducaoEntidade()
        ..campos['descricao'] = CampoTraduzido(
          texto: 'South wall group description in English.',
          origem: OrigemTraducao_Enum.IA,
        ))
      ..entidades['SetInt00000001'] = (TraducaoEntidade()
        ..campos['descricao'] = CampoTraduzido(
          texto: 'Sunny wall sector description in English.',
          origem: OrigemTraducao_Enum.IA,
        ))
      ..entidades['EscInt00000001'] = (TraducaoEntidade()
        ..campos['descricao'] = CampoTraduzido(
          texto: 'Exposed dihedral climb in English.',
          origem: OrigemTraducao_Enum.IA,
        )
        ..campos['equipamento_recomendado'] = CampoTraduzido(
          texto: 'Double rack of cams up to #3.',
          origem: OrigemTraducao_Enum.IA,
        ))
      ..entidades['EnfInt00000001'] = (TraducaoEntidade()
        ..campos['descricao'] = CampoTraduzido(
          texto: 'First pitch slab in English.',
          origem: OrigemTraducao_Enum.IA,
        )
        ..campos['protecoes_moveis'] = CampoTraduzido(
          texto: 'Small nuts and micro cams.',
          origem: OrigemTraducao_Enum.IA,
        ));

    final bytesEn = Uint8List.fromList(pacoteEn.writeToBuffer());
    final shaEn = sha256.convert(bytesEn).toString();

    final editor = EditorDeCroqui();
    final dirPico = Directory(
      '${editor.downloadsPath(tempDir.path)}/pico_trad/traducoes',
    )..createSync(recursive: true);
    File('${dirPico.path}/en.binarypb').writeAsBytesSync(bytesEn);

    final enf1 = Escalada(
      uid: 'EnfInt00000001',
      viaMovel: ViaMovel(
        nome: 'L1',
        dificuldade: GrauVia_GrauVia.BR_6SUP,
        descricao: 'Primeira enfiada em aderência.',
        protecoesMoveis: 'Nuts pequenos e micro friends.',
      ),
    );
    multiEnfiada = Escalada(
      uid: 'EscInt00000001',
      viaMultiplasEnfiadas: ViaMultiplasEnfiadas(
        nome: 'Paredão do Sol',
        dificuldadeMaxima: GrauVia_GrauVia.BR_7A,
        descricao: 'Diedro exposto em português.',
        equipamentoRecomendado: 'Jogo duplo de móveis até #3.',
        enfiadas: [enf1],
      ),
    );
    setor = Setor(
      uid: 'SetInt00000001',
      nome: 'Parede Sul',
      descricao: 'Descrição do setor em português.',
      escaladas: [multiEnfiada],
    );
    grupo = Grupo(
      uid: 'GrpInt00000001',
      nome: 'Face Sul',
      descricao: 'Descrição do grupo em português.',
      setores: [ArquivoSetor(conteudo: setor)],
    );
    pico = Pico(
      nome: 'Pico Tradução',
      descricao: 'Resumo original do pico em português.',
      setoresOuGrupos: [
        SetorOuGrupo(grupo: ArquivoGrupo(conteudo: grupo)),
      ],
    );
    croqui = Croqui(
      id: 'pico_trad',
      uid: 'CrqInt00000001',
      idiomaOriginal: 'pt-BR',
      arquivosExternos: [
        ArquivoExterno(caminho: 'traducoes/en.binarypb', checksumSha256: shaEn),
      ],
      paginas: PaginasCroqui(
        regras: SecaoPaginas(
          conteudo: ArquivoMarkdown(
            conteudo: 'Leve seu lixo embora e respeite os ninhos.',
          ),
          subpaginas: [
            PaginaTexto(
              uid: 'PagInt00000001',
              titulo: 'Guia de Acesso',
              subtitulo: 'Horário da portaria e estacionamento',
              conteudo: ArquivoMarkdown(
                conteudo: 'A portaria abre diariamente às 7h.',
              ),
            ),
          ],
        ),
        explorar: SecaoPaginas(
          conteudo: ArquivoMarkdown(
            conteudo: 'Trilha de acesso começa na portaria.',
          ),
          subpaginas: [
            PaginaTexto(
              uid: 'PagInt00000001',
              titulo: 'Guia de Acesso',
              subtitulo: 'Horário da portaria e estacionamento',
              conteudo: ArquivoMarkdown(
                conteudo: 'A portaria abre diariamente às 7h.',
              ),
            ),
          ],
        ),
        comunidade: SecaoPaginas(
          conteudo: ArquivoMarkdown(
            conteudo: 'Associação local faz a manutenção das proteções.',
          ),
          subpaginas: [
            PaginaTexto(
              uid: 'PagInt00000001',
              titulo: 'Guia de Acesso',
              subtitulo: 'Horário da portaria e estacionamento',
              conteudo: ArquivoMarkdown(
                conteudo: 'A portaria abre diariamente às 7h.',
              ),
            ),
          ],
        ),
      ),
      picos: [pico],
    );

    repo = DatasetRepository(editorDeCroqui: editor);
    repo.activeDataset.value = ConjuntoDadosCroqui(
      picosBaixados: [
        ResumoPico(
          id: 'pico_trad',
          nome: 'Pico Tradução',
          local: 'MG',
          isDownloaded: true,
          pico: pico,
          croqui: croqui,
        ),
      ],
      picosDisponiveis: [
        ResumoPico(
          id: 'pico_trad',
          nome: 'Pico Tradução',
          local: 'MG',
          isDownloaded: true,
          pico: pico,
          croqui: croqui,
        ),
      ],
      croquisBaixados: [croqui],
    );
    ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(IdiomaApp.ingles);
    await repo.gerenciadorTraducao.garantirCarregado('pico_trad', croqui);
  });

  tearDown(() async {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Integração de Tradução de Croqui + SeloTransparenciaTraducao (Fase 2)', () {
    testWidgets(
      'ViaPage exibe descrição, rack e enfiadas traduzidas por enf.uid e alterna para original ao tocar no selo',
      (tester) async {
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              theme: construirTemaEscuro(),
              home: ViaPage(
                escalada: multiEnfiada,
                cragId: 'pico_trad',
                pico: pico,
                setor: setor,
                grupo: grupo,
                croqui: croqui,
                viewModel: ViaViewModel(
                  escalada: multiEnfiada,
                  cragId: 'pico_trad',
                  croqui: croqui,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Exposed dihedral climb in English.'), findsOneWidget);
        expect(find.textContaining('Double rack of cams up to #3.'), findsOneWidget);
        expect(find.textContaining('First pitch slab in English.'), findsOneWidget);
        expect(find.textContaining('Small nuts and micro cams.'), findsOneWidget);
        expect(
          find.byKey(const Key('selo_transparencia_traducao_acao')),
          findsOneWidget,
        );

        // Alterna para texto original tocando no selo
        await tester.ensureVisible(
          find.byKey(const Key('selo_transparencia_traducao_acao')),
        );
        await tester.tap(
          find.byKey(const Key('selo_transparencia_traducao_acao')),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Diedro exposto em português.'), findsOneWidget);
        expect(find.textContaining('Primeira enfiada em aderência.'), findsOneWidget);
      },
    );

    testWidgets(
      'SetorPage, GrupoPage, ExplorarLocalPage e TextNode modal exibem tradução e selo de transparência',
      (tester) async {
        // 1. SetorPage
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              theme: construirTemaEscuro(),
              home: SetorPage(
                setor: setor,
                grupoContext: grupo,
                cragId: 'pico_trad',
                croqui: croqui,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Sunny wall sector description in English.'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('selo_transparencia_traducao_acao')),
          findsOneWidget,
        );

        // 2. GrupoPage
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              theme: construirTemaEscuro(),
              home: GrupoPage(
                grupo: grupo,
                cragId: 'pico_trad',
                croqui: croqui,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('South wall group description in English.'),
          findsOneWidget,
        );

        // 3. ExplorarLocalPage
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              theme: construirTemaEscuro(),
              home: ExplorarLocalPage(
                pico: pico,
                cragId: 'pico_trad',
                croqui: croqui,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Access trail starts at the main gate.'),
          findsOneWidget,
        );

        // 4. RegrasPicoPage (conteúdo traduzido + selo + toggle para original)
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              theme: construirTemaEscuro(),
              home: RegrasPicoPage(
                pico: pico,
                cragId: 'pico_trad',
                croqui: croqui,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Pack out all trash and respect nesting areas.'),
          findsOneWidget,
        );
        expect(find.text('Access Guide'), findsOneWidget);
        expect(find.text('Gate hours and parking'), findsOneWidget);
        await tester.tap(find.byKey(const Key('selo_transparencia_traducao_acao')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Leve seu lixo embora e respeite os ninhos.'),
          findsOneWidget,
        );
        // Restaura exibição traduzida para os próximos passos
        await tester.tap(find.byKey(const Key('selo_transparencia_traducao_acao')));
        await tester.pumpAndSettle();

        // 5. ComunidadePicoPage (conteúdo traduzido + selo + toggle para original)
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              theme: construirTemaEscuro(),
              home: ComunidadePicoPage(
                pico: pico,
                cragId: 'pico_trad',
                croqui: croqui,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Local climbing association maintains the bolts.'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('selo_transparencia_traducao_acao')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Associação local faz a manutenção das proteções.'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('selo_transparencia_traducao_acao')));
        await tester.pumpAndSettle();

        // 6. TextNode modal reativo via construirPaginaModalParaNo (com campoTitulo + toggle)
        final modalPage = construirPaginaModalParaNo(
          TextNode(
            title: 'Guia de Acesso',
            content: 'A portaria abre diariamente às 7h.',
            cragId: 'pico_trad',
            croqui: croqui,
            entidadeUid: 'PagInt00000001',
            campoTitulo: 'titulo',
            campoConteudo: 'conteudo',
            parent: const HomeNode(),
          ),
        );
        expect(modalPage, isNotNull);
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              theme: construirTemaEscuro(),
              home: Navigator(
                pages: [
                  const MaterialPage(child: SizedBox.shrink()),
                  modalPage!,
                ],
                onDidRemovePage: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('ACCESS GUIDE'), findsOneWidget);
        expect(
          find.textContaining('Gate opens daily at 7am.'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('selo_transparencia_traducao_acao')));
        await tester.pumpAndSettle();
        expect(find.text('GUIA DE ACESSO'), findsOneWidget);
        expect(
          find.textContaining('A portaria abre diariamente às 7h.'),
          findsOneWidget,
        );
      },
    );
  });
}
