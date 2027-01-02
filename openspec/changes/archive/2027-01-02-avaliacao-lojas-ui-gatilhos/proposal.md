# Proposal

## Why

A **PMA-0056** (*Avaliação Não Invasiva do Aplicativo nas Lojas*, aprovada e integrada na `main` em `frontend/lib/aresta_api/pmas/PMA-0056-avaliacao-lojas-nao-invasiva.md`, com especificação técnica em `pmas/anexos/PMA-0056-anexo-tecnico.md`) foi fatiada em duas entregas coesas no `aresta_app`. A **Fatia 1** (`avaliacao-lojas-fundacao`, PR #251) entregou a fundação de domínio, persistência local, Remote Config, telemetria e canal nativo Android/iOS.

Esta mudança (**Fatia 2 de 2**) conecta essa fundação às superfícies visuais passivas (Camada 1), às traduções nos 9 idiomas suportados (`slang`), aos 5 pontos de gancho em runtime (ciclo de vida, abertura de croquis, salvamento de nova cadena, retorno calmo de croqui e registro de atrito) e à verificação ponta a ponta em UI, layout 320 dp / RTL árabe, Robô Caótico e Smoke CI pós-build.

## What Changes

- **Atalhos passivos de avaliação (Camada 1 — zero interrupção)**:
  - **Seção 2 (`Aplicativo e Comunidade`) da `HubPerfilCadernetaPage`**: adiciona o cartão passivo *"AVALIAR O ARESTA"* (`Key('item_comunidade_avaliar_loja')`, ícone `Icons.star_outline_rounded`, paleta `cores_app.dart`), delegando a `ComunidadeViewModel.avaliarAplicativoNaLoja()` (que aciona `OrquestradorAvaliacaoLoja.abrirLojaManualmente(origem: OrigemAvaliacaoManual.comunidade)`, silenciando pedidos automáticos por 365 dias, com fallback HTTPS no Android e `SnackBar` informativo se o SO recusar a abertura).
  - **`ModalBetaAberto`**: adiciona o botão secundário `OutlinedButton.icon` (`Key('btn_avaliar_loja_modal_beta')`) no mesmo estilo dos botões sociais existentes, delegando via `TelemetriaUiViewModel.abrirAvaliacaoLojaModalBeta()` para `OrquestradorAvaliacaoLoja.abrirLojaManualmente(origem: OrigemAvaliacaoManual.modalBeta)` (sem fechar nem quebrar o contexto do modal).
- **Internacionalização nos 9 idiomas (`slang`)**:
  - Adiciona chaves neutras e honestas (sem mencionar "5 estrelas") em `comunidade.i18n.yaml` (`avaliarLojaTitulo`, `avaliarLojaSub`) e `sistema.i18n.yaml` (`avaliarNaLoja`) nos 9 idiomas (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), regenerando `lib/i18n/generated/` via `dart run slang`.
- **Provedor reativo de contexto especial (`ContextoAvaliacaoLoja`)**:
  - Mantém `VerificadorVersaoAppViewModel` sincronizado com um registro estático de fontes ativas de aviso/bloqueio de versão (`exigeBloqueioDuro || exibirBannerSuave || exibirBannerRecomendado`, alinhado à `PMA-0056.md`) em `OrquestradorAvaliacaoLoja` (sem importar `view_models/` dentro de `services/` e visível para qualquer instância injetada ou singleton), combinando-o com modo experimental / Editor Desktop (`EditorDeCroqui.isExperimentalMode || isLiveReloadConectado`) e carência de exclusão de conta (`RepositorioCadernetaLocal.instanciaOuNula?.perfilNotifier.value.estaEmCarenciaExclusao`).
- **5 Ganchos de runtime da Camada 2 (Anexo §3)**:
  1. **Dia de uso do app**: `main.dart` (`initState`, pós-aceite de Termos, pós-migração e `AppLifecycleState.resumed` antes de qualquer retorno por `syncDinamicoService == null`, quando termos aceitos e sem migração pendente) chama `OrquestradorAvaliacaoLoja.instancia.registrarDiaUsoApp()`.
  2. **Dia de uso de croqui**: `resolverAberturaCroquiDominio` (cobrindo Home, Explorar e `MeusCroquisPage`/`MeusCroquisViewModel`) e `LocalizadorDestinoUid.localizarComDiagnostico` (cobrindo Busca Global de picos/setores e de vias, retentativa `tentarLocalizarNovamente`, `DeepLinkNavigatorService.processarLink` e `AppNav.toViaPorUid` da `CadernetaPage`) chamam `registrarDiaUsoCroqui()` quando o destino é localizado com sucesso.
  3. **Gatilho `cadena`**: `RegistroCadenaViewModel.salvar()` registra `registrarNovaCadenaConcluida()` exclusivamente quando `!editando && cadena.tipoAscensao.isCadena`, e `ModalRegistroCadena._salvarAscensao()` dispara `avaliarConviteLojaPosNovaCadena()` imediatamente após `Navigator.of(context).pop()`.
  4. **Gatilho `retorno_croqui`**: `NavegadorArvore` registra metadado explícito da última transição (`origem`, `destino`, `interceptadaPorGuardiao`), e `TreeNavigationWrapperState._onNodeChanged()` avalia `GatilhoAvaliacaoLoja.retornoCroqui` ao sair de qualquer nó com `cragIdAssociado != null` no caminho (inclusive `ViaNode` aberto a partir da `CadernetaPage`) para nó raiz sem croqui (`HomeNode`, `BrowseNode`, `PerfilNode`, `MeusCroquisNode`), propagando `guardiaoSaidaExibido: transicao.interceptadaPorGuardiao`.
  5. **Registro de atrito (`registrarAtrito`)**: acionado ao confirmar envio em `SubmitFeedbackUseCase.execute()` e ao ocorrer falha definitiva não-offline em `resolverAberturaCroquiDominio` (`erroIntegridadeOffline`), `ServicoCroquiOnline.carregarCroquiRemoto` (erro HTTP definitivo ou Protobuf inválido sem resgate pelo cache volátil), `ExecutorIsolateDownloadCroqui.executarDownloadManualCrag` (falha definitiva com conectividade/índice válidos e `SyncStatus != offline`) e `SyncService._executarSyncIndex` apenas em sincronização manual (`!auto`, `SyncStatus.error` não-offline sem expiração experimental).
- **Verificação ponta a ponta, layout responsivo e harnesses**:
  - Teste integrado de jornada UI ponta a ponta (múltiplos dias + cadenas + retorno de croqui com/sem Guardião de Saída + atrito + clique manual);
  - Cobertura de `320 dp` e RTL árabe (`ar`) em `test/integration/i18n_layout_overflow_smoke_test.dart`, `hub_perfil_caderneta_test.dart` e `modal_beta_aberto_test.dart`;
  - Isolamento global em `test/flutter_test_config.dart` (`OrquestradorAvaliacaoLoja.redefinirParaTestes()` e `CanalAvaliacaoLojaMetodo.redefinirParaTestes()`);
  - Verificação no **Smoke CI pós-build** (`etapas_conta_e_catalogo_smoke.dart` / `executor_jornada_smoke_test.dart`) confirmando presença do cartão `item_comunidade_avaliar_loja` na Seção 2 e silêncio do convite nativo durante a jornada, e verificação de resiliência no **Robô Caótico**.

## Capabilities

### New Capabilities
<!-- A capability `avaliacao-lojas-nao-invasiva` já foi criada na Fatia 1 (`openspec/specs/avaliacao-lojas-nao-invasiva/spec.md`) e é estendida abaixo. -->

### Modified Capabilities
- `avaliacao-lojas-nao-invasiva`: adiciona os requisitos de pontos visuais passivos (Camada 1), internacionalização nos 9 idiomas, ganchos de runtime da Camada 2 (ciclo de vida, abertura de croqui, nova cadena, retorno calmo sem Guardião de Saída e atrito), composição de contexto especial e integração com Smoke CI / layout 320 dp / RTL.
- `comunicacao-beta-aberto`: estende o `ModalBetaAberto` com o botão secundário neutro de avaliação na loja (`origem: 'modal_beta'`).

## Impact

- **Repositório**: exclusivamente `aresta_app` (**Contratos `aresta_api`: Nenhum**).
- **Camada de UI e i18n**: `hub_perfil_caderneta.dart`, `funcoes_hub_perfil_caderneta.dart`, `comunidade_view_model.dart`, `modal_beta_aberto.dart`, `telemetria_ui_view_model.dart`, `lib/i18n/{pt-BR,en,es,fr,de,it,nl,ja,ar}/{comunidade,sistema}.i18n.yaml` + arquivos gerados pelo `slang`.
- **Camada de runtime e navegação**: `main.dart`, `navegador_arvore.dart`, `wrapper_navegacao_arvore.dart`, `localizador_destino_uid.dart`, `modal_registro_cadena.dart`, `registro_cadena_view_model.dart`, `verificador_versao_app_view_model.dart`, `orquestrador_avaliacao_loja.dart`, `repositorio_caderneta.dart`, `orquestrador_sincronizacao_abertura_view_model.dart`, `servico_croqui_online.dart`, `caso_uso_enviar_feedback.dart`, `executor_isolate_download_croqui.dart`, `sync_service.dart`.
- **Testes e harnesses**: testes 1:1 espelhados de todos os módulos tocados, `flutter_test_config.dart`, jornada E2E UI, `i18n_layout_overflow_smoke_test.dart`, `etapas_conta_e_catalogo_smoke.dart` + `executor_jornada_smoke_test.dart` e `test/caos/`.
