// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';

import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/traducao_croqui.dart';
import 'package:frontend/navigation/pagina_modal_bottom_sheet.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/construtor_reativo_pagina.dart';
import 'package:frontend/pages/gps.dart';
import 'package:frontend/pages/grupo.dart';
import 'package:frontend/pages/mapa_global.dart';
import 'package:frontend/pages/mapas_carrossel.dart';
import 'package:frontend/pages/pico.dart';
import 'package:frontend/pages/pico_subpages/apoie_pico_page.dart';
import 'package:frontend/pages/pico_subpages/comunidade_pico_page.dart';
import 'package:frontend/pages/pico_subpages/explorar_local_page.dart';
import 'package:frontend/pages/pico_subpages/regras_pico_page.dart';
import 'package:frontend/pages/pico_subpages/setores_page.dart';
import 'package:frontend/pages/setor.dart';
import 'package:frontend/pages/configuracoes.dart';
import 'package:frontend/pages/hub_perfil_caderneta.dart';
import 'package:frontend/pages/caderneta.dart';
import 'package:frontend/pages/estatisticas_clima.dart';
import 'package:frontend/pages/login.dart';
import 'package:frontend/pages/meus_croquis.dart';
import 'package:frontend/pages/sobre_time.dart';
import 'package:frontend/pages/via.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/utils/utilitarios_markdown.dart';
import 'package:frontend/view/function_library/biblioteca_funcoes_comuns.dart';
import 'package:frontend/view/function_library/markdown_offline.dart';
import 'package:frontend/view/view_models/pico_view_model.dart';
import 'package:frontend/view/view_models/configuracoes_view_model.dart';
import 'package:frontend/view/view_models/hub_perfil_caderneta_view_model.dart';
import 'package:frontend/view/view_models/mapa_global_view_model.dart';
import 'package:frontend/view/view_models/meus_croquis_view_model.dart';
import 'package:frontend/view/view_models/perfil_view_model.dart';
import 'package:frontend/widgets/traducao/selo_transparencia_traducao.dart';

