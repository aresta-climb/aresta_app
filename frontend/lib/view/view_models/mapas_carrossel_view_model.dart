// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../navigation/arvore_navegacao.dart';
import '../../pages/mapa_interativo.dart';
import '../../services/firebase/app_logger.dart';
import '../../utils/matematica_layout_segura.dart';
import '../../services/midia/provedor_imagem_aresta.dart';

/// Assinatura para pré-carregamento assíncrono de imagens de mapa no cache em disco.
typedef PreCarregadorDiscoMapa = Future<File?> Function({
  required String picoId,
  required String caminho,
});

/// Resultado imutável da resolução contextual de um item do carrossel de mapas.
@immutable
class ContextoItemCarrosselMapa {
  /// Mensagem Protobuf [Mapa] resolvida para renderização vetorial.
  final Mapa mapa;

  /// [Setor] associado ao mapa, quando o item pertence a um setor específico.
  final Setor? setor;

  /// [Grupo] associado ao mapa, quando o setor ou mapa pertence a um grupo.
  final Grupo? grupo;

  /// Cria uma instância imutável de [ContextoItemCarrosselMapa].
  const ContextoItemCarrosselMapa({
    required this.mapa,
    this.setor,
    this.grupo,
  });
}

/// ViewModel (MVVM) responsável pelo estado de paginação, cálculo de inércia de fling,
/// resolução de entidades Protobuf ([Mapa], [Setor], [Grupo]) e pré-carregamento em disco
/// com observabilidade no Sentry para a tela [MapasCarrosselPage].
class MapasCarrosselViewModel extends ChangeNotifier {
  /// Velocidade horizontal mínima (em px/s) para caracterizar gesto de fling entre páginas.
  static const double velocidadeMinimaFling = 300.0;

  Pico _pico;
  String _cragId;
  List<CarrosselItemData> _mapas;
  PreCarregadorDiscoMapa _preCarregadorDisco;
  int _indiceAtual;

  /// Cria uma instância de [MapasCarrosselViewModel].
  MapasCarrosselViewModel({
    required Pico pico,
    required String cragId,
    required List<CarrosselItemData> mapas,
    int indiceInicial = 0,
    PreCarregadorDiscoMapa? preCarregadorDisco,
  })  : _pico = pico,
        _cragId = cragId,
        _mapas = mapas,
        _indiceAtual = indiceInicial,
        _preCarregadorDisco =
            preCarregadorDisco ?? ProvedorImagemAresta.preCarregarNoDisco;

  /// Dados do pico em exibição.
  Pico get pico => _pico;

  /// Identificador do croqui/pico atual.
  String get cragId => _cragId;

  /// Lista ordenada de mapas do carrossel.
  List<CarrosselItemData> get mapas => _mapas;

  /// Índice zero-based da página atualmente ativa no carrossel.
  int get indiceAtual => _indiceAtual;

  /// Indica se o carrossel contém mais de um mapa e exige barra de paginação.
  bool get possuiMultiplosMapas => _mapas.length > 1;

  /// Indica se existe página anterior disponível para navegação.
  bool get podeIrAnterior => _indiceAtual > 0;

  /// Indica se existe próxima página disponível para navegação.
  bool get podeIrProximo => _indiceAtual < _mapas.length - 1;

  /// Parâmetros formatados (`01`, `03`) para interpolação localizada do rótulo de paginação.
  Map<String, String> get parametrosPaginacao => {
        'atual': (_indiceAtual + 1).toString().padLeft(2, '0'),
        'total': _mapas.length.toString().padLeft(2, '0'),
      };

  /// Atualiza os metadados de entrada quando o widget pai é reconstruído com novos dados.
  ///
  /// Retorna `true` se a lista de mapas ou o [cragId] mudaram e o pré-carregamento deve rodar.
  bool atualizarEntradas({
    required Pico pico,
    required String cragId,
    required List<CarrosselItemData> mapas,
    PreCarregadorDiscoMapa? preCarregadorDisco,
  }) {
    final mudouMidias = !identical(_mapas, mapas) || _cragId != cragId;
    _pico = pico;
    _cragId = cragId;
    _mapas = mapas;
    _preCarregadorDisco =
        preCarregadorDisco ?? ProvedorImagemAresta.preCarregarNoDisco;
    return mudouMidias;
  }

