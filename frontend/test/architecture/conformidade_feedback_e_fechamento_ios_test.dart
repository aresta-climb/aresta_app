// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Extrai os blocos de argumentos balanceados `(...)` de todas as invocações a [identificador]
/// no [codigo], ignorando ocorrências que façam parte de um identificador maior.
List<({int linha, String bloco})> extrairInvocacoesBalanceadas(
  String codigo,
  String identificador,
) {
  final resultados = <({int linha, String bloco})>[];
  final padrao = RegExp('\\b$identificador\\s*(?:<[^>]*>)?\\s*\\(');

  for (final match in padrao.allMatches(codigo)) {
    final inicioParentese = codigo.indexOf('(', match.start);
    if (inicioParentese < 0) continue;

    var profundidade = 0;
    var emAspasSimples = false;
    var emAspasDuplas = false;
    var escapado = false;
    var fimParentese = -1;

    for (var i = inicioParentese; i < codigo.length; i++) {
      final c = codigo[i];
      if (escapado) {
        escapado = false;
        continue;
      }
      if (c == '\\' && (emAspasSimples || emAspasDuplas)) {
        escapado = true;
        continue;
      }
      if (c == "'" && !emAspasDuplas) {
        emAspasSimples = !emAspasSimples;
        continue;
      }
      if (c == '"' && !emAspasSimples) {
        emAspasDuplas = !emAspasDuplas;
        continue;
      }
      if (emAspasSimples || emAspasDuplas) continue;

      if (c == '(') {
        profundidade++;
      } else if (c == ')') {
        profundidade--;
        if (profundidade == 0) {
          fimParentese = i;
          break;
        }
      }
    }

    if (fimParentese > inicioParentese) {
      final linha = '\n'.allMatches(codigo.substring(0, match.start)).length + 1;
      resultados.add((
        linha: linha,
        bloco: codigo.substring(inicioParentese, fimParentese + 1),
      ));
    }
  }
  return resultados;
}

