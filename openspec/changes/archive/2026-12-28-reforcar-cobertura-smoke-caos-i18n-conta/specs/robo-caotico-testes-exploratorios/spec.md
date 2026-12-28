## MODIFIED Requirements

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

### Requirement: Campanha Exploratória por Orçamento de Tempo com Deduplicação e Gate de Release
O executor de campanha caótica SHALL suportar execução contínua por orçamento de tempo (`DURACAO_CAMPANHA_CAOS_SEGUNDOS`, 300s no release) com semente `Random.secure()` por padrão, deduplicando falhas por assinatura, encolhendo/reportando ao Sentry apenas falhas inéditas, rastreando marcos funcionais e interrompendo o release em caso de falhas ou metas de cobertura não cumpridas.

#### Scenario: Campanha de 5 minutos encontra múltiplas falhas durante o job de release
- **WHEN** a campanha do robô caótico roda no job `prepare_release` por 5 minutos e encontra falhas em múltiplas sementes
- **THEN** o executor DEVE continuar explorando até completar o orçamento de tempo, encolher e salvar a receita JSON de cada falha única, reportar cada falha inédita ao Sentry e, ao final, emitir o resumo consolidado de todas as falhas e falhar o job impedindo a criação da tag de release e o deploy nas lojas.

#### Scenario: Verificação de metas mínimas de cobertura funcional em campanhas longas
- **WHEN** uma campanha exploratória é executada com orçamento igual ou superior a 60 segundos sem encontrar crashes
- **THEN** o relatório consolidado DEVE comprovar que os marcos críticos (`loginOtpConcluido`, `viaVisitada`, `mapaInterativoVisitado`, `cadernetaVisitada`, `interacoesMutadas`, `portaoCarenciaVisitado` e `termosAceitos`) foram exercitados ao menos uma vez, falhando explicitamente caso qualquer módulo crítico tenha permanecido inalcançado.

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
