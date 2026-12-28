# robo-caotico-testes-exploratorios Specification

## Purpose
Fornecer uma infraestrutura determinística de testes exploratórios caóticos em interface gráfica e estado reativo (compatível com `flutter_test` em memória e `integration_test` em dispositivos físicos/emuladores Android e iOS), capaz de exercitar o aplicativo com datasets realistas e tóxicos, encolher automaticamente sequências de ações que causam crashes por busca binária, acoplar receitas reproduzíveis aos alertas do Sentry e executar regressões permanentes em cada build.

## Requirements

### Requirement: Exploração Caótica Determinística Guiada por Semente
O motor de testes exploratórios SHALL executar sequências de interações sobre o aplicativo completo utilizando um gerador pseudo-aleatório inicializado por uma semente (`seed`) explícita, garantindo que duas execuções sob a mesma `seed` e mesmo dataset inicial selecionem exatamente a mesma sequência de ações e tempos de avanço de quadro.

#### Scenario: Reprodução determinística da mesma semente
- **WHEN** o robô caótico é executado duas vezes consecutivas com a mesma `seed` e o mesmo dataset inicial em `flutter_test`
- **THEN** ambas as execuções DEVEM produzir a mesma lista ordenada de passos (`PassoRobo`) e atingir o mesmo estado final na árvore de navegação.

#### Scenario: Descoberta e sorteio de ações interativas e assíncronas
- **WHEN** o robô caótico executa um passo da caminhada exploratória
- **THEN** o motor DEVE inspecionar os widgets visíveis e atingíveis (`hitTestable`) na tela atual — incluindo botões padrão, ações de barra de aviso (`SnackBarAction` como *"Desfazer"*), menus (`PopupMenuButton`), bolhas de alerta (`BolhaEmojiAlertaVia`) e controles `GestureDetector` com `ValueKey<String>` e `onTap` ativo — e sortear entre toque, rolagem vertical, arrastos bidimensionais (`dx, dy`) em mapas/globo, digitação de texto fuzz, retorno (`AppNav.back` ou sistema) e eventos externos simulados.

#### Scenario: Entradas de fuzzing para travessia de Magic Code OTP
- **WHEN** o robô caótico encontra o formulário de autenticação sem senha visível e sorteia exercitar o fluxo de Magic Code OTP
- **THEN** o motor DEVE emitir passos elementares individuais (`PassoRobo` de digitação e toque) usando tanto credenciais válidas (e-mail válido + código OTP numérico de 6 dígitos aceito pelo fake) quanto códigos inválidos de 6 dígitos, preservando compatibilidade integral com o encolhedor `ddmin` e alcançando efetivamente a sessão autenticada sem acionar `AppLogger.logError`.

#### Scenario: Passos elementares para aceite de Termos de Uso e confirmação de exclusão de conta
- **WHEN** o robô caótico encontra `TermsOfUsePage` ou `PaginaExcluirConta` visível e sorteia atravessar o fluxo correspondente
- **THEN** o motor DEVE emitir passos elementares individuais (`checkbox_aceite_termos` + `btn_aceitar_termos`, ou `checkbox_ciencia_exclusao_conta` + nome do perfil + `btn_confirmar_exclusao_conta`), preservando compatibilidade integral com o encolhedor `ddmin` sem acionar `AppLogger.logError`.

### Requirement: Caos Temporal durante Transições e Animações
O motor de testes exploratórios SHALL alternar determinísticamente, com base na `seed`, entre aguardar a estabilização completa de quadros (`pumpAndSettle`) e avançar o relógio por durações parciais (`pump` de 50ms a 350ms), permitindo que ações subsequentes ocorram durante transições de rota, aberturas de modais e desmontagens de `State` (`dispose`).