void main() {
  List<File> listarArquivosDart(String caminhoRelativo) {
    final dir = Directory(caminhoRelativo);
    if (!dir.existsSync()) return const [];
    return dir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
  }

  bool ehArtefatoGerado(String caminhoNormalizado) {
    return caminhoNormalizado.startsWith('lib/aresta_api/') ||
        caminhoNormalizado.endsWith('.g.dart') ||
        caminhoNormalizado == 'lib/firebase_options.dart';
  }

  String lerCodigoSemComentariosLinha(File arquivo) {
    return arquivo
        .readAsLinesSync()
        .where((l) => !l.trimLeft().startsWith('//'))
        .join('\n');
  }

  test(
    'extrator balanceado isola cada invocação individual em arquivos com múltiplas chamadas',
    () {
      const amostra = '''
      Future<void> a(BuildContext ctx) async {
        await showModalBottomSheet<void>(
          context: ctx,
          useRootNavigator: true,
          builder: (_) => const Text('ok (1)'),
        );
        await showModalBottomSheet<String>(
          context: ctx,
          builder: (_) => const Text('faltou rootNavigator'),
        );
      }
      ''';
      final chamadas = extrairInvocacoesBalanceadas(
        amostra,
        'showModalBottomSheet',
      );
      expect(chamadas, hasLength(2));
      expect(chamadas[0].bloco, contains('useRootNavigator: true'));
      expect(chamadas[1].bloco, isNot(contains('useRootNavigator: true')));
    },
  );

  test(
    '100% das páginas em lib/pages/ e rotas MaterialPageRoute fora de lib/pages/ expõem buildFeedbackButton transitivamente',
    () {
      const barrasCompartilhadas = <String, String>{
        'buildCommonAppBar':
            'lib/view/function_library/biblioteca_funcoes_comuns.dart',
        'CabecalhoSliverExploracaoCroqui':
            'lib/widgets/croqui/cabecalho_exploracao_croqui.dart',
        'ArestaHomeAppBar': 'lib/widgets/app_bar_home_aresta.dart',
        'BarraBuscaFiltrosExplorar':
            'lib/widgets/explorar/barra_busca_filtros_explorar.dart',
        'BarraTopoLogin': 'lib/widgets/autenticacao/componentes_login.dart',
      };

      for (final entrada in barrasCompartilhadas.entries) {
        final arquivoBarra = File(entrada.value);
        expect(
          arquivoBarra.existsSync(),
          isTrue,
          reason: 'Componente de barra ${entrada.key} não encontrado em ${entrada.value}.',
        );
        final codigoBarra = lerCodigoSemComentariosLinha(arquivoBarra);
        expect(
          codigoBarra.contains('buildFeedbackButton('),
          isTrue,
          reason:
              'A barra compartilhada ${entrada.key} (${entrada.value}) deve invocar buildFeedbackButton(.',
        );
      }

      final codigoFuncoesHome = lerCodigoSemComentariosLinha(
        File('lib/view/function_library/funcoes_home.dart'),
      );
      expect(
        codigoFuncoesHome.contains('ArestaHomeAppBar('),
        isTrue,
        reason:
            'buildHomeBody em funcoes_home.dart deve renderizar ArestaHomeAppBar para garantir feedback na HomePage.',
      );

      final codigoPerfilAlias = lerCodigoSemComentariosLinha(
        File('lib/pages/perfil.dart'),
      );
      expect(
        codigoPerfilAlias.contains("export 'hub_perfil_caderneta.dart'") &&
            codigoPerfilAlias.contains('typedef PerfilPage = HubPerfilCadernetaPage'),
        isTrue,
        reason: 'lib/pages/perfil.dart só pode permanecer isento enquanto for alias de HubPerfilCadernetaPage.',
      );

      const paginasIsentas = <String>{
        'lib/pages/tela_splash_inicial.dart',
        'lib/pages/tela_migracao_banco.dart',
        'lib/pages/conta_exclusao_agendada.dart',
        'lib/pages/perfil.dart',
      };

      const marcadoresValidosPagina = <String>[
        'buildFeedbackButton(',
        'buildCommonAppBar(',
        'CabecalhoSliverExploracaoCroqui(',
        'BarraBuscaFiltrosExplorar(',
        'BarraTopoLogin(',
        'buildHomeBody(',
      ];

      final paginasSemFeedback = <String>[];
      for (final arquivo in listarArquivosDart('lib/pages')) {
        final caminho = arquivo.path.replaceAll('\\', '/');
        if (paginasIsentas.contains(caminho)) continue;
        final codigo = lerCodigoSemComentariosLinha(arquivo);
        final possuiFeedback = marcadoresValidosPagina.any(codigo.contains);
        if (!possuiFeedback) {
          paginasSemFeedback.add(caminho);
        }
      }

      expect(
        paginasSemFeedback,
        isEmpty,
        reason:
            'Toda página interativa em lib/pages/ deve expor buildFeedbackButton '
            '(diretamente ou via barra compartilhada verificada):\n'
            '${paginasSemFeedback.join('\n')}',
      );

      final codigoDialogoEditarPerfil = lerCodigoSemComentariosLinha(
        File('lib/widgets/perfil/dialogos_hub_perfil.dart'),
      );
      expect(
        codigoDialogoEditarPerfil.contains('class DialogoEditarPerfil') &&
            codigoDialogoEditarPerfil.contains('buildFeedbackButton('),
        isTrue,
        reason:
            'DialogoEditarPerfil (lib/widgets/perfil/dialogos_hub_perfil.dart) deve expor buildFeedbackButton na tela cheia.',
      );

      // Audita todas as rotas MaterialPageRoute empilhadas fora de lib/pages/
      final rotasImperativasSemFeedback = <String>[];
      for (final arquivo in listarArquivosDart('lib')) {
        final caminho = arquivo.path.replaceAll('\\', '/');
        if (ehArtefatoGerado(caminho) || caminho.startsWith('lib/pages/')) {
          continue;
        }
        final codigo = lerCodigoSemComentariosLinha(arquivo);
        for (final chamada in extrairInvocacoesBalanceadas(
          codigo,
          'MaterialPageRoute',
        )) {
          final bloco = chamada.bloco;
          final ehBloqueioDebugVersao =
              caminho ==
                  'lib/widgets/configuracoes/cartao_modo_editor_configuracoes.dart' &&
              bloco.contains('AppVersionHardBlockScreen(');
          if (ehBloqueioDebugVersao) continue;

          final expoeFeedbackDireto = bloco.contains('buildFeedbackButton(');
          final delegaParaPaginaAuditada =
              bloco.contains('QRScannerPage(') ||
              bloco.contains('DialogoEditarPerfil(');
          if (!expoeFeedbackDireto && !delegaParaPaginaAuditada) {
            rotasImperativasSemFeedback.add('$caminho:${chamada.linha}');
          }
        }
      }

      expect(
        rotasImperativasSemFeedback,
        isEmpty,
        reason:
            'Toda MaterialPageRoute fora de lib/pages/ deve expor buildFeedbackButton '
            'ou abrir uma página já auditada em lib/pages/:\n'
            '${rotasImperativasSemFeedback.join('\n')}',
      );
    },
  );

  test(
    '100% das invocações de showModalBottomSheet declaram useRootNavigator: true, zero sheets não padronizados e 100% dos 16 painéis modais possuem botão explícito de fechar no topo',
    () {
      final regexUseRootNavigatorTrue = RegExp(
        r'\buseRootNavigator\s*:\s*true\b',
      );
      final regexShowBottomSheetCru = RegExp(r'\bshowBottomSheet\s*(?:<|\()');
      final regexCupertinoPopup = RegExp(
        r'\bshowCupertinoModalPopup\s*(?:<|\()',
      );
      final regexIconeFecharExplicito = RegExp(
        r'IconButton\s*\([\s\S]*?Icons\.(?:close|close_rounded)\b',
      );

      final violacoesRootNavigator = <String>[];
      final violacoesSheetNaoPadronizado = <String>[];
      final violacoesSemSaidaExplicita = <String>[];
      var totalInvocacoesAuditadas = 0;

      for (final arquivo in listarArquivosDart('lib')) {
        final caminho = arquivo.path.replaceAll('\\', '/');
        if (ehArtefatoGerado(caminho)) continue;
        final codigo = lerCodigoSemComentariosLinha(arquivo);

        if (regexShowBottomSheetCru.hasMatch(codigo)) {
          violacoesSheetNaoPadronizado.add('$caminho (showBottomSheet avulso)');
        }
        if (regexCupertinoPopup.hasMatch(codigo)) {
          violacoesSheetNaoPadronizado.add(
            '$caminho (showCupertinoModalPopup avulso)',
          );
        }

        final chamadasModal = extrairInvocacoesBalanceadas(
          codigo,
          'showModalBottomSheet',
        );
        for (final chamada in chamadasModal) {
          totalInvocacoesAuditadas++;
          if (!regexUseRootNavigatorTrue.hasMatch(chamada.bloco)) {
            violacoesRootNavigator.add('$caminho:${chamada.linha}');
          }
        }

        final usaModalDeclarativoArvore =
            caminho != 'lib/navigation/pagina_modal_bottom_sheet.dart' &&
            extrairInvocacoesBalanceadas(
              codigo,
              'ModalBottomSheetPage',
            ).isNotEmpty;

        if (chamadasModal.isNotEmpty || usaModalDeclarativoArvore) {
          final possuiCabecalhoPadrao = codigo.contains('CabecalhoModalAresta(');
          final possuiBotaoFecharExplicito =
              regexIconeFecharExplicito.hasMatch(codigo) &&
              codigo.contains('tooltip:');
          if (!possuiCabecalhoPadrao && !possuiBotaoFecharExplicito) {
            violacoesSemSaidaExplicita.add(caminho);
          }
        }
      }

      expect(
        totalInvocacoesAuditadas,
        greaterThanOrEqualTo(18),
        reason: 'O extrator deve auditar todas as chamadas reais de showModalBottomSheet.',
      );
      expect(
        violacoesSheetNaoPadronizado,
        isEmpty,
        reason:
            'Proibido uso de showBottomSheet ou showCupertinoModalPopup avulsos:\n'
            '${violacoesSheetNaoPadronizado.join('\n')}',
      );
      expect(
        violacoesRootNavigator,
        isEmpty,
        reason:
            'Toda chamada individual a showModalBottomSheet deve declarar useRootNavigator: true:\n'
            '${violacoesRootNavigator.join('\n')}',
      );
      expect(
        violacoesSemSaidaExplicita,
        isEmpty,
        reason:
            'Todo painel modal deslizante (showModalBottomSheet ou ModalBottomSheetPage) '
            'deve expor CabecalhoModalAresta ou IconButton explícito de fechar com tooltip '
            '(Navigator.pop genérico não satisfaz saída ergonômica no iOS):\n'
            '${violacoesSemSaidaExplicita.join('\n')}',
      );
    },
  );

  test(
    '100% dos campos editáveis (TextField, TextFormField e CupertinoTextField) em lib/ configuram onTapOutside ou onTapUpOutside para recolhimento ergonômico do teclado no iOS',
    () {
      final regexDesfocoExterno = RegExp(
        r'\b(?:onTapOutside|onTapUpOutside)\s*:',
      );
      final violacoesTextField = <String>[];
      var totalTextFields = 0;

      for (final arquivo in listarArquivosDart('lib')) {
        final caminho = arquivo.path.replaceAll('\\', '/');
        if (ehArtefatoGerado(caminho)) continue;
        final codigo = lerCodigoSemComentariosLinha(arquivo);

        for (final tipoCampo in const [
          'TextField',
          'TextFormField',
          'CupertinoTextField',
        ]) {
          for (final chamada in extrairInvocacoesBalanceadas(
            codigo,
            tipoCampo,
          )) {
            totalTextFields++;
            if (!regexDesfocoExterno.hasMatch(chamada.bloco)) {
              violacoesTextField.add('$caminho:${chamada.linha} ($tipoCampo)');
            }
          }
        }
      }

      expect(totalTextFields, greaterThanOrEqualTo(14));
      expect(
        violacoesTextField,
        isEmpty,
        reason:
            'Todo campo de texto (TextField/TextFormField/CupertinoTextField) em lib/ deve declarar '
            'onTapOutside ou onTapUpOutside para permitir fechar o teclado numérico/alfabético no iOS:\n'
            '${violacoesTextField.join('\n')}',
      );
    },
  );
}
