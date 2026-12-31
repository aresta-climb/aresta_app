// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:frontend/main.dart' show kSentryDsn;
import 'package:frontend/navigation/funcoes_navegacao.dart';
import 'package:frontend/pages/caderneta.dart';
import 'package:frontend/pages/conta_exclusao_agendada.dart';
import 'package:frontend/pages/mapa_interativo.dart';
import 'package:frontend/pages/termos_de_uso.dart';
import 'package:frontend/pages/via.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/widgets/explorar/superficie_globo_explorar.dart';
import 'package:frontend/widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import 'package:frontend/widgets/via/bolha_alerta_seguranca_via.dart';
import 'encolhedor_caminho_crash.dart';
import 'receita_crash_robo.dart';

/// Resolve a semente inicial da campanha do Robô Caótico.
///
/// Quando [valorConfigurado] é `<= 0`, gera uma semente aleatória em `[1, 0x7FFFFFFE]`
/// utilizando o gerador criptograficamente seguro do sistema operacional ([math.Random.secure],
/// respaldado por `/dev/urandom` / `BCryptGenRandom`), evitando colisões de relógio.
int resolverSeedInicialCampanha([int valorConfigurado = 0]) {
  if (valorConfigurado > 0) {
    return valorConfigurado;
  }
  return math.Random.secure().nextInt(0x7FFFFFFE) + 1;
}

/// Resultado de uma única sessão exploratória executada pelo [MotorRoboCaotico].
class ResultadoSessaoRobo {
  /// Semente pseudo-aleatória utilizada na sessão.
  final int seed;

  /// Perfil de dataset utilizado na sessão.
  final TipoDatasetCaos dataset;

  /// Sequência completa de passos executados até o fim da sessão ou até a falha.
  final List<PassoRobo> passosExecutados;

  /// Indica se algum erro não tratado ou `FlutterError` ocorreu durante a sessão.
  final bool teveFalha;

  /// Exceção capturada caso [teveFalha] seja `true`.
  final Object? excecao;

  /// Pilha de execução associada à [excecao].
  final StackTrace? stackTrace;

  /// Receita mínima gerada após o shrinking caso uma falha inédita tenha ocorrido.
  final ReceitaCrashRobo? receitaGerada;

  /// Constrói o resultado imutável de uma sessão do robô caótico.
  const ResultadoSessaoRobo({
    required this.seed,
    required this.dataset,
    required this.passosExecutados,
    required this.teveFalha,
    this.excecao,
    this.stackTrace,
    this.receitaGerada,
  });
}

/// Métricas acumuladas de visitação e mutações funcionais ao longo de uma campanha do Robô Caótico.
class MetricasCoberturaCampanha {
  /// Quantidade de autenticações Magic Code OTP concluídas com sucesso na campanha.
  final int loginOtpConcluido;

  /// Quantidade de sessões/passos que montaram `ViaPage` visível.
  final int viaVisitada;

  /// Quantidade de sessões/passos que montaram `MapaInterativoPage` visível.
  final int mapaInterativoVisitado;

  /// Quantidade de sessões/passos que montaram `CadernetaPage` visível.
  final int cadernetaVisitada;

  /// Quantidade de mutações efetivas disparadas em cadenas ou interações comunitárias.
  final int interacoesMutadas;

  /// Quantidade de sessões/passos que montaram o portão bloqueante de carência (`PaginaContaExclusaoAgendada`).
  final int portaoCarenciaVisitado;

  /// Quantidade de aceites de `TermsOfUsePage` concluídos na campanha.
  final int termosAceitos;

  /// Cria o snapshot imutável de métricas de cobertura da campanha.
  const MetricasCoberturaCampanha({
    this.loginOtpConcluido = 0,
    this.viaVisitada = 0,
    this.mapaInterativoVisitado = 0,
    this.cadernetaVisitada = 0,
    this.interacoesMutadas = 0,
    this.portaoCarenciaVisitado = 0,
    this.termosAceitos = 0,
  });

  /// Retorna os identificadores dos marcos obrigatórios que permaneceram zerados.
  List<String> get marcosPendentes => <String>[
    if (loginOtpConcluido <= 0) 'loginOtpConcluido',
    if (viaVisitada <= 0) 'viaVisitada',
    if (mapaInterativoVisitado <= 0) 'mapaInterativoVisitado',
    if (cadernetaVisitada <= 0) 'cadernetaVisitada',
    if (interacoesMutadas <= 0) 'interacoesMutadas',
    if (portaoCarenciaVisitado <= 0) 'portaoCarenciaVisitado',
    if (termosAceitos <= 0) 'termosAceitos',
  ];

  /// Indica se todos os sete marcos obrigatórios de campanhas longas foram atingidos.
  bool get cumpriuMetasCampanhaLonga => marcosPendentes.isEmpty;
}

class _AcumuladorCoberturaCaos {
  int loginOtpConcluido = 0;
  int viaVisitada = 0;
  int mapaInterativoVisitado = 0;
  int cadernetaVisitada = 0;
  int interacoesMutadas = 0;
  int portaoCarenciaVisitado = 0;
  int termosAceitos = 0;

  void inspecionarTelasVisiveis() {
    if (find.byType(ViaPage, skipOffstage: true).evaluate().isNotEmpty) {
      viaVisitada++;
    }
    if (find
        .byType(MapaInterativoPage, skipOffstage: true)
        .evaluate()
        .isNotEmpty) {
      mapaInterativoVisitado++;
    }
    if (find.byType(CadernetaPage, skipOffstage: true).evaluate().isNotEmpty) {
      cadernetaVisitada++;
    }
    if (find
        .byType(PaginaContaExclusaoAgendada, skipOffstage: true)
        .evaluate()
        .isNotEmpty) {
      portaoCarenciaVisitado++;
    }
  }

  MetricasCoberturaCampanha consolidar() => MetricasCoberturaCampanha(
    loginOtpConcluido: loginOtpConcluido,
    viaVisitada: viaVisitada,
    mapaInterativoVisitado: mapaInterativoVisitado,
    cadernetaVisitada: cadernetaVisitada,
    interacoesMutadas: interacoesMutadas,
    portaoCarenciaVisitado: portaoCarenciaVisitado,
    termosAceitos: termosAceitos,
  );
}

