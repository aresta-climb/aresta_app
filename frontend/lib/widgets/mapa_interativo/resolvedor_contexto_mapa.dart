// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../aresta_api/proto/generated/croqui.pb.dart';

/// Resultado consolidado da localização de um [Mapa] e de suas escaladas/setores contextuais dentro de um [Pico].
class MapaResolutionResult {
  final Mapa mapa;
  final List<Escalada> escaladas;
  final List<ArquivoSetor> setores;

  MapaResolutionResult({
    required this.mapa,
    required this.escaladas,
    required this.setores,
  });
}

/// Resolvedor hierárquico puro que localiza uma imagem de mapa (`mapaCaminhoImagem`) em mapas gerais,
/// grupos, setores ou vias multipitch de um [Pico], agregando as entidades contextuais correspondentes.
class MapHelper {
  static MapaResolutionResult resolveMapaAndContext({
    required Pico pico,
    required String mapaCaminhoImagem,
    String? setorContextNome,
    String? grupoContextNome,
  }) {
    Mapa? mapa;

    if (pico.hasMapasGerais() && pico.mapasGerais.hasConteudo()) {
      for (final m in pico.mapasGerais.conteudo.mapas) {
        if (m.caminhoImagemMapa == mapaCaminhoImagem) {
          mapa = m;
          break;
        }
      }
    }

    if (mapa == null) {
      for (final sg in pico.setoresOuGrupos) {
        if (sg.whichTipo() == SetorOuGrupo_Tipo.setor &&
            sg.setor.hasConteudo()) {
          for (final m in sg.setor.conteudo.mapas) {
            if (m.caminhoImagemMapa == mapaCaminhoImagem) {
              mapa = m;
              break;
            }
          }
        } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
            sg.grupo.hasConteudo()) {
          for (final m in sg.grupo.conteudo.mapas) {
            if (m.caminhoImagemMapa == mapaCaminhoImagem) {
              mapa = m;
              break;
            }
          }
          if (mapa != null) break;

          for (final s in sg.grupo.conteudo.setores) {
            if (s.hasConteudo()) {
              for (final m in s.conteudo.mapas) {
                if (m.caminhoImagemMapa == mapaCaminhoImagem) {
                  mapa = m;
                  break;
                }
              }
            }
            if (mapa != null) break;
          }
        }
        if (mapa != null) break;
      }
    }

    if (mapa == null) {
      for (final sg in pico.setoresOuGrupos) {
        if (sg.whichTipo() == SetorOuGrupo_Tipo.setor &&
            sg.setor.hasConteudo()) {
          for (final esc in sg.setor.conteudo.escaladas) {
            for (final m in esc.mapas) {
              if (m.caminhoImagemMapa == mapaCaminhoImagem) {
                mapa = m;
                break;
              }
            }
            if (mapa != null) break;
          }
        } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
            sg.grupo.hasConteudo()) {
          for (final s in sg.grupo.conteudo.setores) {
            if (s.hasConteudo()) {
              for (final esc in s.conteudo.escaladas) {
                for (final m in esc.mapas) {
                  if (m.caminhoImagemMapa == mapaCaminhoImagem) {
                    mapa = m;
                    break;
                  }
                }
                if (mapa != null) break;
              }
            }
            if (mapa != null) break;
          }
        }
        if (mapa != null) break;
      }
    }

    Setor? matchedSetor;
    Grupo? matchedGrupo;

    if (setorContextNome != null) {
      for (final sg in pico.setoresOuGrupos) {
        if (sg.whichTipo() == SetorOuGrupo_Tipo.setor &&
            sg.setor.hasConteudo()) {
          if (sg.setor.conteudo.nome == setorContextNome) {
            matchedSetor = sg.setor.conteudo;
            break;
          }
        } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
            sg.grupo.hasConteudo()) {
          for (final s in sg.grupo.conteudo.setores) {
            if (s.hasConteudo() && s.conteudo.nome == setorContextNome) {
              matchedSetor = s.conteudo;
              break;
            }
          }
          if (matchedSetor != null) break;
        }
      }
    }

    if (grupoContextNome != null) {
      for (final sg in pico.setoresOuGrupos) {
        if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
            sg.grupo.hasConteudo()) {
          if (sg.grupo.conteudo.nome == grupoContextNome) {
            matchedGrupo = sg.grupo.conteudo;
            break;
          }
        }
      }
    }

    var escaladas = <Escalada>[];
    var setores = <ArquivoSetor>[];

    if (matchedSetor != null) {
      escaladas = matchedSetor.escaladas;
    } else if (matchedGrupo != null) {
      for (final s in matchedGrupo.setores) {
        if (s.hasConteudo() && s.conteudo.mapas.isEmpty) {
          escaladas.addAll(s.conteudo.escaladas);
        }
      }
      setores = matchedGrupo.setores;
    } else {
      for (final sg in pico.setoresOuGrupos) {
        if (sg.whichTipo() == SetorOuGrupo_Tipo.setor &&
            sg.setor.hasConteudo()) {
          if (sg.setor.conteudo.mapas.isEmpty) {
            escaladas.addAll(sg.setor.conteudo.escaladas);
          }
          setores.add(sg.setor);
        } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
            sg.grupo.hasConteudo() &&
            sg.grupo.conteudo.mapas.isEmpty) {
          for (final s in sg.grupo.conteudo.setores) {
            if (s.hasConteudo() && s.conteudo.mapas.isEmpty) {
              escaladas.addAll(s.conteudo.escaladas);
            }
          }
        }
      }
    }

    return MapaResolutionResult(
      mapa: mapa ?? Mapa(),
      escaladas: escaladas,
      setores: setores,
    );
  }
}
