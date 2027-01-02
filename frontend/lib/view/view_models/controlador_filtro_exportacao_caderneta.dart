// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../data/modelos/cadena.dart';
import '../../data/modelos/estatisticas_caderneta.dart';
import '../../data/modelos/filtro_caderneta.dart';
import '../../data/modelos/tipo_ascensao.dart';
import '../../data/modelos/tipo_escalada.dart';
import '../../services/caderneta/compilador_estatisticas.dart';
import '../../services/caderneta/exportador_csv_caderneta.dart';
import '../../services/compartilhamento/servico_compartilhamento.dart';
import '../../services/firebase/app_logger.dart';

/// Coordenador reativo e livre de widgets que gerencia o estado de
/// [FiltroCaderneta], o cache de snapshots filtrados/estatísticas e a
/// exportação pessoal em CSV para o `PerfilViewModel`.
class ControladorFiltroExportacaoCaderneta {
  /// Cria o controlador acoplado às fontes reativas do `PerfilViewModel`.
  ControladorFiltroExportacaoCaderneta({
    required List<Cadena> Function() obterCadenasBrutas,
    required MetadadosViaCaderneta? Function(String escaladaUid)
    obterMetadadosVia,
    required String? Function(String escaladaUid)? obterGrauDaVia,
    required VoidCallback aoNotificar,
    ServicoCompartilhamento Function()? obterServicoCompartilhamento,
    DateTime Function()? relogio,
    this.limiarIsolateCsv = ExportadorCsvCaderneta.limiarLinhasIsolatePadrao,
  }) : _obterCadenasBrutas = obterCadenasBrutas,
       _obterMetadadosVia = obterMetadadosVia,
       _obterGrauDaVia = obterGrauDaVia,
       _aoNotificar = aoNotificar,
       _obterServicoCompartilhamento =
           obterServicoCompartilhamento ??
           (() => ServicoCompartilhamento.instancia),
       _relogio = relogio ?? DateTime.now;

  final List<Cadena> Function() _obterCadenasBrutas;
  final MetadadosViaCaderneta? Function(String escaladaUid) _obterMetadadosVia;
  final String? Function(String escaladaUid)? _obterGrauDaVia;
  final VoidCallback _aoNotificar;
  final ServicoCompartilhamento Function() _obterServicoCompartilhamento;
  final DateTime Function() _relogio;

  /// Limiar de linhas acima do qual a geração do CSV é delegada a `Isolate.run`.
  final int limiarIsolateCsv;

  FiltroCaderneta _filtro = const FiltroCaderneta();
  int _versaoFonte = 0;

  int? _versaoOpcoesCacheada;
  List<OpcaoPicoFiltroCaderneta> _picosCache = const [];
  List<int> _anosCache = const [];

  int? _versaoSnapshotCacheada;
  FiltroCaderneta? _filtroSnapshotCacheado;
  List<Cadena> _cadenasFiltradasCache = const [];
  EstatisticasCaderneta _estatisticasCache = EstatisticasCaderneta.vazia();

  Future<StatusExportacaoCsvCaderneta>? _exportacaoEmVoo;

  /// Estado atual dos critérios de busca e filtragem.
  FiltroCaderneta get filtro => _filtro;

  /// Indica se há uma exportação CSV em andamento.
  bool get exportandoCsv => _exportacaoEmVoo != null;

  /// Invalida os snapshots cacheados quando a caderneta, o catálogo ou o idioma mudam.
  void invalidarCacheFonte() {
    _versaoFonte++;
  }

  /// Lista filtrada de ascensões para o estado atual (cacheada por ciclo).
  List<Cadena> get cadenasFiltradas {
    _garantirSnapshotAtualizado();
    return _cadenasFiltradasCache;
  }

  /// Estatísticas e pirâmides compiladas sobre [cadenasFiltradas] (cacheadas por ciclo).
  EstatisticasCaderneta get estatisticas {
    _garantirSnapshotAtualizado();
    return _estatisticasCache;
  }

  /// Lista ordenada de picos disponíveis na totalidade da caderneta do escalador.
  List<OpcaoPicoFiltroCaderneta> get picosDisponiveis {
    _garantirOpcoesAtualizadas();
    return _picosCache;
  }

  /// Lista decrescente de anos disponíveis na totalidade da caderneta do escalador.
  List<int> get anosDisponiveis {
    _garantirOpcoesAtualizadas();
    return _anosCache;
  }

  void _garantirOpcoesAtualizadas() {
    if (_versaoOpcoesCacheada == _versaoFonte) return;
    final brutas = _obterCadenasBrutas();
    _anosCache = extrairAnosDisponiveisCaderneta(brutas);
    _picosCache = extrairPicosDisponiveisCaderneta(
      brutas,
      obterMetadados: _obterMetadadosVia,
    );
    _versaoOpcoesCacheada = _versaoFonte;
  }