/// Relatório consolidado ao término de uma campanha de testes caóticos por tempo.
class RelatorioCampanhaRobo {
  /// Número total de sessões exploratórias completas ou interrompidas por falha.
  final int totalSessoesExecutadas;

  /// Tempo total decorrido na campanha.
  final Duration duracaoTotal;

  /// Lista de receitas encolhidas para cada assinatura única de falha encontrada.
  final List<ReceitaCrashRobo> falhasUnicas;

  /// Contagem de ocorrências agrupada por `assinaturaFalha`.
  final Map<String, int> contagemPorAssinatura;

  /// Contadores funcionais acumulados durante toda a campanha.
  final MetricasCoberturaCampanha cobertura;

  /// Indica se esta campanha exigiu o cumprimento das metas mínimas de cobertura (`>= 60s`).
  final bool exigiuMetasCobertura;

  /// Constrói o relatório consolidado da campanha.
  const RelatorioCampanhaRobo({
    required this.totalSessoesExecutadas,
    required this.duracaoTotal,
    required this.falhasUnicas,
    required this.contagemPorAssinatura,
    this.cobertura = const MetricasCoberturaCampanha(),
    this.exigiuMetasCobertura = false,
  });

  /// Indica se a campanha deixou marcos funcionais obrigatórios sem cobertura.
  bool get teveFalhaCobertura =>
      exigiuMetasCobertura && !cobertura.cumpriuMetasCampanhaLonga;

  /// Indica se a campanha encontrou algum crash ou deixou marcos obrigatórios sem cobertura.
  bool get teveInconformidade => falhasUnicas.isNotEmpty || teveFalhaCobertura;

  /// Indica se o job de CI deve falhar ao término da campanha.
  ///
  /// No modo de campanha contínua diária (`modoCampanhaContinua: true`), crashes
  /// já reportados ao Sentry não falham o CI — reservando a falha do job para
  /// descumprimento das metas de cobertura funcional ou erros de infraestrutura/Sentry.
  bool deveFalharCi({required bool modoCampanhaContinua}) =>
      modoCampanhaContinua ? teveFalhaCobertura : teveInconformidade;

  /// Formata um resumo legível com todas as falhas e métricas de cobertura para console/CI.
  String formatarResumoConsolidado() {
    final buffer = StringBuffer()
      ..writeln('=== RELATÓRIO DA CAMPANHA DO ROBÔ CAÓTICO ===')
      ..writeln('Sessões executadas: $totalSessoesExecutadas')
      ..writeln('Duração exploratória: ${duracaoTotal.inMilliseconds}ms')
      ..writeln(
        'Cobertura: OTP=${cobertura.loginOtpConcluido} | '
        'Via=${cobertura.viaVisitada} | '
        'Mapa=${cobertura.mapaInterativoVisitado} | '
        'Caderneta=${cobertura.cadernetaVisitada} | '
        'Mutações=${cobertura.interacoesMutadas} | '
        'Carência=${cobertura.portaoCarenciaVisitado} | '
        'Termos=${cobertura.termosAceitos}',
      )
      ..writeln('Falhas únicas encontradas: ${falhasUnicas.length}');

    if (exigiuMetasCobertura && !cobertura.cumpriuMetasCampanhaLonga) {
      buffer.writeln(
        'Marcos pendentes (cobertura mínima não atingida): '
        '${cobertura.marcosPendentes.join(", ")}',
      );
    }

    for (final receita in falhasUnicas) {
      final ocorrencias = contagemPorAssinatura[receita.assinaturaFalha] ?? 1;
      buffer
        ..writeln('---------------------------------------------')
        ..writeln(
          'Assinatura: ${receita.assinaturaFalha} ($ocorrencias ocorrência(s))',
        )
        ..writeln(
          'Seed inicial: ${receita.seed} | Dataset: ${receita.dataset.name}',
        )
        ..writeln('Erro: ${receita.resumoErro}')
        ..writeln(
          'Passos reduzidos: ${receita.passosMinimos.length} '
          '(original: ${receita.passosOriginais.length})',
        )
        ..writeln('Instruções:\n${receita.instrucoesRegressao}');
    }
    return buffer.toString();
  }
}

/// Motor de testes exploratórios caóticos determinísticos ("Monkey / Fuzzing Test") para Flutter.
///
/// Inspeciona dinamicamente os widgets visíveis na tela a cada passo, sorteia interações
/// guiadas por uma `seed` pseudo-aleatória, alterna entre avanços temporais parciais (`pump`)
/// e completos (`pumpAndSettle`), e utiliza busca binária ([EncolhedorCaminhoCrash]) para
/// isolar a receita mínima de reprodução sempre que um crash é detectado.
class MotorRoboCaotico {
  /// Instância do [WidgetTester] onde a árvore de widgets é exercitada.
  final WidgetTester tester;

  /// Callback responsável por reiniciar e montar a árvore de widgets limpa para um [TipoDatasetCaos].
  final Future<void> Function(TipoDatasetCaos dataset)? montarCenario;

  /// Callback opcional que recebe também a [seed] da sessão para alternar plataforma e estado inicial.
  final Future<void> Function(TipoDatasetCaos dataset, int seed)?
  montarCenarioComSeed;

  /// Callback opcional para simular a conclusão de sincronização em segundo plano.
  final Future<void> Function()? aoDispararEventoSync;

  /// Callback opcional para simular alternância de conectividade de rede (online/offline).
  final Future<void> Function()? aoAlternarConectividade;

  /// Diretório onde arquivos `.json` de [ReceitaCrashRobo] serão salvos quando uma falha ocorrer.
  final Directory? diretorioSaidaReceitas;

  /// Se `true`, envia falhas inéditas para `AppLogger.logCrash` com o contexto `receita_robo_caotico`.
  final bool reportarAoSentry;

  /// Limite máximo de execuções de replay durante o shrinking por busca binária.
  final int maxTentativasShrinking;

  /// Strings de fuzzing usadas para testar campos de busca e formulários (incluindo OTP, e-mail e confirmação de exclusão).
  static final List<String> _entradasTextoFuzz = <String>[
    '',
    ' ',
    'cipó',
    'Escalador Caos',
    'escalador@arestaclimb.com',
    '123456',
    '000000',
    '🧗‍♂️🔥⛰️',
    'a' * 250,
    r"'; DROP TABLE cadenas; --",
    '<small><b>teste</b></small>',
    '999999999',
  ];

