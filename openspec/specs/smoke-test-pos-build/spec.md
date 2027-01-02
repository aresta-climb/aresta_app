# smoke-test-pos-build Specification

## Purpose
Garante que os artefatos móveis compilados em modo de lançamento do Aresta App (Android e iOS) sejam validados de ponta a ponta em ambiente virtualizado nativo (emulador Android KVM e iOS Simulator) — cobrindo inicialização nativa, extração de croquis pré-carregados, autenticação OIDC, abertura de croqui Protobuf e registro na caderneta — assegurando ausência absoluta de código de teste nos binários distribuídos às lojas.

## Requirements

### Requirement: Pureza Binária dos Artefatos Oficiais de Loja
Os pacotes oficiais gerados para distribuição nas lojas (`.aab` Android e `.ipa` iOS) DEVEM (MUST) ser compilados com o modo de smoke desativado em tempo de compilação e auditados automaticamente antes da publicação para impedir que rotinas, canais ou rotas de teste alcancem dispositivos reais.

#### Scenario: Auditoria aprova pacote oficial isento de símbolos de smoke
- **WHEN** o pacote oficial `.aab` ou `.ipa` é inspecionado pelo auditor pós-build
- **THEN** o auditor confirma a presença das bibliotecas nativas essenciais e a ausência total de marcadores de smoke test nos binários compilados

#### Scenario: Auditoria bloqueia pacote oficial contaminado por artefatos de smoke
- **WHEN** qualquer arquivo executável ou biblioteca compartilhada dentro do `.aab` ou `.ipa` oficial contiver marcadores de rota ou canal de smoke test
- **THEN** a auditoria falha imediatamente com código diferente de zero antes do corte de versão

#### Scenario: Validação de Cold Start puro do pacote Android oficial
- **WHEN** o APK universal extraído do `.aab` oficial da loja é instalado e iniciado no emulador Android
- **THEN** o processo do aplicativo permanece vivo até a renderização inicial sem registrar exceções fatais nativas ou Dart

### Requirement: Restrição Dupla de Hardware Virtual e Loopback no Binário de Smoke
O binário descartável de smoke test DEVE (MUST) restringir sua ativação simultaneamente à flag explícita de compilação de CI, à detecção de execução em emulador Android ou iOS Simulator e a endereços exclusivos de loopback local (`127.0.0.1`, `localhost` ou `10.0.2.2`), silenciando o Sentry e mantendo desvios OIDC e de foto sintética restritos a esse ambiente virtualizado.

#### Scenario: Rejeição de endereço externo fora de loopback
- **WHEN** o binário de smoke recebe um endereço de servidor cujo host não pertence ao conjunto de loopback local permitido
- **THEN** a inicialização de smoke recusa o servidor com erro explícito sem executar desvios de autenticação ou seleção sintética de mídia

#### Scenario: Bloqueio físico fora de emulador ou simulador
- **WHEN** o canal nativo de smoke é consultado fora de um emulador Android QEMU ou fora do ambiente iOS Simulator
- **THEN** a camada nativa não expõe nem executa o desvio local de emissão de token OIDC nem o retorno sintético de foto de perfil

### Requirement: Jornada Ponta a Ponta Pós-Build com Login OIDC e Abertura de Croqui
Antes da aprovação de um lançamento, o pacote descartável compilado com minificação/ofuscação no Android e para o iOS Simulator DEVE (MUST) concluir com sucesso a jornada principal do escalador envolvendo idiomas, modo padrão clássico vs. experimental, clima e comunidade em borda, sem mockar SQLite, Protobuf, caderneta, interações, avatares, modais ou canais nativos.

#### Scenario: Execução completa da jornada de smoke em Android e iOS
- **WHEN** o orquestrador inicia o servidor local de smoke e lança o aplicativo no emulador Android ou no iOS Simulator
- **THEN** o aplicativo conclui o aceite real de `TermsOfUsePage` (com troca de idioma no seletor compacto a partir de `kLegalVersion - 1`), sincroniza catálogo Protobuf e snapshots dinâmicos (`previsao.binarypb` e `comunidade.binarypb`), valida o modo padrão (*Explorar clássico*, *Mapa Global clássico* e ausência de umidade no pico) antes de ligar o switch experimental, valida OTP (cancelamento de onboarding + seleção de clube), isolamento de outbox offline ao trocar da conta OTP para Google, Apple OIDC no iOS, retorno contextual pós-login da `ViaPage`, upload + `DELETE` de avatar no R2, edição de perfil, *Tentativa* sem voto + transição do quórum `2/3 → 3/3` na `ViaPage`, CRUD de cadena e comentário, alertas Waze (`+1` no mapa, retenção offline `503`, edição, resolução com *"Desfazer"* e exclusão em *Meus Alertas*), `refresh_token`, agendamento de exclusão, ocultação em `comunidade.binarypb`, portão bloqueante offline + *Sair da conta* offline preservando croquis e cancelamento online restaurando o estado completo.