  void _garantirSnapshotAtualizado() {
    if (_versaoSnapshotCacheada == _versaoFonte &&
        _filtroSnapshotCacheado == _filtro) {
      return;
    }
    final brutas = _obterCadenasBrutas();
    final filtradas = filtrarCadenasCaderneta(
      brutas,
      _filtro,
      obterMetadados: _obterMetadadosVia,
    );
    _cadenasFiltradasCache = filtradas;
    _estatisticasCache = CompiladorEstatisticasCaderneta.compilar(
      filtradas,
      obterGrauDaVia: _obterGrauDaVia,
    );
    _versaoSnapshotCacheada = _versaoFonte;
    _filtroSnapshotCacheado = _filtro;
  }

  void _aplicarFiltro(FiltroCaderneta proximo) {
    if (proximo == _filtro) return;
    _filtro = proximo;
    _aoNotificar();
  }

  /// Atualiza o termo livre de busca textual.
  void definirTermoBusca(String termo) {
    _aplicarFiltro(_filtro.copyWith(termoBusca: termo));
  }

  /// Seleciona [croquiUid] ou remove o filtro de pico caso já esteja selecionado.
  void alternarPicoFiltro(String? croquiUid) {
    final proximo = _filtro.croquiUidSelecionado == croquiUid
        ? null
        : croquiUid;
    _aplicarFiltro(_filtro.copyWith(croquiUidSelecionado: () => proximo));
  }

  /// Alterna a presença de [estilo] no conjunto multisseleção de estilos.
  void alternarEstiloFiltro(TipoAscensao estilo) {
    final proximo = Set<TipoAscensao>.from(_filtro.estilosSelecionados);
    if (!proximo.remove(estilo)) {
      proximo.add(estilo);
    }
    _aplicarFiltro(_filtro.copyWith(estilosSelecionados: proximo));
  }

  /// Alterna a presença de [modalidade] no conjunto multisseleção de modalidades.
  void alternarModalidadeFiltro(TipoEscalada modalidade) {
    final proximo = Set<TipoEscalada>.from(_filtro.modalidadesSelecionadas);
    if (!proximo.remove(modalidade)) {
      proximo.add(modalidade);
    }
    _aplicarFiltro(_filtro.copyWith(modalidadesSelecionadas: proximo));
  }

  /// Seleciona [ano] ou remove o filtro de ano caso já esteja selecionado.
  void alternarAnoFiltro(int? ano) {
    final proximo = _filtro.anoSelecionado == ano ? null : ano;
    _aplicarFiltro(_filtro.copyWith(anoSelecionado: () => proximo));
  }

  /// Restaura todos os filtros e o termo de busca ao estado neutro.
  void limparFiltros() {
    _aplicarFiltro(_filtro.limpar());
  }

  /// Gera e compartilha o arquivo CSV conforme [escopo], reportando qualquer
  /// falha inesperada de I/O ou plataforma ao Sentry com `StackTrace`.
  Future<StatusExportacaoCsvCaderneta> exportarCsv({
    EscopoExportacaoCsvCaderneta escopo =
        EscopoExportacaoCsvCaderneta.todaCaderneta,
  }) {
    if (_exportacaoEmVoo != null) {
      return _exportacaoEmVoo!;
    }
    final alvo = escopo == EscopoExportacaoCsvCaderneta.apenasFiltroAtual
        ? cadenasFiltradas
        : _obterCadenasBrutas();
    if (alvo.isEmpty) {
      return Future<StatusExportacaoCsvCaderneta>.value(
        StatusExportacaoCsvCaderneta.cadernetaVazia,
      );
    }
    final futuro = _executarExportacao(alvo);
    _exportacaoEmVoo = futuro;
    _aoNotificar();
    return futuro;
  }

  Future<StatusExportacaoCsvCaderneta> _executarExportacao(
    List<Cadena> alvo,
  ) async {
    try {
      final bytes = await ExportadorCsvCaderneta.gerarBytesCsv(
        alvo,
        obterMetadados: _obterMetadadosVia,
        limiarIsolate: limiarIsolateCsv,
      );
      final nomeArquivo = ExportadorCsvCaderneta.gerarNomeArquivoPadrao(
        _relogio(),
      );
      await _obterServicoCompartilhamento().compartilharArquivoCsvCaderneta(
        bytesCsv: bytes,
        nomeArquivo: nomeArquivo,
      );
      return StatusExportacaoCsvCaderneta.sucesso;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha ao exportar caderneta em CSV',
        error: e,
        stackTrace: stackTrace,
      );
      return StatusExportacaoCsvCaderneta.falha;
    } finally {
      _exportacaoEmVoo = null;
      _aoNotificar();
    }
  }
}