  /// Tipos de widgets interativos priorizados para ações de toque (`tap`).
  static final List<Type> _tiposInterativosTap = <Type>[
    SnackBarAction,
    FilledButton,
    ElevatedButton,
    TextButton,
    OutlinedButton,
    IconButton,
    FloatingActionButton,
    BackButton,
    BotaoVoltarComRetornoInicio,
    BolhaEmojiAlertaVia,
    ListTile,
    NavigationDestination,
    Tab,
    FilterChip,
    ChoiceChip,
    ActionChip,
    Switch,
    Checkbox,
    InkWell,
  ];

  /// Cria uma instância do [MotorRoboCaotico].
  const MotorRoboCaotico({
    required this.tester,
    this.montarCenario,
    this.montarCenarioComSeed,
    this.aoDispararEventoSync,
    this.aoAlternarConectividade,
    this.diretorioSaidaReceitas,
    this.reportarAoSentry = false,
    this.maxTentativasShrinking = 25,
  }) : assert(
         montarCenario != null || montarCenarioComSeed != null,
         'Informe montarCenario ou montarCenarioComSeed.',
       );

  Future<void> _prepararCenario(TipoDatasetCaos dataset, int seed) {
    if (montarCenarioComSeed != null) {
      return montarCenarioComSeed!(dataset, seed);
    }
    return montarCenario!(dataset);
  }

  /// Executa uma única sessão exploratória determinística com a [seed] e [dataset] informados.
  Future<ResultadoSessaoRobo> executarSessao({
    required int seed,
    required TipoDatasetCaos dataset,
    int maxPassos = 25,
    bool encolherAoFalhar = true,
  }) => _executarSessaoInterna(
    seed: seed,
    dataset: dataset,
    maxPassos: maxPassos,
    encolherAoFalhar: encolherAoFalhar,
  );

  static (bool, int, int) _capturarSnapshotMutavelSeguro() {
    var autenticado = false;
    var versaoInteracoes = 0;
    var qtdCadenas = 0;
    try {
      autenticado = ServicoAutenticacaoLocal.instancia.estaAutenticado;
      versaoInteracoes =
          RepositorioInteracoesViaMemoria.instancia.alteracoesListenable.value;
      qtdCadenas =
          RepositorioCadernetaLocal.instancia.cadenasNotifier.value.length;
    } on Object {
      return (autenticado, versaoInteracoes, qtdCadenas);
    }
    return (autenticado, versaoInteracoes, qtdCadenas);
  }

  Future<ResultadoSessaoRobo> _executarSessaoInterna({
    required int seed,
    required TipoDatasetCaos dataset,
    required int maxPassos,
    required bool encolherAoFalhar,
    _AcumuladorCoberturaCaos? acumuladorCobertura,
  }) async {
    final random = math.Random(seed);
    final historicoPassos = <PassoRobo>[];
    final filaPassosPlanejados = <PassoRobo>[];

    final falhaMontagem = await _executarCapturandoErro(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await _prepararCenario(dataset, seed);
    });
    if (falhaMontagem != null) {
      ReceitaCrashRobo? receita;
      if (encolherAoFalhar) {
        receita = await processarFalhaComShrinking(
          seed: seed,
          dataset: dataset,
          passosAteFalha: historicoPassos,
          excecao: falhaMontagem.excecao,
          stackTrace: falhaMontagem.stackTrace,
        );
      }
      return ResultadoSessaoRobo(
        seed: seed,
        dataset: dataset,
        passosExecutados: List<PassoRobo>.unmodifiable(historicoPassos),
        teveFalha: true,
        excecao: falhaMontagem.excecao,
        stackTrace: falhaMontagem.stackTrace,
        receitaGerada: receita,
      );
    }

    acumuladorCobertura?.inspecionarTelasVisiveis();

    for (var indicePasso = 0; indicePasso < maxPassos; indicePasso++) {
      final passo = _sortearProximoPasso(random, filaPassosPlanejados);
      historicoPassos.add(passo);

      final antes = acumuladorCobertura != null
          ? _capturarSnapshotMutavelSeguro()
          : null;
      final termosVisivelAntes = acumuladorCobertura != null
          ? find.byType(TermsOfUsePage, skipOffstage: true).evaluate().isNotEmpty
          : false;

      final falhaPasso = await _executarPasso(passo);
      if (falhaPasso != null) {
        ReceitaCrashRobo? receita;
        if (encolherAoFalhar) {
          receita = await processarFalhaComShrinking(
            seed: seed,
            dataset: dataset,
            passosAteFalha: historicoPassos,
            excecao: falhaPasso.excecao,
            stackTrace: falhaPasso.stackTrace,
          );
        }
        return ResultadoSessaoRobo(
          seed: seed,
          dataset: dataset,
          passosExecutados: List<PassoRobo>.unmodifiable(historicoPassos),
          teveFalha: true,
          excecao: falhaPasso.excecao,
          stackTrace: falhaPasso.stackTrace,
          receitaGerada: receita,
        );
      }

      if (acumuladorCobertura != null && antes != null) {
        acumuladorCobertura.inspecionarTelasVisiveis();
        final depois = _capturarSnapshotMutavelSeguro();
        if (!antes.$1 &&
            depois.$1 &&
            passo.alvo?.valorKey == 'btn_confirmar_codigo_otp') {
          acumuladorCobertura.loginOtpConcluido++;
        }
        if (depois.$2 != antes.$2 || depois.$3 != antes.$3) {
          acumuladorCobertura.interacoesMutadas++;
        }
        if (termosVisivelAntes &&
            find.byType(TermsOfUsePage, skipOffstage: true).evaluate().isEmpty) {
          acumuladorCobertura.termosAceitos++;
        }
      }
    }