#### Scenario: Falha imediata ao capturar erro de framework ou plataforma durante o smoke
- **WHEN** ocorre qualquer exceção não tratada no framework ou na plataforma nativa, ou alguma etapa falha durante a jornada de smoke
- **THEN** o aplicativo reporta a falha detalhada ao orquestrador local e o pipeline encerra com erro antes do corte de versão

### Requirement: Condução Real da Árvore de Widgets e Modais em Binário Ofuscado
O módulo isolado de smoke pós-build SHALL conduzir a interface gráfica real em execução (`--release --obfuscate` no Android e build de simulador no iOS) utilizando exclusivamente `WidgetsBinding`, `GestureBinding` e `SchedulerBinding` (sem dependência de `flutter_test`), localizando elementos por `ValueKey<String>`, garantindo visibilidade em rolagem, disparando eventos físicos de toque por *hit-test* e inserindo texto em `EditableTextState` com respeito aos `inputFormatters`.

#### Scenario: Interação física com botões e campos em modal Bottom Sheet real
- **WHEN** o piloto de UI do smoke pós-build aciona um botão ou campo de texto identificado por `ValueKey<String>` dentro de um `BottomSheet` ou `AlertDialog`
- **THEN** o piloto garante visibilidade do alvo, injeta `PointerDownEvent` e `PointerUpEvent` no centro do `RenderBox` ou atualiza o `EditableTextState` passando pelos formatadores ativos, e avança os quadros necessários até a transição da interface.

### Requirement: Validação Multiplataforma de Autenticação Sem Senha em Loopback
O servidor local e a jornada pós-build SHALL validar em loopback o acesso desautenticado à aba `Perfil` (sem muro de login), a entrada na `LoginPage` via convite `Entrar na conta`, os fluxos de termos, autenticação sem senha, onboarding com clube, isolamento de contas offline, avatares no R2 (`PUT`/`DELETE`), `refresh_token` e o ciclo de carência de exclusão (incluindo saída offline no portão e cancelamento).

#### Scenario: Ciclo de Magic Code OTP, logout e login social específico por plataforma
- **WHEN** a jornada pós-build executa a sequência inicial de termos e autenticação pela UI real, tocando na aba `Perfil` sem sessão ativa e acionando o convite `Entrar na conta` para abrir a `LoginPage` real
- **THEN** o app conclui a atualização em `TermsOfUsePage` com troca de idioma, valida *Explorar clássico*, *Mapa Global clássico* e pico sem umidade antes de abrir Configurações, exibe primeiro a central `Perfil` desautenticada e entra na `LoginPage` via `Entrar na conta`, valida cancelamento de onboarding OTP sem perfil órfão e conclusão com seleção de clube, confirma que um item offline (`503`) da conta OTP é expurgado no logout sem vazar para a conta Google subsequente, valida ausência ou presença do botão Apple conforme a plataforma (concluindo Apple OIDC no iOS Simulator), conclui login Google nativo a partir da `ViaPage` confirmando retorno contextual e valida upload + remoção (`DELETE` R2) + novo upload de avatar e edição de nome no `DialogoEditarPerfil`.

#### Scenario: Renovação de token e exclusão definitiva de conta pela interface
- **WHEN** a jornada conclui as verificações de caderneta, executa `refresh_token`, agenda a exclusão via **Dados e Privacidade** → `PaginaExcluirConta` e exercita o portão offline e online
- **THEN** o servidor local valida `POST /auth/v1/token?grant_type=refresh_token`, `POST /rest/v1/rpc/agendar_exclusao_minha_conta` e `POST /auth/v1/logout?scope=global`, retorna `HTTP 401` em `GET /rest/v1/interacoes_comunidade` sem Bearer e oculta as interações do autor em `comunidade.binarypb`, o app limpa sessão/caderneta/outbox locais preservando o croqui baixado, o re-login (acionando a aba `Perfil` e `Entrar na conta`) exibe `PaginaContaExclusaoAgendada`, a reinicialização offline mantém o portão ativo com zero escritas remotas, acionar **Sair da conta** ainda offline libera o modo desautenticado preservando o croqui, e relogar online e tocar em **Cancelar exclusão** envia `POST /rest/v1/rpc/cancelar_exclusao_minha_conta` restaurando acesso, caderneta e contribuições em `comunidade.binarypb`.

