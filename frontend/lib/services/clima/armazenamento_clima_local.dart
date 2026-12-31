// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:path_provider/path_provider.dart';

import '../firebase/app_logger.dart';
import '../../data/modelos/modelos_clima_pico.dart';

/// Persistência local com rotação atômica de cópia única de segurança (`atual` + `seguranca`).
///
/// Garante que apenas duas versões coexistam no disco do dispositivo (descartando dados
/// antigos a cada atualização), executa I/O assíncrono não bloqueante e delega a
/// serialização/decodificação JSON para `Isolate.run` (Princípio IX).
class ArmazenamentoClimaLocal {
  static const String nomeArquivoAtual = 'clima_altimetria_atual.json';
  static const String nomeArquivoSeguranca = 'clima_altimetria_seguranca.json';

  final Future<String> Function() _provedorDiretorioBase;

  ArmazenamentoClimaLocal({
    Future<String> Function()? provedorDiretorioBase,
  }) : _provedorDiretorioBase =
            provedorDiretorioBase ?? _obterDiretorioDocumentosPadrao;

  static Future<String> _obterDiretorioDocumentosPadrao() async {
    final dir = await getApplicationDocumentsDirectory();
    return dir.path;
  }

  /// Grava [snapshot] validando via arquivo `.tmp`, promovendo o `atual` anterior
  /// para `seguranca` (descartando cópias antigas) e atualizando `atual` atomicamente.
  Future<void> salvarSnapshot(SnapshotClimaAltimetria snapshot) async {
    final dirBase = await _provedorDiretorioBase();
    await Directory(dirBase).create(recursive: true);

    final caminhoAtual = '$dirBase/$nomeArquivoAtual';
    final caminhoSeguranca = '$dirBase/$nomeArquivoSeguranca';
    final caminhoTmp = '$caminhoAtual.tmp';

    final mapaSnapshot = snapshot.paraMapa();
    final jsonTexto = await Isolate.run(() => jsonEncode(mapaSnapshot));
    final arquivoTmp = File(caminhoTmp);
    await arquivoTmp.writeAsString(jsonTexto, flush: true);

    final arquivoAtual = File(caminhoAtual);
    final atualValido = await _tentarLerArquivo(arquivoAtual);
    if (atualValido != null) {
      await arquivoAtual.copy(caminhoSeguranca);
    } else {
      await arquivoTmp.copy(caminhoSeguranca);
    }

    if (await arquivoAtual.exists()) {
      await arquivoAtual.delete();
    }
    await arquivoTmp.rename(caminhoAtual);
  }

  /// Lê o snapshot `atual`, recorrendo e reparando a partir da única `copia_seguranca` se corrompido.
  Future<SnapshotClimaAltimetria?> lerSnapshot() async {
    final dirBase = await _provedorDiretorioBase();
    final arquivoAtual = File('$dirBase/$nomeArquivoAtual');
    final lidoAtual = await _tentarLerArquivo(arquivoAtual);
    if (lidoAtual != null) {
      return lidoAtual;
    }

    final arquivoSeguranca = File('$dirBase/$nomeArquivoSeguranca');
    final lidoSeguranca = await _tentarLerArquivo(arquivoSeguranca);
    if (lidoSeguranca != null) {
      AppLogger.instance.logAviso(
        '[ArmazenamentoClimaLocal] Arquivo atual ausente ou corrompido; restaurando cópia única de segurança.',
        origem: 'clima',
        acao: 'restauracao_copia_seguranca_local',
      );
      await arquivoSeguranca.copy(arquivoAtual.path);
      return lidoSeguranca;
    }

    return null;
  }

  /// Lê diretamente a cópia única de segurança armazenada em disco (quando existente).
  Future<SnapshotClimaAltimetria?> lerCopiaSeguranca() async {
    final dirBase = await _provedorDiretorioBase();
    return _tentarLerArquivo(File('$dirBase/$nomeArquivoSeguranca'));
  }

  static Future<SnapshotClimaAltimetria?> _tentarLerArquivo(
    File arquivo,
  ) async {
    if (!await arquivo.exists()) return null;
    try {
      final conteudo = await arquivo.readAsString();
      return await Isolate.run(() {
        final mapa = jsonDecode(conteudo);
        if (mapa is! Map<String, dynamic>) return null;
        return SnapshotClimaAltimetria.deMapa(mapa);
      });
    } catch (_) {
      return null;
    }
  }

  /// Nome do arquivo com o histórico de chuva observada sincronizado (PEA-0015).
  static const String nomeArquivoHistoricoChuva = 'historico_chuva_picos.json';

  /// Grava atomicamente (via `.tmp`) o histórico de chuva sincronizado para uso offline.
  Future<void> salvarHistoricoChuva(HistoricoChuvaSincronizado historico) async {
    final dirBase = await _provedorDiretorioBase();
    await Directory(dirBase).create(recursive: true);
    final caminho = '$dirBase/$nomeArquivoHistoricoChuva';
    final arquivoTmp = File('$caminho.tmp');
    final mapaHistorico = historico.paraMapa();
    final jsonHistorico = await Isolate.run(() => jsonEncode(mapaHistorico));
    await arquivoTmp.writeAsString(jsonHistorico, flush: true);
    await arquivoTmp.rename(caminho);
  }

  /// Lê o histórico salvo; um arquivo ilegível é reportado ao Sentry e tratado como ausente
  /// até a próxima sincronização (nunca substituído por dados fabricados).
  Future<HistoricoChuvaSincronizado?> lerHistoricoChuva() async {
    final dirBase = await _provedorDiretorioBase();
    final arquivo = File('$dirBase/$nomeArquivoHistoricoChuva');
    if (!await arquivo.exists()) return null;
    try {
      final conteudo = await arquivo.readAsString();
      return await Isolate.run(
        () => HistoricoChuvaSincronizado.deMapa(
          Map<String, dynamic>.from(jsonDecode(conteudo) as Map),
        ),
      );
    } catch (e, st) {
      AppLogger.instance.logError(
        '[ArmazenamentoClimaLocal] Histórico de chuva local ilegível; aguardando nova sincronização',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }
}