    return ResultadoSessaoRobo(
      seed: seed,
      dataset: dataset,
      passosExecutados: List<PassoRobo>.unmodifiable(historicoPassos),
      teveFalha: false,
    );
  }

  /// Executa uma campanha exploratória contínua até atingir [duracaoMaxima].
  ///
  /// Percorre todo o orçamento de tempo alternando seeds e datasets (`normal` e `toxico`),
  /// deduplica falhas repetidas pela assinatura para evitar shrinking redundante, coleta
  /// métricas de cobertura funcional e retorna um [RelatorioCampanhaRobo] consolidado ao final.
  Future<RelatorioCampanhaRobo> executarCampanhaPorTempo({
    required Duration duracaoMaxima,
    int maxPassosPorSessao = 25,
    int seedInicial = 0,
    bool? exigirMetasCobertura,
  }) async {
    final seedBase = resolverSeedInicialCampanha(seedInicial);
    final cronometro = Stopwatch()..start();
    final falhasUnicas = <ReceitaCrashRobo>[];
    final contagemPorAssinatura = <String, int>{};
    final acumuladorCobertura = _AcumuladorCoberturaCaos();
    final validacaoCoberturaAtiva =
        exigirMetasCobertura ?? (duracaoMaxima >= const Duration(seconds: 60));
    var sessoesExecutadas = 0;

    while (cronometro.elapsed < duracaoMaxima || sessoesExecutadas < 2) {
      if (reportarAoSentry) {
        await _garantirSentryInicializadoParaCampanha();
      }
      final seedAtual = seedBase + sessoesExecutadas;
      final datasetAtual = sessoesExecutadas.isEven
          ? TipoDatasetCaos.normal
          : TipoDatasetCaos.toxico;

      final resultado = await _executarSessaoInterna(
        seed: seedAtual,
        dataset: datasetAtual,
        maxPassos: maxPassosPorSessao,
        encolherAoFalhar: false,
        acumuladorCobertura: acumuladorCobertura,
      );
      sessoesExecutadas++;

      if (resultado.teveFalha && resultado.excecao != null) {
        final assinatura = ReceitaCrashRobo.extrairAssinaturaFalha(
          resultado.excecao!,
          resultado.stackTrace,
        );
        final contagemAnterior = contagemPorAssinatura[assinatura] ?? 0;
        contagemPorAssinatura[assinatura] = contagemAnterior + 1;

        if (contagemAnterior == 0) {
          // Pausa o cronômetro durante o shrinking para não descontar do orçamento exploratório
          cronometro.stop();
          final receita = await processarFalhaComShrinking(
            seed: seedAtual,
            dataset: datasetAtual,
            passosAteFalha: resultado.passosExecutados,
            excecao: resultado.excecao!,
            stackTrace: resultado.stackTrace,
          );
          falhasUnicas.add(receita);
          cronometro.start();
        }
      }

      if (duracaoMaxima == Duration.zero && sessoesExecutadas >= 1) {
        break;
      }
    }

    cronometro.stop();
    if (reportarAoSentry) {
      await _finalizarSentryCampanha();
    }
    return RelatorioCampanhaRobo(
      totalSessoesExecutadas: sessoesExecutadas,
      duracaoTotal: cronometro.elapsed,
      falhasUnicas: List<ReceitaCrashRobo>.unmodifiable(falhasUnicas),
      contagemPorAssinatura: Map<String, int>.unmodifiable(
        contagemPorAssinatura,
      ),
      cobertura: acumuladorCobertura.consolidar(),
      exigiuMetasCobertura: validacaoCoberturaAtiva,
    );
  }

  /// Reproduz deterministicamente uma sequência de [passos] sobre o [dataset] informado.
  ///
  /// Retorna a assinatura da falha (`TipoExcecao|FramePrincipal`) caso ocorra um crash,
  /// ou `null` caso todos os passos completem sem erros.
  Future<String?> reproduzirCaminho({
    required TipoDatasetCaos dataset,
    required List<PassoRobo> passos,
    int seed = 1,
  }) async {
    final falhaMontagem = await _executarCapturandoErro(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await _prepararCenario(dataset, seed);
    });
    if (falhaMontagem != null) {
      return ReceitaCrashRobo.extrairAssinaturaFalha(
        falhaMontagem.excecao,
        falhaMontagem.stackTrace,
      );
    }

    for (final passo in passos) {
      final falhaPasso = await _executarPasso(passo);
      if (falhaPasso != null) {
        return ReceitaCrashRobo.extrairAssinaturaFalha(
          falhaPasso.excecao,
          falhaPasso.stackTrace,
        );
      }
    }
    return null;
  }

  /// Encolhe [passosAteFalha] via busca binária, persiste a receita `.json` em disco
  /// (se [diretorioSaidaReceitas] estiver configurado) e reporta ao Sentry via [AppLogger.logCrash].
  Future<ReceitaCrashRobo> processarFalhaComShrinking({
    required int seed,
    required TipoDatasetCaos dataset,
    required List<PassoRobo> passosAteFalha,
    required Object excecao,
    StackTrace? stackTrace,
  }) async {
    final assinaturaAlvo = ReceitaCrashRobo.extrairAssinaturaFalha(
      excecao,
      stackTrace,
    );
    final prefixoTipoExcecao = '${excecao.runtimeType}|';

    final passosMinimos = await EncolhedorCaminhoCrash.encolher(
      passosOriginais: passosAteFalha,
      assinaturaAlvo: assinaturaAlvo,
      maxTentativas: maxTentativasShrinking,
      testarSequencia: (candidato) async {
        final assinaturaObtida = await reproduzirCaminho(
          dataset: dataset,
          passos: candidato,
          seed: seed,
        );
        if (assinaturaObtida == null) return null;
        if (assinaturaObtida == assinaturaAlvo ||
            assinaturaObtida.startsWith(prefixoTipoExcecao)) {
          return assinaturaAlvo;
        }
        return assinaturaObtida;
      },
    );

    final receita = ReceitaCrashRobo.criar(
      seed: seed,
      dataset: dataset,
      excecao: excecao,
      stackTrace: stackTrace,
      passosMinimos: passosMinimos,
      passosOriginais: passosAteFalha,
    );

    if (diretorioSaidaReceitas != null) {
      final nomeArquivo = 'crash_${dataset.name}_seed_$seed.json';
      final arquivo = File(
        '${diretorioSaidaReceitas!.path}${Platform.pathSeparator}$nomeArquivo',
      );
      receita.salvarEmArquivo(arquivo);
    }

    if (reportarAoSentry) {
      await _enviarCrashParaSentry(
        receita: receita,
        excecao: excecao,
        stackTrace: stackTrace ?? StackTrace.current,
      );
    }

    return receita;
  }

  static const String _kGitShaCaos = String.fromEnvironment('GIT_SHA');
  static const String _kGitCommitDataCaos = String.fromEnvironment(
    'GIT_COMMIT_DATA',
  );

  /// Garante que o Sentry esteja inicializado em tempo real para a campanha.
  ///
  /// Mantém `AppLogger.ignorarAmbienteDeTestesOverride` inalterado durante as
  /// sessões (ativando-o apenas dentro de [_enviarCrashParaSentry] sob
  /// `tester.runAsync` + [_HttpOverridesRedeRealCaos]) para evitar ruído do
  /// Crashlytics e envios acidentais de dentro da zona `FakeAsync`.
  Future<void> _garantirSentryInicializadoParaCampanha() async {
    final logger = AppLogger.instance;
    if (logger.runtimeType != AppLogger ||
        logger.sentryCaptureOverride != null) {
      return;
    }
    await tester.runAsync(() async {
      await HttpOverrides.runWithHttpOverrides(() async {
        if (!Sentry.isEnabled) {
          await Sentry.init((options) {
            options.dsn = kSentryDsn;
            options.environment = 'robo_caotico';
          });
          if (!Sentry.isEnabled) {
            throw StateError(
              'Falha Fail-Fast: Sentry não foi inicializado durante campanha do Robô Caótico.',
            );
          }
          await Sentry.configureScope((scope) {
            scope.setTag('origem_crash', 'robo_caotico');
            if (_kGitShaCaos.isNotEmpty) {
              scope.setTag('git_sha', _kGitShaCaos);
            }
            if (_kGitCommitDataCaos.isNotEmpty) {
              scope.setTag('git_commit_data', _kGitCommitDataCaos);
            }
          });
        }
      }, _HttpOverridesRedeRealCaos());
    });
  }

  /// Drena deterministicamente todos os envelopes Sentry pendentes ao encerrar a campanha.
  Future<void> _finalizarSentryCampanha() async {
    final logger = AppLogger.instance;
    if (logger.runtimeType != AppLogger ||
        logger.sentryCaptureOverride != null) {
      return;
    }
    await tester.runAsync(() async {
      await HttpOverrides.runWithHttpOverrides(() async {
        await logger.aguardarEnviosSentryPendentes().timeout(
          const Duration(seconds: 30),
          onTimeout: () {},
        );
        if (Sentry.isEnabled) {
          await Sentry.close().timeout(
            const Duration(seconds: 15),
            onTimeout: () {},
          );
        }
      }, _HttpOverridesRedeRealCaos());
    });
  }

  /// Envia a falha capturada ao `AppLogger.instance.logCrash`.
  ///
  /// Quando executado com a instância real de [AppLogger] dentro do `flutter test`,
  /// utiliza `tester.runAsync` e restaura o `HttpClient` real para que o pacote `sentry`
  /// consiga transmitir o evento via HTTPS e aguarda o flush determinístico antes de retornar.
  Future<void> _enviarCrashParaSentry({
    required ReceitaCrashRobo receita,
    required Object excecao,
    required StackTrace stackTrace,
  }) async {
    final logger = AppLogger.instance;
    final contextos = <String, Map<String, dynamic>>{
      'receita_robo_caotico': receita.toJson(),
    };
    final mensagem =
        'Robô Caótico detectou falha reproduzível (${receita.assinaturaFalha})';

    // Em testes unitários com AppLoggerFake ou override em memória, chama diretamente
    if (logger.runtimeType != AppLogger ||
        logger.sentryCaptureOverride != null) {
      logger.logCrash(
        mensagem,
        error: excecao,
        stackTrace: stackTrace,
        contextosExtras: contextos,
      );
      return;
    }

    await tester.runAsync(() async {
      await HttpOverrides.runWithHttpOverrides(() async {
        if (!Sentry.isEnabled) {
          await _garantirSentryInicializadoParaCampanha();
        }
        final anterior = logger.ignorarAmbienteDeTestesOverride;
        logger.ignorarAmbienteDeTestesOverride = true;
        try {
          logger.logCrash(
            mensagem,
            error: excecao,
            stackTrace: stackTrace,
            contextosExtras: contextos,
          );
          await logger.aguardarEnviosSentryPendentes();
        } finally {
          logger.ignorarAmbienteDeTestesOverride = anterior;
        }
      }, _HttpOverridesRedeRealCaos());
    });
  }

  static bool _existeChaveVisivel(String valorKey) => find
      .byKey(ValueKey<String>(valorKey), skipOffstage: true)
      .evaluate()
      .isNotEmpty;

  /// Inspeciona os widgets visíveis e sorteia o próximo [PassoRobo] de forma determinística.
  PassoRobo _sortearProximoPasso(
    math.Random random, [
    List<PassoRobo>? filaPassosPlanejados,
  ]) {
    if (filaPassosPlanejados != null && filaPassosPlanejados.isNotEmpty) {
      return filaPassosPlanejados.removeAt(0);
    }

    final usarPumpAndSettle = random.nextDouble() >= 0.45;
    final pumpMs = usarPumpAndSettle ? null : (50 + random.nextInt(301));

    // Enfileira sequências coordenadas de passos elementares compatíveis com ddmin
    if (filaPassosPlanejados != null) {
      if (_existeChaveVisivel('checkbox_aceite_termos') &&
          _existeChaveVisivel('btn_aceitar_termos') &&
          random.nextDouble() < 0.70) {
        filaPassosPlanejados.addAll(<PassoRobo>[
          const PassoRobo(
            acao: TipoAcaoRobo.tap,
            alvo: SeletorAlvoRobo.porKey('checkbox_aceite_termos'),
          ),
          PassoRobo(
            acao: TipoAcaoRobo.tap,
            alvo: const SeletorAlvoRobo.porKey('btn_aceitar_termos'),
            pumpAndSettle: usarPumpAndSettle,
            pumpMs: pumpMs,
          ),
        ]);
        return filaPassosPlanejados.removeAt(0);
      }
      if (_existeChaveVisivel('pagina_excluir_conta') &&
          _existeChaveVisivel('checkbox_ciencia_exclusao_conta') &&
          _existeChaveVisivel('campo_confirmacao_exclusao_conta') &&
          _existeChaveVisivel('btn_confirmar_exclusao_conta') &&
          random.nextDouble() < 0.55) {
        filaPassosPlanejados.addAll(<PassoRobo>[
          const PassoRobo(
            acao: TipoAcaoRobo.tap,
            alvo: SeletorAlvoRobo.porKey('checkbox_ciencia_exclusao_conta'),
          ),
          const PassoRobo(
            acao: TipoAcaoRobo.digitarTexto,
            alvo: SeletorAlvoRobo.porKey('campo_confirmacao_exclusao_conta'),
            textoDigitado: 'Escalador Caos',
          ),
          PassoRobo(
            acao: TipoAcaoRobo.tap,
            alvo: const SeletorAlvoRobo.porKey('btn_confirmar_exclusao_conta'),
            pumpAndSettle: usarPumpAndSettle,
            pumpMs: pumpMs,
          ),
        ]);
        return filaPassosPlanejados.removeAt(0);
      }
      if (_existeChaveVisivel('item_menu_entrar_conta') &&
          random.nextDouble() < 0.35) {
        filaPassosPlanejados.add(
          PassoRobo(
            acao: TipoAcaoRobo.tap,
            alvo: const SeletorAlvoRobo.porKey('item_menu_entrar_conta'),
            pumpAndSettle: usarPumpAndSettle,
            pumpMs: pumpMs,
          ),
        );
        return filaPassosPlanejados.removeAt(0);
      }
      if (_existeChaveVisivel('campo_login_email') &&
          _existeChaveVisivel('btn_enviar_codigo_otp') &&
          random.nextDouble() < 0.45) {
        final codigoSorteado = random.nextDouble() < 0.80 ? '123456' : '000000';
        filaPassosPlanejados.addAll(<PassoRobo>[
          const PassoRobo(
            acao: TipoAcaoRobo.digitarTexto,
            alvo: SeletorAlvoRobo.porKey('campo_login_email'),
            textoDigitado: 'escalador@arestaclimb.com',
          ),
          const PassoRobo(
            acao: TipoAcaoRobo.tap,
            alvo: SeletorAlvoRobo.porKey('btn_enviar_codigo_otp'),
          ),
          PassoRobo(
            acao: TipoAcaoRobo.digitarTexto,
            alvo: const SeletorAlvoRobo.porKey('campo_login_codigo_otp'),
            textoDigitado: codigoSorteado,
          ),
          PassoRobo(
            acao: TipoAcaoRobo.tap,
            alvo: const SeletorAlvoRobo.porKey('btn_confirmar_codigo_otp'),
            pumpAndSettle: usarPumpAndSettle,
            pumpMs: pumpMs,
          ),
        ]);
        return filaPassosPlanejados.removeAt(0);
      }
      if (_existeChaveVisivel('campo_login_codigo_otp') &&
          _existeChaveVisivel('btn_confirmar_codigo_otp') &&
          random.nextDouble() < 0.55) {
        filaPassosPlanejados.addAll(<PassoRobo>[
          const PassoRobo(
            acao: TipoAcaoRobo.digitarTexto,
            alvo: SeletorAlvoRobo.porKey('campo_login_codigo_otp'),
            textoDigitado: '123456',
          ),
          PassoRobo(
            acao: TipoAcaoRobo.tap,
            alvo: const SeletorAlvoRobo.porKey('btn_confirmar_codigo_otp'),
            pumpAndSettle: usarPumpAndSettle,
            pumpMs: pumpMs,
          ),
        ]);
        return filaPassosPlanejados.removeAt(0);
      }
    }

    final candidatos = <PassoRobo>[];

    // 1. Descobre widgets clicáveis visíveis
    final seletoresTap = _descobrirSeletoresInterativosTap();
    for (final seletor in seletoresTap) {
      candidatos.add(
        PassoRobo(
          acao: TipoAcaoRobo.tap,
          alvo: seletor,
          pumpAndSettle: usarPumpAndSettle,
          pumpMs: pumpMs,
        ),
      );
    }

    // 2. Descobre campos de texto visíveis
    final seletoresTexto = _descobrirSeletoresPorTipo(TextField);
    for (final seletor in seletoresTexto) {
      final textoSorteado =
          _entradasTextoFuzz[random.nextInt(_entradasTextoFuzz.length)];
      candidatos.add(
        PassoRobo(
          acao: TipoAcaoRobo.digitarTexto,
          alvo: seletor,
          textoDigitado: textoSorteado,
          pumpAndSettle: usarPumpAndSettle,
          pumpMs: pumpMs,
        ),
      );
    }

    // 3. Descobre listas/scrollables visíveis e superfícies bidimensionais (Mapa / Globo)
    final seletoresScroll = _descobrirSeletoresPorTipo(Scrollable);
    for (final seletor in seletoresScroll) {
      final dy = (random.nextBool() ? -1.0 : 1.0) * (120 + random.nextInt(300));
      candidatos.add(
        PassoRobo(
          acao: TipoAcaoRobo.scroll,
          alvo: seletor,
          deslocamentoDx: 0.0,
          deslocamentoDy: dy,
          pumpAndSettle: usarPumpAndSettle,
          pumpMs: pumpMs,
        ),
      );
    }

    final superficies2d = <SeletorAlvoRobo>[
      ..._descobrirSeletoresPorTipo(InteractiveViewer),
      ..._descobrirSeletoresPorTipo(SuperficieGloboExplorar),
    ];
    for (final seletor2d in superficies2d) {
      final dx = (random.nextBool() ? -1.0 : 1.0) * (80 + random.nextInt(180));
      final dy = (random.nextBool() ? -1.0 : 1.0) * (80 + random.nextInt(180));
      candidatos.add(
        PassoRobo(
          acao: TipoAcaoRobo.scroll,
          alvo: seletor2d,
          deslocamentoDx: dx,
          deslocamentoDy: dy,
          pumpAndSettle: usarPumpAndSettle,
          pumpMs: pumpMs,
        ),
      );
    }

    // 4. Ações globais de navegação e eventos assíncronos
    candidatos.add(
      PassoRobo(
        acao: TipoAcaoRobo.voltarSistema,
        pumpAndSettle: usarPumpAndSettle,
        pumpMs: pumpMs,
      ),
    );
    candidatos.add(
      PassoRobo(
        acao: TipoAcaoRobo.voltarAppNav,
        pumpAndSettle: usarPumpAndSettle,
        pumpMs: pumpMs,
      ),
    );

    if (aoDispararEventoSync != null) {
      candidatos.add(
        PassoRobo(
          acao: TipoAcaoRobo.dispararEventoSync,
          pumpAndSettle: usarPumpAndSettle,
          pumpMs: pumpMs,
        ),
      );
    }

    if (aoAlternarConectividade != null) {
      candidatos.add(
        PassoRobo(
          acao: TipoAcaoRobo.alternarConectividade,
          pumpAndSettle: usarPumpAndSettle,
          pumpMs: pumpMs,
        ),
      );
    }

    return candidatos[random.nextInt(candidatos.length)];
  }

  /// Descobre seletores semânticos para widgets clicáveis atualmente visíveis.
  List<SeletorAlvoRobo> _descobrirSeletoresInterativosTap() {
    final resultado = <SeletorAlvoRobo>[];
    for (final tipo in _tiposInterativosTap) {
      resultado.addAll(_descobrirSeletoresPorTipo(tipo));
    }
    resultado.addAll(_descobrirPopupMenusVisiveis());
    resultado.addAll(_descobrirGestureDetectorsIdentificados());
    return resultado;
  }

  /// Descobre instâncias visíveis de [PopupMenuButton] independente do tipo genérico `<T>`.
  List<SeletorAlvoRobo> _descobrirPopupMenusVisiveis() {
    final finder = find.byElementPredicate(
      (el) => el.widget is PopupMenuButton,
      skipOffstage: true,
    );
    final elementos = finder.evaluate().toList();
    final seletores = <SeletorAlvoRobo>[];
    final contagemPorKey = <String, int>{};
    final contagemPorTipo = <String, int>{};

    for (final el in elementos) {
      final key = el.widget.key;
      if (key is ValueKey<String>) {
        final ocorrencia = contagemPorKey[key.value] ?? 0;
        contagemPorKey[key.value] = ocorrencia + 1;
        seletores.add(
          SeletorAlvoRobo.porKey(key.value, ocorrencia: ocorrencia),
        );
        continue;
      }
      final nomeTipo = el.widget.runtimeType.toString();
      final indice = contagemPorTipo[nomeTipo] ?? 0;
      contagemPorTipo[nomeTipo] = indice + 1;
      seletores.add(
        SeletorAlvoRobo.porTipoEIndice(
          tipoWidget: nomeTipo,
          ocorrencia: indice,
        ),
      );
    }
    return seletores;
  }

  /// Descobre [GestureDetector]s visíveis com `ValueKey<String>` própria e `onTap` ativo.
  List<SeletorAlvoRobo> _descobrirGestureDetectorsIdentificados() {
    final finder = find.byType(GestureDetector, skipOffstage: true);
    final elementos = finder.evaluate().toList();
    final seletores = <SeletorAlvoRobo>[];
    final contagemPorKey = <String, int>{};

    for (final el in elementos) {
      final widget = el.widget as GestureDetector;
      final key = widget.key;
      if (widget.onTap == null || key is! ValueKey<String>) continue;
      final ocorrencia = contagemPorKey[key.value] ?? 0;
      contagemPorKey[key.value] = ocorrencia + 1;
      seletores.add(
        SeletorAlvoRobo.porKey(key.value, ocorrencia: ocorrencia),
      );
    }
    return seletores;
  }

  /// Descobre seletores semânticos resilientes para todos os elementos visíveis de [tipo].
  List<SeletorAlvoRobo> _descobrirSeletoresPorTipo(Type tipo) {
    final finder = find.byType(tipo, skipOffstage: true);
    final elementos = finder.evaluate().toList();
    final seletores = <SeletorAlvoRobo>[];

    final contagemPorKey = <String, int>{};
    final contagemPorTexto = <String, int>{};
    final contagemPorIcone = <int, int>{};

    for (var i = 0; i < elementos.length; i++) {
      final el = elementos[i];
      final nomeTipo = el.widget.runtimeType.toString();
      final key = el.widget.key;

      if (key is ValueKey<String>) {
        final ocorrencia = contagemPorKey[key.value] ?? 0;
        contagemPorKey[key.value] = ocorrencia + 1;
        seletores.add(
          SeletorAlvoRobo.porKey(key.value, ocorrencia: ocorrencia),
        );
        continue;
      }

      final texto = _extrairPrimeiroTextoDescendente(el);
      if (texto != null) {
        final ocorrencia = contagemPorTexto[texto] ?? 0;
        contagemPorTexto[texto] = ocorrencia + 1;
        seletores.add(
          SeletorAlvoRobo.porTipoETexto(
            tipoWidget: nomeTipo,
            texto: texto,
            ocorrencia: ocorrencia,
          ),
        );
        continue;
      }

      final iconeCodePoint = _extrairPrimeiroIconeDescendente(el);
      if (iconeCodePoint != null) {
        final ocorrencia = contagemPorIcone[iconeCodePoint] ?? 0;
        contagemPorIcone[iconeCodePoint] = ocorrencia + 1;
        seletores.add(
          SeletorAlvoRobo.porTipoEIcone(
            tipoWidget: nomeTipo,
            iconeCodePoint: iconeCodePoint,
            ocorrencia: ocorrencia,
          ),
        );
        continue;
      }

      seletores.add(
        SeletorAlvoRobo.porTipoEIndice(tipoWidget: nomeTipo, ocorrencia: i),
      );
    }

    return seletores;
  }

  /// Executa um [PassoRobo] e seu avanço temporal correspondente, capturando qualquer exceção.
  Future<_FalhaCapturada?> _executarPasso(PassoRobo passo) async {
    return _executarCapturandoErro(() async {
      switch (passo.acao) {
        case TipoAcaoRobo.tap:
          final finder = _resolverFinder(passo.alvo);
          if (finder != null) {
            await tester.tap(finder, warnIfMissed: false);
          }
        case TipoAcaoRobo.digitarTexto:
          final finder = _resolverFinder(passo.alvo);
          if (finder != null) {
            await tester.enterText(finder, passo.textoDigitado ?? '');
          }
        case TipoAcaoRobo.scroll:
          final finder = _resolverFinder(passo.alvo);
          if (finder != null) {
            await tester.drag(
              finder,
              Offset(
                passo.deslocamentoDx ?? 0.0,
                passo.deslocamentoDy ?? -200.0,
              ),
              warnIfMissed: false,
            );
          }
        case TipoAcaoRobo.voltarSistema:
          await tester.binding.handlePopRoute();
        case TipoAcaoRobo.voltarAppNav:
          final elementos = find
              .byType(Scaffold, skipOffstage: true)
              .evaluate();
          if (elementos.isNotEmpty) {
            AppNav.back(elementos.first);
          }
        case TipoAcaoRobo.dispararEventoSync:
          if (aoDispararEventoSync != null) {
            await aoDispararEventoSync!();
          }
        case TipoAcaoRobo.alternarConectividade:
          if (aoAlternarConectividade != null) {
            await aoAlternarConectividade!();
          }
      }

      await _avancarTempo(passo);
    });
  }

  /// Avança os quadros da interface conforme especificado no [passo] (`pump` parcial ou `pumpAndSettle`).
  Future<void> _avancarTempo(PassoRobo passo) async {
    if (passo.pumpAndSettle) {
      try {
        await tester.pumpAndSettle(
          const Duration(milliseconds: 16),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 2),
        );
      } on FlutterError catch (erro) {
        // Animações infinitas (ex: CircularProgressIndicator) dão timeout no pumpAndSettle;
        // nesses casos avançamos um frame simples sem considerar o timeout como crash.
        if (!erro.message.contains('pumpAndSettle timed out')) {
          rethrow;
        }
        await tester.pump(const Duration(milliseconds: 100));
      }
    } else {
      await tester.pump(Duration(milliseconds: passo.pumpMs ?? 100));
    }
  }

  /// Resolve um [SeletorAlvoRobo] para um [Finder] apontando para uma única ocorrência visível.
  Finder? _resolverFinder(SeletorAlvoRobo? seletor) {
    if (seletor == null) return null;

    Finder finderBase;
    switch (seletor.tipo) {
      case TipoSeletorRobo.porKey:
        finderBase = find.byKey(
          ValueKey<String>(seletor.valorKey!),
          skipOffstage: true,
        );
      case TipoSeletorRobo.porTipoETexto:
        finderBase = find.byElementPredicate(
          (el) =>
              el.widget.runtimeType.toString() == seletor.tipoWidget &&
              _extrairPrimeiroTextoDescendente(el) == seletor.texto,
          skipOffstage: true,
        );
      case TipoSeletorRobo.porTipoEIcone:
        finderBase = find.byElementPredicate(
          (el) =>
              el.widget.runtimeType.toString() == seletor.tipoWidget &&
              _extrairPrimeiroIconeDescendente(el) == seletor.iconeCodePoint,
          skipOffstage: true,
        );
      case TipoSeletorRobo.porTipoEIndice:
        finderBase = find.byElementPredicate(
          (el) => el.widget.runtimeType.toString() == seletor.tipoWidget,
          skipOffstage: true,
        );
    }

    final avaliados = finderBase.evaluate().toList();
    if (avaliados.isEmpty || seletor.ocorrencia >= avaliados.length) {
      return null;
    }
    return finderBase.at(seletor.ocorrencia);
  }

  /// Executa [bloco] interceptando erros do framework Flutter (`FlutterError.onError` / `takeException`),
  /// erros tratados registrados em [AppLogger.logError] / [AppLogger.logCrash] e exceções assíncronas diretas.
  Future<_FalhaCapturada?> _executarCapturandoErro(
    Future<void> Function() bloco,
  ) async {
    FlutterErrorDetails? detalhesFlutter;
    _FalhaCapturada? falhaLogger;
    final handlerAnterior = FlutterError.onError;
    final hookLoggerAnterior = AppLogger.instance.aoRegistrarErroOuCrash;

    FlutterError.onError = (FlutterErrorDetails details) {
      detalhesFlutter ??= details;
      handlerAnterior?.call(details);
    };
    AppLogger.instance.aoRegistrarErroOuCrash =
        (erro, stackTrace, mensagem, {required fatal}) {
          falhaLogger ??= _FalhaCapturada(
            excecao: erro,
            stackTrace: stackTrace,
          );
          hookLoggerAnterior?.call(erro, stackTrace, mensagem, fatal: fatal);
        };

    try {
      await bloco();
    } catch (erro, stack) {
      // Limpa eventual exceção pendente no binding de teste para não abortar o runner
      tester.takeException();
      return _FalhaCapturada(excecao: erro, stackTrace: stack);
    } finally {
      FlutterError.onError = handlerAnterior;
      AppLogger.instance.aoRegistrarErroOuCrash = hookLoggerAnterior;
    }

    final excecaoBinding = tester.takeException();
    if (excecaoBinding != null) {
      return _FalhaCapturada(
        excecao: excecaoBinding,
        stackTrace: detalhesFlutter?.stack ?? StackTrace.current,
      );
    }
    if (detalhesFlutter != null) {
      return _FalhaCapturada(
        excecao: detalhesFlutter!.exception,
        stackTrace: detalhesFlutter!.stack ?? StackTrace.current,
      );
    }
    if (falhaLogger != null) {
      return falhaLogger;
    }
    return null;
  }

  static String? _extrairPrimeiroTextoDescendente(Element raiz) {
    final wRaiz = raiz.widget;
    if (wRaiz is SnackBarAction && wRaiz.label.trim().isNotEmpty) {
      return wRaiz.label.trim();
    }
    String? encontrado;
    void visitar(Element el) {
      if (encontrado != null) return;
      final w = el.widget;
      if (w is Text && w.data != null && w.data!.trim().isNotEmpty) {
        encontrado = w.data!.trim();
        return;
      }
      el.visitChildren(visitar);
    }

    raiz.visitChildren(visitar);
    return encontrado;
  }

  static int? _extrairPrimeiroIconeDescendente(Element raiz) {
    int? encontrado;
    void visitar(Element el) {
      if (encontrado != null) return;
      final w = el.widget;
      if (w is Icon && w.icon != null) {
        encontrado = w.icon!.codePoint;
        return;
      }
      el.visitChildren(visitar);
    }

    raiz.visitChildren(visitar);
    return encontrado;
  }
}

class _FalhaCapturada {
  final Object excecao;
  final StackTrace? stackTrace;

  const _FalhaCapturada({required this.excecao, this.stackTrace});
}

class _HttpOverridesRedeRealCaos extends HttpOverrides {}