### Requirement: Ciclo Ponta a Ponta de Interações Comunitárias, Alertas Waze e Outbox Offline
O servidor local (`ServidorSmokeCi`) e a jornada pós-build (`ExecutorJornadaSmoke`) SHALL prover `/rest/v1/interacoes_comunidade` autenticado (com `pico_id` e sem `status`) e `comunidade.binarypb` em `v1/indice.binarypb`, exercitando quórum `2/3 → 3/3`, *Tentativa* sem voto, CRUD de cadena, comentários, alertas Waze, falha `503` offline e ocultação em carência.

#### Scenario: Registro e edição de interação comunitária mais ciclo offline/online de alerta Waze
- **WHEN** a jornada navega até a `ViaPage` e o `MapaInterativoPage` com um alerta inicial e 2 votos de grau semeados por terceiros via `comunidade.binarypb` e dispara falhas `503` controladas
- **THEN** o app valida cartão de grau em formação (`2/3`) sem gráfico de distribuição nem pílulas diretas, registra *Tentativa* confirmando o aviso de voto exclusivo para cadena sem enviar voto de grau, registra *Cadena* com voto `+1` e beta atingindo quórum `3/3` (exibindo anel e barras de distribuição), edita e exclui comentário público, reporta alerta retendo-o offline e drenando após reconexão, confirma (`+1`) alerta de terceiro no `MapaInterativoPage`, edita o próprio alerta, testa resolução com *"Desfazer"*, exclui alerta próprio e edita/exclui a tentativa na `CadernetaPage`.

#### Scenario: Leitura comunitária em borda, escrita com `pico_id`, estabilidade `HTTP 304` e validação de ocultação no pacote comunitário
- **WHEN** a jornada pós-build executa contra `ServidorSmokeCi`
- **THEN** a revalidação sem mutações de `/v1/indice.binarypb` continua retornando `HTTP 304`, `downloadCrag` persiste `previsao.binarypb` e `comunidade.binarypb` (e `deleteCrag` remove ambos), toda escrita em `/rest/v1/interacoes_comunidade` inclui `pico_id = 'serra_smoke_ci'` sem `status`, `GET /rest/v1/interacoes_comunidade` sem `Authorization` recebe `HTTP 401`, e após agendar/cancelar exclusão de conta o `ETag`/`geradoEm` avança deterministicamente e `syncDinamicoService.sincronizar(forcar: true)` + `obterComunidadePico(idCroquiSmoke)` confirma a ocultação e posterior restauração das contribuições do autor.

### Requirement: Execução Recorrente Condicional do Smoke Test Pós-Build
O repositório SHALL manter `.github/workflows/smoke-pos-build-recorrente.yml` sob cadência diária condicional (executa quando `HEAD` da `main` difere do `head_sha` da última execução concluída — sem re-executar no mesmo SHA mesmo após falha — ou após piso mínimo de 7 dias), reutilizando `build_android.yml` e `build_ios.yml` em `etapa: build_e_smoke` com `salvar_artefatos_staging: false`.

#### Scenario: Smoke recorrente valida builds oficiais Android e iOS sem reter staging de 90 dias
- **WHEN** há novo commit na `main` (ou transcorreram 7 dias desde a última execução real) e `smoke-pos-build-recorrente.yml` dispara
- **THEN** o workflow prepara o pacote candidato e executa `build_e_smoke` em Android KVM e iOS `xcode-27` (incluindo AAB/IPA oficiais, auditoria de pureza e jornada completa) sem efetuar upload de staging de 90 dias nem publicar nas lojas

### Requirement: Validação Pós-Build de Espaço Ocupado, Ordenação e Modo de Seleção em Meus Croquis
O servidor local e a jornada pós-build SHALL publicar metadado real de tamanho em bytes no índice do croqui de smoke e validar na tela *Meus Croquis* (com o guia efetivamente baixado em disco) a renderização do selo de tamanho, a alternância de ordenação e o cancelamento do modo de seleção pelo primeiro acionamento de Voltar preservando o croqui salvo para as etapas offline subsequentes.

#### Scenario: Inspeção de tamanho, ordenação e cancelamento de seleção em Meus Croquis durante o smoke
- **WHEN** a jornada pós-build conclui o download offline do croqui de smoke antes do fluxo de carência de exclusão de conta e abre a tela *Meus Croquis*
- **THEN** o aplicativo exibe o cartão do croqui salvo com seu selo de tamanho formatado real, alterna entre os modos de ordenação, entra no modo de seleção múltipla, cancela o modo de seleção no primeiro toque em Voltar permanecendo na tela *Meus Croquis* e retorna ao Perfil no segundo Voltar mantendo o croqui salvo em disco.