/// Constrói e resolve a página ([Widget]) correspondente a um nó ([NavNode]) da árvore de navegação.
///
/// Encapsula o mapeamento de nós para páginas de destino, utilizando o [PageListenableBuilder]
/// para garantir a reatividade a hot-reloads e sincronizações em segundo plano dos croquis.
Widget construirPaginaParaNo({
  required NavNode node,
  required DatasetRepository datasetRepo,
  required SyncService syncService,
}) {
  if (node is PicoNode ||
      node is SetoresNode ||
      node is IndiceEscaladasNode ||
      node is RegrasPicoNode ||
      node is ExplorarLocalNode ||
      node is ComunidadePicoNode ||
      node is ApoiePicoNode ||
      node is SetorNode ||
      node is GrupoNode ||
      node is ViaNode ||
      node is MapasCarrosselNode) {
    String cragId = '';
    String? setorNome;
    String? grupoNome;
    String? escaladaNome;

    if (node is PicoContextNode) cragId = node.cragId;
    if (node is MapasCarrosselNode) cragId = node.cragId;

    if (node is SetorNode) {
      setorNome = node.setorNome;
      grupoNome = node.grupoNome;
    }
    if (node is ViaNode) {
      escaladaNome = node.escaladaNome;
      setorNome = node.setorNome;
      grupoNome = node.grupoNome;
    }
    if (node is GrupoNode) grupoNome = node.grupoNome;

    return PageListenableBuilder(
      cragId: cragId,
      datasetRepo: datasetRepo,
      setorNome: setorNome,
      grupoNome: grupoNome,
      escaladaNome: escaladaNome,
      builder: (context, pico, croqui, setor, grupo, escalada) {
        final consultaCroqui = PageListenableBuilder.resolverOf(context);
        if (node is PicoNode) {
          Setor? returnToSetor;
          if (node.returnToSetorNome != null) {
            returnToSetor = consultaCroqui
                ?.buscarPorNome(setorNome: node.returnToSetorNome)
                ?.setor;
          }
          return PicoDetailsPage(
            construtorViewModel: () => PicoViewModel(
              datasetRepo: datasetRepo,
              pico: pico,
              croqui: croqui,
              cragId: cragId,
              servicoCroquiOnline: datasetRepo.servicoCroquiOnline,
            ),
            picoAtivo: pico,
            croquiAtivo: croqui,
            scrollToMapaGeral: node.scrollToMapaGeral,
            returnToSetor: returnToSetor,
          );
        } else if (node is SetoresNode) {
          return SetoresPage(
            pico: pico,
            cragId: cragId,
            croqui: croqui,
            modalidadeInicial: node.modalidadeInicial,
          );
        } else if (node is IndiceEscaladasNode) {
          return SetoresPage(
            pico: pico,
            cragId: cragId,
            croqui: croqui,
            modalidadeInicial: node.modalidadeInicial,
          );
        } else if (node is RegrasPicoNode) {
          return RegrasPicoPage(
            pico: pico,
            cragId: cragId,
            croqui: croqui,
          );
        } else if (node is ExplorarLocalNode) {
          return ExplorarLocalPage(
            pico: pico,
            cragId: cragId,
            croqui: croqui,
          );
        } else if (node is ComunidadePicoNode) {
          return ComunidadePicoPage(
            pico: pico,
            cragId: cragId,
            croqui: croqui,
          );
        } else if (node is ApoiePicoNode) {
          return ApoiePicoPage(
            pico: pico,
            cragId: cragId,
            croqui: croqui,
          );
        } else if (node is MapasCarrosselNode) {
          return MapasCarrosselPage(
            pico: pico,
            cragId: cragId,
            mapas: node.mapas,
            initialIndex: node.initialIndex,
            imageProviderOverride: node.imageProviderOverride,
          );
        } else if (node is SetorNode) {
          Escalada? scrollToEscalada;
          if (node.scrollToEscaladaNome != null && setor != null) {
            scrollToEscalada = consultaCroqui
                ?.buscarPorNome(
                  grupoNome: grupo?.nome,
                  setorNome: setor.nome,
                  escaladaNome: node.scrollToEscaladaNome,
                )
                ?.escalada;
          }
          return SetorPage(
            setor: setor!,
            grupoContext: grupo,
            cragId: cragId,
            croqui: croqui,
            scrollToEscalada: scrollToEscalada,
          );
        } else if (node is GrupoNode) {
          return GrupoPage(grupo: grupo!, cragId: cragId, croqui: croqui);
        } else {
          return ViaPage(
            pico: pico,
            escalada: escalada!,
            setor: setor,
            grupo: grupo,
            croqui: croqui,
            cragId: cragId,
          );
        }
      },
    );
  }

  if (node is GPSNode) {
    return const GPSPage();
  }

  if (node is MeusCroquisNode) {
    return MeusCroquisPage(
      construtorViewModel: () => MeusCroquisViewModel(
        datasetRepo: datasetRepo,
        syncService: syncService,
      ),
    );
  }

  if (node is SettingsNode) {
    return SettingsPage(
      construtorViewModel: () => SettingsViewModel(
        datasetRepo: datasetRepo,
        editorDeCroqui: datasetRepo.editorDeCroqui,
      ),
    );
  }

  if (node is SobreTimeNode) {
    return const SobreTimePage();
  }

  if (node is EstatisticasClimaNode) {
    return const PaginaEstatisticasClima();
  }

  if (node is MapaGlobalNode) {
    return MapaGlobalPage(
      construtorViewModel: () => MapaGlobalViewModel(
        repositorioDataset: datasetRepo,
        servicoSincronizacao: syncService,
        picoIdsIniciais: node.picoIds,
      ),
    );
  }

  if (node is LoginNode) {
    return const LoginPage();
  }

  if (node is PerfilNode) {
    return HubPerfilCadernetaPage(
      construtorViewModel: () => HubPerfilCadernetaViewModel.comCatalogo(
        datasetRepo: datasetRepo,
      ),
    );
  }

  if (node is CadernetaNode) {
    return CadernetaPage(
      construtorViewModel: () => PerfilViewModel.comCatalogo(
        datasetRepo: datasetRepo,
      ),
    );
  }

  if (node is ControlesNode) {
    // ControlesNode é um nó de contexto para o modal bottom sheet de filtros e feedback,
    // gerenciado localmente pelo componente PainelFiltrosIndice.
    return const SizedBox.shrink();
  }

  return const Center(child: Text('Unknown Node'));
}