#### Scenario: Interação disparada durante transição de rota declarativa ou modal
- **WHEN** o robô sorteia um avanço temporal parcial após acionar uma navegação ou botão voltar
- **THEN** o passo seguinte DEVE ser executado após a duração parcial sorteada sem aguardar `pumpAndSettle`, expondo eventuais acessos inválidos a `State.context` ou widgets desativados.

### Requirement: Alimentação por Dataset Normal e Dataset Tóxico de Estresse
A infraestrutura de caos SHALL disponibilizar dois perfis determinísticos de dados iniciais (`normal` e `toxico`) com identificadores NanoID Base62 de 14 caracteres válidos, mapas topográficos com pontos de interesse e referências vinculadas às vias, avatares de perfil e injeção inicial de `cadenasIniciais` e `interacoesIniciais`.

#### Scenario: Execução exploratória sob Dataset Tóxico
- **WHEN** o robô é inicializado com o perfil `TipoDatasetCaos.toxico`
- **THEN** o estado inicial DEVE incluir picos sem setores, setores sem escaladas ou sem imagens, textos longos (300+ caracteres) com emojis e sintaxe Markdown limite, graus de escalada exóticos ou vazios, mapas topográficos com polígonos/traçados vetoriais e alertas ativos, picos com alto volume de vias e registros de cadenas órfãs na Caderneta.

#### Scenario: Injeção real de cadenas e interações comunitárias iniciais na montagem do cenário
- **WHEN** o ambiente do robô monta o cenário inicial de qualquer perfil (`normal` ou `toxico`)
- **THEN** as imagens sintéticas dos croquis topográficos DEVEM existir no diretório temporário isolado permitindo abrir o mapa interativo com bolhas flutuantes de alerta, as cadenas de `cadenasIniciais` DEVEM estar persistidas na caderneta e os alertas de segurança, votos de grau e comentários com avatar de `interacoesIniciais` DEVEM estar sincronizados no repositório de interações desde o primeiro quadro.

### Requirement: Detecção de Falhas e Encolhimento por Busca Binária (Shrinking)
Ao detectar uma exceção não tratada, erro do framework (`FlutterError`) ou violação de invariante de árvore durante uma sessão exploratória, o sistema SHALL executar um algoritmo de encolhimento por busca binária (*Delta Debugging* / `ddmin`) que remove iterativamente subconjuntos de passos até encontrar a menor subsequência capaz de reproduzir a mesma falha.

#### Scenario: Redução automática de caminho longo para sequência mínima de crash
- **WHEN** uma sessão exploratória de 40 passos falha no último passo devido a uma sequência causada apenas pelos últimos 5 passos
- **THEN** o encolhedor por busca binária DEVE testar fatias reduzidas do histórico em novas instâncias limpas do cenário e produzir `passosMinimos` contendo apenas os passos necessários para reproduzir a mesma exceção, preservando também `passosOriginais` na receita.

### Requirement: Empacotamento de Receita JSON e Suíte Permanente de Regressão
Toda falha capturada pelo robô SHALL ser serializada em uma estrutura JSON legível (`ReceitaCrashRobo`) contendo `seed`, `dataset`, `resumoErro`, `passosMinimos`, `passosOriginais` e `instrucoesRegressao`. A suíte de testes automatizados (`test/caos/regressao_caminhos_test.dart`) SHALL carregar e reexecutar automaticamente todos os arquivos `.json` presentes em `test/caos/caminhos_regressao/`, falhando se qualquer passo lançar exceção.

#### Scenario: Reprodução e validação de correção via arquivo de receita JSON
- **WHEN** um arquivo `.json` de receita de crash é adicionado em `frontend/test/caos/caminhos_regressao/`
- **THEN** a execução de `flutter test test/caos/regressao_caminhos_test.dart` DEVE reexecutar os `passosMinimos` da receita e falhar enquanto o defeito existir no código de produção, passando a suceder em menos de 1 segundo após a correção do defeito.