  /// Atualiza o índice ativo ao deslizar ou animar o carrossel, evitando notificações redundantes.
  void definirIndiceAtual(int novoIndice) {
    if (_indiceAtual == novoIndice) return;
    _indiceAtual = novoIndice;
    notifyListeners();
  }

  /// Sincroniza um novo índice inicial externo recebido via `didUpdateWidget`.
  ///
  /// Retorna `true` quando o índice efetivamente mudou.
  bool sincronizarIndiceInicial(int novoIndiceInicial) {
    if (_indiceAtual == novoIndiceInicial) return false;
    _indiceAtual = novoIndiceInicial;
    notifyListeners();
    return true;
  }

  /// Calcula deterministicamente a página de destino ao encerrar um arrasto horizontal encaminhado.
  int calcularPaginaAlvoFling({
    required int indiceInicio,
    required double velocidadePixelsPorSegundoDx,
    required double? paginaAtualControlador,
  }) {
    if (_mapas.isEmpty) return 0;
    final ultimoIndice = _mapas.length - 1;
    if (velocidadePixelsPorSegundoDx.isFinite) {
      if (velocidadePixelsPorSegundoDx < -velocidadeMinimaFling) {
        return clampInteiroSeguro(indiceInicio + 1, 0, ultimoIndice);
      }
      if (velocidadePixelsPorSegundoDx > velocidadeMinimaFling) {
        return clampInteiroSeguro(indiceInicio - 1, 0, ultimoIndice);
      }
    }
    final paginaBase =
        (paginaAtualControlador != null && paginaAtualControlador.isFinite)
            ? paginaAtualControlador
            : indiceInicio.toDouble();
    return clampInteiroSeguro(paginaBase.round(), 0, ultimoIndice);
  }

  /// Resolve o [Mapa], [Setor] e [Grupo] correspondentes a um [item] do carrossel.
  ContextoItemCarrosselMapa resolverContextoItem(CarrosselItemData item) {
    final resultado = MapHelper.resolveMapaAndContext(
      pico: _pico,
      mapaCaminhoImagem: item.mapaCaminhoImagem,
      setorContextNome: item.setorContextNome,
      grupoContextNome: item.grupoContextNome,
    );

    Setor? setorResolvido;
    Grupo? grupoResolvido;

    for (final sg in _pico.setoresOuGrupos) {
      if (sg.hasGrupo() && sg.grupo.hasConteudo()) {
        final g = sg.grupo.conteudo;
        if (g.nome == item.grupoContextNome) {
          grupoResolvido = g;
          for (final s in g.setores) {
            if (s.hasConteudo() && s.conteudo.nome == item.setorContextNome) {
              setorResolvido = s.conteudo;
              break;
            }
          }
        }
      } else if (sg.hasSetor() && sg.setor.hasConteudo()) {
        final s = sg.setor.conteudo;
        if (s.nome == item.setorContextNome) {
          setorResolvido = s;
        }
      }
    }

    return ContextoItemCarrosselMapa(
      mapa: resultado.mapa,
      setor: setorResolvido,
      grupo: grupoResolvido,
    );
  }

  /// Pré-carrega em segundo plano as imagens dos mapas do carrossel no cache de disco,
  /// registrando falhas de rede como aviso e reportando falhas inesperadas ao Sentry via [AppLogger].
  Future<void> preCarregarMapasNoDisco() async {
    final tarefas = <Future<void>>[];
    for (final item in _mapas) {
      final caminho = item.mapaCaminhoImagem;
      if (caminho.isEmpty) continue;
      tarefas.add(_preCarregarItemIndividual(caminho));
    }
    await Future.wait(tarefas);
  }

  Future<void> _preCarregarItemIndividual(String caminho) async {
    try {
      await _preCarregadorDisco(picoId: _cragId, caminho: caminho);
    } catch (erro, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(erro)) {
        AppLogger.instance.logAviso(
          '[MapasCarrosselViewModel] Pré-carregamento offline adiado para $_cragId/$caminho: $erro',
          origem: 'mapas_carrossel',
          acao: 'pre_carregamento_adiado_offline',
        );
      } else {
        AppLogger.instance.logError(
          '[MapasCarrosselViewModel] Falha inesperada ao pré-carregar mapa $_cragId/$caminho',
          error: erro,
          stackTrace: stackTrace,
        );
      }
    }
  }
}
