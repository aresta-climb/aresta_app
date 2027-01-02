// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/filtro_caderneta.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/services/compartilhamento/servico_compartilhamento.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/view/view_models/controlador_filtro_exportacao_caderneta.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/servico_compartilhamento_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final c2026Cipo = Cadena(
    id: '11111111-1111-4111-8111-111111111111',
    escaladaUid: 'viaCipoUid0001',
    dataAscensao: DateTime.utc(2026, 7, 14),
    tipoAscensao: TipoAscensao.aVista,
    tipoEscalada: TipoEscalada.guiado,
    tentativas: 1,
    notasPrivadas: 'Calcanhar na fenda',
  );

  final c2025Boulder = Cadena(
    id: '22222222-2222-4222-8222-222222222222',
    escaladaUid: 'boulderIga0002',
    dataAscensao: DateTime.utc(2025, 5, 10),
    tipoAscensao: TipoAscensao.flash,
    tipoEscalada: TipoEscalada.boulder,
    tentativas: 1,
  );

  const metaCipo = MetadadosViaCaderneta(
    nomeVia: 'Fenda da Águia',
    grauOficial: '7a',
    nomeSetor: 'Setor Grande',
    nomePico: 'Serra do Cipó',
    croquiUid: 'crqCipoUid0001',
  );

  const metaIgarape = MetadadosViaCaderneta(
    nomeVia: 'Bloco Democracia',
    grauOficial: 'V5',
    nomeSetor: 'Família I',
    nomePico: 'Pedra Grande',
    croquiUid: 'crqIgarape0002',
  );

  MetadadosViaCaderneta? resolverMeta(String uid) =>
      uid == 'viaCipoUid0001' ? metaCipo : metaIgarape;

  group('ControladorFiltroExportacaoCaderneta', () {
    test(
      'cacheia snapshot filtrado, recalcula estatísticas e opções de picos/anos e evita notificações redundantes',
      () {
        var notificacoes = 0;
        var chamadasMeta = 0;
        var listaFonte = <Cadena>[c2026Cipo, c2025Boulder];

        final ctrl = ControladorFiltroExportacaoCaderneta(
          obterCadenasBrutas: () => listaFonte,
          obterMetadadosVia: (uid) {
            chamadasMeta++;
            return resolverMeta(uid);
          },
          obterGrauDaVia: (uid) => resolverMeta(uid)?.grauOficial,
          aoNotificar: () => notificacoes++,
        );

        expect(ctrl.cadenasFiltradas, hasLength(2));
        // Leitura repetida no mesmo ciclo reaproveita o snapshot cacheado
        final chamadasAposPrimeira = chamadasMeta;
        expect(ctrl.cadenasFiltradas, hasLength(2));
        expect(ctrl.estatisticas.totalCadenas, 2);
        expect(chamadasMeta, equals(chamadasAposPrimeira));

        expect(ctrl.anosDisponiveis, equals([2026, 2025]));
        expect(
          ctrl.picosDisponiveis.map((p) => p.nomePico),
          equals(['Pedra Grande', 'Serra do Cipó']),
        );
        // Leitura repetida de opções também usa o cache da versão de dados
        final chamadasAposOpcoes = chamadasMeta;
        expect(ctrl.anosDisponiveis, equals([2026, 2025]));
        expect(ctrl.picosDisponiveis, hasLength(2));
        expect(chamadasMeta, equals(chamadasAposOpcoes));

        // Definir mesmo termo vazio não notifica; limpar filtro neutro não notifica
        ctrl.definirTermoBusca('');
        ctrl.limparFiltros();
        expect(notificacoes, equals(0));

        // Alterna pico, ano, estilo, modalidade e termo de busca
        ctrl.alternarPicoFiltro('crqCipoUid0001');
        expect(notificacoes, equals(1));
        expect(ctrl.cadenasFiltradas, equals([c2026Cipo]));
        expect(ctrl.estatisticas.maiorGrauVia, equals('7a'));
        expect(ctrl.estatisticas.maiorGrauBoulder, isNull);

        // Tocar novamente no mesmo pico desmarca (toggle)
        ctrl.alternarPicoFiltro('crqCipoUid0001');
        expect(ctrl.filtro.croquiUidSelecionado, isNull);
        expect(ctrl.cadenasFiltradas, hasLength(2));

        ctrl.alternarAnoFiltro(2025);
        expect(ctrl.cadenasFiltradas, equals([c2025Boulder]));
        ctrl.alternarAnoFiltro(2025);
        expect(ctrl.filtro.anoSelecionado, isNull);

        ctrl.alternarEstiloFiltro(TipoAscensao.flash);
        expect(ctrl.cadenasFiltradas, equals([c2025Boulder]));
        ctrl.alternarEstiloFiltro(TipoAscensao.flash);
        expect(ctrl.filtro.estilosSelecionados, isEmpty);

        ctrl.alternarModalidadeFiltro(TipoEscalada.boulder);
        expect(ctrl.cadenasFiltradas, equals([c2025Boulder]));
        ctrl.alternarModalidadeFiltro(TipoEscalada.boulder);
        expect(ctrl.filtro.modalidadesSelecionadas, isEmpty);

        ctrl.definirTermoBusca('cipo calcanhar');
        expect(ctrl.cadenasFiltradas, equals([c2026Cipo]));

        // Quando os dados brutos mudam, invalidarCacheFonte força recálculo
        listaFonte = <Cadena>[c2025Boulder];
        ctrl.invalidarCacheFonte();
        expect(ctrl.cadenasFiltradas, isEmpty);
        expect(ctrl.anosDisponiveis, equals([2025]));

        ctrl.limparFiltros();
        expect(ctrl.cadenasFiltradas, equals([c2025Boulder]));
      },
    );

    test(
      'exportarCsv respeita escopo (toda caderneta vs filtro atual), sinaliza estado em voo, trata lista vazia e reporta falhas ao AppLogger',
      () async {
        final loggerFake = AppLoggerFake();
        AppLogger.instance = loggerFake;
        addTearDown(AppLogger.resetForTesting);

        final shareFake = ServicoCompartilhamentoFake();
        ServicoCompartilhamento.instancia = shareFake;
        addTearDown(ServicoCompartilhamento.restaurarPadrao);
        var listaFonte = <Cadena>[];
        var notificacoes = 0;

        final ctrl = ControladorFiltroExportacaoCaderneta(
          obterCadenasBrutas: () => listaFonte,
          obterMetadadosVia: resolverMeta,
          obterGrauDaVia: (uid) => resolverMeta(uid)?.grauOficial,
          aoNotificar: () => notificacoes++,
          relogio: () => DateTime(2027, 1, 2),
          limiarIsolateCsv: 200,
        );

        // 1. Caderneta vazia -> não gera arquivo
        expect(
          await ctrl.exportarCsv(),
          equals(StatusExportacaoCsvCaderneta.cadernetaVazia),
        );
        expect(shareFake.arquivosCsvCompartilhados, isEmpty);

        // 2. Com filtro ativo -> exporta apenas o filtro atual ou toda a caderneta
        listaFonte = <Cadena>[c2026Cipo, c2025Boulder];
        ctrl.invalidarCacheFonte();
        ctrl.alternarAnoFiltro(2026);

        final statusFiltrado = await ctrl.exportarCsv(
          escopo: EscopoExportacaoCsvCaderneta.apenasFiltroAtual,
        );
        expect(statusFiltrado, equals(StatusExportacaoCsvCaderneta.sucesso));
        expect(shareFake.arquivosCsvCompartilhados, hasLength(1));
        expect(
          shareFake.arquivosCsvCompartilhados.single.nomeArquivo,
          equals('aresta_caderneta_2027-01-02.csv'),
        );
        final textoFiltrado = utf8.decode(
          shareFake.arquivosCsvCompartilhados.single.bytesCsv.sublist(3),
        );
        expect(textoFiltrado, contains('viaCipoUid0001'));
        expect(textoFiltrado, isNot(contains('boulderIga0002')));

        final statusTudo = await ctrl.exportarCsv(
          escopo: EscopoExportacaoCsvCaderneta.todaCaderneta,
        );
        expect(statusTudo, equals(StatusExportacaoCsvCaderneta.sucesso));
        final textoTudo = utf8.decode(
          shareFake.arquivosCsvCompartilhados.last.bytesCsv.sublist(3),
        );
        expect(textoTudo, contains('viaCipoUid0001'));
        expect(textoTudo, contains('boulderIga0002'));

        // 3. Falha na plataforma reporta ao Sentry com StackTrace e restaura exportandoCsv = false
        shareFake.simularErroCompartilhamento = true;
        final statusFalha = await ctrl.exportarCsv();
        expect(statusFalha, equals(StatusExportacaoCsvCaderneta.falha));
        expect(ctrl.exportandoCsv, isFalse);
        expect(loggerFake.recordedErrors, hasLength(1));
        expect(
          loggerFake.recordedErrors.single['contextMessage'],
          contains('Falha ao exportar caderneta em CSV'),
        );
        expect(loggerFake.recordedErrors.single['stackTrace'], isNotNull);

        // 4. Bloqueia chamada concorrente enquanto exportação já está em voo
        final bloqueioShare = Completer<void>();
        final servicoLento = ServicoCompartilhamento(
          executorArquivoCsv: (_, _) => bloqueioShare.future,
        );
        final ctrlConcorrente = ControladorFiltroExportacaoCaderneta(
          obterCadenasBrutas: () => listaFonte,
          obterMetadadosVia: resolverMeta,
          obterGrauDaVia: (uid) => resolverMeta(uid)?.grauOficial,
          aoNotificar: () => notificacoes++,
          obterServicoCompartilhamento: () => servicoLento,
        );

        final futuro1 = ctrlConcorrente.exportarCsv();
        expect(ctrlConcorrente.exportandoCsv, isTrue);
        final futuroDuplicado = ctrlConcorrente.exportarCsv();
        bloqueioShare.complete();
        expect(
          await futuro1,
          equals(StatusExportacaoCsvCaderneta.sucesso),
        );
        expect(
          await futuroDuplicado,
          equals(StatusExportacaoCsvCaderneta.sucesso),
        );
        expect(ctrlConcorrente.exportandoCsv, isFalse);
        expect(notificacoes, greaterThan(2));
      },
    );
  });
}