### Requirement: Compatibilidade Dual entre VM Local e Dispositivos Físicos (Android e iOS)
O motor do robô caótico SHALL operar exclusivamente sobre o contrato `WidgetTester`, permitindo sua execução tanto via `flutter test` em memória quanto via `integration_test` (`frontend/integration_test/robo_caotico_dispositivo_test.dart`) compilado para aparelhos ou emuladores Android e iOS (incluindo execuções pré-release no Google Cloud Developer Device Platform).

#### Scenario: Execução da mesma semente em modo de teste de widget e integração
- **WHEN** o motor do robô caótico é invocado a partir da suíte `flutter test` ou do entrypoint `integration_test`
- **THEN** o motor DEVE executar o ciclo de exploração utilizando a instância de `WidgetTester` fornecida sem exigir duplicação da lógica de descoberta de widgets ou de avaliação de invariantes.

### Requirement: Campanha Exploratória por Orçamento de Tempo com Deduplicação e Gate de Release
O executor de campanha caótica SHALL suportar execução contínua por orçamento de tempo (`DURACAO_CAMPANHA_CAOS_SEGUNDOS`, 300s no release) com semente `Random.secure()` por padrão, deduplicando falhas por assinatura, encolhendo/reportando ao Sentry apenas falhas inéditas, rastreando marcos funcionais e interrompendo o release em caso de falhas ou metas de cobertura não cumpridas.

#### Scenario: Campanha de 5 minutos encontra múltiplas falhas durante o job de release
- **WHEN** a campanha do robô caótico roda no job `prepare_release` por 5 minutos e encontra falhas em múltiplas sementes
- **THEN** o executor DEVE continuar explorando até completar o orçamento de tempo, encolher e salvar a receita JSON de cada falha única, reportar cada falha inédita ao Sentry e, ao final, emitir o resumo consolidado de todas as falhas e falhar o job impedindo a criação da tag de release e o deploy nas lojas.

#### Scenario: Verificação de metas mínimas de cobertura funcional em campanhas longas
- **WHEN** uma campanha exploratória é executada com orçamento igual ou superior a 60 segundos sem encontrar crashes
- **THEN** o relatório consolidado DEVE comprovar que os marcos críticos (`loginOtpConcluido`, `viaVisitada`, `mapaInterativoVisitado`, `cadernetaVisitada`, `interacoesMutadas`, `portaoCarenciaVisitado` e `termosAceitos`) foram exercitados ao menos uma vez, falhando explicitamente caso qualquer módulo crítico tenha permanecido inalcançado.

### Requirement: Documentação de Diagnóstico Sentry via MCP em Todos os Repositórios
Os repositórios conectados ao Sentry (`aresta_app`, `aresta_db`, `aresta_backend` e `arestaclimb.com`) SHALL incluir a skill `diagnosticar-issue-sentry` documentando como agentes de IA devem extrair o identificador da issue do Sentry a partir de uma Issue do GitHub, inspecionar o evento via servidor MCP do Sentry (incluindo instruções de configuração caso não esteja ativo) e, no `aresta_app`, converter o contexto `receita_robo_caotico` em teste de regressão permanente.

#### Scenario: Diagnóstico de issue do GitHub originada pelo Sentry
- **WHEN** um desenvolvedor solicita ao agente investigar uma Issue do GitHub que contém um link `https://aresta-climb.sentry.io/issues/<id>/`
- **THEN** a skill `diagnosticar-issue-sentry` DEVE guiar o agente a consultar a issue e o evento correspondente no Sentry via MCP, ler os breadcrumbs normais e contextos anexados e, se houver `receita_robo_caotico`, salvar o JSON em `frontend/test/caos/caminhos_regressao/` para reproduzir e validar a correção.

### Requirement: Isolamento de Estado e Alternância Multiplataforma por Semente
O ambiente do robô caótico SHALL reiniciar sessão, caderneta, fila comunitária, foto, clima, idioma e `ControladorExploracaoClimaBeta` a cada sessão, envolvendo a árvore com `PortaoContaExclusaoAgendada` e alternando plataforma, 9 idiomas, termos e carência conforme a `seed`.