/// Constrói uma página de bottom sheet modal declarativa ([Page]) para nós modais da árvore.
///
/// Trata nós do tipo [TextNode] (documentos de texto e avisos em Markdown).
/// Retorna `null` se o nó não for modal.
Page? construirPaginaModalParaNo(NavNode node) {
  if (node is TextNode) {
    return ModalBottomSheetPage(
      key: ValueKey(node.toString()),
      isScrollControlled: true,
      builder: (context) {
        final gerenciador =
            (node.entidadeUid != null &&
                    node.campoConteudo != null &&
                    node.cragId.isNotEmpty)
                ? DatasetRepository.instance?.gerenciadorTraducao
                : null;
        if (gerenciador != null && node.croqui != null) {
          unawaited(gerenciador.garantirCarregado(node.cragId, node.croqui!));
        }

        Widget construirCorpoModal(
          BuildContext context,
          ScrollController scrollController,
          EstadoTraducaoCroqui? estadoTraducao,
        ) {
          final bottomPadding = MediaQuery.of(context).padding.bottom;
          final entidadeUid = node.entidadeUid;
          final campoTitulo = node.campoTitulo;
          final campoConteudo = node.campoConteudo;

          final tituloResolvido =
              (estadoTraducao != null &&
                      entidadeUid != null &&
                      campoTitulo != null)
                  ? estadoTraducao
                      .resolver(entidadeUid, campoTitulo, node.title)
                      .texto
                  : node.title;
          final conteudoResolvido =
              (estadoTraducao != null &&
                      entidadeUid != null &&
                      campoConteudo != null)
                  ? estadoTraducao
                      .resolver(entidadeUid, campoConteudo, node.content)
                      .texto
                  : node.content;

          final statusSelo =
              (estadoTraducao != null &&
                      entidadeUid != null &&
                      campoConteudo != null)
                  ? estadoTraducao.avaliarStatusSecao([
                      if (campoTitulo != null)
                        CampoTraduzivelReferencia(
                          uid: entidadeUid,
                          campo: campoTitulo,
                          textoOriginal: node.title,
                        ),
                      CampoTraduzivelReferencia(
                        uid: entidadeUid,
                        campo: campoConteudo,
                        textoOriginal: node.content,
                      ),
                    ])
                  : StatusTransparenciaTraducao.nenhum;

          return ListView(
            controller: scrollController,
            padding: EdgeInsetsDirectional.only(
              top: 20,
              start: 20,
              end: 20,
              bottom: 20 + bottomPadding,
            ),
            children: [
              Column(
                children: [
                  Center(
                    child: Container(
                      width: 32,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.brandColor.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            if (node.icon != null) ...[
                              Icon(
                                node.icon,
                                color: AppColors.brandColor,
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(
                                tituloResolvido.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      buildFeedbackButton(context, color: Colors.white),
                    ],
                  ),
                ],
              ),
              if (statusSelo != StatusTransparenciaTraducao.nenhum &&
                  estadoTraducao != null &&
                  gerenciador != null) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SeloTransparenciaTraducao(
                    status: statusSelo,
                    siglaIdiomaOriginal:
                        estadoTraducao.resolvedor.siglaIdiomaOriginal,
                    aoAlternarOriginal: () =>
                        gerenciador.alternarExibirOriginal(node.cragId),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Builder(
                builder: (context) {
                  final content = MarkdownUtils.cleanModalContent(
                    conteudoResolvido,
                    tituloResolvido,
                  );
                  return OfflineMarkdown(
                    data: content,
                    cragId: node.cragId,
                  );
                },
              ),
            ],
          );
        }

        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            if (gerenciador == null) {
              return construirCorpoModal(context, scrollController, null);
            }
            return ValueListenableBuilder<EstadoTraducaoCroqui>(
              valueListenable: gerenciador.obterNotificador(
                node.cragId,
                croqui: node.croqui,
              ),
              builder: (context, estadoTraducao, _) => construirCorpoModal(
                context,
                scrollController,
                estadoTraducao,
              ),
            );
          },
        );
      },
    );
  }

  return null;
}