#### Scenario: Alternância determinística entre Android e iOS por semente
- **WHEN** o robô caótico monta o cenário para sementes distintas
- **THEN** o ambiente DEVE envolver a árvore no escopo reativo de idioma sorteando entre os 9 idiomas de `IdiomaApp.values`, alternar `TargetPlatform.android`/`TargetPlatform.iOS` e `ControladorExploracaoClimaBeta` conforme a `seed`, e iniciar deterministicamente sessões em `TermsOfUsePage` ou em carência de exclusão sob `PortaoContaExclusaoAgendada` sem vazar estado entre sessões.

#### Scenario: Simulação de cancelamento OAuth e falhas de rede na fila comunitária
- **WHEN** a sessão aciona troca de foto de perfil, consulta clima/altimetria, sorteia cancelamento voluntário OAuth ou alterna conectividade para offline
- **THEN** os fakes determinísticos de fronteira DEVEM responder localmente em memória (incluindo retorno de avatar `256x256` WebP ou cancelamento por `seed`), o fake de autenticação DEVE simular cancelamento silencioso uma única vez e a fila comunitária DEVE reter mutações offline sem tráfego externo e sem gerar falsos positivos de crash.

### Requirement: Variação Determinística de Ponto de Partida Profundo por Semente
O ambiente do robô caótico SHALL variar deterministicamente a tela inicial de cada sessão com base na `seed`, distribuindo as sessões entre `HomePage`, `LoginPage`, `ViaPage`, `MapaInterativoPage`, `CadernetaPage`, `Explorar`, `HubPerfilCadernetaPage`, `SettingsPage` e `MapaGlobalPage` clássico.

#### Scenario: Sessões iniciadas diretamente em telas profundas de escalada, mapa, login e caderneta
- **WHEN** um conjunto consecutivo de sementes é executado pelo ambiente do robô caótico
- **THEN** as sessões DEVEM posicionar deterministicamente a árvore de navegação inicial nas telas profundas (incluindo `HubPerfilCadernetaPage`, `SettingsPage` e `MapaGlobalPage` clássico) antes do primeiro passo sorteado, mantendo replay 100% reproduzível pela mesma `seed` durante o shrinking `ddmin`.

### Requirement: Flush Determinístico do Sentry e Modo de Campanha Contínua Diária
O motor do Robô Caótico SHALL aguardar a conclusão real dos envios pendentes ao Sentry (`aguardarEnviosSentryPendentes`) em modo Fail-Fast durante campanhas com report habilitado, e o workflow `.github/workflows/robo-caotico-diario.yml` SHALL executar diariamente por 15 minutos (`900s`) em modo contínuo, falhando o job de CI somente em erro de infraestrutura, falha no envio ao Sentry ou descumprimento das metas mínimas de cobertura funcional.

#### Scenario: Crash encontrado no modo contínuo diário é enviado ao Sentry com flush sem falhar o CI
- **WHEN** a campanha diária de 15 minutos executa com `MODO_CAMPANHA_CONTINUA_CAOS=true` e `REPORTAR_SENTRY_CAOS=true`, encontra um crash inédito e conclui o envio ao Sentry com todas as metas de cobertura atingidas
- **THEN** o motor aguarda o flush determinístico do envio ao Sentry, persiste a receita `.json` e encerra o teste sem falhar o job de CI (enquanto o modo de release de 5 minutos continua falhando e bloqueando o corte)

#### Scenario: Meta de cobertura não atingida ou modo contínuo sem Sentry falha o CI imediatamente
- **WHEN** a campanha contínua não atinge as metas mínimas de cobertura funcional ou é acionada com `REPORTAR_SENTRY_CAOS=false`
- **THEN** o teste falha explicitamente (`exit != 0`) para disparar alerta de CI pré-produção
